import { createHash } from "node:crypto";
import { NextRequest } from "next/server";
import { db } from "@/lib/db";
import { resolveAccess, ok, fail } from "@/lib/server";
import { askAssistant, welcome, scopeForUser, countAcute, type ChatPayload, type ChatUser } from "@/lib/assistant";

// =====================================================================
// چت آنلاین هوشمند — گوشهٔ پایین سامانه
// • GET  ?history=1 : آخرین پیام‌های گفتگوی کاربر  | بدون پارامتر: خوش‌آمد
// • POST {message}  : پرسش کاربر → پاسخ ساختاریافته (متن + نمودار/کارت)
// • DELETE          : پاک‌سازی تاریخچهٔ گفتگوی کاربر
// تاریخچه در جدول ChatMessages ذخیره می‌شود تا گفتگو بین ورودها ادامه یابد.
// =====================================================================

type SessionUser = NonNullable<Awaited<ReturnType<typeof resolveAccess>>>;

function toChatUser({ user: u }: SessionUser): ChatUser {
  return { id: u.id, name: u.name, family: u.family, username: u.username, provinceId: u.provinceId, mobile: u.mobile };
}

function historyScope(user: SessionUser) {
  const access = { scope: user.scope, counselor: user.isCounselor, permissions: [...(user.perms ?? [])].sort() };
  return createHash("sha256").update(JSON.stringify(access)).digest("hex");
}

export async function GET(req: NextRequest) {
  const user = await resolveAccess(req);
  if (!user) return fail("UNAUTHORIZED", 401);
  const chatUser = toChatUser(user);
  const history = req.nextUrl.searchParams.get("history");

  if (history) {
    const rows = await db.chatMessage.findMany({
      where: { userId: user.uid },
      orderBy: { createdAt: "desc" },
      take: 40,
    });
    const fingerprint = historyScope(user);
    const messages = rows.reverse().flatMap((row) => {
      const saved = row.payload ? safeParse(row.payload) : undefined;
      if (saved?.access !== fingerprint) return [];
      return [{ id: row.id, role: row.role, text: row.text, payload: saved.data, createdAt: row.createdAt }];
    });
    return ok({ messages });
  }

  const scope = scopeForUser(user);
  const w = await welcome(chatUser, scope);
  return ok({ scope: scope.kind, acuteUnread: await countAcute(scope), reply: w });
}

function safeParse(s: string): { access: string; data?: ChatPayload } | undefined {
  try { return JSON.parse(s); } catch { return undefined; }
}

export async function POST(req: NextRequest) {
  const user = await resolveAccess(req);
  if (!user) return fail("UNAUTHORIZED", 401);
  let body: { message?: string };
  try { body = await req.json(); } catch { return fail("BAD_REQUEST"); }
  const message = String(body.message ?? "").trim().slice(0, 500);
  if (!message) return fail("متن پرسش خالی است");

  const chatUser = toChatUser(user);
  const reply = await askAssistant(message, chatUser, scopeForUser(user));

  // ذخیرهٔ گفتگو (بی‌صدا — خطای ذخیره نباید پاسخ را ببندد)
  try {
    const access = historyScope(user);
    await db.chatMessage.createMany({
      data: [
        { userId: user.uid, role: "user", text: message, payload: JSON.stringify({ access }) },
        { userId: user.uid, role: "assistant", text: reply.text, payload: JSON.stringify({ access, data: reply.payload }) },
      ],
    });
  } catch (e) {
    console.error("[chat] save failed:", (e as Error).message);
  }
  return ok(reply);
}

export async function DELETE(req: NextRequest) {
  const user = await resolveAccess(req);
  if (!user) return fail("UNAUTHORIZED", 401);
  const chatUser = toChatUser(user);
  await db.chatMessage.deleteMany({ where: { userId: user.uid } });
  const scope = scopeForUser(user);
  return ok({ reply: await welcome(chatUser, scope) });
}
