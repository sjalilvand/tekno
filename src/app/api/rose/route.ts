import { createHmac, randomBytes } from "node:crypto";
import { NextRequest } from "next/server";
import { ACTAS_COOKIE, getSessionUser } from "@/lib/server";

export const runtime = "nodejs";

function configuration() {
  const issuer = process.env.TEKNO_URL?.replace(/\/$/, "") ?? "";
  const audience = process.env.ROSE_PUBLIC_URL?.replace(/\/$/, "") ?? "";
  const secret = process.env.TEKNO_SSO_SECRET ?? "";
  const origin = /^https:\/\/[a-zA-Z0-9.-]+(?::[0-9]+)?$/;
  return origin.test(issuer) && origin.test(audience) && Buffer.byteLength(secret) >= 32
    ? { issuer, audience, secret }
    : null;
}

function page(contents: string, status = 200, formAction = "'self'") {
  return new Response(
    `<!doctype html><html lang="fa" dir="rtl"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>ورود به پیام‌رسان رز</title><main><h1>پیام‌رسان رز</h1>${contents}</main></html>`,
    {
      status,
      headers: {
        "Content-Type": "text/html; charset=utf-8",
        "Cache-Control": "no-store",
        "Content-Security-Policy": `default-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action ${formAction}`,
        "Referrer-Policy": "strict-origin-when-cross-origin",
      },
    },
  );
}

export async function GET(req: NextRequest) {
  if (!configuration()) return page("<p>اتصال رز در تِکنو فعال نیست.</p>", 503);
  if (!await getSessionUser(req)) {
    return page('<p>ابتدا <a href="/">وارد تِکنو</a> شوید و سپس پیوند پیام‌رسان رز را دوباره باز کنید.</p>', 401);
  }
  return page('<p>با حساب تِکنو به رز وارد شوید.</p><form method="post"><button>ادامه با حساب تِکنو</button></form>');
}

export async function POST(req: NextRequest) {
  const config = configuration();
  if (!config) return page("<p>اتصال رز در تِکنو فعال نیست.</p>", 503);
  if (req.headers.get("origin") !== config.issuer || req.cookies.has(ACTAS_COOKIE)) {
    return page('<p>با نشست مستقیم تِکنو وارد شوید.</p><a href="/">بازگشت به تِکنو</a>', 403);
  }
  const user = await getSessionUser(req);
  if (!user) return page('<p>نشست تِکنو پایان یافته است.</p><a href="/">ورود به تِکنو</a>', 401);

  const body = Buffer.from(JSON.stringify({
    iss: config.issuer,
    aud: config.audience,
    sub: `${user.id}:${user.signupDate.getTime()}`,
    name: `${user.name} ${user.family}`.trim().slice(0, 70),
    exp: Math.floor(Date.now() / 1000) + 60,
    nonce: randomBytes(16).toString("hex"),
  })).toString("base64url");
  const signature = createHmac("sha256", config.secret).update(body).digest("hex");
  return page(
    `<form method="post" action="${config.audience}/auth/tekno"><input type="hidden" name="ticket" value="${body}.${signature}"><button>باز کردن رز</button></form>`,
    200,
    config.audience,
  );
}
