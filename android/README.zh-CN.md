# Voicing Android App

[English](README.md) | [简体中文](README.zh-CN.md)

Voicing Android **2.11.0+26** 可将手机语音输入法的文字实时发送到选定的电脑。

## 功能

- 语音输入完成后自动发送到电脑（始终启用）
- 按回车手动发送
- 自动 Enter 默认关闭，关闭时红叉，开启时绿勾。开启后等待 700 毫秒静默和所有语音分段的确认，再发一次回车。
- "撤回上次输入"恢复刚才的文本
- "刷新连接"手动重连
- 「更多功能操作」与「设备选择」保留独立圆角气泡和 8 dp 间距，采用冷银蓝色、高光和半透明边缘。空间不足时两列可以独立滚动。
- 更多功能操作里的"扫码连接"支持扫描 PC 端二维码配对；每扫一台新 PC 都会追加到已配对列表，不覆盖之前的设备，同一 `device_id` 重扫只合并地址历史
- 多台已配对 PC 同时保持连接：每台设备都有独立的 WebSocket、心跳、重连退避与 Happy Eyeballs 候选竞速，同一 WiFi 下可以同时在线多台电脑
- 新设备默认显示电脑原名。点按设备切换，绿勾标记当前电脑，长名称缓慢左右往返滚动。长按任一设备直接编辑名称，清空后保存恢复原名。解绑需要点编辑框的垃圾桶并再次确认。
- 文字、语音增量和自动回车只发往选中设备。其他连接、目标或旧草稿的迟到回执不会清空输入框。失败或超时会保留草稿。
- 顶部显示连接或同步状态，输入区下方提示当前发送目标。
- 已配对设备按 schema v3 持久化（`saved_servers` 列表加 `active_device_key`）；旧 v1/v2 单设备 `saved_server` 数据首次启动自动迁移、无需重新扫码，同时继续写一份单设备 `saved_server`（等于活跃设备）供降级兼容
- 每条设备记录保存 `device_id`、原名、可选的 `local_name`、最近可用 IP、地址历史和网络偏好。备注只在本机生效，重扫同一设备会保留。
- 启动、回到前台和手动刷新时，按当前网络给地址排序。探测与正式连接都核对已知设备身份，避免旧地址被别的电脑占用后误连。
- 同一 PC 重新扫码时会合并新旧候选 IP 与网络历史，不会因为在新局域网扫码而丢掉旧局域网地址
- PC 端会在运行中刷新 QR 码和 WebSocket 监听地址，切换局域网后无需重启桌面端再扫码
- 2.11.0 桌面端二维码只包含已成功监听的地址。
- 原生连接优先为局域网目标选择 WiFi，Tailscale 地址走系统默认路由。网络策略需要允许连接。
- 输入区跟随键盘和屏幕安全区域调整。退出扫码时释放相机并取消失效的回调。
- 从后台或熄屏状态恢复时重新检查连接。
- 状态灯使用薄荷绿表示已连接，冰蓝表示连接中，淡紫表示同步暂停，玫红表示未连接。
- 深色 Material 3 主题搭配冷色玻璃质感。
- 保持 9527 端口和原二维码格式，兼容旧版。双端升级后可通过 `request_id` 和 `applied` 关联每次操作与结果。传输未加密，请使用可信网络。
- 协议契约测试覆盖

## 安装

从 [GitHub Releases](https://github.com/kevinlasnh/Voicing/releases/latest) 下载 `voicing.apk`，安装到手机。
建议同时下载 `SHA256SUMS.txt`，先校验摘要再安装。

或自行编译：

```bash
cd android/voice_coding
flutter pub get
flutter build apk --release
```

## 使用

1. 电脑运行桌面端程序，开启热点或连接同一局域网
2. 电脑端托盘菜单点击"显示 QR 码"
3. 手机连接同一网络，打开 Voicing
4. 首次使用或换电脑后，点击手机端"更多功能操作"里的"扫码连接"，扫描 PC 端二维码保存这台电脑（每次扫码都会把这台 PC 追加到已配对列表，不覆盖之前的设备，刚扫码的 PC 会成为当前发送目标）
5. 进入「更多功能操作 → 设备选择」，点按要用的电脑，菜单会保持展开。发送前可在输入区下方核对目标。
6. 想改名时，长按 `Desktop`，直接输入「公司电脑」，点「保存」或键盘完成键。电脑主机名、选中目标和连接不变。清空再保存即可恢复原名。
7. 切换到语音输入法，说话，文字自动出现在电脑光标处
8. Linux 端目前支持 Ubuntu 22.04+ GNOME X11，粘贴键为 Ctrl+V。许多终端需要 Ctrl+Shift+V。
9. 点击"更多功能操作"可开启"自动 Enter"（适合聊天场景，语音分段输入只会补一次 Enter）

## 构建说明

- 发布流程使用 Java 17，检查 `voicing.apk` 的实际版本号、配置文件和应用引用的全部 Material 图标字形。
- tag 发布构建 Android / Windows / Linux 三个平台并作为 GitHub Release 资产发布；`workflow_dispatch` 手动构建现在也会自动发布新的 GitHub Release（tag 为 `v<仓库版本号>`，资产含 APK、Linux DEB/standalone 与 `SHA256SUMS.txt`，不含 Windows EXE），同时仍在本次 run 页面保留 workflow artifact
- 本地如果默认 Java 指向 25，`flutter build apk --release` 会失败；请在 `android/local.properties` 中通过 `org.gradle.java.home` 指向兼容的 JDK 17/21
- 升级到 2.11.0 请完整安装 APK。`MainActivity.kt`、`NativeSockets.kt`、`NetworkSnapshots.kt`、Manifest 或 Gradle 的改动需要更新原生部分。
- Flutter 热重启无法更新键盘或网络桥接层。建议直接覆盖安装，保留原有设置和配对记录。
- 正式 release 现在必须配置 `key.properties`；若只做本地调试验证，可显式传入 `-Pvoicing.allowDebugReleaseSigning=true` 作为临时豁免，默认不再静默退回 debug signing
- Android Gradle 仓库顺序为官方 `google()` / `mavenCentral()` 优先，阿里云镜像仅作 fallback，避免镜像临时 502 阻断 GitHub Actions release 构建

## 技术栈

- Flutter 3.27.0 (CI)
- Dart SDK: `^3.5.4`
- web_socket_channel: `^2.4.5`
- shared_preferences: `^2.3.3`
- mobile_scanner: `^5.2.3`
- yaml: `^3.1.3`
- OkHttp: `4.12.0`（Android 原生 WiFi-bound WebSocket）
- Material Design 3
