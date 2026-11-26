import { NextRequest } from "next/server";
import { db } from "@/lib/db";
import { guardAction, eventScopeWhere, ok, fail } from "@/lib/server";
import { simulateEvent } from "@/lib/monitoring";
import { jDate } from "@/lib/jalali";

// =====================================================================
// شبیه‌سازی فرایند روی BPMN — برای هر درخواست واقعی
// • GET ?q=کد پیگیری/نام متقاضی : جستجوی جلسات برای انتخاب
// • GET ?eventId=123            : خط زمانی کامل مرحله‌ها برای پویانمایی توکن
// =====================================================================

export async function GET(req: NextRequest) {
  const { acc, error } = await guardAction(req, "processes", "view");
  if (error) return error;
  const scope = eventScopeWhere(acc);
  const sp = req.nextUrl.searchParams;
  const eventId = sp.get("eventId");
  const q = sp.get("q")?.trim() ?? "";

  if (eventId) {
    const id = Number(eventId);
    if (!Number.isSafeInteger(id) || id <= 0) return fail("شناسهٔ نامعتبر");
    const sim = await simulateEvent(id, scope);
    if (!sim) return fail("جلسه یافت نشد", 404);
    return ok(sim);
  }

  // جستجوی جلسات — کد پیگیری، نام متقاضی یا آخرین جلسات فعال
  const digits = q.replace(/\D/g, "");
  const rows = await db.event.findMany({
    where: { AND: [scope, q
      ? {
          OR: [
            ...(digits.length >= 3 ? [{ trackingCode: Number(digits) }, { id: Number(digits) || -1 }] : []),
            { user: { OR: [{ name: { contains: q } }, { family: { contains: q } }] } },
          ],
        }
      : { status: { contains: "در انتظار" } }] },
    orderBy: { startDate: "desc" },
    take: 12,
    select: {
      id: true, trackingCode: true, status: true, startDate: true, isEms: true,
      user: { select: { name: true, family: true } },
      service: { select: { short: true } },
      center: { select: { title: true } },
    },
  });
  return ok({
    events: rows.map((r) => ({
      id: r.id, trackingCode: r.trackingCode, status: r.status, isEms: r.isEms,
      client: `${r.user.name} ${r.user.family}`,
      service: r.service?.short ?? "—", center: r.center?.title ?? "—",
      startDate: r.startDate ? jDate(r.startDate) : null,
    })),
  });
}
