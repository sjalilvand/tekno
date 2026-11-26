import { NextRequest } from "next/server";
import { spawn } from "node:child_process";
import fs from "node:fs/promises";
import path from "node:path";
import { db } from "@/lib/db";
import { guardAdmin, ok, fail } from "@/lib/server";
import { dbProvider } from "@/lib/analytics";

function mysqlUrlFromEnv() {
  return process.env.DATABASE_URL_MYSQL ?? process.env.MYSQL_URL ?? process.env.DATABASE_URL ?? "";
}

function backupRoots() {
  return process.env.BACKUP_DIR
    ? [path.resolve(process.env.BACKUP_DIR)]
    : [path.resolve("data"), path.resolve("..", "data"), path.resolve("..", "..", "..", "data"), "D:\\Projects\\rahe_zendegi\\data"];
}

async function backupCandidates() {
  const lists = await Promise.all(backupRoots().map(async (root) => {
    try {
      const directory = await fs.realpath(root);
      const entries = await fs.readdir(directory, { withFileTypes: true });
      return await Promise.all(entries
        .filter((entry) => entry.isFile() && /\.(sqlite|db)$/i.test(entry.name))
        .map(async (entry) => {
          const file = path.join(directory, entry.name);
          try {
            const stat = await fs.stat(file);
            return { path: file, sizeMb: Math.round((stat.size / 1048576) * 10) / 10 };
          } catch { return null; }
        }));
    } catch { return []; }
  }));
  return lists.flat().filter((item) => item !== null);
}

export async function GET(req: NextRequest) {
  const { error } = await guardAdmin(req);
  if (error) return error;
  const [jobs, candidates] = await Promise.all([
    db.importJob.findMany({ orderBy: { startedAt: "desc" }, take: 10 }),
    backupCandidates(),
  ]);
  const provider = dbProvider();
  return ok({ jobs, db: { engine: provider, target: "—", provider }, candidates: candidates.slice(0, 10) });
}

export async function POST(req: NextRequest) {
  const { acc, error } = await guardAdmin(req);
  if (error) return error;
  const body = await req.json().catch(() => null);
  const requestedSource = typeof body?.source === "string" ? path.resolve(body.source.trim()) : "";
  const mode = body?.mode === "truncate" ? "truncate" : "append";
  const candidates = await backupCandidates();
  const source = candidates.find((file) => file.path === requestedSource)?.path;
  if (!source) return fail("یک فایل SQLite یا DB از پوشهٔ پشتیبان سرور انتخاب کنید");
  const mysqlUrl = mysqlUrlFromEnv();
  if (!/^mysql:\/\//i.test(mysqlUrl)) return fail("این ابزار به اتصال MySQL نیاز دارد");

  const roots = [process.cwd(), path.resolve("..", "..")];
  let root: string | undefined;
  for (const candidate of roots) {
    try {
      await fs.access(path.join(candidate, "prisma", "import-sqlite-to-mysql.mts"));
      root = candidate;
      break;
    } catch { /* محل اجرای بعدی */ }
  }
  if (!root) return fail("اسکریپت انتقال در نصب سرور یافت نشد", 503);

  const job = await db.importJob.create({ data: { source, mode, status: "running", byUserId: acc.uid } });
  const prefix = path.join(path.dirname(source), `import_job_${job.id}`);
  const finish = async (code: number | null) => {
    await db.importJob.update({
      where: { id: job.id },
      data: { status: code === 0 ? "done" : "failed", progress: code === 0 ? 100 : 0, finishedAt: new Date() },
    }).catch((err) => console.error("[backup] job update failed", err.code));
  };
  try {
    const log = await fs.open(`${prefix}.log`, "w", 0o600);
    try {
      const child = spawn(process.execPath, [
        "--import", "tsx", path.join(root, "prisma", "import-sqlite-to-mysql.mts"),
        "--source", source, "--mode", mode === "append" ? "merge" : mode,
        "--status-file", `${prefix}.json`,
        "--exclude", "Sessions,Roles,UserRoles,UserCenters,ApiTokens,UserMFA,UserPasskeys,ImportJobs,Settings,ChatMessages",
      ], { cwd: root, env: { ...process.env, MYSQL_URL: mysqlUrl }, stdio: ["ignore", log.fd, log.fd] });
      child.once("error", () => { void finish(null); });
      child.once("exit", (code) => { void finish(code); });
    } finally {
      await log.close();
    }
    return ok({ job });
  } catch {
    await finish(null);
    return fail("شروع انتقال ممکن نشد", 500);
  }
}
