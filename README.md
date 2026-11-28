# BendSwitch Desktop

**DPI bypass & WireGuard VPN client for Windows — fast, lightweight, open.**

BendSwitch combines an Electron-based UI with a Go/WinDivert-powered DPI engine to unblock censored content (Discord, Roblox, YouTube, and more) without a traditional VPN subscription.

---

## ⚡ Quick Start — DPI Engine Only

No build steps needed. Clone and run:

```bat
git clone https://github.com/egoland96-source/bendswitch-desktop C:\Dev\knots-vpn-desktop-v3
cd C:\Dev\knots-vpn-desktop-v3\backend
k_main.exe
```

> **Run as Administrator** — WinDivert requires kernel-level access.  
> `k_main.exe`, `WinDivert.dll` and `WinDivert64.sys` are included in the repo — no extra downloads.

Or use the auto-elevating launcher (UAC prompt handled automatically):

```bat
bendswitch-dpi-baslat.bat
```

---

## 🖥️ Desktop App — Full Installation

Download the latest installer from [Releases](https://github.com/egoland96-source/bendswitch-desktop/releases):

| File | Description |
|------|-------------|
| `BendSwitch Setup x.x.x.exe` | NSIS installer (recommended) |
| `BendSwitch-x.x.x.zip` | Portable, no install needed |

Launch the app **as Administrator** for DPI and WireGuard features to work.

---

## Features

- **DPI Bypass** — SNI split, TTL fake, packet fragmentation via WinDivert
- **WireGuard VPN** — Built-in tunnel management, no external client required
- **Secure DNS** — Cloudflare (1.1.1.1), Google (8.8.8.8), Quad9, AdGuard, OpenDNS
- **Local DoH Proxy** — Runs on `127.0.0.1:53`, resolves via DNS-over-HTTPS to bypass ISP DNS poisoning
- **Adblock / Tracker Blocking** — Built-in filter engine with customizable domain lists
- **Split Tunnel** — Route only specific apps or domains through the VPN
- **Privacy Dashboard** — Live protection feed, stats, and connection log

---

## Architecture

```
┌─────────────────────────────────────────────┐
│           Electron UI  (React + Vite)        │
├─────────────────────────────────────────────┤
│        IPC Bridge  (electron/main.cjs)       │
├─────────────────────────────────────────────┤
│   Go DPI Engine  (backend/k_main.exe)        │
│   WinDivert · SNI-split · TTL-fake · DoH    │
└─────────────────────────────────────────────┘
```

**Frontend:** Electron · React 18 · TypeScript · Vite · Tailwind CSS  
**Engine:** Go · WinDivert · WireGuard

---

## Project Structure

```
bendswitch-desktop/
├── backend/           # Pre-built DPI engine binaries (k_main.exe + WinDivert)
├── go-backend/        # Go source code for the DPI engine
├── electron/          # Electron main process, IPC, tray
├── src/               # React frontend (pages, store, components)
├── scripts/           # Build and packaging scripts
├── build/             # Icons and installer resources
├── bendswitch-dpi-baslat.bat   # One-click DPI launcher (auto UAC)
└── baslat.bat         # Developer menu (dev server, build, diagnostics)
```

---

## Development Setup

Requirements: **Node.js 18+**, **Go 1.20+**, **Windows**

```bash
npm install       # Install UI dependencies
npm run dev       # Start Electron + Vite dev server
npm run typecheck # TypeScript check
npm run build:win # Build NSIS installer
```

---

## Contributing

1. Fork the repo
2. Create a feature branch
3. Run `npm run typecheck && npm run build`
4. Open a pull request

---

## License

See [COPYRIGHT](./COPYRIGHT) for terms.

---

## Disclaimer

BendSwitch is intended for use in regions where DPI-based censorship restricts access to legitimate services. Use responsibly and in accordance with local laws.
