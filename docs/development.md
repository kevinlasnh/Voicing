# From QR code to paste

**English** · [简体中文](development.zh-CN.md)　|　[Workflow and sequence](../README.md#how-a-sentence-travels) · [Desktop](#desktop) · [Android](#android) · [Releases](#releases)

Two processes handle an input. The Flutter app watches text confirmed by the Android keyboard. Kotlin selects the network for each connection. On the computer, the tray runs on the Qt main thread and an asyncio loop on a separate thread handles WebSocket connections. One worker serializes paste and Enter operations to keep clipboard changes from overlapping.

## The signal behind the underline

An Android input method (IME) can mark a composing region through [InputConnection](https://developer.android.com/reference/android/view/inputmethod/InputConnection). Flutter exposes that region as [`TextEditingValue.composing`](https://api.flutter.dev/flutter/services/TextEditingValue/composing.html). The [default underline](https://api.flutter.dev/flutter/widgets/TextEditingController/buildTextSpan.html) is a visual cue. The app compares successive editing values.

1. While the range is valid and noncollapsed, the keyboard may still revise the candidate. A pause longer than 700 ms will leave that provisional text on the phone.
2. A previously active range becomes invalid or collapses. The composition has ended. The string can be identical in both events, so comparing strings alone would miss this transition.
3. With sync enabled, a connected target, nonblank text and a matching sent prefix, Voicing immediately transmits the unsent suffix. The quiet timer and receipts govern cleanup and optional Enter.

Voicing needs no microphone permission for this. Candidate selection and autocorrect can also generate composition events. The app cannot infer whether someone is speaking. Keyboards that skip this transition can use manual submission. The [regression test](../android/voice_coding/test/text_delivery_test.dart) revises the provisional text twice, clears only the composing marker and checks that the final text goes out once.

## Trace a sentence

| Stage | Start reading | What to check |
| --- | --- | --- |
| Advertise the computer | [Listener pool](../pc/voicing_server.py) · [QR window](../pc/qr_dialog.py) | Only bound addresses appear. The window shows a waiting state when none are ready and rechecks every five seconds while visible. |
| Track a QR code | [Scanner](../android/voice_coding/lib/qr_scanner.dart) · [Camera event tests](../android/voice_coding/test/qr_scanner_test.dart) | Android can send four points without image dimensions. Use the camera output size in that case and apply the preview’s centered `BoxFit.cover` crop. Later frames update the markers for the same device without starting another pairing attempt. |
| Remember a computer | [QR parsing](../android/voice_coding/lib/pairing.dart) · [Saved devices](../android/voice_coding/lib/saved_server.dart) | `device_id` distinguishes computers. Rescanning merges address and network history and preserves the local name. |
| Pick a connection | [Controller](../android/voice_coding/lib/voicing_connection_controller.dart) · [Address race](../android/voice_coding/lib/connection_race.dart) · [Native sockets](../android/voice_coding/android/app/src/main/kotlin/com/voicecoding/app/NativeSockets.kt) | Each computer has its own probes, heartbeats and retries. LAN targets prefer Wi-Fi. Tailscale candidates use system routing. Both probes and live connections check known IDs. |
| Route to the selected computer | [Edits and receipts](../android/voice_coding/lib/text_delivery.dart) | Send the new suffix on composition end. Moving the caret alone should send nothing. |
| Apply desktop input | [Message handler](../pc/voicing_messages.py) · [Platform keyboard](../pc/platform_keyboard.py) | Recheck sync and session after queueing. Temporarily set clipboard text, paste, then check again before restoring so a newer copy survives. |
| Finish the draft | [Dart protocol](../android/voice_coding/lib/voicing_protocol.dart) · [Python protocol](../pc/voicing_protocol.py) | Match receipts to the right connection, active route and draft. Old requests cannot clear later edits. |

The phone persists a multi-device snapshot under `saved_servers` and `active_device_key`. Legacy `saved_server` is migrated on read and still mirrors the active computer for downgrade compatibility. Normal pairing and reconnection use addresses saved from QR codes. The contract retains legacy UDP constants.

### Read a request and receipt

Suppose the keyboard just finalized a new word. These two messages use the same connection.

```json
{"type":"text","content":"Submit","auto_enter":false,"send_mode":"shadow","request_id":42}
```

```json
{"type":"ack","message":"Text received and typed","clear_input":false,"request_id":42,"applied":true}
```

`applied: true` reports that the desktop performed the input operation. `clear_input: false` keeps the prefix on the phone so it can compute the next increment. Each `request_id` is scoped to its connection. A paused desktop returns `sync_disabled`.

On Linux X11 each clipboard snapshot has a two-second budget by default, including format discovery and up to two read attempts. After a timeout the reader prefers another advertised text format. Writes, paste and Enter are never retried automatically. Logs correlate queueing and completion by connection and request ID without recording the text.

Only a confirmed clipboard stall before paste adds `input_error: "clipboard_unavailable"` to a numbered receipt, with both `applied` and `clear_input` set to `false`. The phone retains the draft. If only the last segment failed before paste, the next keyboard confirmation or manual submission can complete the suffix. Missing receipts, other outstanding segments and failures to restore the clipboard after paste do not trigger a replay. Unnumbered receipts keep their legacy shape.

| `send_mode` | Trigger | Desktop action |
| --- | --- | --- |
| `shadow` | Finalized segment or manual completion of a dictated prefix | Paste only the added text. Ignore Auto Enter. |
| `submit` | Manual submission of a separate draft | Paste text and honor `auto_enter`. |
| `commit` | Auto Enter enabled, all segments acknowledged and quiet period over | Empty content. Send one Enter keypress. |

With the default settings the phone finishes the entry locally after a quiet period and successful receipts. Enabling Auto Enter adds a `commit`. If a receipt is missing, check the desktop before resending. Defaults live in the [phone settings](../android/voice_coding/assets/config.yaml) and [desktop settings](../pc/assets/config.yaml). The desktop accepts environment overrides with the same key prefixed by `VOICING_`.

For wire format changes, update the [contract](../protocol/voicing_protocol_contract.json), both implementations and the [Python](../pc/tests/test_protocol_contract.py) and [Dart](../android/voice_coding/test/voicing_protocol_contract_test.dart) contract tests together.

## Desktop

These examples use Python 3.12 and `$HOME/Projects/Voicing`. Skip cloning if you have a checkout and adjust paths as needed. Quit the installed tray app before launching a development copy to avoid the single-instance lock and port 9527 conflicts.

```bash
git clone https://github.com/kevinlasnh/Voicing.git "$HOME/Projects/Voicing"
```

### Linux and macOS

On Linux, use Ubuntu 22.04+ with GNOME on X11, tray support and `xclip`. On macOS grant Accessibility permission to the process running the app.

For the standalone binary or source, install the libraries in `X11_RUNTIME_PACKAGES` in the [build configuration](../.github/workflows/release.yml), including `libxcb-icccm4`, `libxcb-keysyms1`, `libxcb-shape0` and `libxcb-xinerama0`. The DEB declares these dependencies.

```bash
cd "$HOME/Projects/Voicing" && python3.12 -m venv .venv
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python -m pip install -r requirements.txt
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python -m compileall -q -l .
cd "$HOME/Projects/Voicing/pc" && QT_QPA_PLATFORM=offscreen ../.venv/bin/python -m unittest discover -s tests
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python voice_coding.py
```

On Linux, check the **packaged window** with Xvfb, xauth, xdotool, dbus-x11, python3-dbus and python3-gi installed. The second command runs the built binary on a private display and bus, opens the QR window from the tray, dismisses it, reopens it and quits. This exercises X11 window creation that offscreen tests miss.

```bash
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python -m PyInstaller --onefile --windowed --name=Voicing --add-data "assets:assets" voice_coding.py
cd "$HOME/Projects/Voicing" && timeout --kill-after=3s 30s xvfb-run -a dbus-run-session -- /usr/bin/python3 pc/tests/smoke_linux_qr.py pc/dist/Voicing
```

For a local macOS .app, build on a Mac.

```bash
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python -m PyInstaller --windowed --name=Voicing --add-data "assets:assets" voice_coding.py
```

### Windows

Use PowerShell 7. Quit the running tray app before the last command builds the executable.

```powershell
Set-Location "$HOME/Projects/Voicing" && py -3.12 -m venv .venv
Set-Location "$HOME/Projects/Voicing/pc" && ../.venv/Scripts/python.exe -m pip install -r requirements.txt
Set-Location "$HOME/Projects/Voicing/pc" && ../.venv/Scripts/python.exe -m unittest discover -s tests
Set-Location "$HOME/Projects/Voicing/pc" && ../.venv/Scripts/python.exe voice_coding.py
Set-Location "$HOME/Projects/Voicing/pc" && ../.venv/Scripts/python.exe -m PyInstaller --onefile --windowed --name=Voicing --icon=assets/icon.ico --add-data "assets;assets" voice_coding.py
```

Open the log from the tray. Default locations are `~/.local/share/Voicing/logs/` on Linux, `%APPDATA%/Voicing/logs/` on Windows and `~/Library/Logs/Voicing/` on macOS. Remove network addresses, device IDs and private content before sharing.

## Android

CI uses Flutter 3.27.0 and JDK 17. Set up the Android SDK and a debug device. Check the JDK used by Flutter with `flutter doctor -v`. The last command launches the debug app.

```bash
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter pub get
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter analyze --no-fatal-infos --no-fatal-warnings
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter test
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter run
```

Rebuild and install a full APK after changing [MainActivity](../android/voice_coding/android/app/src/main/kotlin/com/voicecoding/app/MainActivity.kt), native sockets, the manifest or Gradle. A hot restart only reloads Dart.

Release signing reads `android/voice_coding/android/key.properties`. Keep passwords and signing files local or in CI secrets. Use `flutter run` for local debugging. Package verification needs Android SDK `aapt`, the Flutter SDK and `fc-query` from fontconfig.

```bash
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter build apk --release
cd "$HOME/Projects/Voicing/android/voice_coding" && python3 tool/verify_apk.py build/app/outputs/flutter-apk/app-release.apk
```

## Releases

The [release workflow](../.github/workflows/release.yml) compares [APP_VERSION](../pc/voice_coding.py) with the version prefix in [pubspec.yaml](../android/voice_coding/pubspec.yaml). Update both, increment the Android build number and add the matching bilingual block to the [changelog](../CHANGELOG.md). Update both languages of the project and Android READMEs before release.

- Running **Build And Release** manually from `main` creates the version tag and release with the APK, Linux DEB, standalone program and `SHA256SUMS.txt`.
- Pushing a new version tag directly adds a Windows EXE to the full build. Choose one trigger. Build macOS locally.
- Verify the tagged commit, bilingual notes and asset digests. After installation, use a harmless sentence to check QR pairing, target selection, paste and Auto Enter.
