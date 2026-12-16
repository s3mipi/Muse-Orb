# Muse Orb — Automated setup
# Run in PowerShell as Administrator:  .\Automated\install.ps1
# Check-first and idempotent: safe to re-run. Pauses only where a human must
# act (sign-ins, passwords). Nothing is set to auto-start at boot.
$ErrorActionPreference = 'Continue'
$root = Split-Path $PSScriptRoot -Parent
function Step($n,$m){ Write-Host "`n=== Step $n : $m ===" -ForegroundColor Cyan }
function Pause-For($m){ Write-Host $m -ForegroundColor Yellow; Read-Host 'Press Enter when done' }

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrator')
if (-not $isAdmin) { Write-Host 'Please re-run PowerShell as Administrator.' -ForegroundColor Red; exit 1 }

Step 1 'Tailscale'
if (-not (Test-Path 'C:\Program Files\Tailscale\tailscale-ipn.exe')) {
  winget install --id Tailscale.Tailscale --exact --silent --accept-package-agreements --accept-source-agreements
}
Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe'
Pause-For 'Sign in to Tailscale, connect Muse in the Muse app, and approve its device.'

Step 2 'OpenSSH server (manual start)'
if (-not (Get-Service sshd -ErrorAction SilentlyContinue)) {
  Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
}
Set-Service sshd -StartupType Manual
$keyFile = Join-Path $root 'claude-public-key.txt'
if (Test-Path $keyFile) {
  $key = (Get-Content $keyFile -Raw).Trim()
  $adminKeys = 'C:\ProgramData\ssh\administrators_authorized_keys'
  $userKeys  = "$env:USERPROFILE\.ssh\authorized_keys"
  New-Item -ItemType Directory -Force (Split-Path $adminKeys), (Split-Path $userKeys) | Out-Null
  foreach ($f in $adminKeys,$userKeys) {
    if (-not (Test-Path $f) -or -not (Select-String -Path $f -SimpleMatch $key -Quiet)) {
      Add-Content $f $key
    }
  }
  icacls $adminKeys /inheritance:r /grant 'Administrators:F' /grant 'SYSTEM:F' | Out-Null
  Write-Host 'Muse public key installed.'
} else {
  Pause-For "Ask Muse for its public key, save it as $keyFile, then continue."
}
Enable-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue
Start-Service sshd
Write-Host "sshd: $((Get-Service sshd).Status) (manual start)"

Step 3 'TightVNC (manual start, locked-down firewall)'
if (-not (Get-Service tvnserver -ErrorAction SilentlyContinue)) {
  winget install --id GlavSoft.TightVNC --exact --silent --accept-package-agreements --accept-source-agreements
}
Stop-Service tvnserver -ErrorAction SilentlyContinue
sc.exe config tvnserver start= demand | Out-Null
Pause-For 'Open "TightVNC Service - Offline Configuration" AS ADMINISTRATOR and set the primary VNC password yourself (first 8 characters count). Never share it.'
netsh advfirewall firewall set rule name="TightVNC" new enable=no | Out-Null
netsh advfirewall firewall delete rule name="Muse VNC (local+Tailscale only)" | Out-Null
netsh advfirewall firewall add rule name="Muse VNC (local+Tailscale only)" dir=in action=allow protocol=TCP localport=5900 program="C:\Program Files\TightVNC\tvnserver.exe" remoteip=127.0.0.1,100.64.0.0/10 | Out-Null
reg add 'HKLM\SOFTWARE\TightVNC\Server' /v AllowLoopback /t REG_DWORD /d 1 /f | Out-Null
reg add 'HKLM\SOFTWARE\TightVNC\Server' /v RemoveWallpaper /t REG_DWORD /d 0 /f | Out-Null
Start-Service tvnserver
Write-Host "tvnserver: $((Get-Service tvnserver).Status) (manual start)"

Step 4 'Docker + Guacamole'
if (-not (Test-Path 'C:\Program Files\Docker\Docker\Docker Desktop.exe')) {
  winget install --id Docker.DockerDesktop --exact --silent --accept-package-agreements --accept-source-agreements
  Pause-For 'Docker Desktop installed. Start it once, finish its first-run setup, then continue.'
}
Start-Process 'C:\Program Files\Docker\Docker\Docker Desktop.exe'
for ($i=0; $i -lt 36; $i++) { docker info *> $null; if ($LASTEXITCODE -eq 0) { break }; Start-Sleep 5 }
$skydive = "$env:USERPROFILE\muse-skydive"
New-Item -ItemType Directory -Force "$skydive\init" | Out-Null
Copy-Item "$root\docker-compose.yml","$root\orb.ps1","$root\start.ps1","$root\muse-icon.png","$root\muse-orb.ico" $skydive -Force
if (-not (Test-Path "$skydive\.env")) {
  $pw = -join ((48..57)+(65..90)+(97..122) | Get-Random -Count 32 | ForEach-Object {[char]$_})
  "POSTGRES_PASSWORD=$pw" | Set-Content "$skydive\.env" -Encoding ascii
  Write-Host 'Generated local Guacamole database password in .env (never commit it).'
}
docker pull guacamole/guacamole:1.6.0
docker pull guacamole/guacd:1.6.0
docker pull postgres:16-alpine
if (-not (Test-Path "$skydive\init\initdb.sql") -or (Get-Item "$skydive\init\initdb.sql").Length -eq 0) {
  docker run --rm guacamole/guacamole:1.6.0 /opt/guacamole/bin/initdb.sh --postgresql > "$skydive\init\initdb.sql"
}
Set-Location $skydive
docker compose up -d
for ($i=0; $i -lt 24; $i++) {
  try { $r = Invoke-WebRequest 'http://127.0.0.1:8080/guacamole/' -UseBasicParsing -TimeoutSec 5
        if ($r.StatusCode -eq 200) { break } } catch {}
  Start-Sleep 5
}
Write-Host 'Guacamole is up at http://localhost:8080/guacamole/'
Start-Process 'http://localhost:8080/guacamole/'
Pause-For @'
In Guacamole: log in guacadmin/guacadmin, CHANGE the admin password yourself,
then add connection "Muse Desktop" (VNC):
  - Guacamole Proxy hostname/port: BLANK
  - Network hostname: 192.168.65.254   Port: 5900   Password: BLANK
Connect once and enter your VNC password to verify your desktop appears.
'@

Step 5 'Muse Orb shortcut + live log watcher'
if (-not (Test-Path "$env:USERPROFILE\muse-live.log")) {
  '=== Muse live log started ===' | Set-Content "$env:USERPROFILE\muse-live.log"
}
$desktop = [Environment]::GetFolderPath('Desktop')
$ws = New-Object -ComObject WScript.Shell
$sc = $ws.CreateShortcut("$desktop\Muse Orb.lnk")
$sc.TargetPath = 'powershell.exe'
$sc.Arguments = "-WindowStyle Hidden -ExecutionPolicy Bypass -File $skydive\start.ps1"
$sc.WorkingDirectory = $skydive
$sc.IconLocation = "$skydive\muse-orb.ico,0"
$sc.Save()
$log = $ws.CreateShortcut("$desktop\Muse Live Log.lnk")
$log.TargetPath = 'powershell.exe'
$log.Arguments = '-NoExit -Command "Get-Content \"$env:USERPROFILE\muse-live.log\" -Wait -Tail 20"'
$log.WorkingDirectory = $env:USERPROFILE
$log.Save()
Write-Host 'Desktop shortcuts created: Muse Orb, Muse Live Log'

Write-Host "`nDone. Nothing auto-starts at boot." -ForegroundColor Green
Write-Host 'Double-click "Muse Orb" on the Desktop: checks run, services start if off, teddy appears. Click the teddy to talk to Muse.'
