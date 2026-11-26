# Restores a trusted mysqldump backup inside an isolated, disposable MySQL 8 server.
param(
  [Parameter(Mandatory = $true)][string]$SqlFile,
  [ValidatePattern('^[A-Za-z0-9_]+$')][string]$Database = 'app2'
)
$ErrorActionPreference = 'Stop'
$backup = Get-Item -LiteralPath $SqlFile
if ($backup.PSIsContainer -or $backup.Length -eq 0 -or $backup.Extension -ne '.sql') {
  throw 'Supply a nonempty .sql file.'
}
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Docker with Linux containers is required.' }
$name = 'tekno-restore-' + [guid]::NewGuid().ToString('N')
$savedPassword = $env:MYSQL_ROOT_PASSWORD
try {
  $env:MYSQL_ROOT_PASSWORD = [guid]::NewGuid().ToString('N')
  & docker run -d --network none --name $name -e MYSQL_ROOT_PASSWORD mysql:8.4 --lower-case-table-names=1 | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'Could not start isolated MySQL.' }
  $ready = $false
  for ($i = 0; $i -lt 90; $i++) {
    & docker exec $name sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysqladmin -h 127.0.0.1 -uroot ping --silent' 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { $ready = $true; break }
    Start-Sleep -Seconds 2
  }
  if (-not $ready) { throw 'MySQL did not become ready.' }
  & docker exec $name sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot -e "CREATE DATABASE IF NOT EXISTS $1 CHARACTER SET utf8mb4"' sh $Database
  if ($LASTEXITCODE -ne 0) { throw 'Could not create test database.' }
  & docker exec $name sh -c 'umask 077; printf "[client]\npassword=%s\n" "$MYSQL_ROOT_PASSWORD" > /tmp/tekno-restore.cnf'
  if ($LASTEXITCODE -ne 0) { throw 'Could not configure the isolated MySQL client.' }
  $arguments = "exec -i $name mysql --defaults-extra-file=/tmp/tekno-restore.cnf -uroot --binary-mode --max-allowed-packet=1G $Database"
  # Streaming through docker avoids copying the backup or loading it into memory.
  $result = Start-Process docker -ArgumentList $arguments -RedirectStandardInput $backup.FullName -NoNewWindow -Wait -PassThru
  if ($result.ExitCode -ne 0) { throw 'Backup import failed.' }
  $counts = & docker exec $name sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot -N -B "$1" -e "SELECT COUNT(*) FROM Users UNION ALL SELECT COUNT(*) FROM Events"' sh $Database
  if ($LASTEXITCODE -ne 0 -or $counts.Count -ne 2 -or [long]$counts[0] -lt 1 -or [long]$counts[1] -lt 1) {
    throw 'Restored Users and Events could not be verified in the selected database.'
  }
  [pscustomobject]@{ Database = $Database; Users = [long]$counts[0]; Events = [long]$counts[1]; BackupBytes = $backup.Length }
} finally {
  & docker rm -f -v $name 2>$null | Out-Null
  $env:MYSQL_ROOT_PASSWORD = $savedPassword
}
