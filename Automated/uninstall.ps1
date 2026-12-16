# Muse Orb — Automated uninstall
# Run in PowerShell as Administrator:  .\Automated\uninstall.ps1
$ErrorActionPreference = 'Continue'
$skydive = "$env:USERPROFILE\muse-skydive"
$desktop = [Environment]::GetFolderPath('Desktop')

Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like '*orb.ps1*' -or $_.CommandLine -like '*start.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force; "Stopped orb/start PID $($_.ProcessId)" }

if (Test-Path $skydive) {
  Set-Location $skydive
  docker compose down -v
}
Stop-Service tvnserver -ErrorAction SilentlyContinue
Stop-Service sshd -ErrorAction SilentlyContinue
netsh advfirewall firewall delete rule name="Muse VNC (local+Tailscale only)" | Out-Null
Remove-Item "$desktop\Muse Orb.lnk","$desktop\Muse Live Log.lnk" -Force -ErrorAction SilentlyContinue

Write-Host 'Stopped services, removed Guacamole containers/volumes, firewall rule, and shortcuts.'
Write-Host 'Optional manual leftovers: uninstall TightVNC / Tailscale / Docker Desktop,'
Write-Host "delete $skydive, and remove Muse's key from the SSH authorized_keys files."
