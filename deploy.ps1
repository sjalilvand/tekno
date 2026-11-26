# =====================================================================
#  مرکز مشاوره رز (سامانه راه زندگی) — استقرار خودکار روی ویندوز (نسخه ۶.۲۵)
#  تغییرات ۶.۲۵: همگام‌سازی همیشه‌گانهٔ اسکیمای SQLite در همهٔ حالت‌ها (db push حتی
#  روی دیتابیس موجود) — تا تغییر نوع ستون‌ها در اسکیما (Int→BigInt برای APICode
#  پشتیبان واقعی، کدهایی مثل 2165064084 که از Int32 بیرون می‌زنند و صفحهٔ اطلس رز
#  را با «does not fit in an INT column» می‌شکستند) بدون درون‌ریزی مجدد اعمال شود.
#  تغییرات ۶.۲۳: به‌روزرسانی دیتا از پشتیبان MySQL «بدون نیاز به نصب MySQL» —
#  درون‌ریز جریانی داخلی Node (scripts/import-mysqldump.mjs) پشتیبان‌های چند گیگابایتی
#  (خروجی mysqldump مثل app2_backup_202611031659.sql) را مستقیماً در SQLite سامانه
#  می‌ریزد — بدون سرور دیتابیس، بدون کلاینت mysql و بدون ماژول native؛ چون دانلود
#  بستهٔ MySQL/MariaDB از CDNهای Oracle برای IPهای ایران با خطای «403 Oracle Export
#  Error» می‌شکند. حالت sqlimport خودش موتور دیتابیس را از .env تشخیص می‌دهد؛ مسیر
#  MySQL فقط وقتی کاربر صریحاً -DbEngine mysql بدهد و کلاینت موجود باشد استفاده می‌شود.
#  + پشتیبان‌گیری خودکار app.sqlite پیش از درون‌ریزی + رفع خط «False» اضافهٔ خروجی
#  تغییرات ۶.۲۰: حفظ پورت در حالت update — اگر -AppPort داده نشده باشد، پورت
#  از .env قبلی خوانده می‌شود (استقرار روی سرور با پورت غیر ۳۰۰۰ دیگر با هر
#  به‌روزرسانی به ۳۰۰۰ برنمی‌گردد) + شماره نسخهٔ بنر پایانی از package.json
#  خوانده می‌شود + اسکریپت server.ps1 برای استقرار یک‌فرمانی روی سرور ویندوزی
#  (نصب خودکار Git/Node + فایروال + Task Scheduler)
#  تغییرات ۶.۱۸: پوشش کامل ۷۵ جدول سامانهٔ قدیم (۱۹ جدول باقی‌مانده به اسکیما
#  اضافه شد) + بخش «مدیریت جدول‌ها» — مشاهده/افزودن/ویرایش/حذف رکورد همهٔ
#  جدول‌ها فقط برای مدیر سامانه
#  تغییرات ۶.۱۶: مشخصات اتصال MySQL از .env قبلی خوانده می‌شود حتی بدون
#  -MysqlPassword (رفع شکست پاک‌ساز تاریخ صفر در حالت update — پاک‌ساز با
#  آدرس بی‌رمز به دیتابیس راه نمی‌برد) + تلاش دوم خودکار prisma db push
#  پس از پاک‌سازی مجدد در برخورد دوباره با «Incorrect datetime value»
#  تغییرات ۶.۱۵: رفع شکست «prisma db push» روی دیتابیس legacy —
#  پاک‌سازی خودکار تاریخ‌های صفر («0000-00-00») قبل از db push و بعد از انتقال +
#  درون‌ریز: تاریخ نامعتبر legacy → NULL (به‌جای شکست درج) + تلاش ردیف‌به‌ردیف
#  در شکست دسته‌های ۵۰۰تایی تا یک ردیف خراب بقیهٔ جدول را نیندازد
#  تغییرات ۶.۲: وب‌سرویس‌ساز (REST API با JSON/XML/CSV + کلید API) + به‌روزرسانی
#  داده با پشتیبان جدید (صف ImportJob با پایش پیشرفت) + جداول WebServices/ImportJobs
#  + داشبورد اصلی: شاخص‌های کلیدی با تفسیر + امتیاز سلامت داده
#  تغییرات ۵.۷: حالت import ابتدا کد مخزن را از GitHub به‌روزرسانی می‌کند
#  (دیگر هیچ‌وقت با deploy.ps1/importer قدیمی اجرا نمی‌شود) + تست واقعی
#  بارگذاری better-sqlite3/mysql2 با require (نه فقط وجود پوشهٔ ناقص) +
#  اجرای npm install همیشه داخل پوشهٔ سامانه + اسکریپت‌های .mts بدون هشدار node
#  تغییرات ۵.۶: همگام‌سازی خودکار deploy.ps1 اجراکننده با نسخهٔ مخزن +
#  بازگردانی خودکار وابستگی‌های انتقال داده (better-sqlite3/mysql2) قبل از import
#  تغییرات ۵.۳: توقف نمونهٔ در حال اجرا «قبل از build» — رفع خطای
#  EPERM: unlink query_engine-windows.dll.node (قفل فایل توسط اجرای قبلی)
#  تغییرات ۵.۲: اجرای اسکریپت‌های TS با خود Node (بدون دانلود tsx)،
#  جلوگیری از حذف وابستگی‌های dev توسط npm (نشتی NODE_ENV) و --include=dev
# ---------------------------------------------------------------------
#  این اسکریپت سامانه را از GitHub می‌گیرد، وابستگی‌ها را نصب می‌کند،
#  دیتابیس MySQL واقعی را آماده می‌کند (prisma db push --schema prisma/schema.mysql.prisma)
#  و در صورت وجود پشتیبان SQLite (app.sqlite) داده‌ها را به MySQL منتقل می‌کند.
#
#  نمونهٔ اجرا (PowerShell):
#    .\deploy.ps1 -Mode install -DbEngine mysql -DataDir "D:\Projects\rahe_zendegi\data"
#
#  حالت‌ها:  install | update | start | stop | restart | status | import | sqlimport
# =====================================================================
param(
  [ValidateSet("install", "update", "start", "stop", "restart", "status", "import", "sqlimport")]
  [string]$Mode = "install",

  [string]$InstallDir = "",
  [string]$DataDir    = "",   # خالی = پوشهٔ data کنار پوشهٔ سامانه
  [string]$RepoUrl    = "https://github.com/sjalilvand/tekno.git",
  [string]$Branch     = "main",

  # توکن GitHub برای دریافت کد — اگر ست شود، آدرس origin به‌روز می‌شود
  # (توکن قبلی باطل شده است؛ بدون توکن معتبر، به‌روزرسانی از GitHub انجام نمی‌شود)
  [string]$GithubToken = "",

  # mysql | sqlite
  [ValidateSet("mysql", "sqlite")]
  [string]$DbEngine = "mysql",

  [string]$MysqlHost = "localhost",
  [int]$MysqlPort    = 3306,
  [string]$MysqlUser = "root",
  [string]$MysqlPassword = "",
  [string]$MysqlDatabase = "rahe_zendegi",

  [int]$AppPort = 3000,

  # حالت sqlimport — مسیر فایل پشتیبان MySQL (.sql خروجی mysqldump)
  [string]$SqlFile = "",
  # پوشهٔ bin کلاینت MySQL — خالی = تشخیص خودکار
  [string]$MysqlBinDir = "",

  # انتقال پشتیبان app.sqlite به MySQL پس از استقرار
  [switch]$ImportSqlite,
  [string]$SqliteFile = "",   # پیش‌فرض: <DataDir>\app.sqlite

  [switch]$SafeUpdate,
  [switch]$SkipBuild,
  [switch]$AutoStart          # ثبت Startup خودکار در Task Scheduler
)

# ------------------------------------------------------------- ابزارها
$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
try { $PSStyle = $null } catch {}  # سازگاری با PowerShell 5.1 — در pwsh 7 فقط‌خواندنی است

# مسیرهای پیش‌فرض = پوشهٔ خودِ deploy.ps1 — روی هر درایو و هر سروری (D: یا C:) درست کار می‌کند
if (-not $InstallDir) { $InstallDir = Split-Path $PSCommandPath -Parent }
if (-not $DataDir) { $DataDir = Join-Path (Split-Path $InstallDir -Parent) "data" }

# مهم: اگر از اجرای قبلی NODE_ENV=production در همین سشن PowerShell مانده باشد،
# npm آن را بهانهٔ حذف وابستگی‌های dev (tsx، typescript، tailwindcss و…) می‌گیرد
Remove-Item Env:NODE_ENV -ErrorAction SilentlyContinue
# DATABASE_URL همیشه فقط از .env خوانده شود — باقی‌ماندهٔ متغیر محیطی در سشن‌های
# قدیمی می‌تواند prisma db push را به دیتابیس اشتباه بفرستد
Remove-Item Env:DATABASE_URL -ErrorAction SilentlyContinue

if ($SafeUpdate) {
  if ($Mode -ne "update" -or $SqlFile -or $ImportSqlite -or $SkipBuild) {
    throw "SafeUpdate only supports a code and schema update."
  }
  $existingEnv = Join-Path $InstallDir ".env"
  if (-not (Test-Path $existingEnv -PathType Leaf)) { throw "Existing .env not found at $existingEnv" }
  $dbSetting = [regex]::Match((Get-Content $existingEnv -Raw), '(?m)^\s*DATABASE_URL\s*=\s*["'']?(mysql://|file:)')
  if (-not $dbSetting.Success) { throw "Set DATABASE_URL in the existing .env before updating." }
  $DbEngine = if ($dbSetting.Groups[1].Value -eq "file:") { "sqlite" } else { "mysql" }
}

# ------------------------------------------------------------- مشخصات MySQL از .env قبلی
# اگر .env نصب قبلی یک رشتهٔ اتصال mysql/mariadb دارد، هر پارامتری که کاربر
# صریحاً نداده باشد از همان خوانده می‌شود (میزبان/پورت/کاربر/رمز/نام دیتابیس).
# بدون این، «-Mode update» بدون -MysqlPassword آدرس بی‌رمز می‌سازد و مراحل
# جانبی (مثل پاک‌سازی تاریخ صفر) به دیتابیس راه نمی‌برند — شکست نسخهٔ ۶.۱۵.
$dotenvPath = Join-Path $InstallDir ".env"
if (Test-Path $dotenvPath) {
  $rawEnv = Get-Content $dotenvPath -Raw -ErrorAction SilentlyContinue
  if ($rawEnv) {
    $mEnv = [regex]::Match($rawEnv, 'DATABASE_URL\s*=\s*"?([^"\r\n]+)"?')
    if ($mEnv.Success -and $mEnv.Groups[1].Value -match '^(mysql|mariadb)://([^@/]+)@([^/:?#]+)(?::(\d+))?/([^/?#\s]+)') {
      try {
        $uParts = ($mEnv.Groups[2].Value -split ':', 2)
        if (-not $PSBoundParameters.ContainsKey('MysqlUser') -and $uParts[0]) { $MysqlUser = [System.Uri]::UnescapeDataString($uParts[0]) }
        if (-not $PSBoundParameters.ContainsKey('MysqlPassword') -and $uParts.Length -gt 1) { $MysqlPassword = [System.Uri]::UnescapeDataString($uParts[1]) }
        if (-not $PSBoundParameters.ContainsKey('MysqlHost')) { $MysqlHost = $mEnv.Groups[3].Value }
        if (-not $PSBoundParameters.ContainsKey('MysqlPort') -and $mEnv.Groups[4].Value) { $MysqlPort = [int]$mEnv.Groups[4].Value }
        if (-not $PSBoundParameters.ContainsKey('MysqlDatabase')) { $MysqlDatabase = $mEnv.Groups[5].Value }
      } catch {}
    }
    # حفظ پورت نصب قبلی — تا «-Mode update» بدون -AppPort سامانه را به پورت ۳۰۰۰
    # برنگرداند (رفع مشکل استقرار سرور روی پورت سفارشی مثل ۸۰۸۹)
    if (-not $PSBoundParameters.ContainsKey('AppPort')) {
      $mPort = [regex]::Match($rawEnv, '(?m)^\s*PORT\s*=\s*"?(\d+)"?')
      if ($mPort.Success) { $AppPort = [int]$mPort.Groups[1].Value }
    }
    # حفظ موتور دیتابیس نصب قبلی — تا «-Mode update» بدون -DbEngine فایل .env
    # سامانهٔ SQLite را با آدرس MySQL بازنویسی نکند
    if (-not $PSBoundParameters.ContainsKey('DbEngine')) {
      $mDb = [regex]::Match($rawEnv, 'DATABASE_URL\s*=\s*"?([^"\r\n]+)"?')
      if ($mDb.Success) {
        if ($mDb.Groups[1].Value -like 'file:*') { $DbEngine = "sqlite" }
        elseif ($mDb.Groups[1].Value -match '^(mysql|mariadb)://') { $DbEngine = "mysql" }
      }
    }
  }
}

function Write-Step { param($m) Write-Host ""; Write-Host "▶ $m" -ForegroundColor Cyan }
function Write-Ok   { param($m) Write-Host "  ✔ $m" -ForegroundColor Green }
function Write-Warn2{ param($m) Write-Host "  ⚠ $m" -ForegroundColor Yellow }
function Write-Fail { param($m) Write-Host "  ✘ $m" -ForegroundColor Red; if ($SafeUpdate) { throw $m }; exit 1 }

function Test-Command { param($name) [bool](Get-Command $name -ErrorAction SilentlyContinue) }

# اجرای دستورهای بومی (npm/npx/git) — خروجی stderr آن‌ها نباید اسکریپت را متوقف کند
function Invoke-Native {
  param([scriptblock]$Block)
  $prev = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try { & $Block } finally { $ErrorActionPreference = $prev }
}

function Get-NodeMajor {
  try { $v = (& node --version) -replace '^v',''; return [int]($v.Split('.')[0]) } catch { return 0 }
}

function Get-UriEscaped { param($s) [System.Uri]::EscapeDataString($s) }

function Build-MysqlUrl {
  $user = Get-UriEscaped $MysqlUser
  $pass = Get-UriEscaped $MysqlPassword
  if ($pass) { return "mysql://${user}:${pass}@${MysqlHost}:${MysqlPort}/${MysqlDatabase}" }
  return "mysql://${user}@${MysqlHost}:${MysqlPort}/${MysqlDatabase}"
}

function Get-SqlitePath { if ($SqliteFile) { return $SqliteFile } else { return (Join-Path $DataDir "app.sqlite") } }

function Write-Env {
  param($path, $content)
  if (Test-Path $path) {
    $bak = "$path.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item $path $bak -Force
    Write-Ok "فایل .env قبلی در $bak پشتیبان شد"
  }
  [System.IO.File]::WriteAllText($path, $content, (New-Object System.Text.UTF8Encoding($false)))
}

# پیدا کردن PID سامانه از روی پورت
function Get-AppPid {
  try {
    $conns = Get-NetTCPConnection -LocalPort $AppPort -State Listen -ErrorAction SilentlyContinue
    if ($conns) { return ($conns | Select-Object -First 1).OwningProcess }
  } catch {}
  if (Test-Path (Join-Path $InstallDir "app.pid")) {
    $pidFile = (Get-Content (Join-Path $InstallDir "app.pid") -ErrorAction SilentlyContinue)
    if ($pidFile) {
      $proc = Get-Process -Id $pidFile -ErrorAction SilentlyContinue
      if ($proc) { return [int]$pidFile }
    }
  }
  return $null
}

# ------------------------------------------------------------- پیش‌نیازها
function Assert-Prerequisites {
  Write-Step "بررسی پیش‌نیازها"
  if (-not (Test-Command node)) {
    Write-Fail "Node.js نصب نیست. نصب کنید: winget install OpenJS.NodeJS.LTS"
  }
  $major = Get-NodeMajor
  if ($SafeUpdate -and $major -lt 22) { throw "Node.js 22 LTS or newer is required." }
  if ($major -lt 18) { Write-Fail "نسخهٔ Node.js باید ۱۸ یا بالاتر باشد (فعلی: v$major)" }
  Write-Ok "Node.js v$major"
  if (-not (Test-Command npm)) { Write-Fail "npm یافت نشد — همراه Node.js نصب می‌شود" }
  Write-Ok "npm"
  if ($Mode -in @("install","update","import")) {
    if (-not (Test-Command git)) { Write-Fail "Git نصب نیست. نصب کنید: winget install Git.Git" }
    Write-Ok "git"
  }
  if ($DbEngine -eq "mysql" -and $Mode -in @("install","import")) {
    if (-not (Test-Command mysql)) {
      Write-Warn2 "کلاینت mysql در PATH نیست — ساخت/بازسازی ساختار به‌طور خودکار با prisma db push انجام می‌شود"
    }
  }
}

# ------------------------------------------------------------- دریافت کد
function Get-Source {
  Write-Step "دریافت کد سامانه از $RepoUrl"
  if ($SafeUpdate) {
    if (-not (Test-Path (Join-Path $InstallDir ".git"))) { throw "Existing Git checkout is required." }
    Push-Location $InstallDir
    try {
      Invoke-Native { git fetch $RepoUrl $Branch }
      if ($LASTEXITCODE -ne 0) { throw "Fetching the release failed." }
      Invoke-Native { git merge --ff-only FETCH_HEAD }
      if ($LASTEXITCODE -ne 0) { throw "Fast-forward update failed. Check local changes." }
    } finally { Pop-Location }
    return
  }
  if (Test-Path (Join-Path $InstallDir ".git")) {
    Push-Location $InstallDir
    # اگر توکن تازه داده شده، آدرس origin با توکن جدید بازنویسی شود
    if ($GithubToken) {
      $repoPath = $RepoUrl -replace '^https?://', ''
      Invoke-Native { git remote set-url origin "https://$GithubToken@$repoPath" | Out-Null }
      Write-Ok "توکن GitHub در آدرس مخزن به‌روزرسانی شد"
    }
    # اتصال به GitHub گاهی ناپایدار است — تا ۳ بار تلاش می‌شود
    $fetchOk = $false
    foreach ($i in 1..3) {
      Invoke-Native { git fetch origin $Branch 2>$null }
      if ($LASTEXITCODE -eq 0) { $fetchOk = $true; break }
      if ($i -lt 3) { Write-Warn2 "اتصال به GitHub برقرار نشد (تلاش $i از ۳)…"; Start-Sleep -Seconds 2 }
    }
    if ($fetchOk) {
      # فقط وقتی fetch موفق بود reset کن — وگرنه نسخهٔ محلیِ جدیدتر نابود می‌شود
      Invoke-Native { git reset --hard "origin/$Branch" | Out-Null }
    } else {
      Write-Warn2 "به‌روزرسانی از GitHub انجام نشد — ادامه با کد محلی موجود"
      Write-Host "  برای به‌روزرسانی دستی deploy.ps1 از CDN (بدون نیاز به گیت):" -ForegroundColor Yellow
      Write-Host "    Invoke-WebRequest -UseBasicParsing -Uri 'https://cdn.jsdelivr.net/gh/sjalilvand/tekno@main/deploy.ps1' -OutFile 'deploy.ps1'" -ForegroundColor Yellow
    }
    $commit = ""
    try {
      $c = & git rev-parse --short HEAD 2>$null
      if ($LASTEXITCODE -eq 0 -and $c) { $commit = "$c".Trim() }
    } catch {}
    Pop-Location
    if ($fetchOk) { Write-Ok "کد سامانه به‌روزرسانی شد (نسخهٔ $commit)" }
    else { Write-Ok "کد محلی استفاده می‌شود (نسخهٔ $commit)" }
  } else {
    New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
    Invoke-Native { git clone --depth 1 --branch $Branch $RepoUrl $InstallDir }
    if ($LASTEXITCODE -ne 0) { Write-Fail "کلون مخزن ناموفق بود — دسترسی اینترنت/آدرس را بررسی کنید" }
    Write-Ok "مخزن در $InstallDir کلون شد"
  }
  # همگام‌سازی خودکار اسکریپت اجراکننده — اگر deploy.ps1 از جای دیگری (مثل ریشهٔ پروژه) اجرا شود،
  # همهٔ رفع‌اشکال‌های جدید فقط به نسخهٔ داخل app می‌رسند و اجراکننده قدیمی می‌ماند؛
  # این بخش نسخهٔ مخزن را روی فایلِ در حال اجرا کپی می‌کند تا همیشه جدیدترین اسکریپت اجرا شود
  $repoDeploy = Join-Path $InstallDir "deploy.ps1"
  if (Test-Path $repoDeploy) {
    try {
      $runningPath = $PSCommandPath
      if ($runningPath -and ((Resolve-Path $runningPath).Path -ne (Resolve-Path $repoDeploy).Path)) {
        $same = $false
        try { $same = ((Get-FileHash $runningPath -Algorithm MD5).Hash -eq (Get-FileHash $repoDeploy -Algorithm MD5).Hash) } catch {}
        if (-not $same) {
          Copy-Item $repoDeploy "$runningPath.bak" -Force -ErrorAction SilentlyContinue
          Copy-Item $repoDeploy $runningPath -Force
          Write-Ok "اسکریپت استقرار (deploy.ps1) به نسخهٔ مخزن به‌روزرسانی شد — پشتیبان: $(Split-Path $runningPath -Leaf).bak"
          Write-Warn2 "برای اعمال کامل نسخهٔ جدید، همین دستور را یک‌بار دیگر اجرا کنید"
        }
      }
    } catch { Write-Warn2 "همگام‌سازی خودکار deploy.ps1 انجام نشد: $($_.Exception.Message)" }
  }
  if (-not (Test-Path (Join-Path $InstallDir "package.json"))) { Write-Fail "package.json در مخزن پیدا نشد" }
}

# ------------------------------------------------------------- .env
function Write-DotEnv {
  Write-Step "تنظیم فایل .env"
  $envPath = Join-Path $InstallDir ".env"
  if ($DbEngine -eq "mysql") {
    $content = @"
# سامانه راه زندگی — تولیدشده توسط deploy.ps1
DATABASE_URL="$(Build-MysqlUrl)"
NODE_ENV="production"
PORT="$AppPort"
"@
  } else {
    $sqliteUrl = "file:" + ((Get-SqlitePath) -replace '\\','/')
    $content = @"
# سامانه راه زندگی — تولیدشده توسط deploy.ps1
DATABASE_URL="$sqliteUrl"
NODE_ENV="production"
PORT="$AppPort"
"@
  }
  Write-Env $envPath $content
  Write-Ok "DATABASE_URL تنظیم شد (موتور: $DbEngine)"
  # پوشهٔ داده
  if (-not (Test-Path $DataDir)) { New-Item -ItemType Directory -Force -Path $DataDir | Out-Null; Write-Ok "پوشهٔ داده ساخته شد: $DataDir" }
}

# DATABASE_URL واقعیِ .env (شامل رمز عبور صحیحِ نصب قبلی) — فقط اگر mysql/mariadb باشد
function Get-EnvDatabaseUrl {
  $envPath = Join-Path $InstallDir ".env"
  if (-not (Test-Path $envPath)) { return $null }
  $content = Get-Content $envPath -Raw -ErrorAction SilentlyContinue
  if (-not $content) { return $null }
  $m = [regex]::Match($content, 'DATABASE_URL\s*=\s*"?([^"\r\n]+)"?')
  if (-not $m.Success) { return $null }
  $url = $m.Groups[1].Value.Trim()
  if ($url -match '^(mysql|mariadb)://') { return $url }
  return $null
}

# آیا فایل .env موجود با موتور درخواستی سازگار است؟
function Test-EnvMatches {
  $envPath = Join-Path $InstallDir ".env"
  if (-not (Test-Path $envPath)) { return $false }
  $content = Get-Content $envPath -Raw -ErrorAction SilentlyContinue
  if (-not $content) { return $false }
  $m = [regex]::Match($content, 'DATABASE_URL\s*=\s*"?([^"\r\n]+)"?')
  if (-not $m.Success) { return $false }
  $url = $m.Groups[1].Value.Trim()
  if ($DbEngine -eq "mysql") { return ($url -like "mysql://*" -or $url -like "mariadb://*") }
  return ($url -like "file:*")
}

# ------------------------------------------------------------- نصب و ساخت دیتابیس
function Install-Dependencies {
  Write-Step "نصب وابستگی‌ها (npm install) — چند دقیقه طول می‌کشد"
  Push-Location $InstallDir
  # --include=dev: tsx/typescript/tailwindcss لازمِ build و انتقال داده‌اند؛
  # NODE_ENV هم موقتاً حذف می‌شود تا npm وابستگی‌های dev را حذف نکند
  $oldNodeEnv = $env:NODE_ENV
  Remove-Item Env:NODE_ENV -ErrorAction SilentlyContinue
  Invoke-Native { npm install --no-audit --no-fund --include=dev 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
  $code = $LASTEXITCODE
  if ($null -eq $oldNodeEnv) { Remove-Item Env:NODE_ENV -ErrorAction SilentlyContinue } else { $env:NODE_ENV = $oldNodeEnv }
  if ($code -ne 0) { Pop-Location; Write-Fail "نصب وابستگی‌ها ناموفق بود" }
  Pop-Location
  Write-Ok "وابستگی‌ها نصب شدند"
}

# ------------------------------------------------------------- پاک‌سازی تاریخ‌های نامعتبر
# سامانهٔ قدیمی برای «تاریخ ثبت‌نشده» مقدار صفر («0000-00-00») می‌نوشت؛ این مقادیر
# با حالت strict سرورهای MySQL جدید ناسازگارند:
#   • «prisma db push» هنگام بازسازی جدول با خطای
#     «Incorrect datetime value: '0000-00-00 00:00:00.000'» متوقف می‌شود
#     (همان شکستی که در deploy -Mode update دیده شد)
#   • Prisma Client هم هنگام خواندن همان ردیف‌ها خطای Invalid Date می‌دهد
# این تابع همهٔ ستون‌های تاریخ/ساعت دیتابیس را پاک‌سازی می‌کند:
#   ستون nullable → NULL | ستون NOT NULL → پیش‌فرض امن
function Invoke-ZeroDateFix {
  Push-Location $InstallDir
  try {
    $fixScript = "prisma/fix-zero-dates.mjs"
    if (-not (Test-Path $fixScript)) { return }
    # اولویت با DATABASE_URL واقعیِ .env است (رمز عبور صحیحِ نصب قبلی)؛
    # Build-MysqlUrl بدون -MysqlPassword آدرس بی‌رمز می‌سازد و اتصال می‌شکند
    $fixUrl = Get-EnvDatabaseUrl
    if (-not $fixUrl) { $fixUrl = Build-MysqlUrl }
    Invoke-Native { node $fixScript --mysql "$fixUrl" 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
    if ($LASTEXITCODE -ne 0) {
      Write-Warn2 "پاک‌سازی تاریخ‌های نامعتبر ناموفق بود — ادامه می‌دهیم؛ اگر دادهٔ خرابی مانده باشد prisma db push خودش خطا می‌دهد"
    }
  } finally { Pop-Location }
}

# ------------------------------------------------------------- همگام‌سازی اسکیمای MySQL
# در حالت import هم اجرا می‌شود تا تغییر ساختار (مثل حذف کلیدهای یکتای ناسازگار با دادهٔ legacy) اعمال شود
# با -AllowReset: اگر push معمولی به‌خاطر ناسازگاری ساختار موجود شکست خورد
# (مثل «Duplicate foreign key constraint name»)، ساختار از نو ساخته می‌شود؛
# داده‌ها بلافاصله بعد از آن در مرحلهٔ انتقال کامل دوباره وارد می‌شوند (منبع: app.sqlite)
function Invoke-MysqlSchemaSync {
  param([switch]$AllowReset)
  Push-Location $InstallDir
  try {
    # ۱) پاک‌سازی تاریخ‌های صفر legacy — وگرنه db push هنگام بازسازی جدول‌ها
    #    با «Incorrect datetime value: '0000-00-00'» متوقف می‌شود
    Write-Step "پاک‌سازی تاریخ‌های نامعتبر legacy در MySQL"
    Invoke-ZeroDateFix
    Write-Step "اتصال به MySQL واقعی — prisma db push --schema prisma/schema.mysql.prisma"
    # client تولیدی نهایی باید از اسکیمای MySQL باشد
    Invoke-Native { npx prisma generate --schema prisma/schema.mysql.prisma 2>&1 | Out-Null }
    if ($LASTEXITCODE -ne 0) { Write-Fail "prisma generate (mysql) ناموفق بود" }
    # خروجی push نگه داشته می‌شود تا در صورت شکست، علت دقیق قابل تشخیص باشد
    $script:PushOut = ""
    Invoke-Native { $script:PushOut = (npx prisma db push --schema prisma/schema.mysql.prisma --accept-data-loss 2>&1 | Out-String) }
    if ($script:PushOut) { $script:PushOut.Trim() -split '\r?\n' | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
    if ($LASTEXITCODE -ne 0 -and $script:PushOut -match 'Incorrect datetime value') {
      # تاریخ صفرِ جایی از قلم افتاده — پاک‌سازی مجدد و یک تلاش دیگر قبل از تسلیم
      Write-Warn2 "هنوز تاریخ صفر legacy در دیتابیس هست — پاک‌سازی مجدد و تلاش دوم…"
      Invoke-ZeroDateFix
      Write-Step "تلاش دوم — prisma db push"
      Invoke-Native { npx prisma db push --schema prisma/schema.mysql.prisma --accept-data-loss 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
    }
    if ($LASTEXITCODE -ne 0) {
      if ($AllowReset) {
        Write-Warn2 "ساختار فعلی MySQL با اسکیمای جدید سازگار نیست (ناسازگاری کلیدهای خارجی/یکتای قدیمی)"
        Write-Host "  بازسازی کامل ساختار انجام می‌شود — همهٔ داده‌ها در مرحلهٔ بعد از app.sqlite دوباره منتقل می‌شوند" -ForegroundColor Yellow
        # وضعیت انتقال قبلی باید پاک شود تا همهٔ جدول‌ها دوباره منتقل شوند
        $statusFile = Join-Path $DataDir "import_status.json"
        if (Test-Path $statusFile) { Remove-Item $statusFile -Force; Write-Host "  وضعیت انتقال قبلی پاک شد ($statusFile)" -ForegroundColor DarkGray }
        Invoke-Native { npx prisma db push --schema prisma/schema.mysql.prisma --force-reset --skip-generate 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
        if ($LASTEXITCODE -ne 0) { Write-Fail "بازسازی ساختار MySQL هم ناموفق بود — دیتابیس «$MysqlDatabase» را از نو بسازید" }
        Write-Ok "ساختار جداول از نو ساخته شد (۵۷ جدول) — انتقال کامل داده در مرحلهٔ بعد"
      } else {
        Write-Warn2 "prisma db push ناموفق بود — اگر خطای «Incorrect datetime value: '0000-00-00'» دیدید، تاریخ صفر legacy در دیتابیس است و باید مرحلهٔ پاک‌سازی بالای همین خروجی موفق شده باشد"
        Write-Host "  ایجاد دستی دیتابیس:" -ForegroundColor Yellow
        Write-Host "    mysql -u $MysqlUser -p -e `"CREATE DATABASE $MysqlDatabase CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`"" -ForegroundColor Yellow
        Write-Host "  اگر دیتابیس هست ولی ساختار قدیمی است، یک‌بار اجرا کنید:" -ForegroundColor Yellow
        Write-Host "    .\deploy.ps1 -Mode import -DbEngine mysql -MysqlUser $MysqlUser -MysqlDatabase $MysqlDatabase" -ForegroundColor Yellow
        Write-Host "  (حالت import خودش ساختار را بازسازی و داده‌ها را کامل منتقل می‌کند)" -ForegroundColor Yellow
        exit 1
      }
    } else {
      Write-Ok "ساختار جداول روی MySQL ایجاد/به‌روزرسانی شد"
    }
  } finally {
    Pop-Location
  }
}

function Invoke-PrismaSetup {
  if ($DbEngine -eq "mysql") { Invoke-MysqlSchemaSync; return }
  Push-Location $InstallDir
  Write-Step "آماده‌سازی SQLite"
  Invoke-Native { npx prisma generate 2>&1 | Out-Null }
  if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Fail "prisma generate ناموفق بود" }
  $dbFile = Get-SqlitePath
  $existed = Test-Path $dbFile
  # نسخهٔ ۶.۲۵: db push همیشه اجرا می‌شود — پیش‌تر فقط برای دیتابیس تازه بود و
  # تغییر نوع ستون‌ها در اسکیما (مثل Int→BigInt برای APICode پشتیبان واقعی) روی
  # دیتابیس موجود هرگز اعمال نمی‌شد و صفحاتی مثل اطلس رز با «does not fit in an
  # INT column» از کار می‌افتادند. db push وقتی اسکیمای هدف با دیتابیس هم‌خوان
  # باشد سریع است و روی جدول‌های تغییرکرده فقط بازسازی با حفظ داده انجام می‌دهد.
  $env:DATABASE_URL = "file:" + ($dbFile -replace '\\','/')
  Invoke-Native { npx prisma db push --accept-data-loss 2>&1 | Out-Null }
  if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Fail "prisma db push ناموفق بود — پیام بالا را بررسی کنید" }
  if ($existed) {
    Write-Ok "ساختار دیتابیس موجود با اسکیمای جدید همگام شد: $dbFile"
  } else {
    Write-Ok "دیتابیس SQLite جدید ساخته شد: $dbFile"
  }
  Pop-Location
}

# ------------------------------------------------------------- انتقال داده
function Invoke-DataImport {
  if ($DbEngine -ne "mysql") { Write-Warn2 "انتقال داده فقط در حالت mysql معنا دارد"; return }
  $src = Get-SqlitePath
  if (-not (Test-Path $src)) { Write-Warn2 "پشتیبان SQLite پیدا نشد: $src — انتقال رد شد"; return }
  Write-Step "انتقال داده از SQLite به MySQL"
  Write-Host "  مبدأ: $src ($([math]::Round((Get-Item $src).Length/1GB,2)) گیگابایت)" -ForegroundColor DarkGray
  Push-Location $InstallDir
  try {
    # وابستگی‌های انتقال داده (better-sqlite3/mysql2) در devDependencies اند و ممکن است
    # توسط اجرای قبلی npm حذف یا ناقص مانده باشند — با require واقعی تست می‌شوند
    # (نه فقط وجود پوشه)؛ در صورت خرابی، قبل از انتقال بازگردانی می‌شوند.
    # npm هم داخل پوشهٔ سامانه اجرا می‌شود — نه پوشهٔ جاریِ کاربر
    Invoke-Native { node -e "require('better-sqlite3'); require('mysql2')" 2>$null }
    if ($LASTEXITCODE -ne 0) {
      Write-Warn2 "وابستگی‌های انتقال داده (better-sqlite3/mysql2) قابل بارگذاری نیستند — بازگردانی…"
      Invoke-Native { npm install --no-audit --no-fund --include=dev 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
      if ($LASTEXITCODE -ne 0) { Write-Fail "بازگردانی وابستگی‌ها ناموفق بود — در پوشهٔ سامانه دستی «npm install --include=dev» اجرا کنید" }
      Invoke-Native { node -e "require('better-sqlite3'); require('mysql2')" 2>$null }
      if ($LASTEXITCODE -ne 0) { Write-Fail "پس از نصب هم better-sqlite3/mysql2 بارگذاری نشد — خروجی npm را بررسی کنید" }
      Write-Ok "وابستگی‌های انتقال داده بازگردانی شدند"
    }
    # اسکریپت انتقال — نسخهٔ .mts (ESM صریح، بدون هشدار MODULE_TYPELESS) با fallback به .ts قدیمی
    $importer = "prisma/import-sqlite-to-mysql.mts"
    if (-not (Test-Path $importer)) { $importer = "prisma/import-sqlite-to-mysql.ts" }
    # Node 23+ فایل‌های TS را خودش اجرا می‌کند — بدون دانلود tsx و بدون نیاز به اینترنت
    if ((Get-NodeMajor) -ge 23) {
      Invoke-Native { node $importer --source "$src" --mysql "$(Build-MysqlUrl)" --mode truncate --resume 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
    } else {
      Invoke-Native { npx --yes tsx $importer --source "$src" --mysql "$(Build-MysqlUrl)" --mode truncate --resume 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
    }
    if ($LASTEXITCODE -ne 0) { Write-Fail "انتقال داده ناموفق بود — پس از رفع مشکل با --resume ادامه دهید" }
    # ۲) پاک‌سازی نهایی: اگر تاریخ صفر/نامعتبری از فایل legacy عبور کرده باشد (مثل
    #    مسیر قدیمی .ts یا مقدارهای غیرقابل پیش‌بینی)، قبل از استفادهٔ سامانه تمیز شود
    Write-Step "پاک‌سازی تاریخ‌های نامعتبر بعد از انتقال"
    Invoke-ZeroDateFix
  } finally {
    Pop-Location
  }
  Write-Ok "انتقال داده کامل شد (وضعیت: $DataDir\import_status.json)"
}

# ------------------------------------------------------------- حساب‌های مدیریتی
function Invoke-SeedAdmin {
  Write-Step "ایجاد/به‌روزرسانی حساب‌های مدیریتی (admin)"
  Push-Location $InstallDir
  # نسخهٔ .mts (ESM صریح) با fallback به .ts قدیمی
  $seedScript = "prisma/seed-admin.mts"
  if (-not (Test-Path $seedScript)) { $seedScript = "prisma/seed-admin.ts" }
  $code = 1
  # Node 23+ فایل‌های TS را خودش اجرا می‌کند — بدون دانلود tsx و بدون نیاز به اینترنت
  if ((Get-NodeMajor) -ge 23) {
    Invoke-Native { node $seedScript 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
    $code = $LASTEXITCODE
  }
  if ($code -ne 0) {
    # جایگزین: tsx محلی (--yes تا در پرسش «Ok to proceed?» متوقف نماند)
    Write-Warn2 "اجرای مستقیم با node ممکن نشد — تلاش با tsx محلی…"
    Invoke-Native { npx --yes tsx $seedScript 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
    $code = $LASTEXITCODE
  }
  Pop-Location
  if ($code -ne 0) { Write-Warn2 "ایجاد حساب‌های مدیریتی ناموفق بود — دستی اجرا کنید: npm run seed:admin"; return }
  Write-Ok "حساب‌های admin / manager / consultant با رمز 123456 آماده‌اند"
}

# ------------------------------------------------------------- به‌روزرسانی دیتا از پشتیبان MySQL (نسخهٔ ۶.۲۲ — بازنویسی ۶.۲۳)
# کاربر هر وقت پشتیبان جدید گرفت (مثل app2_backup_202611031659.sql خروجی mysqldump)
# با یک دستور دیتای سرور را کامل به‌روز می‌کند:
#   .\deploy.ps1 -Mode sqlimport -SqlFile "C:\rahe_zendegi\app2_backup_202611031659.sql"
# موتور از .env تشخیص داده می‌شود:
#   • SQLite (پیش‌فرض سرور) → درون‌ریز جریانی Node — بدون هیچ MySQL
#   • MySQL (فقط اگر صریحاً خواسته شود و کلاینت موجود باشد) → مسیر قدیمی mysql client

# مسیر فایل دیتابیس SQLite از .env (یا پیش‌فرض DataDir\app.sqlite)
function Get-SqliteDbPath {
  $envPath = Join-Path $InstallDir ".env"
  if (Test-Path $envPath) {
    $c = Get-Content $envPath -Raw -ErrorAction SilentlyContinue
    if ($c) {
      $m = [regex]::Match($c, '(?m)^\s*DATABASE_URL\s*=\s*"?file:([^"\r\n]+?)"?\s*$')
      if ($m.Success) {
        $p = $m.Groups[1].Value.Trim().Replace('/', '\')
        if (-not [System.IO.Path]::IsPathRooted($p)) { $p = Join-Path $InstallDir $p }
        return $p
      }
    }
  }
  return (Get-SqlitePath)
}

# اعتبارسنجی مسیر پشتیبان
function Resolve-SqlBackupPath {
  param([string]$Raw)
  if (-not $Raw) { Write-Fail "مسیر فایل پشتیبان را بدهید؛ مثلاً:  -SqlFile 'C:\rahe_zendegi\app2_backup_202611031659.sql'" }
  $resolved = Resolve-Path $Raw -ErrorAction SilentlyContinue
  if (-not $resolved) { Write-Fail "فایل پشتیبان پیدا نشد: $Raw" }
  return $resolved.Path
}

# یافتن کلاینت mysql.exe — مسیر صریح یا مکان‌های شناخته‌شده (فقط مسیر MySQL)
function Find-MysqlClient {
  if ($MysqlBinDir) {
    $exe = Join-Path $MysqlBinDir "mysql.exe"
    if (Test-Path $exe) { return $exe }
    Write-Fail "mysql.exe در $MysqlBinDir پیدا نشد"
  }
  $cands = @(
    (Join-Path (Split-Path $InstallDir -Parent) "mysql\server\bin\mysql.exe"),
    (Join-Path (Split-Path $InstallDir -Parent) "mysql\mysql\bin\mysql.exe")
  )
  try { $cmd = Get-Command mysql.exe -ErrorAction SilentlyContinue; if ($cmd) { $cands += $cmd.Source } } catch {}
  $cands += (Get-ChildItem "C:\Program Files\MySQL\*\bin\mysql.exe" -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
  $cands += (Get-ChildItem "C:\Program Files\MariaDB*\bin\mysql.exe" -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
  foreach ($c in $cands) { if ($c -and (Test-Path $c)) { return $c } }
  return $null
}

# اجرای یک دستور SQL با کلاینت mysql (رمز از متغیر محیطی MYSQL_PWD — نه خط فرمان)
function Invoke-MysqlQuery {
  param([string]$ClientExe, [string]$Query, [string]$Db = "")
  $env:MYSQL_PWD = $MysqlPassword
  try {
    $qArgs = @("--no-defaults","--default-character-set=utf8mb4","-h",$MysqlHost,"-P","$MysqlPort","-u",$MysqlUser,"-N","-e",$Query)
    if ($Db) { $qArgs += $Db }
    $prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
    & $ClientExe @qArgs | Out-Null
    $code = $LASTEXITCODE
    $ErrorActionPreference = $prev
    return $code -eq 0
  } finally { Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue }
}

# کوئری تک‌مقداری — خروجی واقعی mysql را برمی‌گرداند (empty = خطا/خالی)
function Get-MysqlScalar {
  param([string]$ClientExe, [string]$Query, [string]$Db = "")
  $env:MYSQL_PWD = $MysqlPassword
  try {
    $qArgs = @("--no-defaults","--default-character-set=utf8mb4","-h",$MysqlHost,"-P","$MysqlPort","-u",$MysqlUser,"-N","-B","-e",$Query)
    if ($Db) { $qArgs += $Db }
    $prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
    $out = & $ClientExe @qArgs
    $code = $LASTEXITCODE
    $ErrorActionPreference = $prev
    if ($code -ne 0) { return "" }
    return (($out | Out-String).Trim())
  } finally { Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue }
}

# بررسی سرِ پشتیبان — اگر dump با «USE/CREATE DATABASE» به دیتابیس دیگری اشاره کند، واضح بگویم
function Test-SqlDumpTarget {
  param([string]$File)
  try {
    $fs = [System.IO.File]::OpenRead($File)
    $len = [Math]::Min(262144, $fs.Length)
    $buf = New-Object byte[] $len
    [void]$fs.Read($buf, 0, $len); $fs.Close()
    $head = [System.Text.Encoding]::UTF8.GetString($buf)
    $m = [regex]::Match($head, '(?im)^\s*USE\s+`?([A-Za-z0-9_\-]+)`?\s*;')
    if (-not $m.Success) { $m = [regex]::Match($head, '(?im)CREATE\s+DATABASE\s+(IF\s+NOT\s+EXISTS\s+)?`?([A-Za-z0-9_\-]+)`?') }
    if (-not $m.Success) { $m = [regex]::Match($head, '(?im)CREATE\s+DATABASE[^;\r\n]*`([A-Za-z0-9_\-]+)`') }
    if ($m.Success) {
      $target = if ($m.Groups.Count -gt 2 -and $m.Groups[2].Value) { $m.Groups[2].Value } else { $m.Groups[1].Value }
      if ($target -and ($target -ne $MysqlDatabase)) {
        Write-Fail "پشتیبان به دیتابیس «$target» اشاره می‌کند ولی سامانه به «$MysqlDatabase» وصل است — پشتیبان را بدون --databases و بدون USE دوباره بگیرید یا -MysqlDatabase $target بدهید"
      }
    }
  } catch {}
}

function Invoke-SqlImportMysql {
  # مسیر قدیمی MySQL — سامانه باید از قبل متوقف باشد (تماس‌دهنده مسئول توقف/اجراست)
  param([string]$SqlPath)
  $sizeGB = [Math]::Round((Get-Item $SqlPath).Length / 1GB, 2)
  Write-Ok "فایل پشتیبان: $SqlPath ($sizeGB گیگابایت)"

  $mysqlExe = Find-MysqlClient
  if (-not $mysqlExe) {
    Write-Fail "کلاینت mysql پیدا نشد — اگر MySQL با server.ps1 نصب شده باشد در $InstallDir..\mysql\server\bin است؛ یا مسیر را با -MysqlBinDir بدهید؛ یا بدون -DbEngine mysql اجرا کنید تا درون‌ریز داخلی SQLite استفاده شود"
  }
  Write-Ok "کلاینت: $mysqlExe"
  Test-SqlDumpTarget -File $SqlPath

  Write-Host "  بازسازی دیتابیس «$MysqlDatabase» …" -ForegroundColor DarkGray
  [void](Invoke-MysqlQuery -ClientExe $mysqlExe -Query "SET GLOBAL sql_mode = ''; SET GLOBAL max_allowed_packet = 1073741824;")
  $ok = Invoke-MysqlQuery -ClientExe $mysqlExe -Query "DROP DATABASE IF EXISTS ``$MysqlDatabase``; CREATE DATABASE ``$MysqlDatabase`` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;"
  if (-not $ok) { Write-Fail "بازسازی دیتابیس ناموفق بود — مشخصات اتصال MySQL در .env را بررسی کنید" }

  Write-Host "  بازگردانی کامل پشتیبان — بسته به حجم فایل چند دقیقه طول می‌کشد، پنجره را نبندید…" -ForegroundColor Cyan
  $errLog = Join-Path $InstallDir "sqlimport.err.log"
  $outLog = Join-Path $InstallDir "sqlimport.out.log"
  $env:MYSQL_PWD = $MysqlPassword
  try {
    $rArgs = @("--no-defaults","--default-character-set=utf8mb4","--max-allowed-packet=1G","-h",$MysqlHost,"-P","$MysqlPort","-u",$MysqlUser,$MysqlDatabase)
    $prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
    $proc = Start-Process -FilePath $mysqlExe -ArgumentList $rArgs -RedirectStandardInput $SqlPath -RedirectStandardOutput $outLog -RedirectStandardError $errLog -NoNewWindow -Wait -PassThru
    $code = $proc.ExitCode
    $ErrorActionPreference = $prev
  } finally { Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue }
  if ($code -ne 0) {
    Write-Warn2 "بازگردانی با خطا مواجه شد (کد $code) — آخرین خطاها:"
    if (Test-Path $errLog) { Get-Content $errLog -Tail 12 | ForEach-Object { Write-Host "    $_" -ForegroundColor Red } }
    Write-Fail "بازگردانی پشتیبان ناموفق بود — log: $errLog"
  }
  Write-Ok "بازگردانی پشتیبان کامل شد"

  # تأیید شمارش‌ها — تا کاربر ببیند دیتا واقعاً آمده
  Write-Step "تأیید داده‌های وارد‌شده"
  $tables = 0; $users = -1; $referrs = -1
  $t = Get-MysqlScalar -ClientExe $mysqlExe -Query "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = '$MysqlDatabase';"
  if ($t) { try { $tables = [int]$t } catch {} }
  $u = Get-MysqlScalar -ClientExe $mysqlExe -Db $MysqlDatabase -Query "SELECT COUNT(*) FROM Users;"
  if ($u -ne "") { try { $users = [int]$u } catch {} }
  $r = Get-MysqlScalar -ClientExe $mysqlExe -Db $MysqlDatabase -Query "SELECT COUNT(*) FROM Referrs;"
  if ($r -ne "") { try { $referrs = [int]$r } catch {} }
  Write-Host "  ✔ جدول‌ها: $tables | کاربران: $users | ارجاعات: $referrs" -ForegroundColor Green
  if ($users -eq -1 -or $users -eq 0) {
    Write-Warn2 "جدول Users پیدا نشد یا خالی است — اگر این پشتیبان از سامانهٔ قدیمی است، ساختارش با سامانهٔ جدید یکی نیست؛ جدول‌های سامانه ساخته می‌شوند ولی دادهٔ قدیمی خودکار جابه‌جا نمی‌شود"
  }

  # پاک‌سازی تاریخ صفر + همگام‌سازی اسکیمای جدید (جدول‌های تازهٔ ۶.۱۸ و بعد)
  Invoke-MysqlSchemaSync
  Invoke-SeedAdmin
}

# نقطهٔ ورود واحد «به‌روزرسانی دیتا از پشتیبان» — موتور را خودش انتخاب می‌کند
function Invoke-SqlFileImport {
  # KeepAppStopped: در install/update که Start-App بعداً خود اسکریپت انجام می‌دهد
  param([string]$SqlFileRaw, [switch]$KeepAppStopped)
  $sqlPath = Resolve-SqlBackupPath -Raw $SqlFileRaw
  $sizeGB = [Math]::Round((Get-Item $sqlPath).Length / 1GB, 2)
  Write-Step "به‌روزرسانی دیتا از پشتیبان SQL ($sizeGB گیگابایت)"

  if ($DbEngine -eq "mysql") {
    [void](Stop-App)
    Invoke-SqlImportMysql -SqlPath $sqlPath
  } else {
    # مسیر SQLite — درون‌ریز جریانی Node؛ بدون هیچ سرور/کلاینت MySQL (نسخهٔ ۶.۲۳)
    [void](Stop-App)
    $dbPath = Get-SqliteDbPath
    if (-not (Test-Path $dbPath)) { Write-Fail "فایل دیتابیس پیدا نشد: $dbPath — ابتدا استقرار کامل انجام شود" }
    # پشتیبان از دیتابیس فعلی — اگر درون‌ریزی خراب شد قابل برگشت است
    $bak = "$dbPath.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    try { Copy-Item $dbPath $bak -Force; Write-Ok "پشتیبان دیتابیس فعلی: $bak" } catch { Write-Warn2 "پشتیبان‌گیری دیتابیس ناموفق بود: $($_.Exception.Message)" }
    $report = Join-Path $DataDir "sqlimport-report.json"
    Push-Location $InstallDir
    try {
      Write-Host "  درون‌ریزی جریانی با Node — بدون نیاز به MySQL؛ بسته به حجم فایل چند دقیقه، پنجره را نبندید…" -ForegroundColor Cyan
      Invoke-Native { node scripts/import-mysqldump.mjs --sql "$sqlPath" --db "$dbPath" --report "$report" 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
      $code = $LASTEXITCODE
    } finally { Pop-Location }
    if ($code -ne 0) { Write-Fail "درون‌ریزی پشتیبان ناموفق بود — خروجی بالا و گزارش $report را بررسی کنید" }
    Write-Ok "دیتای پشتیبان کامل وارد SQLite شد"
    Invoke-SeedAdmin
  }
  if (-not $KeepAppStopped) { Start-App }
  Write-Host ""
  Write-Host "  ✔ دیتای سامانه با پشتیبان جدید به‌روز شد — http://localhost:$AppPort" -ForegroundColor Green
}

# ------------------------------------------------------------- ساخت و اجرا
function Invoke-Build {
  if ($SkipBuild) { Write-Warn2 "ساخت رد شد (-SkipBuild)"; return }
  Write-Step "ساخت نسخهٔ تولیدی (next build)"
  Push-Location $InstallDir
  # پاکسازی .next قدیمی با چند بار تلاش — تا مطمئن شویم قفلی باقی نمانده
  if (Test-Path ".next") {
    $cleaned = $false
    foreach ($i in 1..3) {
      try { Remove-Item -Recurse -Force ".next" -ErrorAction Stop; $cleaned = $true; break }
      catch { Start-Sleep -Seconds 2 }
    }
    if (-not $cleaned) {
      Write-Warn2 "پوشهٔ .next قدیمی کامل پاک نشد"
      Write-Warn2 "اگر خطای EPERM دیدید: Get-Process node | Stop-Process -Force و سپس اجرای مجدد"
    }
  }
  Invoke-Native { npx next build 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
  if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Fail "ساخت پروژه ناموفق بود" }
  Invoke-Native { node scripts/copy-standalone.mjs | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
  Pop-Location
  Write-Ok "نسخهٔ تولیدی آماده شد"
}

function Start-App {
  Write-Step "اجرای سامانه"
  $existing = Get-AppPid
  if ($existing) { Write-Warn2 "سامانه از قبل در حال اجراست (PID $existing)"; Show-Status; return }
  $server = Join-Path $InstallDir ".next\standalone\server.js"
  if (-not (Test-Path $server)) { Write-Fail "server.js پیدا نشد — ابتدا build کنید" }
  Push-Location $InstallDir
  # متغیرها فقط به فرایند سامانه برسند و در سشن PowerShell باقی نمانند
  # (NODE_ENV باقی‌مانده در اجرای بعدی باعث حذف وابستگی‌های dev توسط npm می‌شود)
  $oldNodeEnv = $env:NODE_ENV; $oldPort = $env:PORT; $oldHost = $env:HOSTNAME
  $env:NODE_ENV = "production"
  $env:PORT = "$AppPort"
  $env:HOSTNAME = "0.0.0.0"
  $logFile = Join-Path $InstallDir "server.log"
  $nodeArgs = if ($SafeUpdate) { "--env-file=.env `"$server`"" } else { "`"$server`"" }
  try {
    $proc = Start-Process -FilePath "node" -ArgumentList $nodeArgs -WorkingDirectory $InstallDir `
            -WindowStyle Hidden -RedirectStandardOutput $logFile -RedirectStandardError "$InstallDir\server.err.log" -PassThru
  } catch {
    # PowerShell 7 روی لینوکس -WindowStyle را پشتیبانی نمی‌کند
    $proc = Start-Process -FilePath "node" -ArgumentList $nodeArgs -WorkingDirectory $InstallDir `
            -RedirectStandardOutput $logFile -RedirectStandardError "$InstallDir\server.err.log" -PassThru
  }
  if ($null -eq $oldNodeEnv) { Remove-Item Env:NODE_ENV -ErrorAction SilentlyContinue } else { $env:NODE_ENV = $oldNodeEnv }
  if ($null -eq $oldPort)    { Remove-Item Env:PORT    -ErrorAction SilentlyContinue } else { $env:PORT    = $oldPort }
  if ($null -eq $oldHost)    { Remove-Item Env:HOSTNAME -ErrorAction SilentlyContinue } else { $env:HOSTNAME = $oldHost }
  Pop-Location
  Set-Content -Path (Join-Path $InstallDir "app.pid") -Value $proc.Id
  Write-Ok "سامانه اجرا شد (PID $($proc.Id))"
  # بررسی سلامت
  $ok = $false
  foreach ($i in 1..20) {
    Start-Sleep -Seconds 1
    try {
      $res = Invoke-WebRequest -Uri "http://localhost:$AppPort/" -UseBasicParsing -TimeoutSec 3
      if ($res.StatusCode -eq 200) { $ok = $true; break }
    } catch {}
    Write-Host "  … در حال بالا آمدن ($i/20)" -ForegroundColor DarkGray
  }
  if ($ok) {
    Write-Ok "سامانه فعال است: http://localhost:$AppPort"
    Write-Host ""
    Write-Host "  ورود پیش‌فرض: admin / 123456  (پس از اولین ورود رمز را عوض کنید)" -ForegroundColor Magenta
  } else {
    Write-Warn2 "پاسخ HTTP دریافت نشد — لاگ: $InstallDir\server.err.log"
  }
}

function Stop-App {
  param([switch]$Quiet)
  # خاموش کردن هر نمونهٔ در حال اجرا — قبل از build الزامی است وگرنه
  # next build نمی‌تواند .next قدیمی را پاک کند:
  # EPERM: unlink ...query_engine-windows.dll.node (فایل قفل‌شده توسط اجرای قبلی)
  if (-not $Quiet) { Write-Step "توقف سامانه" }
  $stopped = @()
  $p = Get-AppPid
  if ($p) { Stop-Process -Id $p -Force -ErrorAction SilentlyContinue; $stopped += $p }
  # هر فرایند node دیگری که از پوشهٔ سامانه اجرا شده باشد هم بسته شود
  # (ممکن است PID در app.pid ثبت نشده باشد اما قفل DLL را نگه داشته باشد)
  try {
    $procs = Get-CimInstance Win32_Process -Filter "Name='node.exe'" -ErrorAction SilentlyContinue
    foreach ($proc in $procs) {
      if ($proc.CommandLine -and ($proc.CommandLine -like "*$InstallDir*") -and ($stopped -notcontains $proc.ProcessId)) {
        Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
        $stopped += $proc.ProcessId
      }
    }
  } catch {}
  if ($stopped.Count -eq 0) {
    if (-not $Quiet) { Write-Warn2 "سامانه در حال اجرا نیست" }
    return $false
  }
  # صبر تا آزاد شدن پورت و قفل فایل‌ها (حداکثر ~۱۰ ثانیه)
  foreach ($i in 1..10) {
    $still = $null
    try { $still = Get-NetTCPConnection -LocalPort $AppPort -State Listen -ErrorAction SilentlyContinue } catch {}
    if (-not $still) { break }
    Start-Sleep -Seconds 1
  }
  Start-Sleep -Milliseconds 500
  if (-not $Quiet) { Write-Ok ("فرایند متوقف شد (PID " + ($stopped -join ", ") + ")") }
  return $true
}

function Show-Status {
  # نسخهٔ مستقرشده
  $commit = ""
  $prevEap = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try {
    Push-Location $InstallDir
    $c = & git rev-parse --short HEAD 2>$null
    if ($LASTEXITCODE -eq 0 -and $c) { $commit = "$c".Trim() }
  } catch {}
  finally { Pop-Location; $ErrorActionPreference = $prevEap }
  if ($commit) { Write-Host "  نسخهٔ کد: $commit" -ForegroundColor DarkGray }
  $p = Get-AppPid
  if ($p) {
    Write-Ok "سامانه در حال اجراست (PID $p) — http://localhost:$AppPort"
    try {
      $res = Invoke-WebRequest -Uri "http://localhost:$AppPort/" -UseBasicParsing -TimeoutSec 5
      Write-Ok "پاسخ HTTP: $($res.StatusCode)"
    } catch { Write-Warn2 "وب‌سرور پاسخ نمی‌دهد" }
  } else {
    Write-Warn2 "سامانه متوقف است"
  }
  Write-Host ""
  Write-Host "  موتور دیتابیس: $DbEngine | پوشهٔ داده: $DataDir | پورت: $AppPort" -ForegroundColor DarkGray
}

# ------------------------------------------------------------- اجرای خودکار
function Register-AutoStart {
  Write-Step "ثبت اجرای خودکار در Task Scheduler"
  $action  = New-ScheduledTaskAction -Execute "powershell.exe" `
             -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$InstallDir\deploy.ps1`" -Mode start -DbEngine $DbEngine -DataDir `"$DataDir`" -AppPort $AppPort"
  $trigger = New-ScheduledTaskTrigger -AtLogOn
  Register-ScheduledTask -TaskName "RaheZendegi" -Action $action -Trigger $trigger -Force | Out-Null
  Write-Ok "وظیفهٔ RaheZendegi ثبت شد — پس از ورود به ویندوز، سامانه خودکار بالا می‌آید"
}

# ------------------------------------------------------------- اجرای اصلی
Assert-Prerequisites

switch ($Mode) {
  "install" {
    Get-Source
    Install-Dependencies
    Write-DotEnv
    Invoke-PrismaSetup
    if ($ImportSqlite) { Invoke-DataImport }
    Invoke-SeedAdmin
    [void](Stop-App -Quiet)   # آزادسازی قفل فایل‌های .next پیش از build — [void] تا «False» اضافه در خروجی نماند
    Invoke-Build
    if ($SqlFile) { Invoke-SqlFileImport -SqlFileRaw $SqlFile -KeepAppStopped }   # درون‌ریزی پشتیبان پیش از اجرا (۶.۲۳)
    Start-App
    if ($AutoStart) { Register-AutoStart }
    Write-Host ""
    $appVersion = "۶.۲۰"
    try {
      $pkgJson = Get-Content (Join-Path $InstallDir "package.json") -Raw | ConvertFrom-Json
      if ($pkgJson.version) {
        # تبدیل ارقام لاتین به فارسی (سازگار با PowerShell 5.1)
        $sb = New-Object System.Text.StringBuilder
        foreach ($ch in "$($pkgJson.version)".ToCharArray()) {
          if ($ch -ge '0' -and $ch -le '9') { [void]$sb.Append("۰۱۲۳۴۵۶۷۸۹"[[int]::Parse("$ch")]) }
          else { [void]$sb.Append($ch) }
        }
        $appVersion = $sb.ToString()
      }
    } catch {}
    Write-Host "═══════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host "  استقرار کامل شد — مرکز مشاوره رز (راه زندگی) نسخهٔ $appVersion" -ForegroundColor Cyan
    Write-Host "═══════════════════════════════════════════════" -ForegroundColor Cyan
  }
  "update" {
    Get-Source
    if ($SafeUpdate) {
      Install-Dependencies
      Push-Location $InstallDir
      try {
        $schema = if ($DbEngine -eq "mysql") { "prisma/schema.mysql.prisma" } else { "prisma/schema.prisma" }
        Invoke-Native { npx prisma db push --schema $schema }
        if ($LASTEXITCODE -ne 0) { throw "Schema synchronization stopped. No data-loss flags were supplied. See Prisma output." }
      } finally { Pop-Location }
      $previous = Join-Path $InstallDir (".next-before-update-" + [guid]::NewGuid().ToString('N'))
      $output = Join-Path $InstallDir ".next"
      $wasRunning = [bool](Get-AppPid)
      [void](Stop-App -Quiet)
      if (Test-Path $output) { Move-Item -LiteralPath $output -Destination $previous }
      try {
        Invoke-Build
        Start-App
        $health = Invoke-RestMethod -Uri "http://localhost:$AppPort/api/health" -TimeoutSec 10
        if (-not $health.ok) { throw "The updated application could not connect to its database. See server.err.log." }
      } catch {
        if (Test-Path $previous) {
          [void](Stop-App -Quiet)
          if (Test-Path $output) { Remove-Item -LiteralPath $output -Recurse -Force }
          Move-Item -LiteralPath $previous -Destination $output
          if ($wasRunning) { Start-App }
        }
        throw
      }
      if (Test-Path $previous) { Remove-Item -LiteralPath $previous -Recurse -Force }
      break
    }
    # git reset ممکن است .env داخل مخزن را برگرداند — اگر با موتور درخواستی ناسازگار است، بازسازی شود
    if (-not (Test-EnvMatches)) {
      Write-Warn2 "فایل .env نامعتبر یا ناسازگار با موتور $DbEngine بود — بازسازی می‌شود"
      Write-DotEnv
    }
    Install-Dependencies
    Invoke-PrismaSetup
    Invoke-SeedAdmin
    [void](Stop-App -Quiet)   # آزادسازی قفل فایل‌های .next پیش از build — [void] تا «False» اضافه در خروجی نماند
    Invoke-Build
    if ($SqlFile) { Invoke-SqlFileImport -SqlFileRaw $SqlFile -KeepAppStopped }   # درون‌ریزی پشتیبان پیش از اجرا (۶.۲۳)
    Start-App
  }
  "start"   { Start-App }
  "stop"    { [void](Stop-App) }
  "restart" { [void](Stop-App); Start-App }
  "status"  { Show-Status }
  "import"  {
    # کد مخزن ابتدا از GitHub به‌روزرسانی می‌شود — تا importr/اسکیما همیشه جدید باشند؛
    # اگر اینترنت در دسترس نباشد، با کد محلی ادامه می‌دهد (رفتار Get-Source)
    Get-Source
    Write-DotEnv
    if ($DbEngine -eq "mysql") { Invoke-MysqlSchemaSync -AllowReset }
    Invoke-DataImport
    Invoke-SeedAdmin
    Write-Host ""
    Write-Host "  مرحلهٔ بعد: .\deploy.ps1 -Mode update -DbEngine mysql  (ساخت و اجرای مجدد سامانه)" -ForegroundColor Magenta
  }
  "sqlimport" {
    # به‌روزرسانی کامل دیتا از پشتیبان (خروجی mysqldump) — بازنویسی ۶.۲۳
    # موتور از .env تشخیص داده می‌شود: سرور فعلی SQLite دارد و MySQL ندارد —
    # درون‌ریز داخلی Node پشتیبان را مستقیماً در SQLite می‌ریزد (بدون دانلود MySQL
    # که برای IPهای ایران با 403 Oracle Export Error می‌شکند). مسیر MySQL فقط با
    # -DbEngine mysql صریح و کلاینت موجود استفاده می‌شود.
    if (-not $PSBoundParameters.ContainsKey('DbEngine')) {
      $DbEngine = "sqlite"
      $envPath = Join-Path $InstallDir ".env"
      if (Test-Path $envPath) {
        $rawEnv = Get-Content $envPath -Raw -ErrorAction SilentlyContinue
        $mDb = [regex]::Match($rawEnv, 'DATABASE_URL\s*=\s*"?([^"\r\n]+)"?')
        if ($mDb.Success -and $mDb.Groups[1].Value -match '^(mysql|mariadb)://') { $DbEngine = "mysql" }
      }
    }
    # اگر موتور فعلی .env چیز دیگری است، فایل بازنویسی و build لازم می‌شود
    $needBuild = -not (Test-EnvMatches)
    if ($needBuild) {
      Write-Warn2 "فایل .env با موتور $DbEngine هم‌خوان نیست — بازنویسی می‌شود (build مجدد لازم است)"
      Write-DotEnv
    }
    Get-Source
    Install-Dependencies
    if ($DbEngine -ne "mysql") {
      # اطمینان از به‌روز بودن client و ساختار جداول SQLite پیش از درون‌ریزی
      Push-Location $InstallDir
      Invoke-Native { npx prisma generate 2>&1 | Out-Null }
      if ($LASTEXITCODE -ne 0) { Write-Warn2 "prisma generate ناموفق بود — ادامه با client موجود" }
      Invoke-Native { npx prisma db push --accept-data-loss 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray } }
      Pop-Location
    }
    Invoke-SqlFileImport -SqlFileRaw $SqlFile -KeepAppStopped:$needBuild
    if ($needBuild) { Invoke-Build; Start-App }
  }
}
