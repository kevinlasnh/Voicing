# 从扫码到一次粘贴

[English](development.md) · **简体中文**　|　[工作图与时序](../README.zh-CN.md#一段话是怎么送到电脑的) · [桌面端](#桌面端) · [Android](#android) · [发布](#发布)

一次输入涉及两个常驻进程。Flutter 客户端观察 Android 输入法确认的文字，Kotlin 为连接选择网络。电脑托盘运行在 Qt 主线程，另一个线程里的 asyncio 循环维护 WebSocket。粘贴和回车由同一个工作线程串行执行，避免几个请求争用剪贴板。

## 下划线消失时发生了什么

Android 输入法（IME）通过 [InputConnection](https://developer.android.com/reference/android/view/inputmethod/InputConnection) 标记预编辑范围。Flutter 把这个范围交给 [`TextEditingValue.composing`](https://api.flutter.dev/flutter/services/TextEditingValue/composing.html)。[默认下划线](https://api.flutter.dev/flutter/widgets/TextEditingController/buildTextSpan.html)只是视觉提示，应用实际比较前后两次编辑值。

1. 范围有效且未折叠时，输入法还可以修订候选。即使说话中间停顿超过 700 毫秒，也不发送这段草稿。
2. 上一次有组合范围，这一次消失或折叠，表示输入法结束这段预编辑。两次文字可能完全相同。只比较字符串会漏掉这个关键事件。
3. 当同步开启、目标已连接、内容非空且已发送前缀仍匹配时，立即发出未发送的后缀。静默计时和回执决定何时清稿、是否回车。

这也解释了为什么应用无需录音权限。键盘选词、自动更正也能产生组合事件，Voicing 无法据此判断用户是否正在说话。没有组合状态变化时，可手动提交。[回归用例](../android/voice_coding/test/text_delivery_test.dart)验证了「候选反复变化 → 仅清除标记 → 只发最终文字一次」。

## 跟踪一句话

| 阶段 | 从哪里读 | 要验证什么 |
| --- | --- | --- |
| 电脑准备配对 | [监听池](../pc/voicing_server.py) · [二维码窗口](../pc/qr_dialog.py) | 仅发布成功监听的地址。暂无地址时显示等待提示。窗口可见期间每 5 秒重查。 |
| 手机跟踪二维码 | [扫码界面](../android/voice_coding/lib/qr_scanner.dart) · [相机事件测试](../android/voice_coding/test/qr_scanner_test.dart) | Android 可能只返回角点，缺少帧尺寸。此时取相机输出尺寸，按预览的 `BoxFit.cover` 居中裁剪映射。后续帧只更新同一设备的角标，配对只发起一次。 |
| 手机保存电脑 | [二维码解析](../android/voice_coding/lib/pairing.dart) · [设备存储](../android/voice_coding/lib/saved_server.dart) | 用 `device_id` 识别同一台电脑。重扫合并地址和网络记录，保留本地备注。 |
| 选择可用连接 | [连接协调](../android/voice_coding/lib/voicing_connection_controller.dart) · [候选竞速](../android/voice_coding/lib/connection_race.dart) · [原生网络](../android/voice_coding/android/app/src/main/kotlin/com/voicecoding/app/NativeSockets.kt) | 每台电脑独立探测、心跳和重连。局域网优先 Wi-Fi，Tailscale 候选走系统路由。探测与正式连接都核对已知设备标识。 |
| 发送给选中电脑 | [编辑和回执](../android/voice_coding/lib/text_delivery.dart) | 输入法从 composing 变为已确认时，发送新增后缀。光标移动本身不会触发发送。 |
| 执行桌面输入 | [消息处理](../pc/voicing_messages.py) · [系统按键](../pc/platform_keyboard.py) | 排队后再核对同步开关和会话。暂存原文本，写剪贴板并粘贴。恢复前再次检查，避免覆盖用户刚复制的内容。 |
| 结束本轮输入 | [Dart 协议](../android/voice_coding/lib/voicing_protocol.dart) · [Python 协议](../pc/voicing_protocol.py) | 仅处理对应连接、当前目标与本轮草稿的回执。旧请求不能清除后来编辑的文字。 |

手机用 `saved_servers` 和 `active_device_key` 保存多设备快照。旧的 `saved_server` 在读取时迁移，仍写入当前目标供回退使用。正常发现和重连使用扫码保存的地址，协议文件保留了旧 UDP 常量。

### 读懂一对消息

例如，输入法刚确认了一个新的单词。下面是同一连接内的一次请求和回执。

```json
{"type":"text","content":"Submit","auto_enter":false,"send_mode":"shadow","request_id":42}
```

```json
{"type":"ack","message":"Text received and typed","clear_input":false,"request_id":42,"applied":true}
```

`applied: true` 表示电脑执行了输入操作。`clear_input: false` 让手机保留语音前缀，用它计算下一段增量。每个 `request_id` 只在对应连接内匹配。同步暂停时电脑返回 `sync_disabled`。

Linux X11 下，每次剪贴板快照默认共用 2 秒预算，含格式查询和最多两次读取尝试。读超时后优先换用来源声明的另一种文本格式。写入、粘贴和回车不会自动重试。日志用连接和请求编号关联入队与处理结果，不记录正文。

只有在粘贴前确认剪贴板无响应时，编号回执才附带 `input_error: "clipboard_unavailable"`，同时 `applied` 和 `clear_input` 都为 `false`。手机保留草稿。已确认前缀之后的末段若明确未粘贴，下一次定稿或主动提交可补齐尾段。回执缺失、其他分段仍在途或粘贴后恢复失败时，不据此重放输入。旧端的无编号回执保持原格式。

| `send_mode` | 手机何时发 | 电脑做什么 |
| --- | --- | --- |
| `shadow` | 输入法确认一段，或手动补齐语音尾部 | 只粘贴新增文字，忽略自动回车 |
| `submit` | 手动提交独立草稿 | 粘贴文字，按 `auto_enter` 决定是否回车 |
| `commit` | 自动 Enter 已开启，语音分段都成功且静默结束 | 内容为空，只按一次回车 |

静默结束且收到全部成功回执后，默认在手机上结束本轮输入。打开自动 Enter 才会追加 `commit`。若缺少回执，先核对电脑现有内容，再决定补发。两端默认时间分别见[手机配置](../android/voice_coding/assets/config.yaml)与[桌面配置](../pc/assets/config.yaml)。桌面参数可用同名加 `VOICING_` 前缀的环境变量覆盖。

修改线上格式时，同时更新[契约](../protocol/voicing_protocol_contract.json)、两端实现、[Python 契约测试](../pc/tests/test_protocol_contract.py)和 [Dart 契约测试](../android/voice_coding/test/voicing_protocol_contract_test.dart)。

## 桌面端

示例使用 Python 3.12 和 `$HOME/Projects/Voicing`。已有仓库可跳过克隆，按实际目录调整路径。先退出已安装的托盘程序，避免单实例锁和 9527 端口冲突。

```bash
git clone https://github.com/kevinlasnh/Voicing.git "$HOME/Projects/Voicing"
```

### Linux 与 macOS

Linux 使用 Ubuntu 22.04+ GNOME X11、托盘扩展和 `xclip`。macOS 需为运行应用的进程授予辅助功能权限。

独立程序和源码运行还需安装[构建配置](../.github/workflows/release.yml)中 `X11_RUNTIME_PACKAGES` 列出的运行库，包括 `libxcb-icccm4`、`libxcb-keysyms1`、`libxcb-shape0` 和 `libxcb-xinerama0`。DEB 已声明这些依赖。

```bash
cd "$HOME/Projects/Voicing" && python3.12 -m venv .venv
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python -m pip install -r requirements.txt
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python -m compileall -q -l .
cd "$HOME/Projects/Voicing/pc" && QT_QPA_PLATFORM=offscreen ../.venv/bin/python -m unittest discover -s tests
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python voice_coding.py
```

在 Linux 上验证**最终打包的窗口**。需要 Xvfb、xauth、xdotool、dbus-x11、python3-dbus 和 python3-gi。测试在独立的显示和总线上启动成品，打开托盘二维码、关闭、重新打开并退出。它能覆盖离屏单测没有触发的 X11 建窗路径。打包完成后执行第二行。

```bash
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python -m PyInstaller --onefile --windowed --name=Voicing --add-data "assets:assets" voice_coding.py
cd "$HOME/Projects/Voicing" && timeout --kill-after=3s 30s xvfb-run -a dbus-run-session -- /usr/bin/python3 pc/tests/smoke_linux_qr.py pc/dist/Voicing
```

macOS 如需本地 .app，可在 Mac 上构建。

```bash
cd "$HOME/Projects/Voicing/pc" && ../.venv/bin/python -m PyInstaller --windowed --name=Voicing --add-data "assets:assets" voice_coding.py
```

### Windows

以下使用 PowerShell 7。先退出试运行的托盘，再执行最后一行打包。

```powershell
Set-Location "$HOME/Projects/Voicing" && py -3.12 -m venv .venv
Set-Location "$HOME/Projects/Voicing/pc" && ../.venv/Scripts/python.exe -m pip install -r requirements.txt
Set-Location "$HOME/Projects/Voicing/pc" && ../.venv/Scripts/python.exe -m unittest discover -s tests
Set-Location "$HOME/Projects/Voicing/pc" && ../.venv/Scripts/python.exe voice_coding.py
Set-Location "$HOME/Projects/Voicing/pc" && ../.venv/Scripts/python.exe -m PyInstaller --onefile --windowed --name=Voicing --icon=assets/icon.ico --add-data "assets;assets" voice_coding.py
```

日志可从托盘「打开日志」查看。Linux 默认在 `~/.local/share/Voicing/logs/`，Windows 在 `%APPDATA%/Voicing/logs/`，macOS 在 `~/Library/Logs/Voicing/`。反馈前请隐藏局域网地址、设备标识与私人内容。

## Android

CI 使用 Flutter 3.27.0 和 JDK 17。准备 Android SDK 和一台可调试设备，用 `flutter doctor -v` 核对 Flutter 实际使用的 JDK。最后一行启动调试版。

```bash
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter pub get
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter analyze --no-fatal-infos --no-fatal-warnings
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter test
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter run
```

修改 [MainActivity](../android/voice_coding/android/app/src/main/kotlin/com/voicecoding/app/MainActivity.kt)、原生网络、Manifest 或 Gradle 后，需重新构建并安装完整 APK。热重启只更新 Dart。

发布构建读取 `android/voice_coding/android/key.properties`。签名文件和密码请保留在本地或 CI 密钥中。本地调试直接使用 `flutter run`。成品检查依赖 Android SDK 的 `aapt`、Flutter SDK 和 fontconfig 的 `fc-query`。

```bash
cd "$HOME/Projects/Voicing/android/voice_coding" && flutter build apk --release
cd "$HOME/Projects/Voicing/android/voice_coding" && python3 tool/verify_apk.py build/app/outputs/flutter-apk/app-release.apk
```

## 发布

[发布工作流](../.github/workflows/release.yml)比较 [APP_VERSION](../pc/voice_coding.py) 和 [pubspec.yaml](../android/voice_coding/pubspec.yaml) 的版本前缀。更新两处版本，递增 Android 构建号，并在[更新日志](../CHANGELOG.md)加入对应的中英文版本块。发布前同步两种语言的首页和手机指南。

- 从 `main` 手动运行 **Build And Release** 会按仓库版本创建标签和 Release，包含 APK、Linux DEB、独立程序和 `SHA256SUMS.txt`。
- 直接推送新版本标签的完整构建会增加 Windows EXE。两种方式选一种。macOS 在本地构建。
- 核对 Release 所指提交、双语说明和各文件摘要。安装后用一段无敏感内容的短句验证扫码、目标选择、粘贴和自动回车。
