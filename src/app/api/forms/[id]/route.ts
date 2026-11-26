import { readFormAnswers, readFormFields } from "@/lib/form-data";
import { NextRequest } from "next/server";
import { db } from "@/lib/db";
import { guardAction, ok, fail } from "@/lib/server";

// =====================================================================
// فرم‌ساز — جزئیات فرم، حذف و ثبت پاسخ
// • GET    /api/forms/[id]        : فرم + پاسخ‌ها
// • DELETE /api/forms/[id]        : حذف فرم و پاسخ‌ها
// • POST   /api/forms/[id]/submit : ثبت پاسخ (در route.ts پوشهٔ submit)
// =====================================================================

export async function GET(req: NextRequest, ctx: { params: Promise<{ id: string }> }) {
  const { acc, error } = await guardAction(req, "forms", "view");
  if (error) return error;
  const { id } = await ctx.params;
  const form = await db.formDefinition.findUnique({
    where: { id: Number(id), ...(acc.isAdmin ? {} : { OR: [{ isActive: true }, { createdBy: acc.uid }] }) },
    include: { submissions: { where: acc.isAdmin ? {} : { OR: [{ createdById: acc.uid }, { userId: acc.uid }] }, orderBy: { createdAt: "desc" }, take: 200 } },
  });
  if (!form) return fail("فرم یافت نشد", 404);
  return ok({
    id: form.id, title: form.title, desc: form.desc,
    fields: readFormFields(form.fields),
    isActive: form.isActive, createdAt: form.createdAt,
    submissions: form.submissions.map((s) => ({
      id: s.id, userId: s.userId, eventId: s.eventId,
      data: readFormAnswers(s.data), createdAt: s.createdAt,
    })),
  });
}

export async function DELETE(req: NextRequest, ctx: { params: Promise<{ id: string }> }) {
  const { acc, error } = await guardAction(req, "forms", "delete");
  if (error) return error;
  const { id } = await ctx.params;
  const fid = Number(id);
  const deleted = await db.$transaction(async (tx) => {
    const form = await tx.formDefinition.findFirst({
      where: { id: fid, ...(acc.isAdmin ? {} : { createdBy: acc.uid }) },
      select: { id: true },
    });
    if (!form) return false;
    await tx.formSubmission.deleteMany({ where: { formId: fid } });
    await tx.formDefinition.delete({ where: { id: fid } });
    return true;
  });
  if (!deleted) return fail("فرم یافت نشد", 404);
  return ok();
}
