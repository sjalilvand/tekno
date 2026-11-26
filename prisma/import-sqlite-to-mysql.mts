// =====================================================================
// انتقال داده از پشتیبان SQLite به MySQL واقعی
// ---------------------------------------------------------------
// کاربرد: پشتیبان ۱.۵ گیگابایتی (data/app.sqlite) را به MySQL منتقل می‌کند.
//
// اجرا:
//   npm run db:import:mysql -- --source "D:\Projects\rahe_zendegi\data\app.sqlite" ^
//        --mysql "mysql://user:pass@localhost:3306/rahe_zendegi" --mode truncate --resume
//
// نکات:
//  • جدول‌ها مستقیماً از فایل SQLite خوانده می‌شوند (بدون نیاز به Prisma Client)
//  • نوشتن در MySQL با mysql2 و دسته‌های ۵۰۰ ردیفی (مناسب فایل‌های حجیم)
//  • تبدیل نوع‌ها مطابق ذخیره‌سازی Prisma:
//      DateTime → عدد میلی‌ثانیه epoch  →  'YYYY-MM-DD HH:MM:SS.mmm' (UTC)
//      Boolean  → 0/1 → true/false
//      BigInt   → عدد (در صورت ناامن بودن → BigInt)
//  • import_status.json کنار فایل مبدأ نوشته می‌شود تا با --resume قابل ادامه باشد
//  • نگاشت هوشمند ستون‌ها: تطبیق دقیق، سپس بی‌حساس به بزرگی حروف، سپس بدون "_" و "-"
//  • جدولی که هیچ ستون مشترکی نداشته باشد یا خطا بدهد، با گزارش واضح رد می‌شود
//    و انتقال بقیهٔ جدول‌ها ادامه می‌یابد (توقف کامل فقط وقتی که هیچ ردیفی منتقل نشود)
// =====================================================================

import fs from "node:fs";
import path from "node:path";

// ---------------------------- آرگومان‌ها ----------------------------
function parseArgs() {
  const args: Record<string, string | boolean> = {};
  const argv = process.argv.slice(2);
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a.startsWith("--")) {
      const key = a.replace(/^--/, "");
      const next = argv[i + 1];
      if (next && !next.startsWith("--")) { args[key] = next; i++; }
      else args[key] = true;
    }
  }
  return args;
}

const args = parseArgs();
const SOURCE = String(args.source ?? "");
const MYSQL_URL = String(args.mysql ?? process.env.MYSQL_URL ?? process.env.DATABASE_URL_MYSQL ?? "");
const MODE = args.mode === "truncate" ? "truncate" : args.mode === "merge" ? "merge" : "append";
const BATCH = Math.max(50, Math.min(Number(args.batch ?? 500), 5000));
const DRY_RUN = Boolean(args["dry-run"]);
const RESUME = Boolean(args.resume);
const ONLY = typeof args.tables === "string" ? args.tables.split(",").map((s) => s.trim()).filter(Boolean) : null;
const EXCLUDE = typeof args.exclude === "string" ? args.exclude.split(",").map((s) => s.trim()).filter(Boolean) : [];

if (!SOURCE) {
  console.error("خطا: مسیر فایل SQLite مبدأ را با --source مشخص کنید");
  console.error('مثال: npm run db:import:mysql -- --source "D:\\...\\app.sqlite" --mysql "mysql://root:pass@localhost:3306/rahe_zendegi"');
  process.exit(1);
}
if (!MYSQL_URL && !DRY_RUN) {
  console.error("خطا: رشتهٔ اتصال MySQL را با --mysql مشخص کنید");
  process.exit(1);
}
if (!fs.existsSync(SOURCE)) {
  console.error(`خطا: فایل مبدأ پیدا نشد: ${SOURCE}`);
  process.exit(1);
}

// --------------------- تحلیل prisma/schema.prisma ---------------------
// خروجی: جدول SQLite/MySQL → نوع منطقی هر ستون + nullable بودن (برای تبدیل امن مقادیر)
type Kind = "Int" | "BigInt" | "Float" | "Boolean" | "DateTime" | "String";
type ColKind = { kind: Kind; opt: boolean };
type TableInfo = { model: string; columns: Record<string, ColKind> };

function parseSchema(schemaPath: string): Map<string, TableInfo> {
  const text = fs.readFileSync(schemaPath, "utf8");
  const tables = new Map<string, TableInfo>();
  const modelRe = /^model\s+(\w+)\s*\{([\s\S]*?)^\}/gm;
  let m: RegExpExecArray | null;
  while ((m = modelRe.exec(text))) {
    const model = m[1];
    const body = m[2];
    let tableName = model;
    const mapTable = body.match(/@@map\("([^"]+)"\)/);
    if (mapTable) tableName = mapTable[1];
    const columns: Record<string, ColKind> = {};
    for (const raw of body.split("\n")) {
      const line = raw.trim();
      if (!line || line.startsWith("//") || line.startsWith("@@")) continue;
      // توجه: پس از (\?)? نمی‌توان از \b استفاده کرد (بین «?» و فاصله مرز واژه نیست
      // و regex از «?» می‌گذرد) — با lookahead مرز را می‌سازیم
      const fm = line.match(/^(\w+)\s+(Int|BigInt|Float|Boolean|DateTime|String)(\?)?(?=\s|$|@)/);
      if (!fm) continue;
      const [, field, type, opt] = fm;
      const cm = line.match(/@map\("([^"]+)"\)/);
      const colName = cm ? cm[1] : field;
      columns[colName] = { kind: type as Kind, opt: Boolean(opt) };
    }
    if (Object.keys(columns).length) tables.set(tableName, { model, columns });
  }
  return tables;
}

const SCHEMA_PATH = path.join(process.cwd(), "prisma", "schema.prisma");
const schema = parseSchema(SCHEMA_PATH);
console.log(`✔ اسکیما خوانده شد: ${schema.size} مدل از prisma/schema.prisma`);

// ---------------------------- تبدیل مقادیر ----------------------------
function pad(n: number, w = 2) { return String(n).padStart(w, "0"); }

function epochMsToMysql(v: number): string {
  // نگهداری ساعت دیواری UTC — همان قرارداد Prisma برای MySQL DATETIME(3)
  const d = new Date(v);
  return `${d.getUTCFullYear()}-${pad(d.getUTCMonth() + 1)}-${pad(d.getUTCDate())} ` +
    `${pad(d.getUTCHours())}:${pad(d.getUTCMinutes())}:${pad(d.getUTCSeconds())}.${pad(d.getUTCMilliseconds(), 3)}`;
}

function convert(value: unknown, kind: Kind, opt = true): unknown {
  if (value === null || value === undefined) {
    // تاریخ NULL برای ستون NOT NULL: درج NULL در جلسهٔ شل (sql_mode شلِ خود importer)
    // به «تاریخ صفر» برمی‌گردد که بعداً هم db push و هم خواندن Prisma را می‌شکند —
    // پس مستقیم پیش‌فرض امن می‌فرستیم
    if (!opt && kind === "DateTime") return "1970-01-01 00:00:00";
    return null;
  }
  switch (kind) {
    case "DateTime": {
      if (typeof value === "number") return epochMsToMysql(value);
      if (typeof value === "string") {
        if (/^-?\d+$/.test(value)) return epochMsToMysql(Number(value));
        const s = value.replace("T", " ").replace(/Z$/, "").replace(/\+00:00$/, "");
        // تاریخ صفر/نامعتبر legacy («0000-00-00 00:00:00.000»، رشتهٔ خالی و…)
        // در MySQL strict درج نمی‌شود و خواندنش در Prisma هم Invalid Date می‌دهد
        // ← تبدیل به NULL (یا پیش‌فرض امن برای ستون‌های NOT NULL)
        const dm = /^(\d{4})-(\d{2})-(\d{2})/.exec(s);
        const okDate = !!dm
          && Number(dm[1]) >= 1000
          && Number(dm[2]) >= 1 && Number(dm[2]) <= 12
          && Number(dm[3]) >= 1 && Number(dm[3]) <= 31;
        if (!okDate) return opt ? null : "1970-01-01 00:00:00";
        return s;
      }
      return value;
    }
    case "Boolean": {
      if (typeof value === "number") return value !== 0;
      if (typeof value === "string") return value === "1" || value.toLowerCase() === "true";
      return Boolean(value);
    }
    case "BigInt": {
      if (typeof value === "bigint") return value;
      if (Number.isSafeInteger(value)) return value;
      return BigInt(String(value));
    }
    case "String": {
      if (value instanceof Buffer) return value;
      return typeof value === "string" ? value : String(value);
    }
    default:
      return value; // Int / Float — بدون تغییر
  }
}

// ---------------------------- اتصال‌ها ----------------------------
// راه‌اندازی تنبل وابستگی‌ها با پیام خطای راهنما
async function loadDeps() {
  let Database: any, mysql: any;
  try {
    const m = await import("better-sqlite3");
    Database = m.default;
  } catch {
    console.error("خطا: بستهٔ better-sqlite3 نصب نیست — دستور «npm install» را در پوشهٔ پروژه اجرا کنید");
    process.exit(1);
  }
  if (!DRY_RUN) {
    try {
      mysql = await import("mysql2/promise");
    } catch {
      console.error("خطا: بستهٔ mysql2 نصب نیست — دستور «npm install» را در پوشهٔ پروژه اجرا کنید");
      process.exit(1);
    }
  }
  return { Database, mysql };
}

const q = (id: string) => `"${id.replace(/"/g, '""')}"`;
const bt = (id: string) => "`" + id.replace(/`/g, "``") + "`";

// --------------------- نگاشت ستون‌ها ---------------------
// ستون SQLite → ستون اسکیما (برای SELECT با نام مستعار مقصد)
type ColMap = { sqlite: string; target: string; kind: Kind; opt: boolean };

function buildColMap(sqliteCols: string[], info: TableInfo): ColMap[] {
  const norm = (s: string) => s.toLowerCase().replace(/[_\-\s]+/g, "");
  const exact = new Set(Object.keys(info.columns));
  const lower = new Map<string, string>();
  const normed = new Map<string, string>();
  for (const name of Object.keys(info.columns)) {
    if (!lower.has(name.toLowerCase())) lower.set(name.toLowerCase(), name);
    const n = norm(name);
    if (!normed.has(n)) normed.set(n, name);
  }
  const used = new Set<string>();
  const out: ColMap[] = [];
  for (const col of sqliteCols) {
    const target = exact.has(col) ? col : (lower.get(col.toLowerCase()) ?? normed.get(norm(col)));
    if (target && !used.has(target)) {
      used.add(target);
      out.push({ sqlite: col, target, kind: info.columns[target].kind, opt: info.columns[target].opt });
    }
  }
  return out;
}

async function main() {
const { Database, mysql } = await loadDeps();

const sqlite = new Database(SOURCE, { readonly: true, fileMustExist: true });
try { sqlite.pragma("journal_mode = DELETE"); } catch { /* فایل WAL — فقط خواندنی است و مشکلی ندارد */ }

const tableRows = sqlite.prepare(
  "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name"
).all() as { name: string }[];
const sqliteTables = tableRows.map((r) => r.name);
console.log(`✔ فایل مبدأ باز شد: ${sqliteTables.length} جدول در SQLite`);

let conn: any = null;
if (!DRY_RUN) {
  conn = await mysql.createConnection({
    uri: MYSQL_URL.includes("mysql://") || MYSQL_URL.includes("mariadb://") ? MYSQL_URL : `mysql://${MYSQL_URL}`,
    charset: "utf8mb4",
    multipleStatements: false,
    connectTimeout: 20_000,
  });
  const [[lock]] = await conn.query("SELECT GET_LOCK(CONCAT('tekno-import-', SHA1(DATABASE())), 0) AS acquired");
  if (Number(lock.acquired) !== 1) {
    await conn.end();
    throw new Error("انتقال دیگری برای این پایگاه داده در حال اجراست");
  }
  await conn.query("SET SESSION FOREIGN_KEY_CHECKS=0");
  await conn.query("SET SESSION sql_mode='NO_ENGINE_SUBSTITUTION'");
  await conn.query("SET NAMES utf8mb4");
  console.log("✔ اتصال MySQL برقرار شد (FOREIGN_KEY_CHECKS=OFF)");
}

// --------------------------- وضعیت انتقال ---------------------------
const statusFile = typeof args["status-file"] === "string" ? args["status-file"] : path.join(path.dirname(SOURCE), "import_status.json");
type StatusMap = Record<string, any>;
let status: StatusMap = {};
if (fs.existsSync(statusFile)) {
  try { status = JSON.parse(fs.readFileSync(statusFile, "utf8")); } catch { status = {}; }
}
function saveStatus() {
  fs.writeFileSync(statusFile, JSON.stringify(status, null, 2), "utf8");
}
// فیلدهای سطح بالای فایل وضعیت را تازه‌سازی کن تا گمراه‌کننده نباشند
status.state = "running";
status.phase = "در حال انتقال";
saveStatus();

// --------------------------- آمار اولیه ---------------------------
console.log("\n─── شمارش ردیف‌ها ───");
const plan: { table: string; info: TableInfo; count: number; cols: ColMap[] }[] = [];
let totalRows = 0;
for (const table of sqliteTables) {
  if (ONLY && !ONLY.includes(table)) continue;
  if (EXCLUDE.includes(table)) { console.log(`  ⊘ ${table} — مستثنا شده`); continue; }
  const info = schema.get(table);
  if (!info) {
    console.log(`  ؟ ${table} — در اسکیما مدل ندارد (رد شد)`);
    continue;
  }
  const cnt = sqlite.prepare(`SELECT COUNT(*) AS c FROM ${q(table)}`).get() as { c: number };
  // نگاشت ستون‌های SQLite به ستون‌های اسکیما (دقیق → بی‌حساس به حروف → بدون _ و -)
  const sqliteCols = (sqlite.prepare(`PRAGMA table_info(${q(table)})`).all() as any[]).map((c) => c.name);
  const cols = buildColMap(sqliteCols, info);
  if (!cols.length) {
    console.log(`  ⚠ ${table} — هیچ ستون مشترکی با اسکیما ندارد — رد شد`);
    console.log(`     ستون‌های SQLite: ${sqliteCols.slice(0, 10).join(", ")}${sqliteCols.length > 10 ? " …" : ""}`);
    status[table] = {
      rows: cnt.c, done: false, ts: new Date().toISOString(),
      error: `no matching columns; sqlite cols: ${sqliteCols.join(", ").slice(0, 280)}`,
    };
    saveStatus();
    continue;
  }
  plan.push({ table, info, count: cnt.c, cols });
  totalRows += cnt.c;
}
for (const p of plan) {
  console.log(`  • ${p.table.padEnd(28)} ${p.count.toLocaleString("en-US").padStart(12)} ردیف  (${p.cols.length} ستون)`);
}
console.log(`  = ${totalRows.toLocaleString("en-US")} ردیف در ${plan.length} جدول\n`);

if (DRY_RUN) {
  // نمایش یک ردیف نمونهٔ تبدیل‌شده برای اطمینان
  const sample = plan.find((p) => p.count > 0);
  if (sample) {
    const colSel = sample.cols.map((c) => `${q(c.sqlite)} AS ${q(c.target)}`).join(", ");
    const row = sqlite.prepare(`SELECT ${colSel} FROM ${q(sample.table)} LIMIT 1`).get() as Record<string, unknown>;
    console.log(`نمونهٔ تبدیل (${sample.table}):`);
    for (const [col, val] of Object.entries(row)) {
      const ck = sample.info.columns[col];
      if (!ck) continue;
      console.log(`  ${col} [${ck.kind}${ck.opt ? "?" : ""}] ${JSON.stringify(val)?.slice(0, 40)} → ${JSON.stringify(convert(val, ck.kind, ck.opt))?.slice(0, 60)}`);
    }
  }
  console.log("\nاجرای آزمایشی به پایان رسید (بدون نوشتن در MySQL). برای انتقال واقعی --dry-run را حذف کنید.");
  process.exit(0);
}

// --------------------------- انتقال ---------------------------
function hasRowid(table: string): boolean {
  try {
    sqlite.prepare(`SELECT rowid FROM ${q(table)} LIMIT 1`).get();
    return true;
  } catch { return false; }
}

const t0 = Date.now();
let grandTotal = 0;
let grandBad = 0;
const failed: { name: string; error: string }[] = [];

// درج دسته‌ای؛ در شکست دسته، ردیف‌به‌ردیف ادامه می‌دهد تا یک ردیف نامعتبر
// (مثلاً تاریخ خراب یا متن بلندتر از حد) بقیهٔ جدول را از کار نیندازد
let tableBad = 0;
async function insertResilient(sql: string, rows: any[][], table: string): Promise<number> {
  try {
    await conn.query(sql, [rows]);
    return rows.length;
  } catch (batchErr: any) {
    let ok = 0;
    for (const r of rows) {
      try {
        await conn.query(sql, [[r]]);
        ok++;
      } catch (e: any) {
        tableBad++;
        if (tableBad <= 5) {
          console.error(`\n     ⚠ ${table}: ردیف نامعتبر رد شد — ${String(e?.message ?? "").slice(0, 180)}`);
        }
      }
    }
    if (tableBad === rows.length && tableBad > 0) {
      // اگر کل دسته شکست خورد، خطای دسته را هم برای تشخیص ثبت کن
      console.error(`     … کل دستهٔ ${rows.length} ردیفی رد شد — نمونهٔ خطا: ${String(batchErr?.message ?? "").slice(0, 180)}`);
    }
    return ok;
  }
}

for (const p of plan) {
  const { table, info, count, cols } = p;
  if (RESUME && status[table]?.done) {
    console.log(`⤼ ${table} — قبلاً کامل منتقل شده (${status[table].rows.toLocaleString("en-US")}) — رد شد`);
    grandTotal += status[table].rows;
    continue;
  }
  const started = Date.now();
  let inserted = 0;
  tableBad = 0;
  try {
    if (MODE === "truncate") {
      await conn.query(`TRUNCATE TABLE ${bt(table)}`);
    }

    const colSel = cols.map((c) => `${q(c.sqlite)} AS ${q(c.target)}`).join(", ");
    // ON DUPLICATE KEY UPDATE id=id → اجرای مجدد امن است؛ ردیف تکراری فقط بی‌اثر به‌روزرسانی می‌شود
    // (در برخورد با کلید یکتای باقی‌مانده کل جدول شکست نمی‌خورد)
    const hasId = cols.some((c) => c.target === "id");
    const key = bt("id");
    const preserve = new Set(table === "Users" ? ["username", "passwordHash", "lastChangePass", "blocked", "confirm", "provinceId"] : []);
    const updates = MODE === "merge" && hasId
      ? cols.filter((c) => c.target !== "id" && !preserve.has(c.target)).map(({ target }) => {
          const column = bt(target);
          return `${column}=IF(${key}=VALUES(${key}), VALUES(${column}), ${column})`;
        })
      : [];
    const onDup = hasId && MODE !== "append"
      ? ` ON DUPLICATE KEY UPDATE ${[...updates, `${key}=${key}`].join(", ")}`
      : "";
    const insertSql = `INSERT ${MODE === "append" || (MODE === "merge" && !hasId) ? "IGNORE " : ""}INTO ${bt(table)} (${cols.map((c) => bt(c.target)).join(", ")}) VALUES ?${onDup}`;

    if (count === 0) {
      status[table] = { rows: 0, done: true, ts: new Date().toISOString() };
      saveStatus();
      console.log(`  ✔ ${table} — خالی (0)`);
      continue;
    }

    if (hasRowid(table)) {
      let lastRowid = 0;
      for (;;) {
        const rows = sqlite.prepare(
          `SELECT rowid AS __rz_rowid, ${colSel} FROM ${q(table)} WHERE rowid > ? ORDER BY rowid LIMIT ?`
        ).all(lastRowid, BATCH) as any[];
        if (!rows.length) break;
        lastRowid = rows[rows.length - 1].__rz_rowid ?? lastRowid;
        const values = rows.map((r) => cols.map((c) => convert(r[c.target], c.kind, c.opt)));
        inserted += await insertResilient(insertSql, values, table);
        const pct = ((inserted / count) * 100).toFixed(1);
        process.stdout.write(`\r  ⏳ ${table} ${inserted.toLocaleString("en-US")}/${count.toLocaleString("en-US")} (${pct}%)   `);
      }
    } else {
      // جدول WITHOUT ROWID — صفحه‌بندی با OFFSET
      for (let offset = 0; offset < count; offset += BATCH) {
        const rows = sqlite.prepare(`SELECT ${colSel} FROM ${q(table)} LIMIT ? OFFSET ?`).all(BATCH, offset) as any[];
        if (!rows.length) break;
        const values = rows.map((r) => cols.map((c) => convert(r[c.target], c.kind, c.opt)));
        inserted += await insertResilient(insertSql, values, table);
        const pct = ((inserted / count) * 100).toFixed(1);
        process.stdout.write(`\r  ⏳ ${table} ${inserted.toLocaleString("en-US")}/${count.toLocaleString("en-US")} (${pct}%)   `);
      }
    }

    const secs = ((Date.now() - started) / 1000).toFixed(1);
    console.log(`\r  ✔ ${table} — ${inserted.toLocaleString("en-US")} ردیف در ${secs} ثانیه${tableBad ? ` — ${tableBad.toLocaleString("en-US")} ردیف نامعتبر رد شد` : ""}${" ".repeat(10)}`);
    status[table] = { rows: inserted, done: true, skipped: tableBad, ts: new Date().toISOString() };
    saveStatus();
    grandTotal += inserted;
    grandBad += tableBad;
  } catch (e: any) {
    const msg = e?.message ?? "خطای ناشناخته";
    console.error(`\r  ✘ ${table} — خطا: ${msg}${" ".repeat(20)}`);
    console.error("     این جدول رد شد — انتقال بقیهٔ جدول‌ها ادامه می‌یابد");
    failed.push({ name: table, error: msg.slice(0, 300) });
    status[table] = { rows: inserted, done: false, ts: new Date().toISOString(), error: msg.slice(0, 300) };
    saveStatus();
  }
}

await conn.query("SET SESSION FOREIGN_KEY_CHECKS=1");
await conn.end();

const totalSecs = ((Date.now() - t0) / 1000).toFixed(1);
console.log("\n═══════════════════════════════════════════");
console.log(`✔ انتقال کامل شد: ${grandTotal.toLocaleString("en-US")} ردیف در ${totalSecs} ثانیه`);
if (failed.length) {
  console.log(`\n⚠ ${failed.length} جدول منتقل نشد — برای بررسی، این لیست را ارسال کنید:`);
  for (const f of failed) console.log(`  • ${f.name}: ${f.error}`);
  console.log("  جزئیات کامل در فایل import_status.json ثبت شده است.");
}
status.state = failed.length ? "partial" : "done";
status.phase = failed.length ? "پایان با جدول‌های ناقص" : "پایان موفق";
status.skippedRows = grandBad;
saveStatus();
console.log(`  وضعیت در فایل: ${statusFile}`);
console.log("مرحلهٔ بعد: اجرای سامانه با npm run build و npm run start");

// فقط وقتی هیچ ردیفی منتقل نشده، خطا برگردان (توقف کامل deploy)
if (failed.length && grandTotal === 0) process.exit(2);
}

main().catch((e) => {
  console.error("خطای غیرمنتظره:", e?.message ?? e);
  process.exit(1);
});

if (typeof args["status-file"] === "string" && (failed.length || grandBad)) process.exitCode = 1;
