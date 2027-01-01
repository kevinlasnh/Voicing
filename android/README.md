# Using Voicing on Android

**English** · [简体中文](README.zh-CN.md)　|　[Project home](../README.md) · [Download APK](https://github.com/kevinlasnh/Voicing/releases/latest/download/voicing.apk) · [Build and test](../docs/development.md#android)

Android **2.11.3+29**. After pairing, **start voice typing on your phone’s keyboard, speak and stop**. Voicing automatically pastes the confirmed words at the desktop cursor.

Upgrade the Linux desktop to **2.11.3** and restart the tray app. Install the new APK over the existing phone app. Your pairings stay in place.

## Pair and try one sentence

1. [Install the desktop app](../README.md#downloads) and put both devices on the same trusted LAN. Open Show QR code (显示 QR 码) in the desktop tray.
2. On Android, tap More (更多功能操作) → Scan to connect (扫码连接). Allow camera access and point the camera at the QR code. The four markers follow the code as you move the phone. They turn green when pairing succeeds. If the camera is unavailable, use Enter IP manually (手动输入 IP) on the scanner screen and enter the computer’s LAN IPv4 address.
3. Look for Connected (已连接) at the top. The line below the text field reads 语音自动发送至 Desktop, with your computer’s name in place of `Desktop`.
4. Click in a blank document on the computer. Tap the text field on the phone. Tap Voice (语音) in the middle of the keyboard toolbar, say “Meet tomorrow at three” and stop dictating. Leave the Send key at the bottom right alone.

<p align="center">
  <img src="../docs/images/phone.png" width="296" alt="Anonymized Android screenshot with Desktop named below the text field and the Voice key, labeled 语音 with a microphone, at the center of the keyboard toolbar">
</p>

**Why can I skip Send?** The keyboard may underline words it is still revising. Stop voice typing and the keyboard confirms those words. When the underline disappears, Voicing sends them to the computer. Some keyboards confirm smaller segments as you speak. Layouts vary. If your keyboard never reports a composition ending, check the computer before using the keyboard’s Send key to submit manually.

The keyboard handles speech recognition. Check its permissions if the microphone is unavailable. Voicing uses the camera for pairing. The WebSocket connection is unencrypted and the desktop does not authenticate clients. Use only trusted networks.

## Use several computers

Open More → Device selection (设备选择). **Dots show connections. The green check marks the target.** In this example, `Desktop` receives the text, `Laptop` has sync paused and `Workstation` is disconnected.

| Tap to switch | Long-press to rename |
| :---: | :---: |
| <img src="../docs/images/devices.png" width="260" alt="Device list with Desktop checked and the Refresh, Recall, Auto Enter, Scan and Device selection actions on the right"> | <img src="../docs/images/rename.png" width="260" alt="Name editor with 公司电脑 (Office PC) entered, Save at bottom right and the unpair button at top right"> |

- **Add.** Scan another computer to add and select it under its original name. Several can stay online. Only the selected computer receives your input.
- **Switch.** Tap another computer and check that the green check moves. Finish the current sentence first. Pasted text stays on the original computer.
- **Rename.** Long-press any device, type “Office PC” and tap Save (保存) or Done on the keyboard. This name is local to your phone. Connections and selection stay unchanged. Long names scroll back and forth. Clear the name and save to restore the original.
- **Unpair.** Long-press a device, tap the trash icon in the upper right and confirm. Scan again to add it back.
- **Change networks.** The phone tries known addresses. Tap Refresh (刷新连接) or scan the same computer to add an address. Local names and other pairings remain intact.

## When does Enter fire?

| Action | Result |
| --- | --- |
| Dictate with Auto Enter off (default, red cross) | The desktop pastes new text as the keyboard finalizes it. Review the words in the focused field. |
| Enable Auto Enter (自动 Enter, green check) | After 700 ms of quiet and successful receipts for every segment, the phone requests one Enter. The desktop waits 350 ms before pressing it. A longer pause can split a thought into two submissions. |
| Type and press Send on the phone keyboard | Submit the text. If a dictated prefix was already sent, only the remaining suffix is sent. Auto Enter controls the final keypress. |
| Tap Recall (撤回上次输入) | Bring a previous entry back to the phone for editing. Tap repeatedly to step through up to 20 entries from this session. Text on the computer stays in place. |

The keyboard can finalize part of a sentence before you finish speaking. Editing a prefix already sent will leave the desktop copy unchanged. If prompted, check the computer before sending again.

## Connection and draft status

| Status | Next step |
| --- | --- |
| Mint · Connected (已连接) | Check the target and cursor, then speak. |
| Blue · Connecting (连接中) | After resuming, wait for the selected computer to complete its handshake and turn green before speaking. Drafts kept during reconnection are never replayed automatically. |
| Lilac · Sync off (同步关闭) | The device is online. Enable Sync input (同步输入) in the desktop tray. |
| Pink · Disconnected (未连接) | Check the desktop app, LAN reachability and firewall access to TCP 9527, then refresh. |

The phone clears a completed entry after the quiet period and successful receipts. It keeps the draft on failure, disconnection or a 15-second receipt timeout. The target stays visible. If the paste failed, tap Send again on the same connection. A paste can succeed even when its receipt is lost, so check the computer first. A receipt for a different computer or an older draft cannot clear your current text.

**If you see 剪贴板无响应 (clipboard unresponsive)**, the computer did not issue a paste for that segment. Copy a short snippet on the computer, focus the intended field, check the existing text and tap Send. If only the last segment failed, the phone sends the missing suffix and leaves the confirmed prefix in place.

[Follow the full sequence](../README.md#how-a-sentence-travels) · [Troubleshoot the desktop](../README.md#troubleshooting) · [Read the changelog](../CHANGELOG.md)
