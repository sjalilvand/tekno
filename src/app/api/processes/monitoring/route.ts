import { NextRequest } from "next/server";
import { guardAction, eventScopeWhere, ok } from "@/lib/server";
import { getChainStats, getCustomProcessStats } from "@/lib/monitoring";

// =====================================================================
// مانیتورینگ فرایندها — شناسایی گلوگاه‌ها
// • آمار مرحله‌به‌مرحلهٔ زنجیرهٔ تایید واقعی (از مهر زمانی تاییدها)
// • آمار فرایندهای سفارشی تعریف‌شده (از ProcessStepLog)
// • گلوگاه = مرحله‌ای با بیشترین نسبت میانگین انتظار به حد مجاز (SLA)
// =====================================================================

export async function GET(req: NextRequest) {
  const { acc, error } = await guardAction(req, "processes", "view");
  if (error) return error;
  const [chain, custom] = await Promise.all([getChainStats(180, eventScopeWhere(acc)), acc.seeAllData ? getCustomProcessStats() : []]);
  return ok({ chain, custom });
}
