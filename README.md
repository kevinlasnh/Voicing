<h1 align="center"><img src="android/voice_coding/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="40" alt="" align="absmiddle"> Voicing</h1>

<p align="center">
  <strong>Dictate on Android. Stop to paste at your desktop cursor.</strong><br>
  Start voice typing on your phone’s keyboard, speak and stop. No copying, app switching or extra tap on Send.
</p>

<p align="center">
  <b>English</b> · <a href="README.zh-CN.md">简体中文</a><br>
  <a href="#downloads">Download</a> · <a href="#first-run">First run</a> · <a href="#how-a-sentence-travels">Workflow</a> · <a href="docs/development.md">Develop</a>
</p>

<picture>
  <source media="(max-width: 640px)" srcset="docs/images/workflow-mobile.svg">
  <img width="100%" src="docs/images/workflow.svg" alt="Tap the keyboard microphone. An underline marks provisional words. Stop dictating. The keyboard confirms the text and Voicing pastes it on Desktop. After you review it and press Enter, the coding assistant suggests a change.">
</picture>

**Watch the underline.** While you speak, the keyboard can still revise the words. It usually underlines that provisional text. When you stop dictating and the keyboard confirms the words, the underline disappears. That’s the signal Voicing uses to send the text to your computer.

Try saying “Change ‘Send’ to ‘Submit’” with the cursor in your coding assistant. Review the pasted prompt, then press Enter to ask the assistant for a change. Put the cursor in a document and the same words become a note.

[Anonymized phone screenshot](docs/images/phone.png) · [Portrait demo](docs/images/workflow-mobile.svg) · Example text and status labels are overlaid for the demo.

## Downloads

Install the phone app and one desktop app. [2.11.3 release notes](https://github.com/kevinlasnh/Voicing/releases/tag/v2.11.3) · [Latest checksums](https://github.com/kevinlasnh/Voicing/releases/latest/download/SHA256SUMS.txt)

| Device | Download | Requirements |
| --- | --- | --- |
| Android | [APK](https://github.com/kevinlasnh/Voicing/releases/latest/download/voicing.apk) | Android 5.0+ and a keyboard with voice typing |
| Linux beta | [DEB](https://github.com/kevinlasnh/Voicing/releases/latest/download/voicing-linux-amd64.deb) · [Standalone](https://github.com/kevinlasnh/Voicing/releases/latest/download/voicing-linux-x86_64) | Ubuntu 22.04+, x86-64, GNOME on **X11**. The standalone file needs execute permission and `xclip`. |
| Windows | [Build from source](docs/development.md#desktop) · [Earlier EXE release](https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.14) | Windows 10/11 x64. Only tag builds include `voicing-windows-x64.exe`. |
| macOS beta | [Run from source](docs/development.md#desktop) | Grant Accessibility permission. No official installer. |

> [!IMPORTANT]
> **Use a trusted network.** Your phone connects directly to the desktop on TCP port 9527. The QR code helps your phone identify the computer. The desktop does not authenticate clients, and WebSocket traffic is unencrypted. Keep this port off the public internet. Voicing sends text. Your keyboard determines how speech is recognized and whether audio goes online.

## First run

The app’s controls are in Chinese. The labels below match the ones on screen.

1. **Open the desktop tray.** Connect both devices to the same trusted LAN or hotspot. Launch Voicing, open its tray menu, check Sync input (同步输入) and select Show QR code (显示 QR 码).
2. **Scan from Android.** Open More (更多功能操作) → Scan to connect (扫码连接) and allow camera access. Point the phone at the QR code. The four markers move to its corners and follow it as you move the phone. Look for Connected (已连接) at the top and the target computer’s name below the text field.
3. **Try a blank document.** On the computer, click inside the document. On the phone, tap the text field, tap the **keyboard microphone** (语音), say “Meet tomorrow at three” and stop voice typing. The sentence should appear at the desktop cursor automatically.
4. **Switch to your daily app.** Focus a chat box or editor before speaking. The phone saves the pairing and tries to reconnect next time. If you switch windows mid-sentence, later words will follow the focus.

**Text transfers automatically. Auto Enter is off by default.** Leave it off to review each prompt. To send chat messages hands-free, enable Auto Enter (自动 Enter) in More. This presses Enter once on the computer. The focused app decides what that key does.

## Switch or rename computers

Scanning another computer adds it to your list and selects it. Several computers can stay connected. **Only the one with the green check receives text and Auto Enter.**

- Tap a computer under More → Device selection (设备选择) to switch. Check the target below the text field before dictating.
- Long-press `Desktop`, type a name such as “Office PC” and save (保存). The name applies only on this phone. Clear it and save to restore the original.
- After changing networks, scan the same computer again to merge addresses. Your local name and other pairings stay intact.

[See the Android screens, status lights and name editor →](android/README.md)

## How a sentence travels

The keyboard marks words it may still revise as **composing text**. Flutter exposes that range through [`TextEditingValue.composing`](https://api.flutter.dev/flutter/services/TextEditingValue/composing.html) and [underlines it by default](https://api.flutter.dev/flutter/widgets/TextEditingController/buildTextSpan.html). Voicing watches the range. When a nonempty composition ends, even if the last character stays the same, the phone sends the new text.

Some keyboards finalize the whole sentence when you stop. Others confirm shorter pieces as you speak. If the keyboard confirms “Change ‘Send’” and then “to ‘Submit’,” only the second part travels the second time. Voicing never needs to record audio or guess when you stopped talking.

```mermaid
sequenceDiagram
    actor U as You
    participant K as Android keyboard
    participant M as Voicing on phone
    participant D as Voicing on PC
    participant A as Focused app
    U->>D: Show QR code
    D-->>M: Scan ID and addresses
    M->>D: WebSocket on port 9527
    D-->>M: connected<br/>Identity and sync state
    U->>A: Focus the text field
    U->>K: Tap the mic and speak
    K->>M: Editable composition
    Note over M,D: Underlined text stays local
    U->>K: Stop voice typing
    loop Once per finalized segment
        K->>M: Composition ends<br/>Underline disappears
        M->>D: shadow<br/>New text and request ID
        D->>A: Paste at the cursor
        D-->>M: ack<br/>Matching ID and result
    end
    alt Manual by default
        U->>A: Review and press Enter if needed
    else Auto Enter enabled
        M->>M: 700 ms of quiet<br/>and all receipts OK
        M->>D: commit<br/>Request one Enter
        D->>A: Wait 350 ms<br/>Press Enter
        D-->>M: ack with keypress result
    end
```

**The 700 ms timer is for finishing the entry. Confirmed text travels immediately.** A receipt reports the desktop input operation. It cannot tell whether the focused app accepted a paste, delivered a message or completed a task. Voicing tries to restore previous clipboard text and, on Linux X11, PNG screenshots. A newer copy takes priority. If a connection drops or a receipt times out, the phone keeps your draft. **Check what landed on the desktop before resending.** If a paste failed, you can retry on the same connection. A late failure from an earlier manual submission will leave the next dictated entry alone.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Opening the QR window closes the Linux app | Upgrade to **2.11.1 or later** and restart the tray app. If the window says it is waiting for a network, it will refresh when a listener is available. |
| No Linux tray icon | Choose Ubuntu on Xorg at login and enable GNOME tray support. Voicing stops at startup on Wayland. |
| Scan succeeds but the phone stays disconnected | Check that the devices can reach each other. Guest Wi-Fi may isolate clients. Check firewall access to TCP 9527 on the trusted LAN, then tap Refresh (刷新连接). |
| Sync off (同步关闭) | Check Sync input (同步输入) in the tray. The icon pulses while waiting, stays lit when connected and turns gray when paused. |
| Both lights stay green but successive entries never paste | Green means the connection is live. Upgrade the Linux desktop to **2.11.3** and restart it. A stalled clipboard read now has a bounded retry so later entries can proceed. If the phone reports an unresponsive clipboard (剪贴板无响应), copy a short snippet on the computer, check the cursor and existing text, then resend the draft. |
| Text stays on the phone | Check the selected computer and cursor. Some keyboards never signal a finished segment. Check for partial text, then try the phone keyboard’s Send key. Linux uses Ctrl+V. Many terminals expect Ctrl+Shift+V, so try a text editor first. |
| I want to undo an input | Recall (撤回上次输入) restores text to the phone only. Use Undo in the desktop app to remove pasted text. |

Still stuck? Select Open log (打开日志) in the tray. Remove addresses, device IDs and private content before [filing an issue](https://github.com/kevinlasnh/Voicing/issues).

## Development

[Build and test](docs/development.md) · [Protocol contract](protocol/voicing_protocol_contract.json) · [Contributing](CONTRIBUTING.md#english) · [Changelog](CHANGELOG.md) · [MIT license](LICENSE)

Follow one input through [phone delivery](android/voice_coding/lib/text_delivery.dart), [desktop message handling](pc/voicing_messages.py) and [platform paste and key events](pc/platform_keyboard.py).
