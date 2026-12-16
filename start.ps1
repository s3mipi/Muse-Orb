$ErrorActionPreference = 'Continue'
$log = Join-Path $env:USERPROFILE 'muse-live.log'
$skydive = Join-Path $env:USERPROFILE 'muse-skydive'
if (-not (Test-Path (Join-Path $skydive 'docker-compose.yml'))) { $skydive = $PSScriptRoot }
function Log($m) { Add-Content $log "[Skydive start] $m" }
Log 'Check started'

# Tailscale: start only if not running
if (-not (Get-Process tailscale-ipn -ErrorAction SilentlyContinue)) {
  $ts = 'C:\Program Files\Tailscale\tailscale-ipn.exe'
  if (Test-Path $ts) { Start-Process $ts; Log 'Tailscale was off, started' }
} else { Log 'Tailscale already running' }

# Services: start only if not running
foreach ($svc in 'sshd','tvnserver') {
  $s = Get-Service $svc -ErrorAction SilentlyContinue
  if ($s -and $s.Status -ne 'Running') {
    try { Start-Service $svc -ErrorAction Stop; Log "$svc was off, started" }
    catch { Log "$svc start failed: $($_.Exception.Message)" }
  } else { Log "$svc already running" }
}

# Docker: start only if daemon not responding
docker info *> $null
if ($LASTEXITCODE -ne 0) {
  $docker = 'C:\Program Files\Docker\Docker\Docker Desktop.exe'
  if (Test-Path $docker) { Start-Process $docker; Log 'Docker was off, started' }
  for ($i=0; $i -lt 36; $i++) {
    docker info *> $null
    if ($LASTEXITCODE -eq 0) { break }
    Start-Sleep -Seconds 5
  }
} else { Log 'Docker already running' }

# Guacamole: start containers only if web not responding
$guacUp = $false
try {
  $r = Invoke-WebRequest 'http://127.0.0.1:8080/guacamole/' -UseBasicParsing -TimeoutSec 5
  if ($r.StatusCode -eq 200) { $guacUp = $true }
} catch {}
if (-not $guacUp) {
  Set-Location $skydive
  docker compose up -d 2>&1 | Out-File $log -Append -Encoding utf8
  for ($i=0; $i -lt 24; $i++) {
    try {
      $r = Invoke-WebRequest 'http://127.0.0.1:8080/guacamole/' -UseBasicParsing -TimeoutSec 5
      if ($r.StatusCode -eq 200) { $guacUp = $true; break }
    } catch {}
    Start-Sleep -Seconds 5
  }
  Log 'Guacamole was off, started'
} else { Log 'Guacamole already running' }

# Orb last, only if not already showing
$orbRunning = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like '*orb.ps1*' }
if (-not $orbRunning) {
  Start-Process powershell.exe -ArgumentList '-STA','-WindowStyle','Hidden','-ExecutionPolicy','Bypass','-File',(Join-Path $skydive 'orb.ps1')
  Log 'Everything running, orb shown'
} else { Log 'Orb already showing' }
