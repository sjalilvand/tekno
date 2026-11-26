import { readFormFields } from "@/lib/form-data";
import { NextRequest } from "next/server";
import { db } from "@/lib/db";
import { guardAction, eventScopeWhere, clientScopeWhere, ok, fail } from "@/lib/server";

// =====================================================================
// فرم‌ساز — ثبت پاسخ فرم (متصل به متقاضی و/یا جلسه — اختیاری)
// POST /api/forms/[id]/submit  {data:{key:value}, userId?, eventId?}
// =====================================================================

export async function POST(req: NextRequest, ctx: { params: Promise<{ id: string }> }) {
  const { acc, error } = await guardAction(req, "forms", "create");
  if (error) return error;
  const { id } = await ctx.params;
  const form = await db.formDefinition.findUnique({ where: { id: Number(id), isActive: true } });
  if (!form) return fail("فرم یافت نشد", 404);
  const body = await req.json().catch(() => null);
  if (!body?.data || typeof body.data !== "object" || Array.isArray(body.data)) return fail("BAD_REQUEST");

  let userId = body.userId ? Number(body.userId) : null;
  const eventId = body.eventId ? Number(body.eventId) : null;
  if ([userId, eventId].some((id) => id !== null && (!Number.isSafeInteger(id) || id <= 0))) {
    return fail("شناسهٔ نامعتبر");
  }
  if (eventId !== null) {
    const event = await db.event.findFirst({
      where: { id: eventId, AND: [eventScopeWhere(acc)] },
      select: { userId: true },
    });
    if (!event || (userId !== null && event.userId !== userId)) return fail("جلسهٔ قابل دسترس یافت نشد", 404);
    userId = event.userId;
  } else if (userId !== null) {
    const person = await db.user.findFirst({ where: { id: userId, AND: [clientScopeWhere(acc)] }, select: { id: true } });
    if (!person) return fail("متقاضی قابل دسترس یافت نشد", 404);
  }

  // اعتبارسنجی بر اساس تعریف فیلدها
  const fields = readFormFields(form.fields);
  if (!fields.length) return fail("تعریف فرم نیاز به اصلاح دارد", 422);
  const data: Record<string, string> = Object.create(null);
  for (const f of fields) {
    let v = Object.hasOwn(body.data, f.key) ? body.data[f.key] : undefined;
    if (v === undefined || v === null || v === "") v = f.type === "checkbox" ? "false" : "";
    if (!["string", "number", "boolean"].includes(typeof v)) return fail(`مقدار «${f.label}» نامعتبر است`);
    v = String(v).trim().slice(0, 2000);
    if (f.type === "checkbox" && !["true", "false"].includes(v)) return fail(`مقدار «${f.label}» نامعتبر است`);
    if (f.type === "checkbox" && f.required && v !== "true") return fail(`فیلد «${f.label}» الزامی است`);
    if (f.required && !v && f.type !== "checkbox") return fail(`فیلد «${f.label}» الزامی است`);
    if (f.type === "select" && v && f.options && !f.options.includes(v)) return fail(`مقدار «${f.label}» نامعتبر است`);
    if (f.type === "number" && v && !Number.isFinite(Number(v))) return fail(`فیلد «${f.label}» باید عدد باشد`);
    if (f.type === "date" && v) {
      const date = new Date(`${v}T00:00:00Z`);
      if (!/^\d{4}-\d{2}-\d{2}$/.test(v) || Number.isNaN(date.getTime()) || date.toISOString().slice(0, 10) !== v) {
        return fail(`تاریخ «${f.label}» نامعتبر است`);
      }
    }
    data[f.key] = v;
  }
  const sub = await db.formSubmission.create({
    data: {
      formId: form.id,
      data: JSON.stringify(data),
      userId, eventId, createdById: acc.uid,
    },
  });
  return ok({ id: sub.id });
}
