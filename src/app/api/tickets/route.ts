import { NextRequest } from "next/server";
import { db } from "@/lib/db";
import { resolveAccess, hasModuleAccess, guardAdmin, ok, fail } from "@/lib/server";

const statuses = ["باز", "در حال بررسی", "بسته"];
const priorities = ["کم", "متوسط", "بالا"];

export async function GET(req: NextRequest) {
  const acc = await resolveAccess(req);
  if (!acc) return fail("UNAUTHORIZED", 401);
  if (!hasModuleAccess(acc, "tickets")) return fail("دسترسی به تیکت‌ها مجاز نیست", 403);

  const search = req.nextUrl.searchParams;
  const q = search.get("q")?.trim().slice(0, 100);
  const status = search.get("status");
  if (status && !statuses.includes(status)) return fail("وضعیت تیکت نامعتبر است");

  const scope = acc.isAdmin ? {} : { userId: acc.uid };
  const [tickets, grouped] = await Promise.all([
    db.userTicket.findMany({
      where: { ...scope, ...(status ? { status } : {}), ...(q ? { subject: { contains: q } } : {}) },
      orderBy: [{ updatedAt: "desc" }, { id: "desc" }],
      take: 100,
    }),
    db.userTicket.groupBy({ by: ["status"], where: scope, _count: true }),
  ]);
  const users = await db.user.findMany({
    where: { id: { in: [...new Set(tickets.map((ticket) => ticket.userId))] } },
    select: { id: true, name: true, family: true, avatarColor: true },
  });
  const byId = new Map(users.map((user) => [user.id, user]));
  const rows = tickets.map((ticket) => ({
    ...ticket,
    user: byId.get(ticket.userId) ?? { name: "کاربر", family: "نامشخص", avatarColor: null },
  }));
  return ok({ tickets: rows, canManage: acc.isAdmin, counts: Object.fromEntries(grouped.map(({ status, _count }) => [status, _count])) });
}

export async function POST(req: NextRequest) {
  const acc = await resolveAccess(req);
  if (!acc) return fail("UNAUTHORIZED", 401);
  if (!hasModuleAccess(acc, "tickets")) return fail("دسترسی به تیکت‌ها مجاز نیست", 403);
  const body = await req.json().catch(() => null);
  const subject = typeof body?.subject === "string" ? body.subject.trim() : "";
  const text = typeof body?.text === "string" ? body.text.trim() : null;
  const priority = body?.priority ?? "متوسط";
  if (!subject || subject.length > 160) return fail("موضوع تیکت باید بین ۱ تا ۱۶۰ نویسه باشد");
  if ((text?.length ?? 0) > 4000 || !priorities.includes(priority)) return fail("توضیحات یا اولویت تیکت نامعتبر است");
  const ticket = await db.userTicket.create({ data: { userId: acc.uid, subject, text, priority } });
  return ok(ticket);
}

export async function PATCH(req: NextRequest) {
  const { error } = await guardAdmin(req);
  if (error) return error;
  const body = await req.json().catch(() => null);
  const id = Number(body?.id);
  const status = body?.status;
  if (!Number.isSafeInteger(id) || id < 1 || !statuses.includes(status)) return fail("شناسه یا وضعیت نامعتبر است");
  const updated = await db.userTicket.updateMany({
    where: { id, ...(status === "بسته" ? {} : { status: { not: "بسته" } }) },
    data: { status, updatedAt: new Date() },
  });
  if (!updated.count) return fail("تیکت بازِ قابل‌ویرایش یافت نشد", 404);
  return ok();
}
