import { NextRequest } from "next/server";
import { db } from "@/lib/db";
import { fail, guardAdmin, ok } from "@/lib/server";

export async function GET(req: NextRequest) {
  const { error } = await guardAdmin(req);
  if (error) return error;
  return ok(await db.department.findMany({
    orderBy: { title: "asc" },
    include: { centers: { select: { id: true, title: true } } },
  }));
}

export async function PUT(req: NextRequest) {
  const { error } = await guardAdmin(req);
  if (error) return error;
  const body = await req.json().catch(() => null);
  const title = typeof body?.title === "string" ? body.title.trim() : "";
  const id = body?.id == null ? null : Number(body.id);
  if (!title || title.length > 120 || (id !== null && (!Number.isSafeInteger(id) || id < 1))) return fail("عنوان یا شناسهٔ اداره نامعتبر است");
  if (!Array.isArray(body.centerIds) || body.centerIds.some((value: unknown) => !Number.isSafeInteger(value) || Number(value) < 1)) {
    return fail("شناسهٔ مراکز نامعتبر است");
  }
  const ids = [...new Set<number>(body.centerIds)];
  try {
    const department = await db.$transaction(async (tx) => {
      const centers = await tx.center.findMany({ where: { id: { in: ids } }, select: { departmentId: true } });
      if (centers.length !== ids.length || centers.some((center) => center.departmentId !== null && center.departmentId !== id)) return null;
      const saved = id === null
        ? await tx.department.create({ data: { title } })
        : await tx.department.update({ where: { id }, data: { title } });
      await tx.center.updateMany({ where: { departmentId: saved.id, id: { notIn: ids } }, data: { departmentId: null } });
      const assigned = await tx.center.updateMany({
        where: { id: { in: ids }, OR: [{ departmentId: null }, { departmentId: saved.id }] },
        data: { departmentId: saved.id },
      });
      if (assigned.count !== ids.length) throw new Error("department-membership-conflict");
      return saved;
    });
    if (!department) return fail("یکی از مراکز وجود ندارد یا در ادارهٔ دیگری ثبت شده است", 409);
    return ok(department);
  } catch {
    return fail("ذخیرهٔ اداره ممکن نشد. عنوان و عضویت مراکز را بررسی کنید", 409);
  }
}
