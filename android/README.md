# Voicing Android App

[English](README.md) | [简体中文](README.zh-CN.md)

Voicing Android **2.11.0+26** sends text from the phone’s voice keyboard to the selected desktop.

## Features

- Auto-send to the computer after voice input finishes (always on)
- Press Enter to send manually
- Auto Enter is off by default. When enabled, the phone waits for 700 ms of silence and confirmation of all speech segments before sending Enter once. The switch shows a red cross or green check.
- "Undo last input" restores the previously sent text
- "Refresh connection" forces a manual reconnect
- The More and Device selection menus keep their rounded cells and 8 dp gaps. Cool silver-blue highlights add depth. Both columns scroll independently when space is tight.
- "Scan to connect" under the More menu — pairs with the PC by scanning its QR code; each new PC is appended to the paired-device list instead of replacing the previous one, and re-scanning the same `device_id` only merges its address history
- Multiple paired PCs stay connected at the same time: each device has its own WebSocket, heartbeat, reconnect backoff and Happy Eyeballs candidate race, so several PCs on the same WiFi can be online concurrently
- Each device starts with its original computer name. Tap a row to switch targets. The green check marks the current PC and long names scroll back and forth. Long-press any row to open the name editor. Saving a blank name restores the original name. The trash button asks for confirmation before unpairing.
- Only the selected PC receives text, incremental speech and Auto Enter. Late receipts for another connection, target or draft cannot clear the editor. Failed or timed-out sends preserve the draft.
- The header shows connection and sync status. The active target appears below the editor.
- Paired devices are persisted as schema v3 (`saved_servers` list plus `active_device_key`); old v1/v2 single-device `saved_server` data migrates automatically on first launch with no re-scan needed, and a single-device `saved_server` (the active device) is still written for downgrade compatibility
- Each device record includes its `device_id`, original name, optional `local_name`, last successful IP, address history and network preferences. Renaming a PC affects only this phone and survives rescans of the same device.
- On launch, resume and manual refresh, saved addresses are ranked for the current network. A probe and a second identity check on the final session help avoid connecting to a different PC that inherited the old address.
- Re-scanning the same PC merges both the candidate IPs and the per-network history, so scanning on a new LAN does not drop the old LAN address
- The PC refreshes its QR and WebSocket listener at runtime, so the desktop app does not need a restart after a LAN switch
- A desktop running 2.11.0 includes only working listeners in the QR code.
- Native sockets select Wi-Fi for LAN targets and use the system route for Tailscale addresses. The network must permit the connection.
- The editor follows the keyboard and screen insets. Scanning releases the camera on exit and cancels obsolete callbacks.
- Reconnects after returning from the background, including after the screen turns on.
- The status light is mint when connected, ice blue when connecting, lilac when paused and rose when offline.
- Dark Material 3 theme with cool glass surfaces.
- Port 9527 and the QR format stay compatible with older peers. New versions can use `request_id` and `applied` for correlated receipts. Use a trusted network as traffic is unencrypted.
- Protocol-contract test coverage

## Install

Download `voicing.apk` from [GitHub Releases](https://github.com/kevinlasnh/Voicing/releases/latest) and install it.
You can also fetch `SHA256SUMS.txt` and verify the digest before installing.

Or build it yourself:

```bash
cd android/voice_coding
flutter pub get
flutter build apk --release
```

## Usage

1. Run the desktop app on the computer; start a hotspot or join the same LAN
2. From the desktop tray menu, click "Show QR code"
3. Connect the phone to the same network and open Voicing
4. First use or new PC: tap "More → Scan to connect" on the phone and scan the desktop's QR (every scan adds a PC to the paired list instead of replacing the previous one, and the new PC becomes the current send target)
5. Open More → Device selection and tap the PC you want to use. The menu stays open. Check the target below the editor before sending.
6. To rename a PC, long-press `Desktop`, enter `Office PC` and tap Save or Done. This does not change the host name, selected device or connection. Clear the field and save to restore the original name.
7. Switch to a voice keyboard, talk, and the text shows up at the cursor on the computer
8. Linux support requires Ubuntu 22.04+ GNOME on X11. The desktop sends Ctrl+V. Many terminal applications instead require Ctrl+Shift+V.
9. Open "More" to enable "Auto Enter" (good for chat scenarios — only one Enter is fired per chunked voice utterance)

## Build notes

- The Java 17 release job checks the final `voicing.apk` version, packaged configuration and all Material icon glyphs used by the app.
- Tag releases build Android / Windows / Linux and publish them as GitHub Release assets; a `workflow_dispatch` manual build now also publishes a fresh GitHub Release automatically (tag `v<version>` from the repository version files, APK + Linux DEB/standalone + `SHA256SUMS.txt`; no Windows EXE), while still keeping the workflow artifacts on the run page
- If your local default Java points to 25, `flutter build apk --release` will fail; set `org.gradle.java.home` in `android/local.properties` to a compatible JDK 17/21
- Install the complete APK when upgrading to 2.11.0. Changes to `MainActivity.kt`, `NativeSockets.kt`, `NetworkSnapshots.kt`, the manifest or Gradle require a full install.
- Flutter hot restart alone cannot update the keyboard or network bridge. Install over the previous version to retain local preferences.
- Production releases now require `key.properties`; for local debug verification you can pass `-Pvoicing.allowDebugReleaseSigning=true` as an explicit override. Silent fallback to debug signing is no longer allowed
- Android Gradle resolves dependencies through the official `google()` / `mavenCentral()` first, with the Aliyun mirror as a fallback only — this avoids transient mirror 502s from blocking the GitHub Actions release build

## Tech stack

- Flutter 3.27.0 (CI)
- Dart SDK: `^3.5.4`
- web_socket_channel: `^2.4.5`
- shared_preferences: `^2.3.3`
- mobile_scanner: `^5.2.3`
- yaml: `^3.1.3`
- OkHttp: `4.12.0` (Android-native WiFi-bound WebSocket)
- Material Design 3
