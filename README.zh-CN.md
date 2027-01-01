<div align="center">

<img src="android/voice_coding/assets/icons/icon_1024.png" width="120" alt="Voicing" style="border-radius: 50%;">

# Voicing

**把手机语音输入法的输出结果塞进电脑 Agent 的嘴里**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![GitHub release](https://img.shields.io/github/v/release/kevinlasnh/Voicing)](https://github.com/kevinlasnh/Voicing/releases/latest)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux%20%7C%20Android-blueviolet)](#)
[![Version](https://img.shields.io/badge/version-2.11.0-green)](#)

[English](README.md) | **简体中文**

和 AI 对话时打字太慢？Voicing 让你用嘴代替手

</div>

---

> **说明**：macOS 和 Linux 桌面端目前仍处于内测阶段，正在持续测试中，稳定性暂时无法保证。官方 CI/Release 只产出 Windows、Linux 与 Android，macOS 应用需从源码自行构建（见「打包发布」）。

## 它能做什么

Voicing 把手机的语音输入法变成电脑的"嘴"——你在手机上说话，文字直接出现在电脑光标处

- **扫码配对连接** — 首次扫描 PC 端二维码即可保存设备；之后每扫一台新 PC 都会追加到已配对列表，不会覆盖之前的设备
- **多台 PC 同时在线** — 同一 WiFi 下可以配对多台电脑并同时保持连接：每台设备都有独立的 WebSocket、心跳、重连退避与候选竞速
- **设备选择与改名** — 打开「更多功能操作 → 设备选择」，点按设备切换发送目标，绿色对勾标记当前电脑。长按任意设备可编辑它在本机的显示名。
- **跨网络秒级重连** — 每个保存的地址都会记录它在哪个手机网络成功过（schema v2 地址簿），按当前网络自适应排序并**并行竞速**拨号；同一台电脑在家/公司等多个网络各扫码一次后，回到任一网络约 1~2 秒自动连回，无需重扫
- **无广播依赖** — 手机端启动后直接尝试已保存设备的 IP 池，不再依赖 UDP 广播发现
- **PC 端运行时刷新网络地址** — 电脑切换到新局域网后，QR 码和 WebSocket 监听会自动刷新，无需重启桌面端
- **实时二维码** — 只展示实际监听成功的地址。网络不可用时显示等待提示，恢复后自动换回二维码。
- **物理网卡优先 + Tailscale 兜底** — 双端优先走真实 WiFi/LAN；PC 端另外把 Tailscale 地址写进 QR 作为兜底，手机侧对该地址走 VPN 隧道，因此即使 Android 禁止 socket 绕过 VPN 也仍然连得上
- **语音自动发送** — 说完话文字自动打过去，不需要手动操作
- **自动 Enter** — 默认关闭。两端升级到 2.11.0 后，手机等待语音停顿和所有分段确认完成，才通知电脑按一次回车。
- **手动发送也行** — 按回车手动发送，适合需要编辑的场景
- **撤回支持** — 发错了？一键撤回上次输入
- **断线自动恢复** — 手机息屏再亮屏，优先保持已连接显示并快速恢复
- **Linux 桌面端（测试版）** — 支持 Ubuntu 22.04 及以上版本的 GNOME X11，托盘使用系统原生菜单。
- **跨平台** — 桌面端代码支持 Windows / macOS / Linux，手机端为 Android；官方产物覆盖 Windows、Linux 与 Android，macOS 需从源码构建
- **安装** — Linux DEB 声明了桌面集成依赖。各安装包的实际大小和校验值见对应发布页。

## 快速开始

### 1. 下载

从 [发布列表](https://github.com/kevinlasnh/Voicing/releases) 选择对应平台的安装包。

| 平台 | 文件 | 要求 |
|------|------|------|
| Windows | `voicing-windows-x64.exe` | Windows 10/11 x64，仅推送标签的完整发布提供 |
| Linux | `voicing-linux-amd64.deb` 或 `voicing-linux-x86_64` | Ubuntu 22.04+ GNOME X11，需 `xclip` |
| Android | `voicing.apk` | Android 5.0+ |

Release 里同时提供 `SHA256SUMS.txt`，下载后可先校验 SHA-256 摘要再安装或运行。tag 发布固定产出上面 4 个构建产物（APK、Windows EXE、Linux DEB 与 Linux 独立二进制）加 `SHA256SUMS.txt`。

> **macOS**：官方不再产出 DMG（macOS CI job 已删除）。桌面端代码仍然保留——按「打包发布」里的命令从源码构建 `.app` 后本地运行。

### 2. 连接

```
电脑与手机连接同一可信网络 → 电脑托盘「显示 QR 码」→ 手机「更多功能操作 → 扫码连接」
```

- **Windows**：运行 `voicing-windows-x64.exe`，开启"移动热点"
- **macOS**：按「打包发布」从源码构建 `.app`，再开启"互联网共享"或连接同一局域网
- **Linux** — 安装 DEB，或为独立二进制添加执行权限。Wayland 会话下程序会在启动时提示并退出，请在登录界面选择 Ubuntu on Xorg。

顶部显示连接与同步状态。输入区下方会提示文字将发往哪台电脑。

每台电脑分别扫码一次。新增电脑会成为当前发送目标，其他连接继续保留。重扫同一 `device_id` 会合并地址历史并保留本机备注。请在可信网络中使用，配对码用于识别目标，WebSocket 传输未加密。

### 3. 使用

1. 电脑上把光标点到要输入的位置
2. 手机上切换到语音输入法，开始说话
3. 文字自动出现在电脑上

Linux 向当前焦点窗口发送 Ctrl+V。许多终端使用 Ctrl+Shift+V，Voicing 不自动切换粘贴快捷键。

> **推荐搭配**：[豆包输入法](https://shurufa.doubao.com/) + [大疆 Mic Mini](https://www.dji.com/cn/mic-mini) + [DJI Mic 系列手机接收器](https://store.dji.com/cn/product/dji-mic-series-mobile-receiver?vid=200571) —— 语音识别准确，领夹麦克风直连手机，体验最佳

## 功能一览

### 手机端

- 语音输入完成后自动发送到电脑
- 按回车手动发送
- 「自动 Enter」关闭时显示红叉，开启时显示绿色对勾。搭配新版桌面端，如果发送失败或未收到确认，手机保留草稿并停止追加回车。请先核对电脑上的内容再重发。
- "撤回上次输入"恢复刚才的文本
- "刷新连接"手动重连
- 两列圆角菜单保留 8 dp 间距。冷灰蓝表面带边缘高光和背景虚化。横屏或键盘弹出时，两列可独立滚动。
- "扫码连接"（更多功能操作）把扫描到的 PC 追加到已配对列表；同一台 PC 重扫只合并地址历史
- 点按设备切换目标后菜单保持展开，长名称会缓慢左右往返滚动。长按设备，输入名称后点「保存」。清空再保存可恢复电脑原名。要解绑，请点编辑框右上角的垃圾桶并确认。

### 电脑端

托盘图标菜单（Windows 右键 / macOS 左键 / Linux 左键或右键）：

| 菜单项 | 功能 |
|--------|------|
| 显示 QR 码 | 展示当前电脑的 Voicing 配对二维码 |
| 同步输入 | 开关是否接收手机文字 |
| 开机自启 | 通过系统机制登录后自动启动：Windows Run 注册表、macOS LaunchAgent、Linux GNOME autostart `.desktop` |
| 打开日志 | 用默认编辑器打开当天日志，文件不可用时打开日志目录 |
| 退出应用 | 关闭程序 |

托盘图标会随状态变化。
- 等待手机连接时，图标亮暗各持续 850 毫秒，暗帧保留轮廓。
- 有设备在线时保持常亮。连接数变化后等待 350 毫秒再切换，过滤短暂探测和瞬断。
- 暂停同步时立即变灰并停止闪烁。修改开机自启后，菜单会按系统实际保存的状态更新勾选。

## 工作原理

1. 电脑端二维码包含 `device_id/ip/ips/port/name/os`。其中的地址来自当前监听成功的 IPv4 列表。
2. 手机扫描二维码后做 WebSocket（端口 9527）连通性 probe，成功后把这台 PC 追加到已配对设备列表（同一 `device_id` 重扫会合并记录，不产生重复项）
3. 手机端为每台已配对 PC 持久化多个候选 IP，热点和不同局域网地址都会保留，并记录每个地址在哪个网络成功过；已配对设备与当前发送目标按 schema v3 存储（`saved_servers` 列表加 `active_device_key`），旧单设备数据自动迁移，同时继续写一份单设备记录供降级兼容；同一 `device_id` 重新扫码会同时合并候选池与网络历史，不覆盖旧地址
4. 全部已配对 PC 并发建链：每台都有独立心跳、重连退避和候选竞速，因此同一 WiFi 下可以有多台电脑同时在线
5. 后续启动或手动刷新时，手机按当前网络给候选地址打分排序，并对最优的几个候选并行竞速（120ms 错峰、首个握手成功即胜出），不再依赖 UDP 广播发现
6. 桌面端按地址增减监听并重试绑定失败的地址，其他网卡上的健康连接继续保留。
7. QR payload 避免发布绑定失败的地址；macOS 网卡命名按保守策略处理，不再假设 `en0` 一定是 WiFi
8. PC 端把局域网地址排在首位，并把 Tailscale 地址（经 `tailscale` CLI 读取）作为兜底候选一起写入 QR 且一并监听；Android 端对局域网目标按优先级绑定 WiFi Network（物理 WiFi → capability 受 VPN 影响的 WiFi → 继承 WiFi transport 的 VPN 网络），对 Tailscale CGNAT 段目标则走系统默认网络即 VPN 隧道
9. 文本、语音增量和自动回车仅发往当前电脑。探测和正式建链分别校验已配对设备的身份。
10. 桌面端串行执行各客户端的粘贴和回车。只有剪贴板仍是本次写入的内容才恢复原文本，暂停同步会取消尚未执行的旧输入。
11. 新版通过可选的 `request_id` 与 `applied` 关联每次发送和执行结果，旧端仍按单条连接内的回执顺序处理。只有当前目标对未修改草稿的确认才能清空该草稿。

## 开发

### 环境准备

```bash
git clone https://github.com/kevinlasnh/Voicing.git
cd Voicing

# 桌面端（Windows / macOS / Linux）
cd pc
pip install -r requirements.txt
python voice_coding.py --dev

# Android 端
cd ../android/voice_coding
flutter pub get
flutter run
```

### 项目结构

```
Voicing/
├── pc/                          # 桌面端 (Python + PyQt5)
│   ├── voice_coding.py          # 入口、装配与兼容导出层
│   ├── network_interfaces.py    # 网卡发现/过滤、地址快照缓存
│   ├── voicing_server.py        # WebSocket 监听池和状态广播
│   ├── client_registry.py       # 连接诊断
│   ├── voicing_messages.py      # 消息校验、输入队列与回执
│   ├── assets/config.yaml       # 桌面端运行参数
│   ├── tray_ui.py               # 托盘图标与菜单（Linux 原生 QMenu）
│   ├── qr_dialog.py             # QR 弹窗与扫码成功遮罩
│   ├── voicing_tuning.py        # 全部可调参数与 VOICING_* 覆盖
│   ├── voicing_state.py         # 跨线程共享状态与 Qt 信号桥
│   ├── device_identity.py       # PC device_id / name / os 持久化
│   ├── platform_utils.py        # 平台检测与通用工具
│   ├── platform_keyboard.py     # 键盘模拟抽象
│   ├── platform_autostart.py    # 开机自启抽象
│   ├── platform_instance.py     # 单实例检测抽象
│   ├── voicing_protocol.py      # 协议常量
│   ├── network_recovery.py      # 网络恢复策略辅助
│   └── requirements.txt         # Python 依赖
├── android/voice_coding/        # Android 端 (Flutter)
│   ├── lib/
│   │   ├── main.dart            # UI 层（含「更多功能操作」与设备选择二级菜单）
│   │   ├── app_settings.dart    # 读取与校验移动端配置
│   │   ├── manual_server_dialog.dart # 手动地址输入
│   │   ├── menu_cell.dart       # 两列菜单共用单元格
│   │   ├── glass_surface.dart   # 表面高光与反射
│   │   ├── device_name_dialog.dart # 本机设备名编辑
│   │   ├── device_directory.dart # 设备身份、顺序与排队存储
│   │   ├── device_link.dart     # 单设备会话与握手校验
│   │   ├── pairing.dart         # 配对码解析与校验
│   │   ├── qr_scanner.dart      # 相机与扫码反馈
│   │   ├── text_delivery.dart   # 草稿、语音与回执
│   │   ├── voicing_connection_controller.dart  # 连接状态机
│   │   ├── voicing_protocol.dart               # 协议常量
│   │   ├── saved_server.dart    # 已配对 PC 持久化（schema v3 设备列表、v2 地址簿）
│   │   ├── server_address_book.dart # 跨网络地址历史与评分排序
│   │   ├── network_profile.dart # 手机网络画像（接口/子网）
│   │   ├── connection_race.dart # Happy Eyeballs 并行竞速拨号
│   │   ├── connection_tuning.dart # 连接层可调参数
│   │   ├── voicing_websocket.dart # Android WiFi-bound WebSocket / Dart fallback
│   │   ├── app_theme.dart       # 主题与设计 token
│   │   └── app_logger.dart      # 日志封装
│   ├── assets/config.yaml       # 语音、扫码与日志参数
│   ├── android/app/src/main/kotlin/com/voicecoding/app/ # Activity、原生连接与网络快照
│   ├── tool/verify_apk.py       # 成品版本、配置与图标字形检查
│   └── pubspec.yaml             # Flutter 依赖与应用版本
├── protocol/                    # 双端共享协议契约
│   └── voicing_protocol_contract.json
├── .github/workflows/
│   └── release.yml              # 自动构建发布
├── CHANGELOG.md
├── CONTRIBUTING.md
└── LICENSE
```

### 打包发布

将 `pubspec.yaml` 与 `APP_VERSION` 升到同一版本，在 `CHANGELOG.md` 添加同版本双语说明，推送到 `main` 后运行以下命令。

```bash
gh workflow run release.yml --ref main --repo kevinlasnh/Voicing
```

手动触发会自动给构建提交创建 `vX.Y.Z` 标签并发布 `voicing.apk`、`voicing-linux-amd64.deb`、`voicing-linux-x86_64` 和 `SHA256SUMS.txt`。Android 构建会检查成品版本号、运行配置与页面所用图标字形。仅推送标签触发的完整发布额外提供 Windows EXE。

本地调试用：

```bash
# Windows
cd pc && pyinstaller --onefile --windowed --name=Voicing --icon=assets/icon.ico --add-data "assets;assets" voice_coding.py

# macOS（生成 .app bundle，仅限源码自行构建，官方 CI/Release 不再产出）
cd pc && pyinstaller --windowed --name=Voicing --icon=assets/icon.icns --add-data "assets:assets" voice_coding.py

# Linux
cd pc && pyinstaller --onefile --name=Voicing --add-data "assets:assets" voice_coding.py

# Android
cd android/voice_coding && flutter build apk --release
```

注意：本地 Android release 构建需要兼容的 JDK 17/21，并配置正式签名；当前 GitHub Actions 发布环境固定使用 Java 17，正式 Release 也会强制校验签名 secrets。Android Gradle 仓库解析优先使用官方 `google()` / `mavenCentral()`，阿里云镜像仅作为 fallback。

## 常见问题

**手机无法连接电脑？**
1. 确认电脑和手机在同一个 WiFi 热点或局域网下
2. 检查电脑防火墙是否放行 TCP 9527
3. 首次使用或换电脑后，用电脑端"显示 QR 码"和手机端"扫码连接"配对一次（每次扫码都会把 PC 追加到已配对列表，不覆盖之前的设备）
4. 手机息屏恢复后会立即进入快速重连，通常无需手动刷新
5. 刚切换到新局域网后，PC 端会自动刷新 QR 码和监听地址；仍然不行就点手机端"刷新连接"，或重新扫描 PC 端二维码把新 IP 合并进候选池
6. 如果电脑端是 macOS，请确认已更新并重启到 v2.9.4 或更新版本，这些版本不再因为 `en0/en1` 网卡命名误判而优先发布错误地址

**同一 WiFi 下有多台电脑，怎么选择把文字发给哪一台？**
分别扫描每台电脑的二维码，在「更多功能操作 → 设备选择」里点选。首次添加默认显示电脑原名。比如长按 `Desktop`，改成「公司电脑」并保存。备注只在本机生效，电脑主机名、设备身份、当前连接和发送目标保持不变。

**本地 Flutter 打 APK 失败，提示 Java / Gradle 不兼容？**
本机如果默认使用 Java 25，`flutter build apk --release` 会失败。请安装 JDK 17/21，并在 `android/voice_coding/android/local.properties` 中设置 `org.gradle.java.home=...`；正式 release 走 GitHub Actions 的 Java 17 环境。

**文字打到了错误位置？**
发送前确保电脑光标在正确的输入框里

**Linux 下终端里粘不上？**
这是预期行为。Voicing 现在统一发送普通 Ctrl+V，而终端默认不把 Ctrl+V 当粘贴。终端内的粘贴请使用终端自身快捷键（例如 GNOME Terminal / Ghostty 的 Ctrl+Shift+V）。

**Linux 开机自启正常吗？**
在 GNOME X11 下使用 `$XDG_CONFIG_HOME/autostart/voicing.desktop`，默认路径是 `~/.config/autostart/voicing.desktop`。登录时会给托盘扩展最多 8 秒的启动时间，请确认桌面已启用托盘支持。

**日志在哪？**
打开托盘图标菜单 → "打开日志"
- Windows: `%APPDATA%\Voicing\logs\`
- macOS: `~/Library/Logs/Voicing/`
- Linux: `~/.local/share/Voicing/logs/`

## 贡献

欢迎提交 Issue 和 Pull Request，请看 [CONTRIBUTING.md](CONTRIBUTING.md)

## 许可证

[MIT License](LICENSE)
