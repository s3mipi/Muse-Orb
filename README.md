<div align="center">

<img src="muse-icon.png" alt="Muse Orb teddy face" width="140" />

# <img src="muse-icon.png" alt="Muse Orb icon" width="42" align="center" /> Muse Orb

### A free, Skydive-like desktop companion for Muse on Windows

[![Platform](https://img.shields.io/badge/platform-Windows-0078D6?style=for-the-badge&logo=windows&logoColor=white)](https://www.microsoft.com/windows)
[![Cost](https://img.shields.io/badge/cost-100%25%20free-2ea44f?style=for-the-badge)](#security-summary)
[![Starts at boot](https://img.shields.io/badge/starts%20at%20boot-never-orange?style=for-the-badge)](#step-6--one-click-start-nothing-at-boot)
[![Built with](https://img.shields.io/badge/built%20with-Claude%20(Muse)-8A2BE2?style=for-the-badge)](https://muse.ai)

**One click on the teddy → everything starts → click the teddy → talk to Muse.**

</div>

---

## 📑 Contents

- [🤖 Automated setup (one script)](Automated/README.md)
- [✨ What you end up with](#what-you-end-up-with)
- [🧠 Step 0 — Muse itself](#step-0--muse-itself)
- [🔐 Step 1 — Tailscale (private network)](#step-1--tailscale-private-network)
- [💻 Step 2 — SSH server on the PC](#step-2--ssh-server-on-the-pc)
- [🖥️ Step 3 — TightVNC (share the real desktop)](#step-3--tightvnc-share-the-real-desktop)
- [🐳 Step 4 — Docker + Guacamole (desktop in the browser)](#step-4--docker--guacamole-desktop-in-the-browser)
- [🧸 Step 5 — The orb](#step-5--the-orb)
- [🚀 Step 6 — One-click start (nothing at boot)](#step-6--one-click-start-nothing-at-boot)
- [🎙️ Step 7 — Using it](#step-7--using-it)
- [🛠️ Troubleshooting](#troubleshooting)
- [🛡️ Security summary](#security-summary)
- [🗑️ Uninstall](#uninstall)

---

## 🔁 How it flows

```mermaid
flowchart LR
    A["🧸 Click Muse Orb"] --> B["🔍 start.ps1 checks each service"]
    B --> C["🔐 Tailscale"]
    B --> D["💻 SSH"]
    B --> E["🖥️ TightVNC"]
    B --> F["🐳 Docker + Guacamole"]
    C & D & E & F --> G["🧸 Orb appears top-center"]
    G --> H["🎙️ Click teddy → talk to Muse"]
    G --> I["👀 Muse sees + controls desktop via Guacamole tab"]
```

> [!NOTE]
> This guide assumes **nothing is installed and nothing is logged in**: no
> Muse setup on the PC, no Tailscale, no SSH, no VNC, no Docker.
> Follow it top to bottom — or run the [🤖 Automated installer](Automated/README.md) (`Automated/install.ps1`) and just follow its pauses for sign-ins and passwords.

---



## ✨ What you end up with

| Piece | What it does |
|---|---|
| **Muse Orb** ([`orb.ps1`](orb.ps1)) | Floating teddy face, always on top, draggable, breathing animation. Click = talk to Muse. Right-click = Talk / Open my desktop / Close orb. |
| **Start script** ([`start.ps1`](start.ps1)) | Check-first launcher: starts only what is not already running (Tailscale, SSH, VNC, Docker, Guacamole), then shows the orb last. |
| **[TightVNC](https://www.tightvnc.com/)** | Shares your real Windows desktop so Muse's mouse moves on your actual screen. |
| **[Apache Guacamole](https://guacamole.apache.org/)** ([`docker-compose.yml`](docker-compose.yml)) | Turns VNC into a live web page in Chrome that Muse can view and control. Localhost only. |
| **[Tailscale](https://tailscale.com/) + SSH** | Private connection so Muse can run commands on your PC, with a live log you can watch. |
| **PowerToys** | *Not needed.* It was used early on to pin a popup; the orb stays on top by itself. |

Everything is free. No Windows Pro upgrade, no paid remote-desktop tool.

---

## 🧠 Step 0 — Muse itself

1. Create / sign in to your Muse account at <https://muse.ai> in Chrome.
2. Talk to Muse there and tell it you want to set up Muse Orb on your PC.
   Muse will guide you and run the PC-side steps with your confirmation
   before every action.
3. Optional voice: in the Muse chat window, the phone icon starts a voice
   conversation. The orb's click opens that window; you tap the phone icon
   once and allow the microphone. Browsers do not allow a popup to turn the
   mic on by itself.

> [!IMPORTANT]
> Rule used throughout this project: Muse does only what you ask on your PC,
> confirms before every action (download, upload, create, delete, modify,
> execute), and shows the exact command before running it. The one exception:
> if you say `Run in powershell/cmd/kali "<command>"`, Muse runs that exact
> command immediately unless it looks harmful.

## 🔐 Step 1 — Tailscale (private network)

Muse is not on your home network, so SSH alone cannot reach your PC without
exposing a port to the internet. Tailscale creates a private network between
your PC and Muse.

1. Install [Tailscale](https://tailscale.com/download) on the PC and sign in.
2. In Muse, connect Tailscale and approve Muse's device when prompted.
3. Confirm both devices see each other (your PC will have a name like
   `your-pc` and a `100.x.y.z` address).
4. Optional: disable **Tailscale GUI client** in Windows Startup apps if you
   want full manual control — the orb start script launches it when needed.

## 💻 Step 2 — SSH server on the PC

1. Open **Terminal (Admin)** / PowerShell as Administrator.
2. Install OpenSSH Server if missing, set it to **manual start** (never
   auto-start), add Muse's public key, enable its firewall rule, start it.
   Muse gives you the exact block to paste; it looks like:

   ```powershell
   Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
   Set-Service sshd -StartupType Manual
   # add Muse's public key (ask Muse for it) to:
   #   C:\ProgramData\ssh\administrators_authorized_keys
   #   C:\Users\<you>\.ssh\authorized_keys
   Enable-NetFirewallRule -Name 'OpenSSH-Server-In-TCP'
   Start-Service sshd
   ```

3. Muse tests the connection with a single harmless command: `whoami`.
   Expected output: `<pcname>\<username>`.
4. Stop access any time with `Stop-Service sshd` (admin). Start it again
   with `Start-Service sshd` (PowerShell) or `net start sshd` (CMD).

### Live command visibility

- **Windows commands**: Muse mirrors the exact full command and its output
  into `C:\Users\<you>\muse-live.log`. Watch it live in PowerShell:

  ```powershell
  Get-Content "$env:USERPROFILE\muse-live.log" -Wait -Tail 20
  ```

  A Desktop shortcut **Muse Live Log** can open that watcher for you.
  Ctrl+C stops watching. That window is display-only; use another tab for
  your own commands.

- **Kali (WSL) commands**: Muse types into a shared tmux session named
  `muse` that you watch with `tmux attach -t muse` (detach: Ctrl+B, then D).
  A Desktop shortcut **Muse Kali Live** can open it directly.
  Note: running `powershell.exe`/`cmd.exe` *inside* Kali may fail with a WSL
  interop vsock timeout; that is why Windows commands use the live log.

## 🖥️ Step 3 — TightVNC (share the real desktop)

Windows Home cannot host RDP, and this project is completely free, so VNC
shares your real session instead.

1. Install (Muse runs this after your confirmation, logged first):

   ```cmd
   winget install --id GlavSoft.TightVNC --exact --silent --accept-package-agreements --accept-source-agreements
   sc stop tvnserver
   sc config tvnserver start= demand
   ```

   The server is stopped immediately and set to manual start, because a
   silent install has no VNC password yet.

2. Set the VNC password **yourself** — never send it in chat or put it in a
   log. Open **TightVNC Service - Offline Configuration** as administrator
   and set the primary password. VNC uses only the first 8 characters.

   > [!WARNING]
   > There are two similarly named shortcuts. **Server** Offline
   > Configuration (`-configapp`) writes your *user* config, which the
   > service ignores. **Service** Offline Configuration (`-configservice`)
   > writes the *service* config. Use **Service**.

3. Lock down the firewall. The installer rule allows VNC from anywhere;
   replace it with localhost + Tailscale only:

   ```cmd
   netsh advfirewall firewall set rule name="TightVNC" new enable=no
   netsh advfirewall firewall add rule name="Muse VNC (local+Tailscale only)" dir=in action=allow protocol=TCP localport=5900 program="C:\Program Files\TightVNC\tvnserver.exe" remoteip=127.0.0.1,100.64.0.0/10
   sc start tvnserver
   netstat -ano | findstr :5900
   ```

   VNC listens on `0.0.0.0:5900`; the firewall decides who can reach it.

4. Allow loopback (Docker's connection to the host looks like a same-machine
   connection to TightVNC, which blocks those by default) and keep your
   wallpaper during sessions:

   ```cmd
   reg add "HKLM\SOFTWARE\TightVNC\Server" /v AllowLoopback /t REG_DWORD /d 1 /f
   reg add "HKLM\SOFTWARE\TightVNC\Server" /v RemoveWallpaper /t REG_DWORD /d 0 /f
   sc stop tvnserver
   sc start tvnserver
   ```

   Without `RemoveWallpaper=0`, TightVNC hides your wallpaper during a
   session to make the mirror faster. It is not deleted; it returns after
   disconnect.

## 🐳 Step 4 — Docker + Guacamole (desktop in the browser)

1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) and start it. Guacamole runs in three containers:
   `muse-guacamole` (web, `127.0.0.1:8080` only), `muse-guacd`, and
   `muse-guac-db` (PostgreSQL). See [`docker-compose.yml`](docker-compose.yml) in this repo;
   restart policy is `"no"` so nothing auto-starts.
2. Create the project folder (for example `C:\Users\<you>\muse-skydive`),
   put `docker-compose.yml` there, and create a local `.env` containing a
   random database password:

   ```text
   POSTGRES_PASSWORD=<random-password-you-generate>
   ```

   `.env` is git-ignored. Never commit it.
3. Pull the images **in your own terminal** (Docker Desktop's credential
   helper does not work inside an SSH session — pulling over SSH fails with
   "A specified logon session does not exist"):

   ```cmd
   docker pull guacamole/guacamole:1.6.0
   docker pull guacamole/guacd:1.6.0
   docker pull postgres:16-alpine
   ```

4. Generate the database init file, then start the stack:

   ```cmd
   docker run --rm guacamole/guacamole:1.6.0 /opt/guacamole/bin/initdb.sh --postgresql > init\initdb.sql
   docker compose up -d
   ```

5. Open [http://localhost:8080/guacamole/](http://localhost:8080/guacamole/) in Chrome. Log in with the
   default `guacadmin` / `guacadmin`, then **change the admin password
   yourself** immediately.
6. Create the desktop connection: **Settings → Connections → New Connection**
   - Name: `Muse Desktop`
   - Protocol: `VNC`
   - **Guacamole Proxy Parameters (guacd) hostname/port: leave both BLANK.**
     Filling them makes Guacamole speak its own protocol to the VNC server
     and fail with "Non-numeric character in element length".
   - Parameters → Network hostname: `192.168.65.254` (Docker's host address;
     `host.docker.internal` resolves IPv6-first in guacd and fails)
   - Port: `5900`
   - Password: **blank**, so Guacamole prompts you each time and never
     stores it.
7. Connect to **Muse Desktop**, enter your VNC password, and you should see
   your live Windows desktop in the tab. If it auto-reconnects in a loop,
   click **Home** to stop it — repeated password-less retries can make
   TightVNC temporarily block connections.

## 🧸 Step 5 — The orb

Files in this repo:

- [`orb.ps1`](orb.ps1) — WPF window: borderless, true transparency (smooth edges, no
  pink fringe, no pixelated stair-step outline), always on top, no taskbar
  icon, starts top-center at about desktop-icon size (76px), gentle
  breathing animation (shrinks to 75% and grows back, smooth ease).
  Drag to move. Click opens the Muse talk window
  (`chrome --app=https://muse.ai`). Right-click: Talk to Muse /
  Open my desktop (Guacamole) / Close orb.
- [`muse-icon.png`](muse-icon.png) — the teddy face with sunglasses, transparent background.
  Swap in any transparent PNG to change the face; keep the same filename.
- [`muse-orb.ico`](muse-orb.ico) — the same face as a Windows icon for shortcuts.
- [`start.ps1`](start.ps1) — the check-first launcher (next step).

Put [`orb.ps1`](orb.ps1) and [`muse-icon.png`](muse-icon.png) in the project folder. The script loads
the icon from `C:\Users\<you>\muse-skydive\muse-icon.png` — adjust the path
if your folder differs.

## 🚀 Step 6 — One-click start (nothing at boot)

[`start.ps1`](start.ps1) checks each piece and starts only what is off:

1. Tailscale — if not running
2. `sshd` and `tvnserver` — if not running
3. Docker Desktop — if the daemon does not respond (waits for it)
4. Guacamole containers — if `http://127.0.0.1:8080/guacamole/` does not
   answer (use `127.0.0.1`, not `localhost`, in the check)
5. The orb — last, once everything is running, and never duplicated

Create a Desktop shortcut **Muse Orb**:

- Target: `powershell.exe`
- Arguments: `-WindowStyle Hidden -ExecutionPolicy Bypass -File C:\Users\<you>\muse-skydive\start.ps1`
- Icon: `muse-orb.ico`

Keep `sshd` and `tvnserver` on manual start and keep the shortcut out of
the Startup folder: **nothing starts when you boot; opening Muse Orb
starts everything.** First run after boot takes a minute while Docker
wakes; later runs just check and show the teddy.

> [!CAUTION]
> Guacamole tab note: the start script cannot open Guacamole inside the
> browser window shared with Muse, and Muse cannot navigate that window
> to a `localhost` address. So each control session: Muse opens a blank tab
> in the shared window, you open Guacamole there, connect, and hand the
> browser back. Then Muse sees and controls the desktop.

## 🎙️ Step 7 — Using it

1. Double-click **Muse Orb**. Wait for the teddy (first time: ~a minute).
2. Click the teddy → Muse window opens → tap the phone icon → talk.
3. For desktop control, do the shared-tab Guacamole handoff above, then ask
   Muse to do things. Muse confirms before actions and does only what you
   asked. Example first test: "open WhatsApp" (app opens; chats are not read).
4. Close the orb any time: right-click → Close orb. Stop access fully:
   `Stop-Service sshd` and `sc stop tvnserver` (admin), `docker compose down`
   in the project folder.


### 💻 Commands work even without desktop sharing

There are two separate channels:

| Channel | Needs | What it gives Muse |
|---|---|---|
| 💻 **Commands** (CMD / PowerShell / Kali) | Tailscale connected + `sshd` running (opening Muse Orb starts both) | Run commands, install things, check services, run scripts, fix files — you watch live in the log / Kali terminal |
| 👀 **Desktop seeing + clicking** | Guacamole open in the browser tab shared with Muse | See the live desktop mirror and click/type in GUI apps |

So even if the desktop is **not shared**, Muse can still use CMD,
PowerShell, and Kali on the PC through SSH over Tailscale. Desktop sharing
(Guacamole) is only needed for seeing the screen and clicking GUI apps.
Muse still confirms before PC actions and does only what you asked.

Honest limits: Muse perceives the desktop in frames when acting, so
reactions take seconds, not Skydive's near-real-time speed. Admin/UAC
popups may appear blank in VNC and need your click. Fast video/games will
be choppy.

## 🛠️ Troubleshooting

| Symptom | Cause / fix |
|---|---|
| Orb never appears | Start script stuck before the orb step. Check `muse-live.log` tail; kill stuck `start.ps1` PowerShell processes and reopen Muse Orb. Use `127.0.0.1` for the Guacamole check. |
| Pink fringe around the face | Old transparency-key trick. The WPF orb in this repo uses true transparency — no fringe. |
| Pixelated / stair-step edges | Window shape cut row-by-row. The WPF orb renders the PNG's smooth alpha edge. |
| Guacamole "internal error" | Proxy hostname/port filled in. Blank both; target goes in Parameters → Network. |
| "Remote desktop server is currently unreachable" | Wrong hostname (use `192.168.65.254`), loopback blocked (set `AllowLoopback=1`), or VNC password set in user config instead of service config. |
| Password prompt appears, then unreachable | Password mismatch — reset it via **Service** Offline Configuration as admin, restart `tvnserver`. Click Home to stop auto-reconnect loops. |
| Docker pull fails over SSH | Credential helper needs your desktop session. Pull images in your own terminal. |
| Wallpaper gone during session | TightVNC default. Set `RemoveWallpaper=0` and restart the service. |
| `Win+Ctrl+T` opens a Chrome tab | PowerToys Always On Top not intercepting. Not needed anymore — the orb is always on top by itself. |
| Muse can't see the Guacamole tab | It's in your normal Chrome, not the shared window. Do the blank-tab handoff in Step 6. |
| SSH times out | `sshd` stopped or Tailscale not connected. Open Muse Orb, or start both manually. |

## 🛡️ Security summary

- Nothing auto-starts at boot; you are the switch.
- VNC reachable only from localhost and the Tailscale range; Guacamole only
  from localhost. Nothing is exposed to the internet or Tailscale Funnel.
- Passwords are set/typed by you, never shared in chat, never in logs,
  never in this repo. `.env`, `init/`, and logs are git-ignored.
- Muse confirms before PC actions and shows exact commands in the live log.

## 🗑️ Uninstall

1. Close the orb, delete the Desktop shortcuts.
2. `docker compose down -v` in the project folder; delete the folder.
3. Uninstall TightVNC; delete the `Muse VNC (local+Tailscale only)` firewall
   rule.
4. `Stop-Service sshd`; remove Muse's key from the authorized-keys files if
   you want SSH access gone entirely.

---

<div align="center">

<img src="muse-icon.png" alt="Muse Orb icon" width="28" align="center" /> **Built with Muse**

</div>
