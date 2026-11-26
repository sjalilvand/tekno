import { NextRequest } from "next/server";
import { db } from "@/lib/db";
import { ok, fail, resolveAccess, eventScopeWhere, clientScopeWhere, scopeCenterIds } from "@/lib/server";
import { cacheGet, cacheSet, rawScalar } from "@/lib/analytics";
import { computeQuality, interpretKpi } from "@/lib/quality";

/**
 * داشبورد اصلی — مقاوم در برابر داده‌های ناقص:
 * هر متریک با allSettled جدا محاسبه می‌شود تا خطای یک بخش
 * (مثلاً ناسازگاری دادهٔ قدیمی) کل داشبورد را نبندد.
 * نسخهٔ ۶.۱: نتیجه تا ۴۵ ثانیه در حافظه کش می‌شود تا بار مکرر
 * کوئری‌های سنگین روی MySQL حذف شود (سرعت بارگذاری داشبورد).
 */
export async function GET(req: NextRequest) {
  const acc = await resolveAccess(req);
  if (!acc) return fail("UNAUTHORIZED", 401);

  // دامنهٔ داده (نسخهٔ ۶.۱۰) — شاخص‌های جلسه فقط از محدودهٔ مجاز؛ کش هم جداگانه
  const scopeKey = acc.seeAllData ? "all" : `${acc.scope.kind}:${acc.uid}:${acc.scope.provinces.join(",")}:${acc.scope.centers.join(",")}`;
  const cacheKey = `dashboard:v6:${scopeKey}`;
  const cached = cacheGet<Record<string, unknown>>(cacheKey);
  if (cached) return ok(cached);

  const centerIds = await scopeCenterIds(acc);
  const evScope = acc.seeAllData ? {} : eventScopeWhere(acc);

  const now = new Date();
  const monthAgo = new Date(now.getTime() - 30 * 86400000);
  const prevMonthStart = new Date(now.getTime() - 60 * 86400000);

  /** اجرای امن یک کوئری — در صورت خطا مقدار پیش‌فرض برمی‌گردد */
  async function settled<T>(fn: () => Promise<T>, fallback: T): Promise<T> {
    try {
      return await fn();
    } catch (e) {
      console.error("[dashboard] metric failed:", e instanceof Error ? e.message : e);
      return fallback;
    }
  }

  const [
    totalEvents, confirmedEvents, pendingEvents, rejectedEvents, undoneEvents,
    totalUsers, totalCenters, totalConsultants,
    pendingReferrals, openEms, activeBudgets,
    eventsThisMonth, eventsPrevMonth,
    serviceCounts, recentEvents, upcomingReserves, monthlySeries, statusCounts,
    services,
  ] = await Promise.all([
    settled(() => db.event.count({ where: evScope }), 0),
    settled(() => db.event.count({ where: { ...evScope, status: "تایید نهایی" } }), 0),
    settled(() => db.event.count({ where: { ...evScope, status: { contains: "در انتظار" } } }), 0),
    settled(() => db.event.count({ where: { ...evScope, status: "رد شده" } }), 0),
    settled(() => db.event.count({ where: { ...evScope, status: "ناتمام" } }), 0),
    settled(() => db.user.count({ where: clientScopeWhere(acc) }), 0),
    settled(() => acc.seeAllData || centerIds ? db.center.count({ where: { isEnabled: true, ...(centerIds ? { id: { in: centerIds } } : {}) } }) : Promise.resolve(0), 0),
    settled(() => !acc.seeAllData ? Promise.resolve(0) : db.user.count({ where: { roles: { some: { role: { title: { in: ["مشاور", "روانپزشک"] } } } } } }), 0),
    settled(() => !acc.seeAllData ? Promise.resolve(0) : db.referr.count({ where: { status: "در انتظار" } }), 0),
    settled(() => db.eventsEms.count({ where: { event: evScope, hadPaymentStatus: { in: ["در انتظار بررسی", "تایید شده"] } } }), 0),
    settled(() => !acc.seeAllData ? Promise.resolve([]) : db.budget.findMany({ where: { isActive: true }, take: 6 }), []),
    settled(() => db.event.count({ where: { ...evScope, startDate: { gte: monthAgo } } }), 0),
    settled(() => db.event.count({ where: { ...evScope, startDate: { gte: prevMonthStart, lt: monthAgo } } }), 0),
    settled(() => db.event.groupBy({ by: ["serviceId"], where: { ...evScope, status: "تایید نهایی" }, _count: true }), [] as { serviceId: number; _count: number }[]),
    settled(() => db.event.findMany({
      where: evScope,
      orderBy: { startDate: "desc" }, take: 8,
      include: { user: { select: { name: true, family: true, avatarColor: true } }, service: { select: { short: true } }, center: { select: { cityTitle: true } } },
    }), []),
    settled(() => db.eventReserve.findMany({
      where: { date: { gte: now }, ...(acc.seeAllData ? {} : { event: evScope }) }, orderBy: { date: "asc" }, take: 6,
      include: { event: { include: { user: { select: { name: true, family: true } } } } },
    }), []),
    settled(() => db.event.findMany({
      where: { ...evScope, startDate: { gte: new Date(now.getTime() - 330 * 86400000) }, status: "تایید نهایی" },
      select: { startDate: true },
    }), [] as { startDate: Date | null }[]),
    settled(() => db.event.groupBy({ by: ["status"], where: evScope, _count: true }), [] as { status: string | null; _count: number }[]),
    settled(() => db.service.findMany(), []),
  ]);

  const serviceDist = serviceCounts
    .map((s) => ({ name: services.find((x) => x.id === s.serviceId)?.short ?? "سایر", value: s._count }))
    .sort((a, b) => b.value - a.value)
    .slice(0, 8);

  // سری ماهانه ۱۱ ماه اخیر
  const monthMap = new Map<string, number>();
  for (let i = 10; i >= 0; i--) {
    const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
    monthMap.set(`${d.getFullYear()}-${d.getMonth()}`, 0);
  }
  for (const ev of monthlySeries) {
    if (!ev?.startDate) continue;
    const d = new Date(ev.startDate);
    const key = `${d.getFullYear()}-${d.getMonth()}`;
    if (monthMap.has(key)) monthMap.set(key, (monthMap.get(key) ?? 0) + 1);
  }
  const MONTHS = ["فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور", "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند"];
  const series = Array.from(monthMap.entries()).map(([key, value]) => {
    const [, m] = key.split("-").map(Number);
    return { month: MONTHS[m], value };
  });

  const trend = eventsPrevMonth > 0 ? Math.round(((eventsThisMonth - eventsPrevMonth) / eventsPrevMonth) * 100) : 0;

  // ---------- شاخص‌های کلیدی با تفسیر + امتیاز سلامت داده (نسخهٔ ۶.۲) ----------
  const health = await computeQuality();
  const [reserves, emsTotal, repeatClients, onceClients, avgTariffNow, avgTariffPrev] = await Promise.all([
    settled(() => db.eventReserve.count(), 0),
    settled(() => db.event.count({ where: { ...evScope, isEms: true } }), 0),
    settled(async () => rawScalar(`SELECT COUNT(*) c FROM (SELECT \`userId\` FROM \`Events\` WHERE \`status\` = 'تایید نهایی' GROUP BY \`userId\` HAVING COUNT(*) > 1) t`), 0),
    settled(async () => rawScalar(`SELECT COUNT(*) c FROM (SELECT \`userId\` FROM \`Events\` WHERE \`status\` = 'تایید نهایی' GROUP BY \`userId\` HAVING COUNT(*) = 1) t`), 0),
    settled(async () => rawScalar(`SELECT AVG(\`userTariff\`) c FROM \`Events\` WHERE \`startDate\` >= ?`, [monthAgo]), 0),
    settled(async () => rawScalar(`SELECT AVG(\`userTariff\`) c FROM \`Events\` WHERE \`startDate\` >= ? AND \`startDate\` < ?`, [prevMonthStart, monthAgo]), 0),
  ]);
  const totalConfirmed = confirmedEvents || 1;
  const kpiCards = [
    { key: "dataHealth", label: "سلامت داده", value: health.score, tone: health.score >= 80 ? "emerald" : health.score >= 50 ? "amber" : "rose", ...interpretKpi("dataHealth", health.score) },
    { key: "conversion", label: "نرخ تبدیل رزرو", value: reserves ? Math.round((totalConfirmed * 100) / Math.max(reserves, 1)) : 0, tone: "cyan", ...interpretKpi("conversion", reserves ? Math.round((totalConfirmed * 100) / Math.max(reserves, 1)) : 0) },
    { key: "returnRate", label: "نرخ بازگشت مراجع", value: (repeatClients + onceClients) ? Math.round((repeatClients * 100) / (repeatClients + onceClients)) : 0, tone: "violet", ...interpretKpi("returnRate", (repeatClients + onceClients) ? Math.round((repeatClients * 100) / (repeatClients + onceClients)) : 0) },
    { key: "avgPaymentGrowth", label: "رشد میانگین پرداخت", value: avgTariffPrev ? Math.round(((avgTariffNow - avgTariffPrev) / avgTariffPrev) * 100) : 0, tone: "amber", ...interpretKpi("avgPaymentGrowth", avgTariffPrev ? Math.round(((avgTariffNow - avgTariffPrev) / avgTariffPrev) * 100) : 0) },
    { key: "pendingShare", label: "سهم جلسات در انتظار", value: totalEvents ? Math.round((pendingEvents * 100) / totalEvents) : 0, tone: "amber", ...interpretKpi("pendingShare", totalEvents ? Math.round((pendingEvents * 100) / totalEvents) : 0) },
    { key: "emsShare", label: "سهم موارد حاد", value: totalEvents ? Math.round((emsTotal * 100) / totalEvents) : 0, tone: "rose", ...interpretKpi("emsShare", totalEvents ? Math.round((emsTotal * 100) / totalEvents) : 0) },
  ];

  const payload = {
    kpis: {
      totalEvents: { value: totalEvents, trend },
      confirmedEvents,
      pendingEvents,
      rejectedEvents,
      undoneEvents,
      totalUsers,
      totalCenters,
      totalConsultants,
      pendingReferrals,
      openEms,
    },
    budgets: budgetsList(activeBudgets),
    serviceDist,
    statusDist: statusCounts.map((s) => ({ name: s.status ?? "نامشخص", value: s._count })),
    monthlySeries: series,
    recentEvents,
    upcomingReserves,
    health: { score: health.score, computedAt: health.computedAt, checks: health.checks },
    kpiCards,
  };
  cacheSet(cacheKey, payload);
  return ok({ ...payload, scoped: !acc.seeAllData, scopedName: acc.seeAllData ? null : `${acc.user.name} ${acc.user.family}` });
}

function budgetsList(budgets: { id: number; title: string; amount: number; used: number; reserved: number; remained: number }[]) {
  return budgets.map((b) => ({
    id: b.id, title: b.title, amount: b.amount, used: b.used,
    reserved: b.reserved, remained: b.remained,
    pct: b.amount ? Math.round((b.used / b.amount) * 100) : 0,
  }));
}
