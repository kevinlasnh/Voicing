<div align="center">

<img src="android/voice_coding/assets/icons/icon_1024.png" width="120" alt="Voicing" style="border-radius: 50%;">

# Voicing

**Pipe your phone's voice-to-text straight into your desktop AI agent**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![GitHub release](https://img.shields.io/github/v/release/kevinlasnh/Voicing)](https://github.com/kevinlasnh/Voicing/releases/latest)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux%20%7C%20Android-blueviolet)](#)
[![Version](https://img.shields.io/badge/version-2.11.0-green)](#)

**English** | [简体中文](README.zh-CN.md)

Tired of typing while talking to AI? Voicing lets your mouth replace your hands.

</div>

---

> **Note**: macOS and Linux desktop builds are still in beta. Stability is not yet guaranteed. Official CI/Release artifacts cover Windows, Linux and Android only; the macOS app must be built from source (see Build & release).

## What it does

Voicing turns your phone's voice keyboard into your computer's "mouth" — speak on your phone, and the text lands directly at the cursor on your computer.

- **QR pairing** — scan the desktop's QR code once and the device is remembered; every new PC is added to the paired-device list instead of replacing the previous one
- **Multiple PCs at once** — pair several desktops on the same WiFi and keep them connected simultaneously; each paired PC has its own WebSocket, heartbeat, reconnect backoff and candidate race
- **Device selection** — Tap a PC under More → Device selection to route input. The active PC has a green check. Long-press any row to edit its name on this phone.
- **Cross-network instant re-pairing** — the phone remembers which network each saved address worked on (schema v2 address book), ranks the best match for the current network, and races the top candidates in parallel (Happy Eyeballs). Once a PC has been paired once in each of several networks, coming back to any of them reconnects in about 1–2 s without re-scanning
- **No broadcast required** — after launch, the phone tries the saved IP pool directly; no UDP discovery
- **PC runtime network refresh** — when the desktop switches to a new LAN, the QR code and WebSocket listener refresh on the fly with no app restart
- **Live QR code** — Only addresses with a working listener are included. If the network drops, the tray shows a waiting message until an address becomes available.
- **Physical NIC priority with a Tailscale fallback** — both ends prefer real WiFi/LAN, and the desktop additionally advertises its Tailscale address in the QR payload. The phone reaches that address through the VPN tunnel, so connecting keeps working even when Android blocks sockets from bypassing the VPN
- **Auto-send on speech end** — finished sentences are sent automatically; no manual confirm
- **Auto Enter** — Off by default. With both ends on 2.11.0, the desktop sends Enter once after the phone receives confirmation for all speech segments and speech has paused.
- **Manual Enter still works** — press Enter to submit, useful when you want to edit first
- **Undo** — accidentally sent something? One tap to take it back
- **Auto reconnect** — wakes from screen-off and prefers showing "connected" while reconnecting
- **Linux desktop (beta)** — Ubuntu 22.04 or later with GNOME on X11. The tray uses the desktop’s native menu.
- **Cross-platform** — a Windows / macOS / Linux desktop codebase plus an Android phone client; official builds cover Windows, Linux and Android, while the macOS app is built from source
- **Installation** — The Linux DEB declares its desktop dependencies. See each release for download sizes and checksums.

## Quick start

### 1. Download

Choose the asset for your platform from [Releases](https://github.com/kevinlasnh/Voicing/releases).

| Platform | File | Requirements |
|------|------|------|
| Windows | `voicing-windows-x64.exe` | Windows 10/11 x64, tag builds only |
| Linux | `voicing-linux-amd64.deb` or `voicing-linux-x86_64` | Ubuntu 22.04+ GNOME on X11, `xclip` |
| Android | `voicing.apk` | Android 5.0+ |

Each release also ships `SHA256SUMS.txt` so you can verify the SHA-256 digest before installing. A tag release publishes the four build artifacts listed above (APK, Windows EXE, Linux DEB and Linux standalone binary) plus `SHA256SUMS.txt`.

> **macOS**: no official DMG is published anymore (the macOS CI job was removed). The desktop code is still maintained — build the `.app` from source with the command in [Build & release](#build--release) and run it locally.

### 2. Connect

```
Join the same trusted network → desktop tray → Show QR code → phone → More → Scan to connect
```

- **Windows**: run `voicing-windows-x64.exe` and turn on "Mobile hotspot"
- **macOS**: build the `.app` from source (see Build & release), then enable "Internet Sharing" or join the same LAN
- **Linux** — Install the DEB or make the standalone binary executable. Use an X11 session. Voicing stops at startup on Wayland and suggests choosing Ubuntu on Xorg at login.

The header shows connection and sync status. The line below the editor names the PC that will receive your input.

Pair each PC once. Scanning a new PC selects it and keeps existing PCs connected. Rescanning the same `device_id` merges address history and keeps the local name. Use only a trusted network. The QR code identifies a destination and the WebSocket connection is unencrypted.

### 3. Use it

1. On the computer, click the cursor where you want text to appear
2. On the phone, switch to a voice keyboard and start talking
3. The text appears on the computer

Linux uses Ctrl+V in the focused window. Many terminal emulators use Ctrl+Shift+V instead. Voicing does not switch shortcuts automatically.

> **Recommended setup**: [Doubao Input](https://shurufa.doubao.com/) + [DJI Mic Mini](https://www.dji.com/mic-mini) + [DJI Mic Mobile Receiver](https://store.dji.com/product/dji-mic-series-mobile-receiver) — accurate ASR, lavalier mic plugged straight into the phone, best overall experience.

## Features

### Phone

- Auto-send to the computer once a voice utterance is finished
- Press Enter to send manually
- Auto Enter shows a red cross when off and a green check when on. With the new desktop, failed or missing acknowledgements keep your draft and suppress automatic Enter. Check the PC before resending.
- "Undo last input" restores the previously sent text
- "Refresh connection" forces a manual reconnect
- The two menu columns retain 8 dp spacing. Cool grey surfaces use edge highlights and a single blurred backdrop. Each column scrolls independently above the keyboard.
- "Scan to connect" (More menu) adds the scanned PC to the paired-device list; re-scanning the same PC only merges its address history
- Tap a device to switch targets and keep the menu open. Long names scroll back and forth. Long-press a device, enter a name, then tap Save. Clear the field and save to restore the original name. To unpair, use the trash icon in the same dialog and confirm.

### Desktop

Tray icon menu (right-click on Windows; left-click on macOS; left-click or right-click on Linux):

| Item | Function |
|--------|------|
| Show QR code | Display the current pairing QR for this PC |
| Sync input | Toggle whether phone text is accepted |
| Auto-start | Register at login via the OS mechanism: Windows Run key, macOS LaunchAgent, Linux GNOME autostart `.desktop` |
| Open log | Open today’s log in the default editor or show the log folder |
| Quit | Exit the app |

The tray icon indicates the current state.
- Waiting for a phone — the icon alternates between bright and dim every 850 ms, keeping its outline visible.
- Connected — the icon stays lit. A 350 ms delay filters out short probes and brief disconnects.
- Sync paused — the icon turns grey immediately and stops blinking. Autostart changes are checked against the saved desktop setting.

## How it works

1. The desktop QR contains `device_id/ip/ips/port/name/os` with the IPv4 addresses currently bound by the server.
2. The phone scans the QR and runs a WebSocket (port 9527) connectivity probe; on success it adds this PC to the paired-device list (a re-scanned `device_id` is merged, not duplicated)
3. The phone persists multiple candidate IPs for every paired PC — hotspot and various LAN addresses are all kept — and records the phone network each address succeeded on. Paired devices and the active send target are stored as schema v3 (`saved_servers` list plus `active_device_key`); old single-device data migrates automatically, and a single-device record is still written for downgrade compatibility. Re-scanning the same `device_id` merges both the candidate pool and the per-network history rather than overwriting it
4. All paired PCs connect concurrently, each with its own heartbeat, reconnect backoff and candidate race, so several computers on the same WiFi can be online at the same time
5. On later launches or manual refresh, the phone ranks the saved addresses for the current network and races the best candidates in parallel (120 ms stagger, first handshake wins); UDP discovery is no longer used
6. The desktop adds and removes listeners per address and retries failed binds without taking healthy listeners offline.
7. QR payloads avoid advertising addresses that failed to bind; macOS interface names are handled conservatively instead of assuming `en0` is WiFi
8. The desktop lists LAN addresses first and appends its Tailscale address (read from the `tailscale` CLI) as a fallback candidate, binding and advertising both. The Android WebSocket ranks WiFi candidates for LAN targets (plain physical WiFi, then WiFi whose VPN capability is affected, then a VPN network that inherited the WiFi transport), while a target inside the Tailscale CGNAT range is reached through the system default network, i.e. the VPN tunnel
9. Only the selected PC receives text, speech increments and Auto Enter. The phone checks the device ID during probing and again when opening the session.
10. Desktop input is serialized across clients. It restores the previous clipboard text only if the clipboard still holds the text Voicing wrote. Pausing sync invalidates queued work.
11. Optional `request_id` and `applied` fields identify each receipt and its result. Legacy peers still use ordered acknowledgements on each connection. Only confirmation for the current target and unmodified draft can clear it.

## Development

### Setup

```bash
git clone https://github.com/kevinlasnh/Voicing.git
cd Voicing

# Desktop (Windows / macOS / Linux)
cd pc
pip install -r requirements.txt
python voice_coding.py --dev

# Android
cd ../android/voice_coding
flutter pub get
flutter run
```

### Project layout

```
Voicing/
├── pc/                          # Desktop (Python + PyQt5)
│   ├── voice_coding.py          # Entry, tuning and compatibility façade
│   ├── network_interfaces.py    # NIC discovery/filtering, address snapshot cache
│   ├── voicing_server.py        # WebSocket listeners and broadcasts
│   ├── client_registry.py       # Connection diagnostics
│   ├── voicing_messages.py      # Message validation, input scheduling and receipts
│   ├── assets/config.yaml       # Desktop runtime defaults
│   ├── tray_ui.py               # Tray icon and menus (native QMenu on Linux)
│   ├── qr_dialog.py             # QR dialog and scan-success overlay
│   ├── voicing_tuning.py        # All tunables, VOICING_* env overrides
│   ├── voicing_state.py         # Shared runtime state and Qt signal bridge
│   ├── device_identity.py       # PC device_id / name / os persistence
│   ├── platform_utils.py        # Platform detection and shared utilities
│   ├── platform_keyboard.py     # Keyboard simulation abstraction
│   ├── platform_autostart.py    # Auto-start abstraction
│   ├── platform_instance.py     # Single-instance detection
│   ├── voicing_protocol.py      # Protocol constants
│   ├── network_recovery.py      # Network recovery helpers
│   └── requirements.txt         # Python dependencies
├── android/voice_coding/        # Android (Flutter)
│   ├── lib/
│   │   ├── main.dart            # UI layer, More menu and device-selection submenu
│   │   ├── app_settings.dart    # Read and validate phone configuration
│   │   ├── manual_server_dialog.dart # Manual address entry
│   │   ├── menu_cell.dart       # Shared menu rows
│   │   ├── glass_surface.dart   # Cool highlights and reflections
│   │   ├── device_name_dialog.dart # Local device name editor
│   │   ├── device_directory.dart # Device identity, ordering and queued storage
│   │   ├── device_link.dart     # Per-PC session and handshake checks
│   │   ├── pairing.dart         # QR parsing and validation
│   │   ├── qr_scanner.dart      # Camera and scan feedback
│   │   ├── text_delivery.dart   # Drafts, speech and receipts
│   │   ├── voicing_connection_controller.dart  # Connection state machine
│   │   ├── voicing_protocol.dart               # Protocol constants
│   │   ├── saved_server.dart    # Paired-PC persistence (schema v3 device list, v2 address book)
│   │   ├── server_address_book.dart # Per-network address history and ranking
│   │   ├── network_profile.dart # Phone network fingerprint (interfaces/subnets)
│   │   ├── connection_race.dart # Happy Eyeballs parallel dialing
│   │   ├── connection_tuning.dart # Connection tuning constants
│   │   ├── voicing_websocket.dart # Android WiFi-bound WebSocket / Dart fallback
│   │   ├── app_theme.dart       # Theme and design tokens
│   │   └── app_logger.dart      # Logging wrapper
│   ├── assets/config.yaml       # Speech, scanning and logging settings
│   ├── android/app/src/main/kotlin/com/voicecoding/app/ # Activity, NativeSockets and NetworkSnapshots
│   ├── tool/verify_apk.py       # Check packaged version, config and icon glyphs
│   └── pubspec.yaml             # Flutter dependencies and app version
├── protocol/                    # Shared protocol contract
│   └── voicing_protocol_contract.json
├── .github/workflows/
│   └── release.yml              # Automated build & release
├── CHANGELOG.md
├── CONTRIBUTING.md
└── LICENSE
```

### Build & release

Update `pubspec.yaml` and `APP_VERSION` together, add a bilingual `CHANGELOG.md` entry and push to `main`. Start the release with the following command.

```bash
gh workflow run release.yml --ref main --repo kevinlasnh/Voicing
```

A manual run tags the built commit as `vX.Y.Z` and publishes `voicing.apk`, `voicing-linux-amd64.deb`, `voicing-linux-x86_64` and `SHA256SUMS.txt`. The Android job verifies the packaged version, configuration and icon glyphs. Tag-push releases also include the Windows EXE.

Local debug builds:

```bash
# Windows
cd pc && pyinstaller --onefile --windowed --name=Voicing --icon=assets/icon.ico --add-data "assets;assets" voice_coding.py

# macOS (.app bundle — source build only; no longer produced by official CI/Release)
cd pc && pyinstaller --windowed --name=Voicing --icon=assets/icon.icns --add-data "assets:assets" voice_coding.py

# Linux
cd pc && pyinstaller --onefile --name=Voicing --add-data "assets:assets" voice_coding.py

# Android
cd android/voice_coding && flutter build apk --release
```

Note: a local Android release build needs a compatible JDK 17/21 and a valid signing config. The GitHub Actions release pipeline pins Java 17 and enforces release-signing secrets. Android Gradle resolves dependencies through the official `google()` / `mavenCentral()` first, with the Aliyun mirror as a fallback only.

## FAQ

**Phone can't connect to the PC?**
1. Check that both are on the same WiFi hotspot or LAN
2. Make sure the PC firewall allows TCP 9527
3. First-time setup or a new PC: run "Show QR code" on the desktop and "Scan to connect" on the phone (each successful scan adds a PC to the paired list instead of replacing the previous one)
4. After the screen wakes up the phone enters fast-reconnect mode automatically — usually no manual refresh is needed
5. Right after switching to a new LAN, the desktop refreshes the QR and listener automatically; if it still fails, tap "Refresh connection" on the phone or re-scan the desktop QR to merge the new IP into the candidate pool
6. If the PC is on macOS, make sure Voicing has been restarted after updating to v2.9.4 or later so QR codes no longer prefer a misclassified `en0/en1` interface

**Several PCs share the same WiFi — how do I choose which one receives text?**
Scan each PC once and use More → Device selection. New PCs start with the name advertised by the desktop. To identify a PC more easily, long-press `Desktop` and save a name such as `Office PC`. The change applies only to this phone. The PC hostname, identity, open connections and active target are unchanged.

**Local Flutter APK build fails with a Java / Gradle error?**
If your default Java is 25, `flutter build apk --release` will fail. Install JDK 17/21 and set `org.gradle.java.home=...` in `android/voice_coding/android/local.properties`. Production releases use the Java 17 environment in GitHub Actions.

**Text landed in the wrong place?**
Make sure the cursor is in the right input field before you start speaking.

**Why does pasting not work inside a terminal on Linux?**
That is expected. Voicing now always sends a plain Ctrl+V, and terminal emulators do not treat Ctrl+V as paste by default. Use the terminal's own shortcut (for example Ctrl+Shift+V in GNOME Terminal or Ghostty) to paste inside a terminal.

**Does Auto-start work on Linux?**
On GNOME X11, Voicing uses `$XDG_CONFIG_HOME/autostart/voicing.desktop`, normally `~/.config/autostart/voicing.desktop`. It allows up to eight seconds for the tray host to appear at login. Check that the desktop supports tray icons.

**Where are the logs?**
Open the tray icon menu → "Open log".
- Windows: `%APPDATA%\Voicing\logs\`
- macOS: `~/Library/Logs/Voicing/`
- Linux: `~/.local/share/Voicing/logs/`

## Contributing

Issues and Pull Requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT License](LICENSE)
