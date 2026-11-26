// =====================================================================
// وضعیت کار ایمپورت — پیشرفت لحظه‌ای از import_status.json و لاگ
// =====================================================================
import { NextRequest } from "next/server";
import fs from "node:fs";
import path from "node:path";
import { db } from "@/lib/db";
import { guardAdmin, ok, fail } from "@/lib/server";

export async function GET(req: NextRequest, ctx: { params: Promise<{ id: string }> }) {
  const { error } = await guardAdmin(req);
  if (error) return error;
  const { id } = await ctx.params;
  const jobId = Number(id);
  if (!Number.isSafeInteger(jobId) || jobId < 1) return fail("شناسهٔ انتقال نامعتبر است");
  const job = await db.importJob.findUnique({ where: { id: jobId } });
  if (!job) return fail("کار یافت نشد", 404);
  // وضعیت جدول‌ها از فایل مختص همین کار
  let tables: { name: string; rows: number; done: boolean }[] = [];
  let phase = "";
  try {
    const statusFile = path.join(path.dirname(job.source), `import_job_${job.id}.json`);
    if (fs.existsSync(statusFile)) {
      const st = JSON.parse(fs.readFileSync(statusFile, "utf8"));
      phase = String(st.phase ?? st.state ?? "");
      tables = Object.entries(st)
        .filter(([k]) => !["state", "phase", "skippedRows"].includes(k))
        .map(([name, v]) => ({ name, rows: Number((v as { rows?: number })?.rows ?? 0), done: Boolean((v as { done?: boolean })?.done) }));
    }
  } catch { /* فایل هنوز ساخته نشده */ }
  // دنبالهٔ لاگ
  let logTail = "";
  const logFile = path.join(path.dirname(job.source), `import_job_${job.id}.log`);
  try {
    if (fs.existsSync(logFile)) {
      const fd = fs.openSync(logFile, "r");
      let tail: string;
      try {
        const size = fs.fstatSync(fd).size;
        const buffer = Buffer.alloc(Math.min(size, 16384));
        fs.readSync(fd, buffer, 0, buffer.length, size - buffer.length);
        tail = buffer.toString("utf8");
      } finally {
        fs.closeSync(fd);
      }
      const lines = tail.split(/[\r\n]+/).filter(Boolean);
      logTail = lines.slice(-12).join("\n");
    }
  } catch { /* دسترسی لاگ ممکن نشد */ }
  const done = tables.filter((table) => table.done).length;
  return ok({ job: { ...job, tablesDone: done, tablesAll: tables.length }, tables, phase, logTail });
}
