# 🤖 Automated setup

One script installs and sets up everything, from scratch. It is
**check-first and idempotent** — safe to re-run; anything already installed
or running is left alone. It pauses only where a human must act: sign-ins
and passwords (which you always type yourself, never into chat or logs).

## ▶️ Install

1. Sign in to [Muse](https://muse.ai) and ask Muse for its SSH
   **public key**. Save it as `claude-public-key.txt` in the repo root
   (next to `README.md`). It is a public key — safe to keep in the folder,
   but the file is git-ignored anyway.
2. Open **PowerShell as Administrator** in the repo folder and run:

   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\Automated\install.ps1
   ```

3. Follow the pauses:
   - 🔐 Sign in to Tailscale; approve Muse's device.
   - 🖥️ Set the VNC password in **TightVNC Service - Offline
     Configuration** (admin) — not "Server".
   - 🐳 Finish Docker Desktop first-run if it was just installed.
   - 🌐 In Guacamole: change the `guacadmin` password, add the
     **Muse Desktop** VNC connection (proxy fields blank, hostname
     `192.168.65.254`, port `5900`, password blank), connect once to verify.

## ✅ What it does

| Step | Automated actions |
|---|---|
| 🔐 Tailscale | Installs via winget if missing, launches it |
| 💻 SSH | Installs OpenSSH Server if missing, manual start, installs Muse's public key with locked permissions, enables firewall rule, starts `sshd` |
| 🖥️ TightVNC | Installs via winget if missing, manual start, disables the wide-open installer firewall rule, adds localhost+Tailscale-only rule, sets `AllowLoopback=1` and `RemoveWallpaper=0`, starts `tvnserver` |
| 🐳 Guacamole | Installs Docker Desktop if missing, copies project files to `~\muse-skydive`, generates the DB password into a local git-ignored `.env`, pulls images, generates `init\initdb.sql`, `docker compose up -d`, waits for HTTP 200 |
| 🧸 Orb | Creates the live log, **Muse Orb** and **Muse Live Log** Desktop shortcuts with the teddy icon |

Nothing is set to auto-start at boot. Opening **Muse Orb** is the switch:
[`start.ps1`](../start.ps1) checks each service, starts only what is off,
and shows the teddy last.

## 🗑️ Uninstall

```powershell
.\Automated\uninstall.ps1
```

Stops the orb and services, removes Guacamole containers/volumes, the VNC
firewall rule, and the Desktop shortcuts. It prints the optional manual
leftovers (uninstalling TightVNC/Tailscale/Docker, deleting
`~\muse-skydive`, removing Muse's SSH key).
