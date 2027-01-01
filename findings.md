# 发现与决策

## 需求
- 用户要求全面检查当前仓库是在做什么，需要输出仓库用途、主要组成、运行方式和风险点。

## 研究发现
- 初始顶层结构显示仓库包含 `pc/`、`android/`、`protocol/` 三个主要目录，并有中英文 README、CHANGELOG、CONTRIBUTING、LICENSE。
- PC 端目录包含 Python 文件：`voice_coding.py`、`voicing_protocol.py`、`network_recovery.py`、`platform_*` 等。
- Android 端目录包含 `voice_coding` 工程。
- 协议目录包含 `voicing_protocol_contract.json`。
- README 明确项目定位：Voicing 将手机语音输入法输出实时发送到电脑光标处，面向和桌面 AI Agent 对话时减少打字。
- 当前版本号为 2.9.4；桌面端支持 Windows/macOS/Linux，手机端为 Android；README 明确 macOS 和 Linux 桌面端仍处内测。
- PC 端是 Python + PyQt5 托盘应用：后台启动 WebSocket server，托盘菜单提供显示 QR、同步输入、开机自启、打开日志、退出。
- Android 端是 Flutter 应用：扫码 PC QR 后做 WebSocket probe，保存 `device_id` 和候选 IP 池；启动、恢复前台、手动刷新时按保存的 IP 候选重连，不再依赖 UDP 自动发现。
- 双端协议由 `protocol/voicing_protocol_contract.json` 固化：WebSocket 端口 9527，历史 UDP discovery 端口 9530，消息类型包括 `text`、`ping`、`connected`、`ack`、`pong`、`sync_state`、`sync_disabled`。
- PC 端收到文本后通过剪贴板粘贴到当前光标处；`auto_enter` 为真时延迟后补发 Enter。
- Android 端有 shadow/commit 发送模式：语音输入组合结束后发送增量文本，静默窗口后 finalize；Auto Enter 通过空内容 commit 消息触发。
- Android 原生层使用 OkHttp，并尝试绑定物理且非 VPN 的 WiFi Network，同时通过 EventChannel 回传键盘高度。
- Release 流程由 GitHub Actions tag `v*` 触发，构建 Android APK、Windows EXE、macOS DMG、Linux binary，并生成 SHA256SUMS。
- 当前本地环境缺少 `python` 命令、Java、Flutter/Dart；`python3` 可用。
- `python3 -m py_compile` 对 PC 端主要 Python 文件通过。
- `python3 -m unittest discover -s pc/tests` 运行 29 个测试，其中 27 个通过，2 个因当前环境缺少 `PyQt5` 导致导入失败。
- `.gitignore` 当前忽略 `findings.md`、`progress.md`、`task_plan.md`、`CLAUDE.md`、`AGENTS.md`，这与本仓 AGENTS 中“PWF 可本地 Git 跟踪、远端 push 拦截”的策略存在不一致。
- 已根据仓库用途初始化根目录 `CLAUDE.md` 与 `AGENTS.md`；两份文件均 165 行，除第一行 H1 外正文通过 `diff` 校验一致。
- Ubuntu/Linux review：当前系统是 Ubuntu 24.04.4 LTS、GNOME、Wayland 会话；仓库文档要求 Ubuntu 22.04+ GNOME X11，代码也会在 Linux Wayland 下主动拒绝启动。
- 当前系统已安装 `Ubuntu on Xorg` 会话入口，因此可以通过登出后选择 Xorg 会话满足会话前提。
- 当前全局 Python 环境缺少 `PyQt5`、`websockets`、`pyautogui`、`pyperclip`、`qrcode`、`psutil`；`python3 pc/voice_coding.py --dev` 直接失败于 `ModuleNotFoundError: No module named 'PyQt5'`。
- 当前系统没有 `python3 -m pip` / `ensurepip`，但 `venv` 模块存在；若走源码开发，需要先补 pip/依赖安装路径。
- 当前系统缺少 Linux CI 中安装的 `libxcb-cursor0`；`libegl1`、`libdbus-1-3`、`libxkbcommon-x11-0` 已安装。
- 当前系统有 `ip`、`xdg-open`、`wl-copy`、`gnome-shell`、`gsettings`、`loginctl`；没有 `xclip` / `xsel`。在 X11 下 `pyperclip` 通常需要 `xclip` 或 `xsel`，否则剪贴板粘贴路径可能失败。
- 当前网络接口 `wlp0s20f3` 有私有 IPv4 `192.168.43.3/24` 和 broadcast，符合代码对 Linux 可广播私有 IPv4 的筛选前提。
- Linux 相关且不依赖 PyQt 导入 `voice_coding.py` 的单元测试通过：`test_platform_utils`、`test_platform_autostart`、`test_platform_keyboard`、`test_network_recovery`、`test_device_identity`、`test_protocol_contract` 共 27 个测试通过。
- 下次继续任务已明确为“Ubuntu 实机可用性修复”：先切到 `Ubuntu on Xorg`，再补系统依赖和 Python runtime，最后做 PC 启动与 Android 扫码端到端验证。
- 2026-06-17 环境复查：`python3-pip`、`python3-venv`、`python3-pyqt5`、`python3-psutil`、`python3-pil` 已安装；`python3 -m pip` 可用；`PyQt5` 已可导入。
- 2026-06-17 环境复查：当前 shell 仍是 `XDG_SESSION_TYPE=wayland`，`platform_utils.ensure_runtime_supported()` 仍会阻止 Linux 桌面端启动，需切换到 `Ubuntu on Xorg`。
- 2026-06-17 环境复查：系统包仍缺 `libxcb-cursor0`、`xclip`、`xsel`；`libegl1`、`libdbus-1-3`、`libxkbcommon-x11-0` 已安装。
- 2026-06-17 环境复查：当前 Python 环境能导入 `PyQt5`、`psutil`、`PIL`，但缺少 `websockets`、`pyautogui`、`pyperclip`、`qrcode`；`pyinstaller` 也未安装。
- 2026-06-17 环境复查：按 `pc/requirements.txt` 版本约束，apt 版本的 `Pillow 10.2.0`、`PyQt5 5.15.10`、`psutil 5.9.8` 低于项目要求的 `Pillow~=12.2.0`、`PyQt5~=5.15.11`、`psutil~=7.2.0`，建议用项目 venv 安装 `pc/requirements.txt`，不要依赖系统 Python 包。
- 2026-06-17 代码层面检查：若目标是让 Voicing 在当前 Linux/Wayland 桌面上运行，主要改动集中在 PC 端后端/平台适配层，不需要修改 Android Flutter 前端或双端协议；PC 端 PyQt 托盘/QR UI 理论上可继续复用。
- 2026-06-17 代码层面检查：当前 Linux 阻断来自 `pc/platform_utils.py::ensure_runtime_supported()` 对 Wayland 的硬拒绝，以及 `pc/voice_coding.py::type_text()` 依赖 `pyperclip.copy/paste` + `pc/platform_keyboard.py::paste_from_clipboard()/press_enter()` 的 `pyautogui` 全局按键模拟路径。
- 2026-06-17 代码层面检查：若移除 Wayland 启动门禁而不替换输入后端，WebSocket/QR/托盘可能启动，但“文字进入当前光标”和 Auto Enter 仍很可能失败；真正需要设计的是 Linux Wayland 文本注入后端，而不是手机端 UI。
- 2026-06-17 GNOME Wayland 方案调研：当前系统是 Ubuntu 24.04.4 LTS、GNOME Shell 46.0、`XDG_SESSION_TYPE=wayland`；`xdg-desktop-portal`、`xdg-desktop-portal-gnome`、`xdg-desktop-portal-gtk` 均在运行。
- 2026-06-17 GNOME Wayland 方案调研：本机 `org.freedesktop.portal.RemoteDesktop` 暴露 `AvailableDeviceTypes=7`、`version=2`，包含 `NotifyKeyboardKeycode`、`NotifyKeyboardKeysym` 和 `ConnectToEIS`；键盘设备类型 bitmask 为 `1`。
- 2026-06-17 GNOME Wayland 方案调研：XDG RemoteDesktop portal 官方文档说明键盘事件必须在 Start 后且获得 KEYBOARD 权限后调用；`ConnectToEIS` 可返回 EIS fd，建立 EIS 后 Notify* 事件不可混用。
- 2026-06-17 GNOME Wayland 方案调研：Ubuntu 24.04 仓库包含 `libei1 1.2.1-1` 和 `liboeffis1 1.2.1-1`；包说明称 libei 面向 Wayland emulated input，oeffis 用于 XDG RemoteDesktop portal D-Bus 通信。
- 2026-06-17 GNOME Wayland 方案调研：`wtype` 只适用于支持 `virtual-keyboard` Wayland 协议的 compositor；GNOME Mutter 相关 issue 与搜索结果显示 GNOME 不支持该协议，因此不适合作为当前系统主方案。
- 2026-06-17 GNOME Wayland 方案调研：`ydotool` 通过 Linux `/dev/uinput` 创建设备，理论上可在 GNOME Wayland 下模拟 Ctrl+V/Enter，实现效果接近 Windows，但需要 `ydotoold` 和 `/dev/uinput` 权限/服务配置，安全边界更粗。
- 2026-06-17 推荐方向：长期/产品化优先使用 RemoteDesktop portal 的键盘权限来实现 GNOME Wayland 输入后端；快速本机可用可先实现 `wl-copy`/剪贴板 + `ydotool` 键盘事件 fallback。
- 2026-06-17 代码范围判断：改造应集中在 PC 端 `platform_keyboard.py`、`platform_utils.py`，并把 `voice_coding.py::type_text()` 里的剪贴板操作抽到平台输入后端；Android Flutter UI、协议 contract、QR/WebSocket 连接状态机无需先改。
- 2026-06-18 实现结果：已在 `pc/platform_keyboard.py` 落地 GNOME Wayland RemoteDesktop portal 键盘后端，Wayland 下粘贴与回车走 portal `NotifyKeyboardKeysym`，Windows/macOS/Linux X11 保持原有快捷键路径。
- 2026-06-18 实现结果：`pc/platform_utils.py` 的启动检查已改为能力检测；当前 GNOME Wayland 会话在 portal 键盘能力可用时可正常启动，不再被一刀切阻断。
- 2026-06-18 实现结果：`pc/voice_coding.py` 已把文本注入收口到平台键盘层，业务层不再直接操作 `pyperclip`。
- 2026-06-18 验证结果：`.venv/bin/python -m unittest discover -s pc/tests` 通过 63 项测试；`flutter analyze --no-fatal-infos --no-fatal-warnings` 与 `flutter test` 通过。
- 2026-06-18 验证结果：`timeout 5s .venv/bin/python pc/voice_coding.py --dev` 在当前 GNOME Wayland 会话下成功启动到 WebSocket 监听阶段，说明 Wayland 前置已具备可运行性。
- 2026-06-18 环境变更：已安装 `.venv`、`libxcb-cursor0`、`xclip`、`xsel`、Flutter 3.27.0 与 Android SDK command-line tools / platform-tools / android-35 / build-tools 35.0.0。

## 技术决策
| 决策 | 理由 |
|------|------|
| 先读 README/依赖/入口，再读核心代码 | 可以先建立项目边界，避免直接陷入实现细节 |
| 不安装缺失依赖 | 用户请求是仓库用途检查，不是环境修复；缺失依赖已作为验证限制记录 |
| `CLAUDE.md` 与 `AGENTS.md` 使用同一正文 | 满足仓库级跨工具同步约束，并让 Claude Code / Codex 读取到一致的项目规则 |
| 当前不安装依赖、不切换桌面会话 | 本次是 review；系统级安装和注销切换会话需要用户主动操作 |
| 将 Ubuntu 修复留作 Phase 8 pending | 用户要求下次再完成这些任务，当前只记录进度不做系统级改动 |

## 遇到的问题
| 问题 | 解决方案 |
|------|---------|
| 当前环境缺少 PyQt5 等 PC runtime 依赖，完整 PC 单元测试无法全部导入 | 记录失败原因；语法编译已通过，未做环境安装 |
| 当前环境缺少 Java、Flutter/Dart，无法本地执行 Android 测试和构建 | 记录环境限制；依据项目配置和 CI 工作流判断构建路径 |
| 当前 Ubuntu 会话是 Wayland | 切换到 `Ubuntu on Xorg`，否则 `ensure_runtime_supported()` 会主动报错 |
| 当前源码开发环境缺少 pip 和 PC runtime 依赖 | 安装 `python3-pip` 或创建可用 venv 后安装 `pc/requirements.txt` |
| 当前缺少 `xclip` / `xsel` | 在 X11 下补装其一，降低 `pyperclip` 剪贴板失败概率 |
| Android debug APK 构建缺 Android SDK | 已补 SDK；用户确认本次未改 Android native/Gradle，无需继续 APK 构建，因此中止构建并还原工具造成的 lock/权限变化 |

## 资源
- 本地仓库：`/home/kevinlasnh/Projects/Voicing`

## 视觉/浏览器发现
- 未使用视觉或浏览器工具。

---
*每执行2次查看/浏览器/搜索操作后更新此文件*
*防止视觉信息丢失*

## 2026-07-21 冷启动 terminal 首次粘贴误判待验证现象

- 用户现场现象：GNOME Wayland 登录/开机后的首次手机语音文本，如果此前没有在 terminal 手动执行过 Ctrl+Shift+V，会被 Voicing 按 Ctrl+V 路径发送；同一会话后续第二、第三次仍持续误判。
- 用户观察到的恢复条件：先在 terminal 手动执行一次 Ctrl+Shift+V 并粘贴任意文本后，再使用 Voicing 时可正确走 terminal 粘贴行为。
- 当前仅把上述内容视为待验证现场证据；需要分别排查 AT-SPI 可访问性就绪、焦点/active fallback、500ms 投票、terminal cache、RemoteDesktop portal modifier 状态及剪贴板首次 owner 建立等机制。

## 2026-06-18 GNOME Wayland 托盘改造与 portal 输入修复

- 决策：Linux 托盘改用系统原生 `QMenu`，自定义 Fluent 菜单仅 Windows/macOS 保留。原因：自定义 `Qt.Popup` 菜单在 GNOME/Wayland 下有定位（GNOME 顶栏方向与 Windows 底部任务栏相反）、半透明+`QGraphicsDropShadowEffect` 黑块、Esc 失焦、`QSystemTrayIcon.geometry()` 无效等一堆问题；上次 `c2bcf71` 同时设 `setContextMenu` + Context 触发自定义菜单导致右键弹两个菜单。改原生菜单后这些问题随架构切换自动消失。
- 关键：Linux 右键（Context）必须交给 `setContextMenu`/宿主，不能在 `activated` 里再 `_popup_native_menu()`，否则双菜单叠加；左键/双击才手动 `native_menu.popup(QCursor.pos())`。
- Linux SNI/AppIndicator 宿主每次 `setIcon` 都可能重建图标 → 已连接后图标每 200ms 抖动。修法：`update_icon` 记录 `_current_icon_key`，状态未变跳过 `setIcon`。
- Wayland 禁止客户端自由定位顶层窗口，`move(-10000,-10000)+show()+hide()` 预热会让窗口短暂可见闪在左上角。Linux 改为 `ensurePolished()` + `layout().activate()`，不 `show()`。
- PyQt5 D-Bus uint32 序列化：Python `int` 默认序列化成 `'i'`；XDG portal 多个字段要 `'u'`。强制 uint32：`QDBusArgument.add(value, QMetaType.UInt)`。顶层参数用裸 `QDBusArgument`；`a{sv}` map 值用 `QVariant(QDBusArgument)`。已对 live GNOME portal 验证：`SelectDevices.types` 与 `NotifyKeyboardKeysym.state` 用此法通过；keysym 保持普通 int（本机 portal 内省期望 `(oa{sv}iu)`，而非 spec 的 `(oa{sv}uu)`）。
- GNOME RemoteDesktop portal **不能**持久授权：每次启动/重启必弹授权，无 `persist_mode`/预授权 API（GNOME issue #175）。这是 GNOME 安全设计，非 bug。当前"每次启动授权一次、退出自动失效"已是 portal 极限。
- 决策：保持 portal 默认。ydotool（绕开 portal，`/dev/uinput`）可在无弹窗一项上占优，但代价是系统级虚拟键盘权限降级 + 每用户都要配 + 不可分发；Voicing 是已发布应用，综合选 portal。ydotool 仅作可选 opt-in 留记，未实现。
- tvly SSL 根因不是 tvly 配置：`api.tavily.com` 直连可达，但 clash-verge 分流劫持到坏出口导致 SSL EOF。修法：`~/.bashrc` 加 `tvly()` 去掉代理变量直连。

## 2026-06-18 自定义菜单宽度特性 + QR 动画与 Wayland surface

- **Linux 托盘用系统原生 `QMenu`（上轮已切）**：对 `ModernMenuWidget` 的宽度/分隔条改动在 Linux 不可见；Linux 的分隔条来自 `_setup_native_context_menu` 的 `addSeparator()`，已删除。GNOME 原生 QMenu 宽度理论按文字自适应，但用户反馈仍"不自适应"，需复核具体表现。
- **PyQt5 顶层 Popup 窗口 adjustSize 宽度偏大**：实测 `ModernMenuWidget` `sizeHint=164`、`minimumSizeHint=164`、`minimumSize=0`，但 `adjustSize()` 给出 `200`（多约 36px，原因疑似 Qt 对顶层 Popup 窗口的调整逻辑）。修法：`show_at_position` 里 `adjustSize()` 后追加 `self.setFixedWidth(self.sizeHint().width())` 强制收紧，宽度随最长文字自适应。offscreen 实测收紧到 164。
- **QR 弹窗"下方第二个 QR"闪动根因（Wayland/Mutter）**：打开动画期间顶层窗口是大 `canvas_rect`（横跨托盘锚点→屏幕中心），动画 pixmap 的 QR 位于该旧缓冲**中部**（约 y400）。收尾 `_finish_open_animation` 要从 `canvas_rect` 切到 `end_rect`（原点从托盘→中心），若在**可见状态下** resize+move，Mutter 会把上一帧旧缓冲按**新原点**重显 → QR 出现在「中心 + y400 偏移」= 中心下方。修法：收尾先 `hide()` 解除 surface 映射（unmap），在不可见时完成 resize/move，再 `show()` 出最终容器画面——Mutter 只显示最终一帧。需注意：hide/show 抖动可能触发 `focusOutEvent` → `_maybe_close_on_focus_loss`；修法里收尾期间保持 `_animation_mode=True` 让该检查直接 return（`_animation_mode` 判断在 `_maybe_close_on_focus_loss` 开头）。
- **遗留**：第二版修法消除"下方第二个 QR"，但用户反馈 QR 到达中心时**自身闪动一次**（pixmap→container 切换那一帧，或 hide/show 引入的再显）。待定位：可能是 hide/show 本身的再显、或 pixmap（全对话框渲染）与最终 container 在中心位置不完全对齐导致的一帧跳变。
- **QR 闪动整体结论（重读 QRSuccessOverlay + QRCodeDialog 全生命周期后）**：两个闪动同根——"从右上角飞入"效果要求打开动画期顶层窗口是大 `canvas_rect`（横跨托盘→中心），收尾从 canvas 缩到 `end_rect`；而 Wayland/Mutter 上**任何收尾的 resize（可见→下方重影）或 hide/show remap（→自身闪动）都会闪**，二者是同一根问题的两面。根治只能从架构上消除收尾几何变化：窗口恒定 end_rect 尺寸，动画只做位置移动+内容缩放+淡入（A 方案，保留飞入）；或砍飞入改原地缩放淡入（B 方案，最稳）。待用户选。
- **GNOME 原生 QMenu 宽度偏大根因**：`actionGeometry` 显示每项占满整菜单宽（实测 `sizeHint=168` vs 最长文本"显示 QR 码"仅 84px），是默认 QMenu item 水平 padding（左勾选框位 + 右留白）过大。修法：stylesheet 仅收紧 item 内边距（`QMenu::item { padding: 6px 12px 6px 20px; }`），不改 QMenu 背景边框以保 GTK 原生外观；offscreen 实测 168→134。注：offscreen 用 Qt 默认 style，GNOME GTK 实际宽度不同，但收紧幅度应一致。

## 2026-06-19 QR 弹窗中心直接出现

- 用户选择 B 方案：不保留 QR 从托盘/右上角飞入。产品行为改为点击「显示 QR 码」后，QR 弹窗直接出现在屏幕中心。
- 实现决策：`QRCodeDialog` 不再使用跨锚点和中心的大 `canvas_rect`，也不再在打开/关闭时做 widget 快照缩放动画。这样从根上避开 Wayland/Mutter 对可见 resize、hide/show remap、旧 buffer 重显的处理差异。
- 代码清理：移除 QR 弹窗旧飞行动画相关状态和方法，包括 start rect、动画 pixmap、`contentRect` 属性、快照捕获、`_start_dialog_animation()` 与 `_finish_open_animation()`；保留 `QRSuccessOverlay` 的扫码成功对勾动画。
- 焦点边界：打开后短暂设置 `_ignore_focus_loss`，120ms 后通过 generation 校验解除，避免 Wayland show/activate 过程中的 focus-out 把刚出现的弹窗关闭；若弹窗已关闭或新一轮打开，旧 timer 不会影响当前状态。
- 验证：`py_compile`、`unittest discover -s pc/tests`（72 OK）、`git diff --check` 均通过。视觉闪动仍需用户在真实 GNOME Wayland 会话中手动确认。

## 2026-06-19 整体前端逻辑 Review

- **Android native WebSocket 发送失败不可被上层捕获**：`VoicingWebSocketSink.add()` 接口是 `void`，native 实现 `_NativeWifiWebSocketSink.add()` 内部 `unawaited(_idFuture.then(... MethodChannel.invokeMethod('sendWebSocketMessage') ...))`。Kotlin `sendWebSocketMessage` 在未连接时会 `result.error("not_connected", ...)`，`webSocket.send(message)` 也可能返回 `false`；但 Dart 上层 `sendText()`、`_sendPing()`、`_sendShadowIncrement()`、commit 发送周围的 `try/catch` 都只包住同步调用，捕不到这些异步失败。结果是 UI/controller 可能记录已发送、清空输入或继续保持连接状态，但 native 实际未发出消息。
- **PC 同步开关即时广播有跨 event loop 风险**：`ModernMenuWidget.toggle_sync()` 开新线程和新 asyncio loop 调 `broadcast_sync_state()`，而 `state.connected_clients` 里的 websockets 连接对象由 server 线程/loop 创建。对这些对象在另一个 loop 调 `client.send()` 在 websockets 12 下不是可靠模型，可能抛异常后被静默吞掉，导致手机端不会立即收到 `sync_state`。不过 PC 端处理文本时仍会返回 `sync_disabled`，心跳 pong 也会带 `sync_enabled`，所以这是即时状态同步风险，不是核心输入路径完全失效。
- **Android QR 替换设备确认的时序语义不严谨**：`_finishQrPairing()` 在连通性 probe 成功后先设置 `_qrPairingSucceeded=true` 并展示成功态，再等待 `_qrSuccessHoldDelay` 后调用 `_confirmScannedServer()`。若扫到不同 `device_id` 且用户取消替换，会出现“先成功、再取消”的体验。数据不会被保存，属于 UX/状态语义问题；更严谨的流程是先确认替换，再展示最终成功态。
- **菜单宽度/居中检查结论**：Linux 当前走原生 `QMenu`，实际宽度约 110px；`QMenu::item { text-align: center; }` 不改变实际文字绘制位置。真正居中需要 `QWidgetAction` 或自绘项，会牺牲当前 Linux 托盘宿主兼容性，用户已决定暂不改。
- **验证状态**：PC 72 个单元测试通过；Android 22 个 Flutter tests 通过；Flutter analyze 仅报告既有 4 个 `withOpacity` info。当前 review 没有发现协议字段不一致或 QR-only reconnect 模型被破坏。

## 2026-06-19 整体前端 Review 问题修复决策

- **Android WebSocket 发送语义**：`VoicingWebSocketSink.add()` 改为 `Future<void>` 是必要的接口变化。原因是 native MethodChannel 发送本来就是异步边界，保持 `void` 会让 controller 的 `try/catch` 形成虚假保护，导致 UI 认为发送成功但 native 实际失败。Dart IO sink 虽然底层 `WebSocketSink.add()` 仍是同步 API，也用 `async` 包成同一接口，保持上层发送路径一致。
- **发送后状态更新顺序**：`sendText()`、shadow increment、commit auto-enter 必须在 `await sink.add()` 成功后再记录历史、推进 `_lastSentLength` 或清空输入。发送失败时保留输入并断开/重连，比“清空但未到达 PC”更符合用户可恢复性。
- **PC 同步广播 event loop**：`websockets` 连接对象由 server loop 创建，托盘 UI 线程切换同步状态时应使用 `asyncio.run_coroutine_threadsafe()` 投递回 `state.server_loop`。新建 event loop 后直接 `client.send()` 属于跨 loop 操作，不能作为即时状态同步实现。
- **QR 替换确认时序**：扫码 probe 成功不等于用户已接受替换已保存设备。对不同 `device_id` 的替换，应先确认，再展示最终成功态和保存重连；取消时应直接退出扫码锁定态，不展示“成功后取消”的矛盾状态。
- **验证边界**：本轮只做源码与单元/静态验证，按用户要求未编译 APK 或 deb。

## 2026-06-19 Linux terminal 输入失效调查

- **根因判断**：当前 GNOME Wayland portal 后端固定发送 `Ctrl+V`（`KEYSYM_CTRL_L + KEYSYM_V`）。普通 GTK/浏览器输入框会把 `Ctrl+V` 解释为粘贴；GNOME Terminal 默认粘贴快捷键是 `Ctrl+Shift+V`，所以终端里不触发粘贴。这与用户现象“普通输入框生效，terminal 不生效”一致。
- **本机证据**：`/usr/share/glib-2.0/schemas/org.gnome.Terminal.gschema.xml` 中 `org.gnome.Terminal.Legacy.Keybindings paste` 默认值为 `<Control><Shift>v`；`gsettings list-recursively` 也显示 `org.gnome.Terminal.Legacy.Keybindings paste '<Control><Shift>v'`。
- **联网证据**：GNOME Terminal 官方帮助页 `help.gnome.org/gnome-terminal/adv-keyboard-shortcuts.html` 记录 Edit/Paste 默认是 `Shift + Ctrl + V`；XDG RemoteDesktop portal 官方文档说明 `NotifyKeyboardKeysym` 只是发送键盘事件，不提供“粘贴文本到焦点应用”的高级 API。
- **窗口识别限制**：尝试调用 GNOME Shell `org.gnome.Shell.Introspect.GetWindows` / `GetRunningApplications` 返回 `AccessDenied: GetWindows is not allowed`。联网结果也说明普通进程不能直接访问该私有窗口 introspection，除非 unsafe mode/扩展/patch。因此不能把“自动检测当前焦点是不是 terminal”作为默认产品方案。
- **AT-SPI 探测**：本机 `gi.repository.Atspi` 可用，能列出应用并看到 `ghostty`，但当前焦点状态可能落在 `gnome-shell` window，不能作为无需授权且稳定的 terminal 检测依据。它可以作为后续增强/heuristic，但不应作为唯一修复。
- **wl-clipboard 探测**：`wl-copy --primary` 与 `wl-paste --primary` 在本机可用。`Shift+Insert` 在 Linux/终端生态中常用于粘贴 PRIMARY 或 CLIPBOARD，行为跨应用不完全一致；如果同时写 CLIPBOARD 和 PRIMARY，可作为 terminal 兼容 fallback，但相比直接按 terminal 配置发送 `Ctrl+Shift+V` 更像广义兼容策略。
- **推荐修复路径**：第一版优先在 Linux Wayland portal 后端增加“terminal 粘贴快捷键”能力：默认仍保留普通 `Ctrl+V`，但提供可切换策略或 heuristic；若要立即解决用户当前 terminal，最小改动是把 Wayland portal 粘贴序列改为 `Ctrl+Shift+V` 或增加一个 terminal 模式。更稳的产品化方案是：写剪贴板时同时写 CLIPBOARD/PRIMARY，然后在 portal 后端支持三种 paste strategy：`ctrl-v`、`ctrl-shift-v`、`shift-insert`，由配置/菜单/环境变量选择，后续再加 AT-SPI heuristic 自动选择。

## 2026-06-19 GNOME Wayland Terminal 粘贴模式实现发现

- **实现选择**：默认使用 Auto 模式，不强行把所有 Wayland 粘贴改成 `Ctrl+Shift+V`。理由：普通输入框仍以 `Ctrl+V` 最稳；只有检测到 terminal 时才切到 `Ctrl+Shift+V`。
- **手动兜底**：Auto 检测不是 100% 稳定，因此托盘新增可见“粘贴模式”项：自动粘贴 / 普通粘贴 / 终端粘贴 / 兼容粘贴。用户可在 Auto 未识别 terminal 时手动切到终端模式。
- **AT-SPI 运行环境**：项目 venv 缺少 `gi`，但系统 `/usr/bin/python3` 有 `gi.repository.Atspi`。检测器先尝试当前进程，失败后以 `/usr/bin/python3 -c` 执行只读查询；若失败或超时，回退普通 `Ctrl+V`。
- **焦点兜底**：GNOME Wayland 上当前 `FOCUSED` accessible 有时落到 `gnome-shell` window。实现中若 focused 对象不是 terminal，会继续扫描 `ACTIVE` 且 app/role 命中 terminal 的窗口，提升 Ghostty/GNOME terminal 等实际窗口识别概率。
- **PRIMARY 处理**：为了支持 `Shift+Insert` 兼容模式，Wayland 下会同时写 CLIPBOARD 和 PRIMARY。写入前尝试读取旧 PRIMARY，粘贴后尽量恢复；若读取失败则不恢复，避免阻断主粘贴路径。
- **实测结果**：用户在当前 Linux/GNOME Wayland 环境手动启动测试后确认，普通输入框和 terminal 均可自动输入；AT-SPI Auto 检测 + terminal `Ctrl+Shift+V` 路径在该环境下有效。

## 2026-06-19 最新 PC / Android 逻辑复查发现

- **PC 输入失败恢复**：`type_text_at_cursor()` 原先在剪贴板写入新文本后，如果 `paste_from_clipboard()` 或 `press_enter()` 抛异常，会跳过旧剪贴板/PRIMARY 恢复。修复为 `finally` 恢复，避免失败后污染用户剪贴板。
- **PC ACK 清空语义**：`handle_client()` 原先不区分 `type_text()` 是否真正注入成功，submit 文本失败后仍可能返回 `clear_input=true`。修复为 `type_text()` 返回 bool，只有成功注入时才让 Android 清空输入，失败时保留手机端文本便于重发。
- **Android native close 语义**：`_NativeWifiWebSocketSink.close()` 原先等待 `_idFuture`；如果 native 连接还没返回 id 或已经失败，重连/释放路径可能留下未处理 Future 错误。修复为 best-effort close，id 不可用时静默完成。

## 2026-06-19 v2.9.5 Release workflow 失败根因

- `v2.9.5` tag 已触发 release workflow，旧 run `27815558477` 中 Android APK、Windows EXE、macOS DMG 均构建成功，但 Linux job 在 `Run desktop validation` 阶段失败，导致最终 `Publish GitHub Release` 被跳过。
- Linux 失败根因不是打包脚本或 DEB 逻辑，而是 `python -m unittest discover -s tests` 在 GitHub `ubuntu-22.04` headless runner 中创建 `QApplication` 时尝试加载 Qt `xcb` 平台插件，因无图形会话 abort：`Could not load the Qt platform plugin "xcb"`。
- 修复决策：Linux release job 显式设置 `QT_QPA_PLATFORM=offscreen`，并在 `pc/tests/test_voice_coding_tray.py` 导入 PyQt 前设置同样默认值。该改动仅影响 CI/headless 测试环境，不改变用户机器上发布应用的运行平台选择。
- 发布策略：GitHub 上尚未创建 `v2.9.5` release，因此可把失败构建用过的 `v2.9.5` tag 移到修复提交后重新触发同版本 release workflow，避免为 CI 环境变量修复单独升版本。
- 最终结果：新 run `27815951469` 全部成功，GitHub Release `v2.9.5` 已发布，包含 Android APK、Linux DEB、Linux standalone binary、Windows EXE、macOS DMG 和 SHA256 校验文件。

## 2026-06-19 v2.9.5 Linux deb 运行时误报 portal 不可用

- 用户安装 `v2.9.5` 的 `voicing-linux-amd64.deb` 后，在 GNOME Wayland 启动时弹出“没有可用的 RemoteDesktop portal 键盘能力”。同一系统中 `/usr/bin/gdbus ... AvailableDeviceTypes` 返回 `(<uint32 7>,)`，portal 服务也在运行，说明 portal 本身正常。
- 本机复现 `/opt/voicing/voicing --dev`：打包版误报 portal 不可用；源码版和系统 `gdbus` 检测正常。根因是 PyInstaller frozen app 会把自身解包目录注入 `LD_LIBRARY_PATH`，外部系统命令 `gdbus` 被迫加载打包应用自带/不匹配的动态库后失败，而错误被 `has_remote_desktop_keyboard_portal()` 捕获为 false。
- 修复决策：新增 `system_subprocess_env()`，调用系统命令时恢复 `LD_LIBRARY_PATH_ORIG`，无原始值时在 frozen app 中移除 `LD_LIBRARY_PATH`。该环境清理用于 `gdbus` portal 探测、`wl-copy` / `wl-paste` Wayland 剪贴板，以及系统 Python AT-SPI helper，避免打包态后续输入路径继续受同一问题影响。
- 本机已用 `sudo -n apt-get remove -y voicing` 卸载错误的 `voicing 2.9.5` deb；未清理用户数据 `~/.local/share/Voicing`。
- 本地 frozen smoke test 结果：临时 PyInstaller 二进制在 GNOME Wayland 上能进入 WebSocket 监听阶段，不再失败于 portal 能力检查；`QT_QPA_PLATFORM=offscreen` 下的系统托盘不可用错误是无界面测试环境预期结果。
- `v2.9.6` 发布确认：GitHub Actions run `27817118952` 首次只有 macOS `Create DMG` 因 `hdiutil: create failed - Resource busy` 失败，failed-job rerun 后全部通过。Release 已发布，`voicing-linux-amd64.deb` 资产存在，GitHub 给出的 asset digest 为 `sha256:1e08c2bad8a068f74b776dee4f84d0eb27efff6376fb4d4b06bf69a4ea37558a`。

## 2026-06-19 公开文档同步 Linux 自动粘贴与自启边界

- 公开文档需要明确：Linux/GNOME Wayland 下日常推荐使用"自动粘贴"，它会在普通输入框使用 Ctrl+V，在 terminal 焦点使用 Ctrl+Shift+V；手动终端/兼容模式只是兜底。
- Linux 开机自启不是 Windows 注册表路径，而是 GNOME autostart `.desktop`；公开中文 README 原先"注册表方式"的泛化描述会误导 Linux 用户，已改为按系统机制分别说明。
- GNOME Wayland 的 RemoteDesktop 键盘授权无法静默永久保存，因此自启只保证程序登录后启动；输入前仍可能需要用户允许 GNOME 的授权提示。

## 2026-06-19 GNOME Wayland Auto 粘贴稳定性修复

- 用户反馈 terminal 内仍偶发执行 `Ctrl+V`，而不是 `Ctrl+Shift+V`。复查后确认问题不在 RemoteDesktop portal 发送键位，而在 Auto 模式每次粘贴前只做一次 AT-SPI 焦点判断；AT-SPI 查询偶发返回 `None` 时，旧逻辑会把未知状态当普通输入框处理。
- 本机复现：连续调用当前 AT-SPI 查询时，`_get_focused_accessible_info()` 可间歇返回 `None`，同一 terminal 焦点下 `is_current_focus_terminal()` 因第二次查询失败返回 `False`。将 helper timeout 从 `0.35s` 提高到 `0.8s` 后稳定性改善，但空缓存第一次判断仍可能遇到未知状态。
- 修复决策按用户要求以“稳定识别 terminal”为最高优先级：Auto 模式现在最多重试 3 次焦点检测；明确识别 terminal 时记入短期缓存；明确识别普通 app 时清缓存并走 `Ctrl+V`；如果焦点无法可靠确认，则走终端安全的 `Ctrl+Shift+V`，避免 terminal 内再次误发 `Ctrl+V`。
- 取舍：未知焦点改为 terminal-safe 可能让少数普通应用收到 `Ctrl+Shift+V`；公开文档已说明可手动切到“普通粘贴”。这个取舍优先避免 terminal 输入失败。
- 同步扩展 terminal app 名称集合（如 Black Box、Foot、Rio、Tabby、generic terminal/console 等），并保持主进程和系统 Python AT-SPI helper 的识别表一致。
- 验证：`py_compile` 通过；`pc.tests.test_platform_keyboard` 39 项通过；`unittest discover -s pc/tests` 97 项通过；`git diff --check` 通过；本机 GNOME Wayland terminal 焦点压力测试连续 12 次均解析为 terminal。

## 2026-06-19 v2.9.7 Release 发布结果

- `v2.9.7` tag 指向 commit `30854a1 Improve Linux terminal paste detection`，已推送并触发 GitHub Actions release workflow。
- GitHub Actions run `27824263798` 成功完成，URL：`https://github.com/kevinlasnh/Voicing/actions/runs/27824263798`。
- GitHub Release 已发布：`https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.7`。
- Release 资产已确认齐全：`voicing.apk`、`voicing-linux-amd64.deb`、`voicing-linux-x86_64`、`voicing-windows-x64.exe`、`voicing-macos-arm64.dmg`、`SHA256SUMS.txt`。

## 2026-06-19 Auto Enter 可靠性修复

- PC 端 commit 分支旧行为：收到 Android 空 commit 且 `auto_enter=true` 时直接调用 `press_enter()`，随后固定回 `clear_input=false`。如果 `press_enter()` 抛异常，WebSocket handler 会退出；如果成功，Android 也无法通过 ACK 判断 Enter 已经成功。
- Android 端 `_finalizeShadowInput(forceEnter: true)` 旧行为：只等待 WebSocket `sink.add()` 成功就立即 `_recordSentText()`、重置 shadow 状态并 `textController.clear()`，没有等待 PC ACK。因此 PC 没有按出 Enter 时，手机端仍可能清空输入，用户很难重试。
- 修复决策：PC 新增 `press_enter_after_settle()`，粘贴后等待 `0.35s` 再发送 Enter，并把成功/失败转换成 ACK：成功 `clear_input=true`，失败 `clear_input=false` 且记录错误。Android forceEnter commit 发出后不再本地清空，等待 PC ACK 走现有 `_handleMessage()` 清空。
- 取舍：Android forceEnter 成功后的输入框清空现在依赖 PC ACK；若连接异常或 PC Enter 失败，手机端保留文本，便于用户手动重发或排查。
- 验证：PC `py_compile` 通过；PC `unittest discover -s pc/tests` 99 项通过；Flutter analyze 退出码 0（仅既有 `withOpacity` info）；Flutter test 24 项通过；`git diff --check` 通过。

## 2026-06-19 Android 到 PC 发送核心链路最终审查

- 发送链路结论：Android `sendText()` 只在 connected 且 sync enabled 时发送；shadow increment 只推进 `_lastSentLength` 于 `sink.add()` 成功之后；native WiFi sink 等待 Kotlin `sendWebSocketMessage` 返回 true，发送失败会抛回 controller；PC WebSocket handler 只有注入成功才 ACK `clear_input=true`。
- Auto Enter 结论：submit 模式由 PC 在粘贴后按 Enter；shadow 模式由 Android 发送空 commit，PC Enter 成功后 ACK 清空，失败 ACK 保留输入。当前未发现“PC 未成功但手机误清空”的核心逻辑漏洞。
- 断线/重连结论：Dart controller 使用 connection generation 丢弃旧连接消息；native WebSocket failure/closed 会移除 controller 并触发 reconnect；旧连接的 onDone/onError 不会污染新连接。
- 协议结论：Android/Python/protocol contract 中 `text` message 的 `content`、`auto_enter`、`send_mode` 和 `ack.clear_input` 字段一致，无需改协议。
- 残余非阻断点：Android forceEnter commit 发送成功后会先记录 sent history，再等 PC ACK 清空；如果 PC ACK false 后用户重试，历史可能重复，但文本不会丢失，发送核心语义正确。

## 2026-06-19 GNOME Wayland Auto 粘贴普通窗口误判修复

- 用户反馈：自动粘贴模式下 terminal 可以粘贴，但普通窗口不能粘贴。根因是上一轮为稳定 terminal，将“AT-SPI 焦点完全无法确认且无近期 terminal 缓存”的情况也默认判为 `PasteMode.TERMINAL`，普通窗口在焦点检测短暂失败时会收到 `Ctrl+Shift+V`。
- 修复决策：Auto 模式只在明确 terminal 或近期 terminal 缓存仍有效时走 `Ctrl+Shift+V`；完全未知且没有近期 terminal 命中时回到普通 `Ctrl+V`，避免普通窗口被未知焦点误伤。
- AT-SPI fallback 需要返回 active 窗口本身，而不是只查找 active terminal。这样 GNOME Shell/desktop frame 等不可靠 focused accessible 出现时，如果真实 active 窗口是 Chrome/普通输入框，就能明确返回普通 app 信息并清空 terminal 缓存。
- 系统 Python AT-SPI helper 与主进程扫描逻辑必须保持一致：focused 不可靠时打印 active accessible 的信息，active 是 terminal 才由上层判为终端，否则普通 app 走 Ctrl+V。

## 2026-06-19 v2.9.8 Release 准备

- 发布内容包含两组未发布修复：Auto Enter ACK/清空语义修复，以及 GNOME Wayland Auto 粘贴普通窗口误判修复。
- 版本同步：PC `APP_VERSION` 升到 `2.9.8`；Android `pubspec.yaml` 升到 `2.9.8+9`；README 版本徽章和 tag 示例升到 `v2.9.8`。
- Flutter 3.27.0 在本地 analyze/test 前执行依赖解析时刷新了 `pubspec.lock` 中 8 个 SDK/test 相关传递依赖；该锁文件更新随发布提交保留，以匹配当前发布验证工具链。
- 发布结果：GitHub Actions run `27833313385` 成功；Release `v2.9.8` 已发布，包含 `voicing.apk`、`voicing-windows-x64.exe`、`voicing-macos-arm64.dmg`、`voicing-linux-amd64.deb`、`voicing-linux-x86_64` 和 `SHA256SUMS.txt`。

## 2026-06-20 本机 v2.9.8 deb 安装与 GNOME 自启确认

- 本机旧 `voicing 2.9.7` deb 包已通过 `sudo -n apt-get remove -y voicing` 卸载；未删除用户数据和日志。
- 用户从 GitHub 安装最新 deb 后，本机 `dpkg-query` 显示 `voicing 2.9.8 install ok installed`，GitHub latest release 也是 `v2.9.8`。
- 当前安装入口为 `/usr/bin/voicing -> /opt/voicing/voicing`，`/opt/voicing/voicing` 存在且可执行。
- GNOME 用户级自启文件存在：`~/.config/autostart/voicing.desktop`，内容包含 `Exec=/opt/voicing/voicing`、`TryExec=/opt/voicing/voicing`、`OnlyShowIn=GNOME;`、`X-GNOME-Autostart-enabled=true`。
- 当前桌面环境为 `XDG_CURRENT_DESKTOP=ubuntu:GNOME`、`DESKTOP_SESSION=ubuntu`、`XDG_SESSION_TYPE=wayland`，因此该自启文件会在 GNOME 登录后生效。GNOME Wayland RemoteDesktop 键盘授权仍可能需要用户在启动后允许。

## 2026-06-22 GNOME Wayland Auto 粘贴 AT-SPI 稳定性调研

- 本机原始 AT-SPI 采样显示：当前 Chrome 前台时，`FOCUSED` 连续 20 次返回 `gnome-shell/window`，真实窗口只能从 `ACTIVE` fallback 取得 Chrome。因此不能把 raw focused accessible 当作可靠焦点来源。
- 当前 `pc/platform_keyboard.py` 封装后的 `_get_focused_accessible_info()` 会在 focused 为 shell/desktop/空 app 时扫描 active 窗口；本机 Chrome 前台 20/20 次返回 Chrome 并判定 normal，Ghostty 前台 80/80 次返回 `ghostty/frame` 并判定 terminal。
- 现有 `_resolve_auto_paste_mode()` 是“一次明确结果立刻决策”：明确 terminal 立即返回 terminal；明确 normal 立即清 terminal cache 并返回 normal；只有 uncertain 才重试。这会让一次短暂旧窗口/错误窗口样本直接决定快捷键。
- 推荐改造方向：用 300-500ms 小时间窗口进行多次采样，按归一化类别投票，而不是按窗口标题投票。窗口标题会变化，例如 Ghostty title 中 spinner 字符每次不同。
- 推荐分类：`terminal`（role terminal 或 app_name 命中终端名单）、`normal`（app/role 明确且不是 shell/desktop/空值）、`uncertain`（None、gnome-shell、desktop frame/icon、空 app_name）。
- 推荐决策：terminal 达到最小置信票数且不低于 normal 时判 terminal；normal 达到最小置信票数且高于 terminal 时判 normal；票数打平或全 uncertain 时才使用 3 秒 terminal cache，否则默认 normal。这样避免 terminal cache 覆盖已经明确识别出的普通窗口。
- RemoteDesktop portal 官方能力只发送键盘事件，不提供“当前目标窗口/控件类型”接口；窗口类型判断仍必须来自 AT-SPI、桌面环境私有 API 或用户显式模式。GNOME Shell introspection 普通进程通常不可用，因此短期最现实方案是改进 AT-SPI 采样策略。
- 实现时发现 venv/packaged app 通常无法 in-process 导入 `gi`，会走 `/usr/bin/python3` helper。若每个样本都启动一次系统 Python，500ms 窗口通常只能拿到 1-2 个样本；因此最终实现必须让系统 Python helper 在单个子进程内部循环采样并输出 JSON list，才是真正的窗口内多样本投票。

## 2026-06-22 v2.9.9 Release 发布结果

- `v2.9.9` tag 指向 commit `d57313b Release v2.9.9 paste stability`，已推送并触发 GitHub Actions release workflow。
- GitHub Actions run `27927791710` 成功完成，URL：`https://github.com/kevinlasnh/Voicing/actions/runs/27927791710`。
- GitHub Release 已发布：`https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.9`。
- Release 资产已确认齐全：`voicing.apk`、`voicing-linux-amd64.deb`、`voicing-linux-x86_64`、`voicing-windows-x64.exe`、`voicing-macos-arm64.dmg`、`SHA256SUMS.txt`。
- Android 业务代码本次未更新；Android 侧只同步了 README 文档和 `pubspec.yaml` 版本元数据到 `2.9.9+10`。

## 2026-06-22 本机 v2.9.9 deb 安装状态

- 本机旧 `voicing 2.9.8` deb 包已通过 `sudo -n apt-get remove -y voicing` 卸载；卸载时先停止了旧的 `/opt/voicing/voicing` 进程，并删除旧的 GNOME 用户级自启文件。
- 记录进度前复核显示本机已经安装新版：`dpkg-query` 为 `voicing 2.9.9 install ok installed`，`/usr/bin/voicing` 可用，`/opt/voicing` 存在。
- 当前有新版 `/opt/voicing/voicing` 进程在运行，GNOME 用户级自启文件已恢复并指向 `/opt/voicing/voicing`。
- 用户数据和日志未被删除。

## 2026-07-21 冷启动 terminal 粘贴误判 Heavy Research 综合发现

- 当前源码没有 normal 判定的持久缓存：每次发送都会重新采样；只有 terminal-majority 会建立约 3 秒 terminal cache。后续持续 Ctrl+V 更可能是每轮重复得到稀疏 normal/uncertain，或故障位于 portal modifier/terminal 消费层。
- AUTO 投票会忽略 uncertain：1 个 normal 加 7 个 uncertain 仍返回 NORMAL，全 uncertain 且无 terminal cache 也返回 NORMAL。最多 8 个样本、40ms 间隔在快速扫描时约 280ms 即结束，500ms 只是上限。
- 首次 portal backend 会先完成 CreateSession/SelectDevices/Start，再执行 AUTO 焦点采样；首次授权或 GNOME Shell 接管焦点可能形成首发专属竞争窗口。
- in-process AT-SPI 返回 8 个 `None` 时不会尝试 system Python；system helper 的 import、超时、stderr、return code 和 JSON 错误又会静默折叠为空样本。打包 DEB 未声明 `python3-gi`/AT-SPI GIR 依赖，自启动也没有 readiness gate。
- 手动物理 Ctrl+Shift+V 不经过 Voicing listener，不能直接修改粘贴模式、terminal cache 或 portal session；它更可能间接改变焦点、AT-SPI accessible 状态或只是消耗了就绪时间，但当前证据无法确定真正刺激。
- 外部平台资料确认 AT-SPI cold readiness 涉及 accessibility bus、registry、应用注册、cache 和焦点事件；RemoteDesktop portal 只逐键发送事件，不提供目标控件类型，也没有官方要求先人工粘贴一次。
- 首选解决路线不是简单延长 500ms，也不是 unknown 全部改成 terminal，更不能先发 Ctrl+V 再补发 Ctrl+Shift+V。应先增加 attempt 级诊断，再把 AUTO 保留为 terminal/normal/unresolved 三态，在 unresolved 时做有界 readiness 重采样，并比较 portal Start 前后焦点。
- 关键未裁决点：失败时最终 sequence 究竟是 Ctrl+V，还是 Ctrl+Shift+V 已选择但 Shift 未生效。deployment plan 必须先采集 raw samples、helper 状态、最终 mode、portal press/release 序列和冷启动对照，不能把单一根因当成已确认事实。
- 用户已接受上述关键缺口。最终 deployment plan 将修复拆成互斥证据分支：日志确认 Ctrl+V 才改 classifier，确认 Ctrl+Shift+V 但 Shift 未生效才改 portal chord，确认 selection owner 失败才改 clipboard。
- AUTO 目标策略确定为三态：可靠 terminal、可靠 normal、unresolved。unresolved 在总预算内重采样，超时不发任何粘贴快捷键，并沿现有失败 ACK 保留 Android 端文本。
- 发布门槛确定为至少 10 次干净 GNOME 登录零误判，同时保护普通窗口、剪贴板恢复、modifier 释放和非 Wayland 平台行为。

## 2026-07-28 全仓逐文件审查：初始状态

- 仓库根目录为 `/home/kevinlasnh/Projects/Voicing`，不在 Second Brain 保护目录内。
- 当前 Git 分支为 `main`，启动时工作区干净并与 `origin/main` 同步；唯一 worktree 即当前主 worktree。
- PWF 三件套存在且已被历史任务持续维护；session catchup 未报告遗漏上下文。
- 根目录当前没有 `AGENTS.md` / `CLAUDE.md`，但历史进度曾记录创建过被 `.gitignore` 忽略的本地副本，说明这些文件未进入版本历史、后来已不在工作区。
- 本次“每一个文件”的审查边界为仓库工作树内所有实际文件（含隐藏和忽略文件），排除 Git 自身的 `.git/` 对象数据库；二进制文件检查类型、尺寸、摘要和可提取元数据，文本文件检查实际内容。

### 清单与顶层工作流

- 当前工作树共有 86 个实际文件，总大小约 2.21 MB；所有文件在会话开始时均已被 Git 跟踪。
- `.claude/settings.local.json` 是 Claude Code 本机权限白名单；`.claude/skills/pc-hot-restart/` 是 Windows PowerShell 热重启 Skill，但其文档示例仍硬编码旧路径 `C:\Zero\Doc\Cloud\GitHub\Voice-Coding`，脚本本身则能从 `$PSScriptRoot` 正确反推仓库根目录。
- `.github/workflows/release.yml` 由 `v*` tag 触发，固定 Flutter 3.27.0、Java 17、Python 3.12，先做 Android/PC 测试，再并行构建 APK、Windows EXE、macOS DMG、Linux standalone/DEB，最后生成 SHA256SUMS 并发布 GitHub Release；第三方 Actions 均使用 commit SHA 固定版本。
- `.gitignore` 已忽略根目录 `AGENTS.md` / `CLAUDE.md`、`.workflows/`、`.tmp/` 和常见构建产物；PWF 三件套未被忽略且当前已跟踪，符合当前全局策略。它尚未声明一般性的 `.claude/` / `.agents/` 隐藏目录规则，而 `.claude/` 当前已有被跟踪内容，需在仓库级 Agent Markdown 中明确其历史例外与同步边界。
- 中英文根 README 与 Android README 一致描述当前版本 `2.9.9`：Android 手机把语音/文本经 TCP 9527 WebSocket 发到 Python/PyQt5 桌面端，扫码保存同一 PC 的多 IP 候选并自动恢复；Linux GNOME Wayland 通过 RemoteDesktop portal 和终端感知粘贴模式输入。
- `CONTRIBUTING.md` 要求 Python 遵循 PEP 8、Dart 保持现有主题与 controller 分层；用户可见行为必须同步 CHANGELOG、根 README 和相关子目录文档；Android 原生层改动必须重新安装完整 APK 验证，不能只做 Flutter hot restart。

### CHANGELOG 当前架构演进（上半部分）

- 当前 `Unreleased` 为空；最新发布为 2.9.9（2026-06-22）。Agent 规则应把版本更新视为 PC `APP_VERSION`、Android `pubspec.yaml`、README 徽章/示例和 CHANGELOG 发布块的联动操作。
- 2.5.0 起双端协议常量从 UI/主程序中抽离，并新增 `protocol/voicing_protocol_contract.json` 及双端契约测试；协议修改必须三处同步。
- 2.6.x 引入 `send_mode=submit/shadow/commit`、`auto_enter` 与 `ack.clear_input`，核心不变量是：桌面注入/Enter 真正成功后才允许手机端清空文本。
- 2.7.x 建立 Windows/macOS/Linux 平台抽象、四平台 Release、SHA256 校验和第三方 Action SHA 固定；Android 原生 release signing 不允许静默退回 debug。
- 2.9.x 从 UDP discovery 迁移到 QR-only 保存设备与多 IP 候选恢复；PC 端运行时重绑监听地址，二维码优先发布实际绑定成功 IP；同一 `device_id` 重扫合并候选池，不同设备替换不得混合旧地址。
- 2.9.5—2.9.9 的 Linux 主路径为 GNOME Wayland RemoteDesktop portal + Wayland clipboard + AT-SPI 终端识别；历史版本说明存在策略迭代，仓库级规则应以当前源码、2.9.9 文档和测试为准，不复制已被后续版本推翻的旧行为。

### Android 工程配置与依赖

- Flutter 工程版本为 `2.9.9+10`，Dart SDK 约束 `^3.5.4`；直接依赖为 `web_socket_channel 2.4.5`、`shared_preferences`、`mobile_scanner` 和 `cupertino_icons`，锁文件固定了完整传递依赖与摘要。
- Android applicationId/namespace 为 `com.voicecoding.app`，min/target/compile SDK 跟随 Flutter，NDK 固定 `27.0.12077973`，AGP 8.7.0、Kotlin 1.9.22、Gradle wrapper 8.12、JVM target 1.8。
- Release 构建有显式签名门禁：若缺少 `key.properties`，只有传入 `-Pvoicing.allowDebugReleaseSigning=true` 才允许本地 release 测试；CI 则注入正式 keystore。
- Manifest 允许局域网明文 WebSocket，声明网络/WiFi/相机权限；主 Activity 使用 `singleTop`、`adjustNothing`，键盘高度由 native bridge 自行上报。相机是可选硬件，扫码插件注册文件由 Flutter 生成。
- Android Maven 仓库顺序为 `google()` / `mavenCentral()` / Flutter 官方存储优先，阿里云镜像仅 fallback；本地 Java 路径应写 `android/local.properties`，不得提交。
- Flutter/Android 子目录 `.gitignore` 包含生成产物、IDE、签名材料和 local.properties；Gradle wrapper 与 GeneratedPluginRegistrant 虽匹配子目录忽略规则，但已作为历史生成文件被 Git 跟踪，修改时应优先由 Flutter/Gradle 工具再生成，而非手工维护。
- 启动图、主题和 adaptive icon XML 均是标准 Flutter/Android 资源；亮色 splash 为白色、暗色 splash 随系统暗色背景，launcher adaptive background 为 `#1A1A2E`。

### Android 业务代码（基础模块与 UI 前半）

- `main.dart` 主要负责 Material 3 UI、菜单/动画、扫码视图、键盘 inset 布局与用户确认；网络/发送/持久化状态集中在 `VoicingConnectionController`，修改时应保持这一分层，避免把连接逻辑重新塞回 Widget。
- `AppTheme` 集中维护 4px 间距体系、颜色和文字样式；现有 UI 使用深色主题。界面改动应复用 token，避免新增散落 magic numbers/颜色。
- `SavedServer` schema v1 保存 device_id、主 IP、候选 IP、端口、名称、系统和最近连接时间；同设备重扫合并候选池并保持主 IP 优先，legacy 无 device_id 数据允许升级合并，持久化落在 SharedPreferences 的单一 JSON key。
- `VoicingProtocol` 保留 UDP discovery 常量/解析器用于兼容与契约，但当前公开流程是 QR-only；WebSocket 客户端消息为 text/ping，服务端消息为 connected/ack/pong/sync_state/sync_disabled，text 含 auto_enter 与 submit/shadow/commit。
- `VoicingWebSocketConnector` 在 Android 优先走 MethodChannel/EventChannel 的 native WiFi-bound WebSocket，非 Android 或关闭偏好时才走 Dart `IOWebSocketChannel`；native sink 的发送必须等待 Kotlin 返回 true，close 是 best-effort，连接 generation/pending event 由 id 映射隔离。
- UI 初始化时注册 lifecycle observer、controller listener、native IME inset EventChannel 和 QR scanner；菜单预绘用于规避首次绘制卡顿，扫码前先收键盘并等待 280ms，扫码器进入后还设 1 秒稳定窗口再锁定 QR。
- 手机端输入框 `TextInputAction.send` 直接调用 controller `sendText()`；“自动 Enter”只是 controller 状态开关，发送语义不能在 UI 层另行实现。

### Android 扫码与连接状态机（已读部分）

- QR UI 先校验 `type=voicing`、`v=1`，对非 Voicing、版本不兼容和损坏 payload 分别提示；相机权限/设备错误可退回手动 IP。二维码角点会从 capture 坐标映射到预览 cover 坐标，并以 CustomPainter 做待机、锁定、成功/失败动画。
- Controller 对每次扫码使用 `_qrPairingGeneration` 取消旧异步流程；按 QR 候选 IP 顺序逐个做 3 秒 WebSocket probe，收到 connected 后发送 `ping(source=qr_scan)`，只有收到 pong 才视为连通。
- 扫码成功后先确认是否替换不同 `device_id` 的现有设备；用户确认后才保存与重连。保存同设备时合并旧候选 IP，且新连接成功 IP 保持主地址优先。这个“probe → 用户确认 → save → force reconnect”顺序是防止错误替换和候选池污染的关键不变量。
- QR probe 与正式连接都优先 Android native WiFi-bound channel；subscription、timeout 和 probe channel 在 finally 中清理，generation 变化或退出扫码模式会终止旧结果回写。

### Android 正式连接、恢复与发送语义

- App 初始化只加载 Auto Enter 与 `saved_server`；没有保存设备时明确保持 disconnected，不启动 UDP 自动发现。保存设备后按 `candidateIps` 逐一以 2 秒超时连接，全部失败才进入 3/6/12…最多 30 秒退避。
- 每次连接递增 `_connectionGeneration`，旧 socket 的 message/error/done 回调必须先比对 generation；前台恢复使用 12 秒快速窗口、500ms 重试和 2 秒连接超时，并可暂时保持“已连接”显示，成功 connected 后结束恢复窗口。
- 心跳每 15 秒发 ping，30 秒无 pong/sync state 即判死；connected 消息会校验/补全保存设备身份、提升当前成功 IP 为主 IP并持久化，若服务端 device_id 与已保存身份冲突则拒绝更新元数据。
- 手动 submit 只在 connected 且 sync enabled 时发送；若当前文本已通过 shadow 增量完整发送，则手动提交会进入 finalize，避免重复发送内容。
- 语音 composing 结束时只发送相对 `_lastSentLength` 的 shadow 增量，发送成功后才推进长度；700ms 静默后 finalize。Auto Enter 关闭时本地记录并清空，开启时发送空 content 的 commit 并等待桌面 ACK 决定是否清空。
- 服务端 ACK 的 `clear_input=false` 会保留手机文本；字段缺失则为兼容旧服务端默认清空。发送或 ping 异常会进入统一断连/重连路径。最近发送历史最多 20 条，撤回按历史向前遍历。
- Controller `dispose()` 会取消所有 timers/listener、递增 generation 并关闭 channel；后续修改连接路径必须继续保持 timer、subscription、generation 和 native channel 的成对清理。

### Android native bridge 与测试边界

- `MainActivity.kt` 提供两个 EventChannel（network events、keyboard insets）和一个 MethodChannel（connect/send/close）。IME inset 通过 `WindowInsetsAnimationCompat` 逐帧换算为 dp，Flutter 主界面配合 `adjustNothing` 自行移动输入区。
- Native WebSocket 从 `ConnectivityManager.allNetworks` 中选择 `TRANSPORT_WIFI + NOT_VPN` 网络；若目标是 IPv4，会优先选择其 link subnet 能覆盖目标地址的 WiFi，否则取首个物理 WiFi fallback。OkHttp 同时绑定该 Network 的 socketFactory 和 DNS。
- Kotlin 侧用并发 map 持有 connection，事件切回 main thread；Flutter EventSink 尚未监听时先排队，close/failure 后移除连接、cancel socket、关闭 dispatcher 并清空 connection pool。修改 native 桥接必须完整安装 APK 验证，hot restart 不足以覆盖 Kotlin/Manifest/Gradle。
- Android 现有测试覆盖恢复策略、saved_server 序列化/迁移/同设备候选合并、共享协议契约、native WebSocket close 行为；没有直接覆盖 1164 行 controller 的扫码 probe、generation、shadow/commit/ACK 和候选轮询，也没有 Kotlin instrumentation/unit test，因此这些路径变更需要增加 Dart controller 测试并做真机端到端验证。
- `connection_recovery_policy_test.dart` 仍保留 UDP 命名与旧策略测试，说明兼容代码尚未清理；不要仅因当前 UI 为 QR-only 就删除 UDP contract/解析器或测试，除非明确做协议兼容性迁移。

### PC 平台基础层与输入入口

- PC 运行依赖固定到兼容小版本：Pillow 12.2、websockets 12、PyAutoGUI 0.9.54、pyperclip 1.11、PyInstaller 6.19、PyQt5 5.15.11、qrcode 8、psutil 7.2。macOS spec 构建无 Dock 图标的 `LSUIElement` app bundle，bundle id 为 `com.kevinlasnh.voicing`。
- `device_identity.py` 在平台数据目录的 `device.json` 维护 UUID hex device_id，采用 `.tmp` + replace 原子写入；设备名优先配置值再回退 hostname，`darwin` 对外协议名映射为 `macos`。
- `platform_autostart.py` 分别使用 Windows Run registry、macOS LaunchAgent、Linux GNOME autostart `.desktop`；源码模式启动命令是当前 Python + `voice_coding.py`，frozen 模式是可执行文件本身。
- 单实例：Windows 用 named mutex，macOS/Linux 用数据目录 `voicing.lock` + `fcntl.flock`；重复启动时显示原生/Qt 提示。
- `platform_utils.py` 统一平台数据/日志目录、默认热点地址、Wayland 判断和 RemoteDesktop portal 能力探测；frozen app 调用 `gdbus` 等系统工具时必须使用 `system_subprocess_env()` 清除 PyInstaller 污染的 `LD_LIBRARY_PATH`。
- PC 协议 builder 与 Android 常量一致，并额外负责 QR payload、connected/ack/sync 消息构造。`network_recovery.py` 仍保留 UDP 广播 payload 和接口变化辅助，属于兼容/测试代码。
- `platform_keyboard.py` 是所有文本注入的唯一平台层：Windows/macOS/X11 使用 pyautogui/原生 Enter，GNOME Wayland 使用 RemoteDesktop portal；`type_text_at_cursor()` 负责保存剪贴板与 PRIMARY、写入、粘贴、可选 Enter，并在 `finally` 中恢复。
- Wayland clipboard 优先 `wl-copy`/`wl-paste`，外部命令同样必须使用清理后的系统环境；粘贴模式为 Auto/Normal/Terminal/Compat，当前 AT-SPI 采样参数为 500ms 窗口、40ms 间隔、最多 8 样本，terminal fallback cache 为 3 秒。

### PC GNOME Wayland portal 与焦点判定

- `RemoteDesktopPortalKeyboardBackend` 以线程锁保护单例 session，依次执行 CreateSession → SelectDevices(KEYBOARD uint32) → Start；每个 portal request 通过唯一 handle_token 监听异步 Response，默认 60 秒超时。任何拒绝、超时或键盘事件错误都会抛错，键盘事件错误还会清空 session 以便下次重建。
- PyQt5 会把普通 Python int 序列化为 D-Bus `i`，portal 的 `types/state` 必须通过 `_dbus_uint()`/variant 强制为 `u`；这类 typed argument 不可简化回普通 int。
- Wayland 发送序列严格成对释放 modifier：Normal=`Ctrl down,V down,V up,Ctrl up`，Terminal 再包 Shift，Compat=`Shift+Insert`，Enter 单独 down/up。任何修改都必须验证 press/release 顺序和异常后的 modifier 释放风险。
- Auto 模式先取最多 8 个 AT-SPI 样本，terminal/normal 计票、uncertain 不计票；terminal 多则缓存并走 Ctrl+Shift+V，normal 多则清缓存并走 Ctrl+V，平票只在 3 秒内近期 terminal 命中时走 terminal，否则 normal。
- AT-SPI 优先当前 Python 进程的 `gi.repository.Atspi`，不可用时启动系统 Python；system helper 会在单个进程内批量采样，避免每个样本重复启动解释器。focused 为 shell/desktop/空 app 时会扫描 ACTIVE accessible fallback。
- 终端名单、焦点扫描逻辑和采样常量在主进程代码与内嵌 system-Python helper 中有重复实现；增删终端、修改 fallback 或采样策略时必须同步两份并扩展 `test_platform_keyboard.py`。
- Windows Enter 优先 Win32 `SendInput`，失败才回退 pyautogui；不要把普通平台输入路径与 Wayland portal session 混在一起。

### PC 主程序：网络发现与 WebSocket 输入入口

- `voice_coding.py` 当前 `APP_VERSION=2.9.9`，全局 `AppState` 用 `threading.Lock` 保护 connected clients、实际绑定 IP 与 server loop，并以 Qt signal 把 WebSocket 线程的 QR probe 成功事件送回 UI。
- 网络枚举优先 psutil，fallback 为 Windows PowerShell JSON、Linux `ip -j -4 addr`、macOS `ifconfig`；只接受 private、非 loopback/link-local/multicast、prefix 1—30 且非 VPN/虚拟网卡的 IPv4。
- 排序规则优先 Windows hotspot `192.168.137.*`，再按 Ethernet/WiFi/unknown 与平台 hotspot 前缀；macOS 不假设 `en0/en1` 的固定角色。接口快照每次刷新记录候选，QR 在 server 已启动后优先发布实际绑定成功 IP。
- `type_text()` 是 WebSocket handler 的 bool 语义适配层：sync 关闭或空文本直接 false，真正注入成功才 true；`press_enter_after_settle()` 独立用于空 commit。
- WebSocket 收到 text 时先检查 sync；submit 的 auto_enter 随粘贴执行，shadow 文本只注入不清手机输入，commit 只按 Enter。ACK `clear_input` 仅在 submit 注入成功或 commit Enter 成功时为 true，阻塞桌面注入始终通过 `asyncio.to_thread()` 脱离 event loop。

### PC server 生命周期与托盘/QR 前端（已读部分）

- QR scan probe 的 ping 会通过 Qt signal 触发桌面 QR 成功态；普通 ping 返回带当前 sync state 的 pong。非 JSON 消息仍作为 legacy plain text 输入处理，但不会回 ACK。
- sync 开关广播必须通过 `asyncio.run_coroutine_threadsafe()` 调度到 `state.server_loop`，不能从 Qt 线程直接 await/操作 WebSocket event loop。
- server 为每个物理候选 IP 分别创建 listener；全部绑定失败时清空 bound IP、每 2 秒重试；监听期间每 1 秒刷新接口集合，变化即关闭全部旧 listener 并按新地址重建。QR 只在 listener 存在时使用 bound hosts。
- Windows/macOS 自定义 Fluent menu 包含 QR、sync、paste mode、autostart、日志、退出；sync 切换同时更新图标、关闭菜单并广播状态，paste mode 按 Auto→Normal→Terminal→Compat 循环。
- 自定义 Popup 菜单宽度强制收紧到 sizeHint，并补偿阴影 margins 与平台展开方向；Windows 连续右键托盘图标有专门的关闭后重开处理。UI 布局与这些坐标补偿耦合，调整 margins/高度时要同步验证定位。
- QR dialog 固定 282×308、QR 230，直接居中出现而不做跨窗口飞入；payload 每 5 秒刷新，包含 device identity、实际监听 IP 池和端口。二维码 pixmap 按 payload 缓存，成功 overlay 与 close/focus generation 防止旧动画回写。

### PC 主程序收尾与共享协议

- QR 成功态播放一次后约 1150ms 直接关闭；成功/关闭期间忽略 focus-out，普通状态点击窗口外才关闭。Linux 预热 QR 时只 polish/layout，不 `show()`，避免 Wayland 左上角黑闪。
- Linux 托盘强制使用系统原生 `QMenu`：右键完全交给 `setContextMenu` 宿主，左键/双击手动 popup；Windows/macOS 才用自定义 Popup。两套菜单共用 `ModernMenuWidget` 的业务 action，并在显示前同步 sync/paste/autostart 状态。
- 托盘图标预生成 normal/dim/paused 三态并缓存，`_current_icon_key` 去重 `setIcon`；200ms timer 只切等待连接的亮暗状态，Linux SNI/AppIndicator 下不可恢复无条件 setIcon。
- 主入口顺序为 logging → runtime/portal 能力检查 → 初始网络接口刷新 → daemon WebSocket thread → Qt tray loop；生产模式先做单实例检查，`--dev` 明确跳过，适合本地热重启。
- 共享 protocol contract 固定 TCP 9527、历史 UDP 9530、QR v1/type voicing、text/ping 与 connected/ack/pong/sync_state/sync_disabled 的字段集合。任何字段增删都必须同步 JSON contract、Python builder/constants、Dart constants/parser 及两端契约测试。

### PC 测试覆盖（第一组）

- 单元测试通过临时目录验证 device_id 创建/复用/名称与 macOS 映射，自启 `.desktop` 写入/删除与路径空格转义，UDP legacy payload/interface change，以及平台命令 IP 解析。
- `test_voice_coding_server.py` 明确锁定核心 ACK 不变量：注入失败不清手机文本；commit Enter 成功才 clear，失败保留。修改 handler 或 ACK builder 时这些测试必须继续通过。
- 网络接口测试覆盖 Windows/Linux/macOS 解析、VPN/Tailscale/link-local//31//32 过滤、hotspot 排序、psutil 路径、运行时替换旧接口、QR bound hosts 优先但不隐藏 fresh candidate pool。
- 平台工具测试覆盖三平台数据目录、Wayland portal allow/block、AvailableDeviceTypes keyboard bit、gdbus uint 解析和 PyInstaller `LD_LIBRARY_PATH` 修复；修改打包态系统子进程环境时必须运行这一组。

### PC 键盘/Wayland 测试覆盖

- `test_platform_keyboard.py` 直接锁定 macOS/普通平台快捷键、Wayland portal dispatch、剪贴板与 PRIMARY 在成功/失败时恢复、Auto Enter 延迟、portal session 三步流程与 D-Bus uint 类型。
- 键序列测试覆盖 Normal/Terminal/Compat/Enter 的精确 press/release 元组，portal event 错误必须清 session；Wayland `wl-copy`/`wl-paste` 和 system Python AT-SPI 都必须使用 `system_subprocess_env()`。
- Auto 投票测试覆盖 terminal/normal 多数、平票近期 terminal cache、全 unresolved 默认 normal、normal 明确信号清 cache、500ms/8 样本窗口、shell focused → active terminal/normal fallback。
- 测试同时覆盖 clipboard backend fallback 与 Windows SendInput→pyautogui fallback。修改 `platform_keyboard.py` 时应至少单跑该文件，再跑全 PC suite；涉及 GNOME Wayland 仍需实机 portal/terminal/普通窗口验证。

### PC 其余测试与二进制资源

- PC protocol contract 测试检查端口、消息类型/字段、ACK clear_input、QR required/optional 字段与版本；tray 测试在 `QT_QPA_PLATFORM=offscreen` 下覆盖 Linux 右键不双弹、左键/双击 popup、自定义菜单无分隔/宽度、paste mode 循环、QR 直接居中和 sync 广播使用 server loop。
- 仓库共有 14 个二进制文件：10 个 Android launcher PNG、Android/PC 各 1 个 1024×1024 RGBA 源图、1 个 6-size Windows ICO、1 个 Gradle wrapper JAR；均可被 `file` 正常识别并已记录 SHA-256。
- Android foreground PNG 尺寸按 mdpi→xxxhdpi 为 108/162/216/324/432，legacy mipmap launcher 为 48/72/96/144/192；源图和 PC 图标源均为 1024×1024 RGBA，但摘要不同，不能假定可互换。
- `gradle-wrapper.properties` 指向 Gradle 8.12，但现有 `gradle-wrapper.jar` manifest 标记 Implementation-Version 2.10（2015，49 个 class/resource entry）。本次不擅自替换生成物；若未来升级 wrapper，应使用 Gradle wrapper 任务同时重生成 jar/scripts/properties并验证构建，而非只改 distributionUrl。

### PWF 历史复核（中段）

- 补读的历史进度与当前源码一致：Wayland portal、typed D-Bus uint、Linux 原生 QMenu、图标 setIcon 去重、QR 直接居中、native WebSocket await、server-loop sync 广播、terminal paste modes、ACK/clipboard 修复均有对应测试与实机验证记录。
- 历史记录也明确多次区分“源码/单测已通过”和“仍需 Windows/macOS/Linux/Android 实机肉眼或完整 APK 验证”；仓库级规则应保留这种按改动范围分层验证的表达，不能把 headless/unit 结果冒充平台实机验收。

### 编码、权限与凭据卫生

- 最终分类为 72 个文本文件 + 14 个二进制文件（共 86 个）；此前口头更新中的 71/15 为预估，现已按 MIME 逐文件复核纠正。
- 72 个文本文件全部可按 UTF-8 解码，未发现 CRLF；仅 `android/voice_coding/android/app/src/main/res/values/colors.xml` 缺少文件末尾换行。本次不改无关资源格式。
- 工作树没有软链接，也没有 Git mode 100755 文件；因此 `android/voice_coding/android/gradlew` 当前被跟踪为不可执行，Unix 下直接 `./gradlew` 会受权限影响，日常优先通过 Flutter 命令或显式 `bash android/gradlew`，若修复 mode 应单独验证并提交。
- 未发现 private-key header、keystore/key.properties/PEM/key 文件或 credential/secret 命名文件；GitHub workflow 仅引用仓库 Secrets，不含明文签名凭据。
- 根 `AGENTS.md` / `CLAUDE.md` 已由 `.gitignore` 明确忽略；PWF 三件套明确未忽略。`.claude/` 当前属于已跟踪历史例外，仓库级 Agent Markdown 必须显式说明，避免未来误把本机权限或凭据写入其中。

### 仓库级 Agent Markdown 最终结构

- 新建的根 `AGENTS.md` 与 `CLAUDE.md` 已全文同步，H1 同为 `# Repository Agent Markdown`；两份文件属于本地配置，不进入 Git 提交。
- 配置把本次审查中最值得跨 session 保留的约束集中为八类：仓库定位与目录职责、核心数据流/ACK 不变量、Android 分层、PC/Wayland/托盘平台边界、编辑规则、验证矩阵、Release 同步规则、PWF/Git/凭据卫生。
- 协议同步清单明确覆盖 JSON contract、Python、Dart 与双端契约测试；Android native 改动明确要求完整重装 APK；Wayland 明确保留 D-Bus uint、成对 modifier、双份 AT-SPI helper 同步和诊断优先原则。
- Git 规则明确保留根 Agent Markdown 的本地 ignore，同时把现有 `.claude/settings.local.json`、`.claude/skills/pc-hot-restart/` 以及未来成对维护的 `.claude/skills/` / `.agents/skills/` 声明为受控隐藏目录例外。
- 根 `.gitignore` 当前已满足本任务要求，无需产生额外 diff；最终应提交和推送的只有本次增量更新后的 `task_plan.md`、`progress.md`、`findings.md`。
- 由于本次不涉及可执行源码，完整 PC/Flutter suite 不提供额外风险覆盖；配置一致性、编码/换行、ignore 命中和 `git diff --check` 是本轮适当验证。

## 2026-07-28 Ubuntu 22.04 terminal 自动粘贴修复：恢复基线

- 当前 `main` 为 `f53b198`，业务代码仍是 v2.9.9；用户要求本轮最终发布新的 deb 和 apk，因此计划采用下一补丁版本 `v2.9.10`，发布前仍需依据实际改动同步全部版本与文档位置。
- 阶段 31 的 `.workflows/2026-07-21-175636/` 本地调研目录当前已不存在，但调研综合结论、互斥根因分支和至少 10 次干净 GNOME 登录门槛已持久化在 PWF 与提交 `6fd3902` 中，可作为本轮实现依据。
- 启动工作区没有用户未提交的源码改动，可以直接从当前 `main` 建立复现与诊断基线。
- 本轮完成证据不能只依靠现有单测：必须验证日志能够证明最终选择的粘贴模式和 portal press/release 序列，并在实际 GNOME Wayland terminal 与普通窗口中重复验证文本结果。

### 当前系统与日志证据

- 当前机器正是问题目标环境：Ubuntu 22.04、GNOME Shell 42.9、Wayland (`wayland-0`)、Python 3.10.12；本机安装的是 `voicing 2.9.9`。
- `python3-gi`、`gir1.2-atspi-2.0`、`at-spi2-core` 已安装，系统 Python 可成功导入 `Atspi 2.0`；因此 system-Python helper 理论上可用。
- 本机没有 `wl-copy` / `wl-paste`、`xclip` 或 `xsel`。当前源码会回退到 Pyperclip；这不是本轮“Ctrl+V 被 terminal 内 TUI 当成图片粘贴”的直接分类根因，但需要继续验证文本写入剪贴板确实成功，避免把旧图片内容与快捷键误判混淆。
- v2.9.9 当日日志只记录启动、网络和 WebSocket 生命周期，没有任何 AT-SPI raw sample、helper 来源/错误、AUTO 投票结果、最终键序列或 portal 事件信息；现场失败后无法从日志判断是 classifier 选择 Ctrl+V，还是 Ctrl+Shift+V 的 Shift 事件未生效。
- 现有日志缺口直接印证阶段 31 的诊断优先结论：修复必须让每次 paste attempt 可追踪，但日志不得记录用户实际文本或剪贴板内容。

### 当前源码的确定性缺陷

- `RemoteDesktopPortalKeyboardBackend.paste_from_clipboard()` 先 `_ensure_started()` 再调用 `_resolve_wayland_paste_sequence()`；首次授权后只采“portal Start 之后”的焦点，没有保留授权前用户真实目标窗口证据。如果 portal/桌面壳层在建会话期间改变焦点，首发分类会被污染。
- `_resolve_auto_paste_mode()` 只返回 terminal/normal 两态：1 个 normal + 7 个 uncertain 会直接判 normal；全 uncertain 且无 3 秒 terminal cache 也会清 cache 并判 normal。该行为会把“没有可靠证据”错误降级为 Ctrl+V，正好能触发 terminal 内 TUI 的图片粘贴处理。
- `_sample_focus_infos()` 只要 in-process 采样列表非空就直接采用，即使内容全部为 `None`；这种情况下不会尝试可用的 system-Python helper。helper 的异常、超时、非零退出码、stderr 和 JSON 失败也全部静默折叠为空列表。
- `_find_focused_accessible()` 在整棵 AT-SPI desktop tree 中返回 DFS 遇到的第一个 `FOCUSED` 节点；如果多个应用残留 FOCUSED 状态，它没有先约束到 `ACTIVE` 顶层窗口。只有 focused 结果为 shell/desktop/空值时才扫描 ACTIVE，因此“旧普通窗口 focused + 当前 terminal active”会被明确误判为 normal，而不是 uncertain。
- portal `_send_key_sequence()` 虽然正常序列成对释放 modifier，但中途任一 D-Bus event 失败就立即抛出，未 best-effort 释放已经按下的 Ctrl/Shift；这不是当前 Ctrl+V 分类主因，却会造成后续输入状态风险，修复时应补偿释放并记录每个 event。
- 当前 `type_text_at_cursor()` 在复制后没有回读验证 clipboard 是否确实变成待发送文本；在本机缺少 wl-clipboard/xclip/xsel 的环境下，应增加不记录正文的长度/摘要级验证或至少明确 backend/失败诊断。

### 现有测试与发布包缺口

- 现有测试把错误策略固化为预期：`test_auto_paste_mode_treats_unresolved_focus_as_normal_without_terminal_cache` 明确要求全 unresolved 返回 NORMAL，必须改为安全的 unresolved/失败行为并补 readiness 重采样测试。
- `test_scan_atspi_desktop_does_not_override_normal_focused_app` 明确禁止在“找到普通 focused 节点”后检查 ACTIVE；这会保护 stale-focused 误判。新实现应按 ACTIVE 顶层窗口约束 focused 子树或至少对 focused/active 冲突判 unresolved，而不是继续信任任意 DFS 首项。
- portal 测试只验证完整成功序列和“错误后 session 清空”，没有验证部分按键成功后的 modifier 补偿释放、attempt 日志或首次 session 前后焦点证据选择。
- clipboard 测试只验证调用顺序，没有验证 copy 后回读、backend 诊断或复制失败时绝不发送快捷键。
- Linux deb 的 `Depends` 当前仅有 Qt/XCB 运行库，没有 `wl-clipboard`、`python3-gi`、`gir1.2-atspi-2.0` 或 `at-spi2-core`；这使干净 Ubuntu 22.04 安装不能由包管理器保证稳定分类与 Wayland clipboard 依赖。发布 workflow 也未在构建 runner 安装/验证这些运行依赖。

### 实机 AT-SPI 已复现 stale-focused 根因

- 在当前 Ubuntu 22.04 Wayland 会话直接运行 v2.9.9 的 `_sample_focus_infos_in_process()`，同一轮先后返回钉钉文档、`Unnamed/frame/Voicing` 等不同应用；`_resolve_auto_paste_mode()` 最终为 NORMAL。
- 枚举整棵 AT-SPI desktop tree 时，同时观察到：钉钉应用存在 `FOCUSED document web`，而另一个 `Unnamed` 应用存在 `ACTIVE frame`；GNOME Shell 自身也有 ACTIVE window。也就是说，桌面上确实同时存在跨应用的 stale FOCUSED 与真实 ACTIVE 状态。
- 当前 `_scan_atspi_desktop()` 会先拿整棵树 DFS 的钉钉 FOCUSED，并因它是“明确普通窗口”而完全不检查另一个应用的 ACTIVE frame。这不是理论风险，而是本机实时证据，足以解释用户点击 terminal 后仍被旧普通应用样本投票成 Ctrl+V。
- 修复方向因此可以裁决为 classifier 主分支：优先选择非 shell 的 ACTIVE 顶层窗口，并只在该 ACTIVE 子树内寻找 focused 控件；跨应用 focused/active 冲突不得把 stale focused 当作明确 normal。Portal modifier 与 clipboard 仍需同时加诊断和防护，但不是当前已复现的首要根因。

### 第一轮修复后的实机采样

- ACTIVE-window-first 实现后，在同一桌面状态连续采样 5 次均返回 `Google Chrome/frame` 且 `source=active_window`；旧算法同一环境曾在钉钉 FOCUSED、Unnamed ACTIVE 和 GNOME Shell 之间跳动。
- 新投票摘要在该普通窗口为 normal=5、terminal=0、uncertain=0，说明修复不是简单把 unknown 改成 terminal，而是从真实 ACTIVE 证据稳定得到普通窗口结论。
- 当前直接以 `/usr/bin/python3` 运行源码时不会再启动“alternate system Python”，因为当前解释器本身已经可导入 AT-SPI；打包后的 `/opt/voicing/voicing` 则会使用 `/usr/bin/python3` helper。该差异是预期行为，后续需通过 PyInstaller/DEB 产物验证 helper 分支。

### 新测试契约

- 自动模式只有达到至少 2 个可靠同类票，或在存在冲突时领先至少 2 票，才允许选择 terminal/normal；单个 normal、全 uncertain、1:1 冲突均为 unresolved。
- unresolved 不再借 terminal cache 或默认 normal 发键；`_resolve_wayland_paste_sequence()` 会抛错，WebSocket ACK 因注入失败保持 `clear_input=false`。
- 首次 portal 会话使用 pre/post 两份判定：一侧可靠而另一侧 unresolved 时使用可靠证据；两侧可靠且冲突时取消，避免授权交互期间焦点变化导致误发。
- portal 中途失败后会按逆序 best-effort 释放已确认按下的键；测试已锁定 Ctrl press 成功、V press 失败时仍补发 Ctrl release。

### 环境与 helper 验证

- 新建 `.venv` 安装锁定依赖后完整 PC suite 已达到 112 tests OK，说明本轮平台层重构没有破坏 server ACK、网络、协议或托盘回归。
- 从 `.venv/bin/python` 调用时无法 in-process 导入 `gi`，代码成功自动切到 `/usr/bin/python3` helper；helper 输出与主进程新 ACTIVE-first 算法一致，连续 5 个样本均为同一真实 active window。这直接覆盖打包应用最关键的 helper 路径。
- 当前 clipboard 只读 MIME 列表包含 `text/plain;charset=utf-8`、`UTF8_STRING` 等文本类型，因此可以安全地把原文本只保存在进程内，短暂写入测试 token 后再恢复，不需要把用户剪贴板正文写入日志或文件。
- 真实 clipboard roundtrip 已通过：写入随机 token、回读相等、恢复旧文本、再次回读相等；这排除了安装 `wl-clipboard` 后仍发送旧图片内容的路径。
- 普通窗口 20 轮 helper 压力结果是 20/20 normal、116/116 样本同一 ACTIVE Chrome、0 reason；ACTIVE-first 对此前已复现的跨应用 stale focus 抖动产生了稳定改善。

### 终端实机验证的焦点控制限制

- 仅调用 `gnome-terminal` 新建窗口不会可靠抢占 GNOME Wayland 当前焦点；随后 20 轮采样继续稳定报告 Chrome，这证明分类器没有因为“存在一个 terminal 窗口”就误判 terminal，但该轮不是终端前台验收。
- 临时窗口在 AT-SPI 树中以 `gnome-terminal-server/frame/Voicing-Terminal-Test` 出现；某次局部枚举短暂显示 ACTIVE，下一次全局枚举又只显示 Chrome ACTIVE，说明测试必须在采样前明确验证目标 frame 当前 ACTIVE，不能把“窗口已创建”当作“窗口已聚焦”。

### 第二轮稳健性收紧

- ACTIVE 候选排序改为 dialog/alert > frame > window > 其他；同一最高优先级若仍有多个真实窗口，直接 unresolved。这样既能忽略底层 stale application/window，又不会在两个并存 frame 间任意选一个。
- terminal 名单现只保留在主进程分类器；system helper 负责返回带 `source/reason` 的原始 active/focused 证据，避免未来新增 terminal 时两份名单不一致。
- 诊断日志测试确认不会记录 AT-SPI window `name`，因此不会把文档标题、terminal title 或用户文本泄漏到日志；仅记录 app、role、证据来源与原因。

### 阶段 33 续接基线与启动预热决策

- 当前修改后的键盘专项为 55 项、完整 PC suite 为 115 项，续接后重跑均通过；`git diff --check` 也通过。
- 根 `AGENTS.md` / `CLAUDE.md` 仍保留“terminal 名单在主进程和 helper 重复”及“阶段 31 修复尚未实施”的旧描述，与当前实现不符，发布前必须两份同步修正。
- 当前首次实际粘贴会在 pre-portal 阶段才首次启动 AT-SPI/system-Python helper 探测。新增后台只读预热具有低风险价值：可提前初始化/诊断 AT-SPI 路径，但必须严格禁止创建 RemoteDesktop Portal session、缓存 terminal/normal 决策或发送任何按键。
- 预热实现已在真实 Wayland 会话验证：后台 probe 得到 6 个一致的 ACTIVE Chrome 样本并正常退出，进程内 `_PORTAL_BACKEND` 仍为 `None`；说明预热与授权/输入注入边界保持隔离。

### 发布配置与公开文档复核

- `.github/workflows/release.yml` 的 Ubuntu 22.04 job 已同步安装 `at-spi2-core`、`gir1.2-atspi-2.0`、`python3-gi`、`wl-clipboard`，DEB `Depends` 也包含同一组运行时依赖；该修改能让干净安装具备分类和 Wayland 文本剪贴板前提。
- 根中英文 README 与 Android 中英文 README 仍描述“焦点 unresolved 时回退 Ctrl+V/近期 terminal cache”，与当前三态安全取消、无 terminal cache 实现相反；v2.9.10 文档必须明确 unresolved 不发送快捷键且手机输入由 ACK 语义保留。
- 仓库记录中的 `/home/kevinlasnh/development/flutter-3.27.0/bin/flutter` 当前不存在且 `flutter` 不在 PATH；需要继续寻找本机 SDK或恢复固定 3.27.0 工具链后再执行 Android 验证。
- 本地严格复现 workflow 的 `dpkg-deb --build` 后，包内容保留构建用户 UID/GID，desktop 文件也随本机 umask 成为 0664；CI runner 会有同类风险。使用 `chmod 0644` 和 `dpkg-deb --root-owner-group` 后，包内目录/文件/链接全部为标准 `root/root` 与预期 mode。
- 官方 Flutter 3.27.0 archive MD5 与 HTTP 元数据一致，Android command-line tools ZIP 完整性校验通过；Flutter 3.27.0 默认 compileSdk/targetSdk 均为 35，项目另行锁定 NDK `27.0.12077973`。
- 底层 `type_text_at_cursor()` 虽已把 Wayland 默认恢复延迟设为 350ms，但正式入口 `voice_coding.type_text()` 仍传入 100ms，导致真实 WebSocket 路径绕过修复。删除显式参数后，Wayland 使用 350ms，其他平台仍使用底层 100ms 默认；新增双层测试锁定该不变量。
- 恢复工具链后 Android 本地 debug 与显式 debug-signing 豁免的 release APK 均可构建；release APK manifest 为 `2.9.10` / versionCode `11`，压缩包与签名结构校验通过。正式签名材料未写入本机或仓库，仍只由 Actions Secrets 提供。
- 最终 20 轮普通窗口采样再次全部选中同一 ACTIVE Chrome，且无 uncertain；结合此前 stale FOCUSED 复现，说明 ACTIVE-first 在普通窗口侧的稳定性已重复成立。
- 最终 PyInstaller frozen smoke 也通过 system-Python helper 得到 ACTIVE Chrome readiness，证明新启动预热已进入实际 onefile 产物；offscreen 无托盘和 9527 被已安装版占用属于受控 smoke 环境限制，不是新产物启动回归。

### 续接时的人工焦点协调证据

- 在用户尚未于真实终端建立 ACTIVE 焦点时，新增的验收脚本连续 20 轮都稳定识别为 Google Chrome normal，并因 terminal 全通过门槛未满足而明确输出 `FAILED_NO_KEYS_SENT`；这再次证明安全取消路径不会把普通窗口误当 terminal，也不会为了完成测试而发送快捷键。
- 仅靠聊天中的倒计时提示不足以建立终端焦点；更可靠的协调方式是由用户在目标终端执行唯一 sentinel `touch` 命令，令 shell 执行完成后自然保持 terminal ACTIVE，再由后台测试进程采样和粘贴。
- 本次 sentinel 在约 90 秒内未出现，后台进程已被中断；这不是实现失败，也没有产生 clipboard/Portal/键盘副作用。发布门槛仍要求用户实际触发该握手后取得 terminal 20/20、`portal_sequence=ctrl_shift_v`、成对 release、剪贴板恢复和可见文本证据。
- 当前源码的最终 PC 回归基线已提升为 122 tests OK，且语法与 diff 校验通过；剩余不确定性不在单元测试覆盖，而在 GNOME Wayland 的真实前台焦点与 Portal 投递时序，因此不能用更多 mocked tests 替代双场景实机门槛。
- v2.9.10 本地 release APK 实际大小为 31.7 MB，根 README 原有的约 21 MB 已过时；公开体积说明应写约 32 MB，避免发布页面与真实资产明显不一致。
- 真实 terminal ACTIVE 焦点无法由 GNOME Wayland 后台自动化可靠建立，且用户 sentinel 连续三个目标回合未触发；继续自动重试只会重复同一失败条件。必须由用户恢复目标后，在空白终端执行新的就绪握手，才能取得发布所需的 terminal/normal 双场景直接证据。

### Ghostty 的实际 AT-SPI 身份缺口

- 用户真实聚焦 Ghostty 后，分类器连续 20 轮都获得同一个可靠 ACTIVE frame，但 `app_name=Unnamed`、`role=frame`，因此旧逻辑确定性判 normal；这不是采样抖动，也不是 stale focus。
- 该 ACTIVE accessible 的 AT-SPI process ID 可可靠映射到 `/proc/<pid>/exe`、`comm` 与 `cmdline[0]` basename `ghostty`；应用 toolkit 为 GTK 4.14.5。子树只有 frame/panel，无 focused、editable 或 terminal 角色，说明继续扩大角色扫描也无法识别。
- 窗口标题可能包含用户路径或会话内容，不能用于 terminal 识别或日志；可执行文件 basename 是隐私风险更低、跨 Ghostty 标题变化稳定、且能复用现有 terminal 名单的身份信号。主进程和打包态 system-Python helper 必须同时输出 `process_name`，最终分类统一在主进程完成。
- `process_name` 修复在同一真实现场立即把 Ghostty 从 20/20 normal 翻转为 20/20 terminal，且所有样本仍来自同一 ACTIVE frame；这直接证明修复命中了身份根因，而不是依靠宽泛“unknown 即 terminal”或缓存掩盖问题。
- Portal 的独立测试进程必须像产品一样持有全局 Qt application；否则 `is_available()` 使用的临时 `QCoreApplication` 生命周期结束后可能让后续 Qt D-Bus request 超时。真实 `voice_coding.main()` 已始终持有 `QApplication`，无需因此修改产品代码。
- 在真实产品生命周期下，Chrome 与 Ghostty 两侧都已取得 Portal 的完整结构化证据：分别为 `ctrl_v` 4 事件和 `ctrl_shift_v` 6 事件，所有 modifier 均释放且 clipboard restore 均 MATCH。剩余非空内容 proof 应复用同一已授权 backend，而不是为每次断言新建 Portal session。
- GNOME 42 RemoteDesktop `Start` chooser 在无人值守状态下既不通过 AT-SPI 暴露可操作 action/坐标，也不接受临时 ydotool 的三种确认序列；继续盲试会增加误输入风险。非空 proof 因授权 UI 无法自动化而缺失，但实际 clipboard roundtrip、normal/terminal Portal 键序列和 modifier 释放已分别取得直接证据。
- `dpkg-deb --root-owner-group` 只规范 owner，不规范源目录 mode；即使 CI 常见 umask 为 022，workflow 仍应显式把 package root 目录设为 0755，才能保证本地与 CI 构建一致。

### v2.9.10 发布前门槛裁决

- 原故障链路已由直接证据闭环：旧实现把真实 Ghostty 的 `Unnamed/frame` 连续 20/20 判为 normal；加入 `process_name=ghostty` 后同一 ACTIVE 身份连续 20/20 判为 terminal，说明修复命中了身份根因而非依赖缓存或 unknown 猜测。
- Chrome 与 Ghostty 的真实 Portal 键序列、modifier 成对释放、Wayland clipboard 写入回读和恢复均已独立验证；结合 129 项 PC 回归与 24 项 Flutter 测试，现有证据足以完成原“稳定识别并稳定粘贴”的发布门槛。GNOME 42 chooser 阻止无人值守非空 proof 属于授权 UI 自动化限制，不能冒充产品输入失败，也不应继续以盲发按键绕过。
- `process_name` 只能保存和记录 basename；不得扩展为 PID、完整路径、命令行、窗口标题或正文。`Unnamed` 且没有可靠进程身份时必须保持 unresolved，不得恢复默认 Ctrl+V。
- Linux 发布包的可复现权限必须显式声明：`dpkg-deb --root-owner-group` 负责 root/root，workflow 的 `find ... chmod 0755` 负责目录，安装步骤/显式 chmod 负责可执行文件 0755 与元数据 0644；不能依赖构建机 umask。

### GitHub Release checksum 文件名契约

- `softprops/action-gh-release` 上传 `release-assets/<platform>/<filename>` 后，Release 页面只保留 `<filename>` basename；因此 `SHA256SUMS.txt` 也必须使用扁平 basename。若保留 CI artifact 子目录，哈希数值仍可正确，但用户在同一目录下载资产后无法直接运行 `sha256sum -c`。
- 发布后校验不能只比较 GitHub API 的 digest 或手工去前缀；验收门槛应实际下载全部资产，并在不改写 checksum 文件的情况下运行原生 `sha256sum -c SHA256SUMS.txt`。workflow 同时应断言固定条目数和文件名无 `/`，避免以后目录结构调整再次引入同类问题。

## 2026-07-28 最终交接结论

- 本次进度记录没有产生新的技术发现、实现变更或阻断项；阶段 33 与 `v2.9.10` 发布闭环保持完成状态。
- 本次 checkpoint 前的可恢复 Git 基线为 `e0c0074fd6f9a62ec725636e0d10be92d6f9b162`，对应已推送的 checksum workflow 防回归修复；`v2.9.10` tag 继续固定指向发布提交 `fa09391`，无需移动或重建。
- 对外最终交付基线为 GitHub Actions run `30330984843` 成功、Release `v2.9.10` 六个资产齐全，且修正版 `SHA256SUMS.txt` 可在扁平下载目录直接验证五个 payload。

## 2026-09-25 v2.9.10 双路线冲突与 v2.9.11 决策

- 本地 `main` 停在 `6fd3902` 时推送被拒，说明存在「本地不是最新」的并发写入。核实结果：远端已由另一会话完成阶段 33，发布 `v2.9.10`（`fa09391`，2026-07-28），走的是强化 AT-SPI 终端识别路线，`pc/platform_keyboard.py` 达 1571 行。[git + gh CLI·confirmed]
- `gh release view v2.9.10` 确认六类资产齐全（apk / deb / linux binary / windows exe / macos dmg / SHA256SUMS），因此 v2.9.10 这个版本号不可复用，本次改动必须走 `v2.9.11`。[gh CLI·confirmed]
- 「删除终端探测」与远端「强化终端探测」是同一块代码的两个相反方向，无法用普通 merge 表达；把撤销做成 `git revert fa09391` 后，代码逐文件精确回到 `6fd3902` 基线（`platform_keyboard.py` 1046 行、`voice_coding.py` 2148 行、`test_platform_keyboard.py` 576 行），删除边界因此可复核。[git·confirmed]
- 远端 v2.9.10 里有两项与粘贴逻辑无关的打包改进必须保留：`e0c0074` 的 `SHA256SUMS.txt` 平铺命名（`sed -E 's#  (android|windows|macos|linux)/#  #'`），以及 `fa09391` 里的 `dpkg-deb --root-owner-group`、目录 0755、DEB control/desktop 0644 规范化。前者天然保留（提交在被 revert 的提交之后），后者需要从远端单独取回。[git·confirmed]
- 远端 README 除 AT-SPI 描述外还包含事实性更新（APK 约 32MB、桌面端 50–60MB），因此文档改写必须基于远端最新版本重新应用，不能直接用本地旧基线的改写结果覆盖。[git·confirmed]
- 删除 AT-SPI 后，DEB 重新回到只声明 `libegl1, libdbus-1-3, libxkbcommon-x11-0, libxcb-cursor0`，与打包产物真实依赖一致；v2.9.10 期间加入的 `at-spi2-core, gir1.2-atspi-2.0, python3-gi, wl-clipboard` 依赖声明已移除。[源码·confirmed]
- 本机终端为 Ghostty 1.3.1，`ghostty +show-config --default` 的默认粘贴键位是 `ctrl+shift+v=paste_from_clipboard`，`ctrl+v` 未绑定；用户配置只额外绑定了 `ctrl+shift+x=close_surface`。所以统一发送 Ctrl+V 后终端内不会粘贴，这是用户已知并接受的结果。[本地命令输出·confirmed]

## 2026-09-25 本机实际会话类型为 X11（重要修正）

- 此前多次会话记录都假设本机是 GNOME Wayland，但本次实测 `loginctl show-session 2 -p Type` 返回 `x11`，桌面进程环境里 `XDG_SESSION_TYPE=x11`、`DISPLAY=:1`、`XDG_CURRENT_DESKTOP=ubuntu:GNOME`，`/run/user/1000/` 下也不存在 `wayland-0` socket。[本地命令输出·confirmed]
- 这个事实让本次改造的动机更清晰：X11 会话下 `_is_linux_wayland()` 为假，`paste_from_clipboard()` 走 `pyautogui.hotkey("ctrl","v")`，`_paste_primary_selection_if_supported()` 直接返回 None，**AT-SPI 检测与 RemoteDesktop portal 根本不会被调用**。历史那些不稳定性都来自 Wayland 分支，而用户日常并不在那个分支上。[源码 + 本地命令输出·confirmed]
- 同时这也意味着「终端内 Ctrl+V 不会粘贴」在本机同样成立（Ghostty 默认 `ctrl+shift+v` 才是粘贴），与用户的取舍一致。[本地命令输出·confirmed]
- 本机验证结论：`/opt/voicing/voicing` 2.9.11 在真实 X11 会话下常驻、`192.168.50.113:9527` 正常监听、托盘无报错、日志零 AT-SPI 记录。[本地命令输出·confirmed]

## 2026-09-25 Android 端 VPN 阻断 Voicing 连接的根因

- 用户报告手机开启 Tailscale 后连不上 PC。根因是 `MainActivity.kt` 的 `findCurrentWifiNetwork()` 把「非 VPN」当成物理 WiFi 的**必要条件**：`hasTransport(TRANSPORT_WIFI) && hasCapability(NET_CAPABILITY_NOT_VPN)` 同时成立才算候选，而唯一调用点 `connectWifiWebSocket()` 在拿到 null 时直接 emit "Physical WiFi network is unavailable" 并 `cleanupConnection`，**没有任何回退**。因此只要候选集合因 VPN 变化而落空，连接就完全不可用。[源码·confirmed]
- 该文件里用 `OkHttpClient.Builder().socketFactory(network.socketFactory)` + `network.getAllByName()` 的绑定方式是正确的，能让 socket 真正绑定到所选 Network 从而绕过 VPN 路由表；问题只在「选哪个网络」这一步。[源码·confirmed]
- Android 9 起，VPN 应用调用 `setUnderlyingNetworks()` 后系统会把底层网络的 transports/capabilities 传播给 VPN 网络，因此 `TRANSPORT_WIFI` 不再专属于物理网络，`TRANSPORT_WIFI && TRANSPORT_VPN` 可以同时出现在一个网络对象上。[联网·Android 9 行为变更文档·confirmed]
- Tailscale 侧有三个相关已知限制：Android 的 "Block connections without VPN" 会阻止本地设备访问（tailscale#13407）；exit node 模式下 "Allow LAN access" 开关会消失或失效（tailscale#16187、#17720）；官方另有 "Can't connect to local area network" 故障排查页。也就是说「VPN 开着还能连局域网」在部分配置下本身就是 Tailscale/Android 的限制，不是应用能单方面解决的。[联网·confirmed]
- 结论：应用侧能做到的是「不再因为 VPN 而拒绝连接」——分级选网 + activeNetwork 回退 + 可诊断日志；做不到的是绕过 Android 的 VPN lockdown，那属于系统安全特性。[源码 + 联网·confirmed]

## 2026-09-25 Tailscale 阻断 Voicing 连接的真正根因（v2.9.12 未解决）

- v2.9.12 的分级选网只覆盖「Android 允许 socket 绕过 VPN」的情形；用户实测在 Tailscale 开启时仍连不上，说明其环境属于「禁止绕过」。[用户实测·confirmed]
- 关键事实：**PC 本身就在 tailnet 里** —— `tailscale status` 显示 `100.102.136.4 kevinlasnh-thinkpad-x13-gen-4 linux -`，本机存在 `tailscale0 100.102.136.4/32` 接口。而 Voicing 只监听 `192.168.50.113:9527`。[本地命令输出·confirmed]
- 三重过滤把 `tailscale0` 完全排除（`pc/voice_coding.py`）：`_is_vpn_or_virtual_interface()` 的 `unix_vpn_prefixes` 含 `"tailscale"`；`_is_discoverable_private_ip()` 里 `100.64.0.0/10` 的 `is_private` 为 False（Python `ipaddress` 不把 CGNAT 段算作 private）；前缀长度要求 `1..30` 而 tailscale0 是 `/32`。[源码 + 本地 Python 验证·confirmed]
- 所以「开了 VPN 还能连」的唯一可行通道是 Tailscale 隧道，而该通道在改动前既不在 QR 里也不在监听地址里 —— 这是 v2.9.5 起的长期缺口，只是此前没人把 PC 侧 Tailscale 与手机侧 VPN 联系起来。[源码·confirmed]
- 选型结论：用 `tailscale ip -4` 读地址做**纯追加**，而不是放开三处过滤。原因是网络接口排序被 v2.9.5–v2.9.11 多个 release 专门修过（stale IP、bound-IP 安全、macOS 分类、VPN 路由），大改风险高；追加方式保持局域网优先且零回归。[工程决策]
- Android 侧对 `100.64.0.0/10` 目标必须使用默认网络：该地址只能经隧道到达，绑定物理 WiFi 必然失败。[源码 + 联网·confirmed]

## 2026-09-25 结项：Tailscale 场景连接问题已解决

- 用户实机确认：安装 v2.9.13 APK 并重新扫码配对后，在开启 Tailscale 的情况下连接正常。[用户实测·confirmed]
- 最终生效的机制是「双通道」：局域网地址保持首选（QR 的 `ip` 与 `ips[0]`），Tailscale CGNAT 地址作为兜底候选同时进入 QR 的 `ips` 与 WebSocket 绑定列表；Android 侧按目标地址分路 —— `100.64.0.0/10` 走系统默认网络（隧道），其它目标按分级选 WiFi。[源码 + 本机实测·confirmed]
- 一条容易踩的操作前提：**改了 QR payload 后，手机必须重新扫码配对**。已保存的 `saved_server` 不会自动获得新候选，仅装新 APK 不足以让新地址进入候选池。后续任何 QR 字段变更都应把「重新配对」写进发布说明。[本任务实测·confirmed]
- 复发时的排查入口（已固化在代码里）：`adb logcat -s VoicingNativeWs:V`，关键行 `Selected network=... for target=... tailscaleTarget=true/false` 与 `WiFi candidate network=... tier=... transports=... caps=...`。[源码·confirmed]

## 2026-09-28 同步 v2.9.13、本机安装与自启项的真实来源

- 本次同步前本地 `main` 为 `c741469`、`origin/main` 为 `3f8341b`，落后 7 个提交；`git pull --ff-only` 快进后版本号自检为 PC `2.9.13` / Android `2.9.13+14`，与 tag `v2.9.13` 一致。[git·confirmed]
- 发布资产自校验形成闭环：`SHA256SUMS.txt` 中 `voicing-linux-amd64.deb` 为 `0135b752…abbb5`，既与本机下载文件的 `sha256sum -c` 结果一致，也与 Release API 的 `digest` 字段一致；安装后 `/opt/voicing/voicing` 的 SHA-256 `b958f4c8…b6d0d` 与 Release 中 `voicing-linux-x86_64` 资产逐一相同。说明「下载的包」「Release 声明的包」「真正装到机器上的二进制」三者是同一份产物。[本地命令输出·confirmed]
- `~/.config/autostart/voicing.desktop` 由 `platform_autostart.set_startup_enabled(True)` 生成，命令来源是 `get_launch_command()`；而该函数在非 frozen 时返回 `[sys.executable, .../voice_coding.py]`。因此**从源码运行、在托盘点「开机自启」会写入 `.venv/bin/python pc/voice_coding.py`**，而不是已安装的 `/opt/voicing/voicing`。[源码·confirmed]
- 这解释了一个容易复现的偏差：本次先用 `.venv` 调用该 API 得到的是开发命令条目，改为模拟 frozen 运行态（`sys.frozen=True`、`sys.executable="/opt/voicing/voicing"`）后写入的才是与用户托盘操作一致的条目。当前条目已确认为 `Exec=/opt/voicing/voicing`、`TryExec=/opt/voicing/voicing`、`OnlyShowIn=GNOME;`、`X-GNOME-Autostart-enabled=true`，`desktop-file-validate` 通过且 `is_startup_enabled()` 为 `True`。[本地命令输出·confirmed]
- 本机当前是 X11（`XDG_SESSION_TYPE=x11`、`DISPLAY=:1`、`XDG_CURRENT_DESKTOP=ubuntu:GNOME`），因此自启条目的 `OnlyShowIn=GNOME;` 会命中，登录后由 GNOME 会话拉起；这也是历史记录中「本机其实是 X11 而非 Wayland」结论的再次确认。[本地命令输出·confirmed]
- 本次启动后监听地址与 2026-09-25 的记录不同：当次是 `192.168.50.113` + `100.102.136.4`，本次是 `10.10.0.225`（wifi `wlp0s20f3`）、`172.17.0.1`（docker0）、`100.104.201.81`（Tailscale）。说明地址集合随所在网络与 Tailscale 会话变化，属于预期行为。注意 `172.17.0.1`（docker0）会进入 QR 的 `ips` 候选池 —— 它是合法的私有 IPv4，但对手机来说不可达，Android 的候选轮询需要能跳过它；日志中「检测到 2 个 QR 连接候选网络接口」即 wifi + docker0。[本地命令输出·confirmed]

## 2026-11-20 阶段 39 设计发现

- 跨网络配对并不缺「地址合并」：`SavedServer.mergeCandidateIpsFrom` 已能在同 `device_id` 重扫时把新候选并入 `ips`。真正缺口是**没有网络上下文 + 串行拨号**：候选顺序固定（上次成功 IP 在前），失败后要等满 2~3 秒才试下一个，且网络切换不会触发立即重算。因此方案定为「地址簿 schema v2（每地址记录 networkKey/成功失败统计）+ 网络画像评分排序 + Happy Eyeballs 并行竞速」，而不是改协议。[源码·confirmed]
- 不用 SSID 做网络标识：Android 10+ 需要定位权限且涉及隐私；用「接口类型 + 本地子网 CIDR」即可判断候选地址是否同网段可达，Tailscale `100.64.0.0/10` 可显式识别，纯网络层信息零新增权限。[工程决策]
- 协议契约与 QR schema 保持不变的收益：新 APK 可连已发布 PC 2.9.13，新 PC 可连旧 APK，避免双端必须同步升级。[工程决策]
- PC 端 2185 行单文件是结构优化主目标，但 `pc/tests` 大量 `from voice_coding import ...`，拆分必须保留兼容导出与实际 patch 目标，否则 88 项测试回归风险高；PyInstaller 入口仍走 `voice_coding.py`。[源码 + 测试·confirmed]
- 本机日志暴露两个可观测性/稳定性问题：① `handle_client` 的 connected/disconnected 只有 `print`，冻结的 `--windowed` 应用看不到，手机反复断连时无法从文件日志定位来源 IP；② 接口快照抖动会让 WebSocket 监听反复 close/rebind（12:07 两次）。PC 重构应把客户端连接元数据写进文件日志，并给监听重绑加稳定性防抖。[日志·confirmed]
- 本机发布/安装基线：DEB 构建步骤固定在 `.github/workflows/release.yml` 的 `build-linux` job（`chmod 0644`、`dpkg-deb --root-owner-group`），本地可照做；安装前需 `pkill -TERM -x voicing`，自启文件在用户目录、不随包管理。[工作流·confirmed]

## 2026-11-20 阶段 39 实现要点

- 竞速句柄 bug：`RaceHandle` 自己 new 了一个 `Completer`，而 `_RaceRun` 完成的是另一个，导致 `await handle.done` 永久挂起、14 个新用例 30s 超时。修复为句柄复用 run 的 completer。教训：并发原语必须单点拥有完成权。[源码·confirmed]
- 评分权重必须严格分层且互斥：同 networkKey +1000、同子网 +800、双端 Tailscale +700；只有「当前网络已知、既不同子网也无本网络成功历史」的私网 LAN 地址才叠加 -300（有 Tailscale 时再 -100）。否则同子网 LAN 会被 Tailscale 兜底反超（单测抓到）。[单测·confirmed]
- v2 地址簿 `fromJson` 不能把 v1 迁移结果与已解析地址簿 `merge`：merge 取 max 时间会把最近成功时间刷新成当前连接时间，破坏 `fromJson(toJson(x)) == x` 与「最近成功」语义；正确做法是只补缺失候选。[单测·confirmed]
- 跨网络不变量落地：`trimmed()` 保护每个不同 networkKey 的最近成功地址，即使超过 12 条上限也不裁剪；QR 重扫 `mergeAddressHistoryFrom` 同时保留候选 IP 与网络历史。[单测·confirmed]
- Android native 网络快照用 `ConnectivityManager.allNetworks + LinkProperties`（带 transport/真实前缀）再叠加 `NetworkInterface.getNetworkInterfaces()` 兜底，不读 SSID/位置；`LinkProperties` 忘记 import 只有在真正编 APK 时才暴露，说明改 Kotlin 必须构建。[构建·confirmed]
- PC 端接口枚举抖动与 docker0 污染是真实问题（旧日志 12:07 两次 rebind、`172.17.0.1:9527` 进入监听与 QR）；新实现用 TTL 共享快照 + 连续 2 次「新枚举」确认防抖 + 容器网桥前缀过滤。[源码 + 日志·confirmed]
- PyInstaller 入口兼容策略：新模块全部静态 import，CI 的 `pyinstaller ... voice_coding.py` 能自动收集，无需改 spec；旧测试的 `patch("voice_coding.X")` 通过装配层「调用时解析本模块命名空间」的转发函数保持有效。[构建 + 测试·confirmed]

## 2026-11-21 阶段 39 验证与安装观察

- 本机 X11/GNOME 会话下，从没有 `DISPLAY` 的 shell 直接 `setsid nohup /opt/voicing/voicing` 会因 Qt 连不上 display 而静默退出（日志来不及写）；正确验证路径是 `systemctl --user start app-voicing@autostart.service`，它继承图形会话环境，也正是登录自启走的同一路径。[实测·confirmed]
- 新版本监听自动收敛为 LAN + Tailscale 两个地址，docker0 已不再进入 QR/监听；启动日志含参数生效表、接口枚举耗时、server keepalive 参数与「托盘就绪」。[实测·confirmed]
- 2026-11-21 早上登录后旧版 2.9.13 被 `app-voicing@autostart.service` 自动拉起，证明 xdg-autostart 生成单元有效；`dpkg -i` 升级不会修改用户目录下的自启文件。[实测·confirmed]
- QA 子代理上下文耗尽退出但 `.tmp/*.log` 中的证据完整，lead 复跑关键项后闭环：说明把验证证据落盘比只留在对话里可靠。[流程经验]
- 已知限制：本轮无 adb 真机，跨网络免重扫的端到端行为由单测（地址簿合并/裁剪不变量、并行竞速、generation 隔离）与协议 E2E 覆盖，手机两网络切换需用户安装新 APK 后实测；PC `WS ping_timeout` 由 20s 收紧到 10s，弱网休眠时可能比旧版更早触发一次自动重连。[限制]

## 2026-11-21 v2.9.14 发布发现

- GitHub 已于 **2026-11-02** 正式下线 macOS 14 runner 镜像；任何 `runs-on: macos-14` 的 job 会在排队约 1 秒内被取消并报 `The configuration 'macos-14-arm64-us-default' is not supported`。官方 changelog 给出的替代 arm64 标签有 `macos-latest`（macos-26）、`macos-15`、`macos-latest-xlarge`、`macos-15-xlarge`；本次改用 `macos-15` 后 macOS DMG 构建恢复。[联网 + Actions·confirmed]
- 发布补救安全顺序：先确认 Release 不存在（`release not found`）再删除/重建 tag，可避免改写已公开的发布；tag 指向新提交后 Actions 按新 tag commit 正常触发，6/6 job 全绿。[本地 + Actions·confirmed]
- Release 校验闭环：`SHA256SUMS.txt` 扁平 5 行 == Release API assets digest（5 项逐一相同），deb 内二进制 digest == standalone 资产 digest == 本机安装后 `/opt/voicing/voicing` digest，说明「校验文件 / 发布资产 / 安装包 / 运行二进制」四者一致。[本地命令输出·confirmed]
- CI 与本地构建差异：CI Python 3.12 打包二进制 76.8MB，本机 venv Python 3.10 为 61.2MB，同源码但产物不同；正式安装应以官方 Release 资产为准（本机已切换）。[构建·confirmed]
- 失败 run 的 watch 命令经 `| tail` 会掩盖 `--exit-status` 的非零退出码（tail 退出码为 0），判断 CI 结果必须直接查 `gh run view --json conclusion`，不能只看管道退出码。[工具经验]

## 2026-11-22 同步与本机安装发现

- 仓库里的「已安装某版本」记录不能当作本机事实：本次开机后 `dpkg-query` 仍是 `voicing 2.9.13`，`/opt/voicing/voicing` 76,739,144 B、SHA-256 `b958f4c8…b6d0d`（2.9.13 产物），与 2026-11-21 PWF 记录的「已装 2.9.14、二进制 `75c2de42…`」不一致。安装类结论必须以本机 `dpkg-query` + 二进制哈希重新核对。[本地命令输出·confirmed]
- 只比对版本号不够：DEB 内 `/opt/voicing/voicing` 的 SHA-256 与 Release `voicing-linux-x86_64` standalone 资产 digest 相同（`75c2de42…b6239`），因此「下载的 DEB / 安装后的二进制 / 发布资产」可以三点交叉校验，避免装到同版本号的旧构建或本地构建。[本地命令输出·confirmed]
- `dpkg -i` 升级只替换 `/opt/voicing` 与 `/usr/{bin,share}` 下的系统文件，`~/.config/autostart/voicing.desktop` 原样保留；重启程序走 `systemctl --user start app-voicing@autostart.service`，与登录自启同一条生成单元路径，不需要重新配置自启。[本地命令输出·confirmed]
- 2.9.14 的日志可观测性明显强于 2.9.13：新增「可调参数生效值」表（文本注入 / 网络自适应 / WebSocket / UI / 日志五组）、接口枚举耗时、带 `remote`/`ua`/在线数的连接与断开记录，排障不再依赖 console print。[日志·confirmed]
- 重启后手机 1 秒内自动重连（`192.168.50.56`，`okhttp/4.12.0`），说明 2.9.14 的已保存地址簿重连路径在真实 X11 + LAN + Tailscale 环境下可用；okhttp 在首连后立即换端口重建一次（code 1006、0 消息）属客户端连接管理行为，不是服务端抖动——最终连接保持 ESTAB。[日志·实测]
- `pkill -x voicing` 比 `pkill -f "/opt/voicing/voicing"` 安全：后者会匹配执行命令的 shell 自身（2026-09-25 已踩坑），`-x` 只按进程名精确匹配；停止后要轮询 `pgrep -x voicing` 确认无残留再 `dpkg -i`。[工具经验]


## 2026-11-22 v2.10.0 多设备改造发现

- 单设备覆盖的根因不是 UI，而是存储层只有一个 `saved_server` 字段且 controller 只有一个 `_savedServer`/`_channel`/heartbeat/reconnect 状态；改造必须同时替换存储结构（列表 + 活跃 Key）和连接状态机（每设备一份 link），只改其中一层会出现「多存了但只连一台」或「连了多台但发错目标」。[代码分析·confirmed]
- 多设备后 Map Key 必须与 `link.server.deviceKey` 恒等：legacy 手动记录（deviceId 为空，key=`legacy:ip:port`）在 connected 后升级出真实 device_id，若不重排 Map Key，后续 `_beginDeviceRace` 的 `identical(_links[key], link)` 守卫会静默失效、设备再也不重连。已用 `_syncLinkKey` 统一处理（含冲突合并）。[代码·confirmed]
- 多设备下 ACK 必须按活跃设备过滤：每台 PC 都会在注入完成后回 `ack(clear_input)`，若不过滤，用户给设备 B 输入中的文字会被设备 A 的迟到 ACK 清空。该行为已写成单测 `ACK from a non-active device never clears the active input box`。[代码·测试·confirmed]
- 旧存储迁移不能调用会再次读盘的 `save()`：`_migrateLegacyManualServer` 内先 `save()` 时旧 manual_server_* Key 尚未删除，`save()->loadSnapshot()->migrate->save()` 形成异步死递归，`flutter test` 全套会卡在「store migrates legacy manual ip keys」用例（单文件跑还看不出）。修复为迁移时直接 `saveAll([migrated])`。[测试经验·confirmed]
- Flutter 回归测试不要用 `| tail` 观察进度：输出会被缓冲到进程结束，挂起时只能看到旧行；定位挂起应 `timeout N flutter test <file>` 逐文件跑或 `-r expanded` 直接看最后一个用例。另有 `timeout` 退出码会被管道末端的 `tail` 覆盖，需直接看命令本身退出码。[工具经验·confirmed]
- 二级菜单动画收起后仅把 `_showDeviceMenu=false` 不够：`Opacity(0)` 仍参与命中测试，invisible 的设备行会拦截点击；必须在 reverse 完成后把 `_deviceMenuOverlayMounted` 置 false 从树里移除。[代码·confirmed]
- Android release workflow 原先只有 tag 触发，无法「只编译新 APK/DEB」；新增 workflow_dispatch 后手动 run 只跑 Android+Linux（Windows 与 publish-release 用 `github.ref_type == 'tag'` 门控），DEB Version 从 pubspec/APP_VERSION 推导并断言，避免分支名 `main` 写进包版本。[CI·confirmed]


## 2026-11-22 v2.10.0 QA 复验发现

- 多设备存储升级存在「降级→升级」数据窗口：旧版 2.9.14 只会写单设备 `saved_server`，升回 2.10 若只信任 v3 列表会丢降级期间的新配对。已改为 load 时与镜像对账（同 deviceKey 以较新记录为身份基座并合并历史、未知 deviceKey 追加、镜像更新则切活跃）。QA 用 CountingStore 验证正常启动连续两次 load 0 写盘、对账仅首次写，不存在写盘循环。[QA·confirmed]
- 对账仍有极低概率边界：`saved_servers`、`active_device_key`、`saved_server` 三次写之间进程被杀（尤其 mirror 写在最后）时，旧镜像可能被当成降级新增而复活刚删除的设备。彻底修复需 tombstone 或单 key 原子载荷；本版按 Low 接受并记录，不在本轮扩大改动。[代码分析·QA]
- 二级菜单里「行点击=切换目标、行尾 IconButton=删除」在 GestureArena 中子级优先，不会同时触发；但确认框 await 后必须重新按当前 `pairedDevices` 解析 key（legacy key 可能在对话框打开期间升级为 device_id），否则删除会静默 no-op。已补 mounted 检查与 `_resolveCurrentDeviceKey`。[代码·confirmed]
- dispose 在途 QR 回调的根因是 `_finishQrPairing` 在 reveal/hold await 后仍 `notifyListeners`；修复必须同时递增 `_qrPairingGeneration` 并清 `_qrScanMode`，仅取消 `_qrRace` 不够（延时任务不属于 race）。测试断言 dispose 后 `pairedDevices` 仍为空，能捕获旧实现重新加回设备的行为。[代码·测试·confirmed]
- CI 用 `github.ref_type == 'tag'` 判断发布不充分：`workflow_dispatch` 允许 `--ref` 指向 tag，会误触发 Windows 构建与 Release。发布类门控必须同时判断 `github.event_name == 'push'`；prepare-release 的 is_release 也要同步收紧。[CI·confirmed]


## 2026-11-22 收尾发现：CI artifact 下载、Linux 安装与 APK 交付规则

- GitHub Actions artifact 的 Azure Blob CDN 在当前网络单连接限速约 26KB/s（75.7MB 需 45+ 分钟）；`gh run download`/`gh api` 单流都受同一限制。改用 12 路 HTTP Range 并行（每路独立 curl Range 请求）后聚合约 380KB/s，75.7MB 约 3 分钟完成，且 Range 拼接后 zip 大小与 `content-length` 完全一致；签名 URL 有效期约 10 分钟，脚本内失败重试时需重新调 API 取 Location。[实测·confirmed]
- 手动构建 Action（run `44996455255`）在 `workflow_dispatch` 下按设计只构建 Android+Linux：`Build Windows EXE` 与 `Publish GitHub Release` skipped，`release=false`，版本从 pubspec 推导为 v2.10.0；说明 `github.event_name == 'push' && github.ref_type == 'tag'` 门控生效。[CI·confirmed]
- Linux 安装三点校验：DEB 文件 SHA256 `0bb98679…fa4a1`、DEB 内 `/opt/voicing/voicing` SHA256 `57d44239…b2d1d`、安装后 `/opt/voicing/voicing` 同哈希且 76,805,920B root:root 0755；`dpkg-query` 版本 2.10.0。以后重装都可复用这套交叉校验。[本地命令输出·confirmed]
- 用户明确 APK 不需要 agent 下载：手机自行从 Actions artifact/Release 安装；仓库 AGENTS/CLAUDE 红线已改为「不下载 APK；重装/验证 Linux 时只下载 linux-deb，必要时 linux-bin」。减少无意义大文件下载与等待。[用户要求·confirmed]
- 旧手机 APK（2.9.14）与新桌面端（2.10.0）自动重连成功，实证协议/QR schema 零变更的双向兼容承诺；Android 侧新功能只需用户更新手机 APK 即可生效。[运行日志·实测]


## 2026-11-22 自动 Release 流程发现

- `workflow_dispatch` 发 Release 的关键是给 softprops/action-gh-release 传 `tag_name` + `target_commitish`：tag 不存在时 GitHub Create Release API 会在指定 commit 上自动建 tag；Tag 由此产生的事件不会再次触发本 workflow（GITHUB_TOKEN 创建的事件不触发工作流），所以不会递归。该 action 对已存在 Release 走 `updateRelease`（按 tag 查找），重复触发同版本是幂等的，`overwrite_files` 会替换资产。[CI 源码/实测·confirmed]
- `publish-release` 在手动构建时需要 `always()` + 显式检查 prepare/build-android/build-linux 的 result，否则 `needs` 里被 skip 的 Windows job 会让发布 job 一起跳过；Windows 资产只在 tag 路径用 `gh release upload --clobber` 追加，避免手动发布误带 Windows。[CI·confirmed]
- 自动 Release 的正文质量依赖 CHANGELOG 门禁：prepare-release 两条触发路径都提取 `[版本号]` 块，缺块直接失败；这保证「完成一轮任务→发 Release」时正文完整，也强制版本/文档同步。[CI·实测]
- 手动发布资产为 3 项 + SHA256SUMS（3 行），tag 发布为 4 项 + SHA256SUMS（4 行）；发布后可用 `gh release view --json assets` 与 `releases/latest` 双重复核 latest 标记。[本地命令输出·confirmed]
- Release DEB 下载仍可能受 CDN 单连接限速；12 路 Range 并行约 500KB/s，3 分钟拿到 75.8MB；校验链=DEB 文件 SHA256→SHA256SUMS→DEB 资产 digest→安装后二进制 SHA256=standalone 资产 digest，四点一致即可确信安装的是官方产物。[实测·confirmed]
- 自动发布后 main 分支会因 PWF/记录提交领先 tag 一个提交，这是正常现象；下一轮任务按规则升 2.10.2 再发新 Release，不需要移动已发布的 tag。[流程·confirmed]


## 2026-11-22 v2.10.2 设备选择 UI 发现

- `_AutoScrollText` 里 `OverflowBox` 默认 `fit: max` 在设备子菜单的真实约束链（`Positioned(width, 无 height)` → `ConstrainedBox(maxHeight)` → `SingleChildScrollView` → `Column` → `Row` → `Expanded`）里，高度约束是无界的，`RenderConstrainedOverflowBox` 会拿到 `Size(width, Infinity)` 并触发 `RenderBox was given an infinite size during layout`。analyze/纯 Dart 测试/build 全绿也发现不了；必须用 widget test 在真实祖先约束下复现。修复：`fit: OverflowBoxFit.deferToChild`（高度跟随文本自然高度），并补 `test/auto_scroll_text_test.dart` 回归。[QA 实测·confirmed]
- 设备行与右侧菜单行等高不能只靠文字行高：`AppTextStyles.label` 在 Roboto 下 15sp 行高约 17.58px < 菜单图标 18px，设备行会比菜单行矮约 0.42px。给设备行内容加 `ConstrainedBox(minHeight: 18)` 后两行都=46px；textScaler 放大时 minHeight 不裁剪、行高继续随字体增长（QA R7 验证 1.5x 两者均 60px）。[代码·QA]
- 顶部状态格文字有 `_statusTextHorizontalOffset=2` 的光学位移，设备行复刻同偏移后「灯→文字」视觉间距才与顶部格一致；子菜单面板需 `clipBehavior: Clip.antiAlias`，否则设备多到滚动后非首行高亮方角会盖住面板圆角。[代码·confirmed]
- 新增 widget 回归测试单独放 `test/auto_scroll_text_test.dart`：material-free harness 复刻真实约束链，短名静止/长名 4s 后左移/行高相等；单独跑 3.96s。全套 `flutter test` 67 项约 7.9s，主要成本是每个 suite 的 Flutter 启动（纯 Dart 65 项此前 4.49s）。[实测]


## 2026-11-22 v2.10.2 UI 最终 QA 与低风险修复

- qa-ui 两轮 QA：首轮 FAIL（High: OverflowBox infinite size，真实菜单无界高度约束），修复后最终 PASS（1 Low 残留）。最终复验用独立脚本 import 生产 `AutoScrollText`，REV1 真实链无异常且设备行/菜单行 49==49，REV3 textScaler 1.5 无异常 60==60，REV4 无界高度不崩，短名静止/长名滚动均通过。[QA·confirmed]
- 残留 Low：`TextPainter` 测量未 merge 继承的 `DefaultTextStyle`（Material3 height=1.43/letterSpacing=0.25），实际 Text 自然宽 854 vs 测量 840，长名滚到端点尾部被裁 14px。已修复为 `DefaultTextStyle.of(context).style.merge(widget.style)` 再测量，并给 widget 测试增加「端点尾部不超出可视区」断言；同时补 `locale`。[代码·QA·confirmed]
- 其他收尾：选中行按压不再叠加第二层 highlight；CHANGELOG 英文按钮措辞统一 cancel/delete；`dart format` 格式化 main/AutoScrollText/测试；minHeight 注释修正为兼容性兜底；两个新增文件 commit 前 `git add`（否则 Release 构建会缺 lib 文件直接失败）。[代码·confirmed]
- 测试成本：`flutter test --no-pub` 67 项约 8.0s（多 suite 启动；单跑新 widget 测试 3.9s，满足单测 ≤5s）；`flutter analyze` 仅 4 条既有 withOpacity info；debug APK 构建 10.7s；PC 138 项 0.68s。widget 测试不再挤在一个文件里，独立文件结构更清晰。[实测]


## 2026-11-22 v2.10.2 自动 Release 结果

- run `45005709784`（workflow_dispatch）自动创建 tag `v2.10.2` 并发布 GitHub Release（latest），资产 APK/Linux DEB/standalone/SHA256SUMS 齐全；手动发布仍不含 Windows，与 release.yml 门控一致。[CI·实测]
- 本次仅 Android UI/文档变更，桌面端只改版本号；按 AGENTS「需要才装 DEB」规则未在本机重装 Linux 包（本机 2.10.1 行为与 2.10.2 相同）。Release 页面同时提供 APK，用户手机直接下载安装即可。[流程·confirmed]
- widget 回归测试 `test/auto_scroll_text_test.dart` 单跑约 3.9s（≤5s）；整套 `flutter test` 67 项约 8.0s，时间成本主要是多 suite 的 Flutter 启动，而非测试逻辑本身。[实测]


## 2026-11-22 v2.10.3 菜单交互与发布

- 「点选设备后菜单收起」的根因在 `_handleDeviceSelected` 里显式调用了 `_closeMenu()`；与右侧菜单其他项（刷新连接/撤回输入/自动 Enter）不一致。修复为只调用 `selectDevice`，菜单保持展开，高亮由 controller notify 重建；backdrop 逻辑本来已是「先收子菜单、再收主菜单」，保持不变。[代码·confirmed]
- 小交互改动仍需走完整发版流程（版本+CHANGELOG+文档+push+Action+核验 Release），本次 run `45006994328` 自动创建 tag `v2.10.3` 并发布 APK/Linux 资产；Linux 桌面运行时代码未变，故未重装本机 DEB。[CI·实测]


## 2026-11-22 v2.10.4 选中对勾与安装发现

- 设备行尾对勾位必须“永远占位”：用固定 `SizedBox(width:18,height:18)`，选中放 `Icon(Icons.check, success, 18)`、未选中 child 为空。这样与「自动 Enter」行尾（Expanded + sm + 18px 图标）位置/样式一致，同时 AutoScrollText 的可视宽度在所有行保持一致，切换目标不横向抖动。[代码·confirmed]
- Release 资产四点校验链再次成立：DEB SHA256（93886147…c7e5）= SHA256SUMS 行 = Release API digest；DEB 内二进制与安装后 `/opt/voicing/voicing`（43f5f986…4e7f）= Release standalone 资产 digest，可确认本机装的是官方 v2.10.4 产物。[本地命令输出·confirmed]
- 重启桌面端后旧手机 APK（2.9.14）仍在数秒内自动重连（okhttp/4.12.0，在线 1），协议/QR 零变更的兼容承诺继续成立；用户手机更新 APK 后即可使用新的设备选择对勾 UI。[日志·实测]


## 2026-12-05 v2.10.5 黑白解构配色与 UI 缺陷发现

- **旧配色可读性硬伤可量化**：旧 `textHint #6B6B6B` 在旧 `surface #3D3B37` 上只有 2.10:1，`error #E85C4A` 在 surface 上 3.23:1，均低于 WCAG AA 4.5:1；这不是审美问题而是可读性问题。新色板把这些组合全部提到 4.5:1 以上，并用 `test/theme_contrast_test.dart` 锁死。[本地计算·confirmed]
- **「配色不统一」的隐藏来源是 ColorScheme 未填满**：旧主题只覆盖 primary/surface/error，其余槽位落回 Material 默认紫调中性色，污染对话框/按钮禁用态/SnackBar。黑白方案必须显式填全槽位并设 `surfaceTint: transparent`，否则 M3 会往黑白表面里叠主色调。[代码·confirmed]
- **暗色黑白设计里「表面 vs 背景」不可能做到 3:1**：实际落地 surface/background = 1.24:1、surfaceRaised/surface = 1.27:1，这是暗色主题的常态（Material 3 也如此）；卡片边界靠圆角、明度差与阴影共同表达，WCAG 1.4.11 的 3:1 适用于「识别控件所必需」的图形（如输入框边框/焦点环），已按此执行。[设计决策·记录]
- **横屏 + 高软键盘是真实的溢出源**：`resizeToAvoidBottomInset:false` + 手动叠加 IME inset 在 891x411 + 320dp 键盘时让固定 chrome 溢出 45px（release 下表现为底部被裁）。修复方式不是改构图，而是给键盘 inset 设上限（保留输入区 ≥56dp），并用 16 场景渲染探针锁死回归。[测试·实测]
- **返回键退出 App 是「模式」而非路由的典型坑**：扫码/菜单用 setState 覆盖层实现，没有路由栈，所以系统返回键直接 pop 唯一路由退出应用。`PopScope` + 分级关闭是正确修法。[代码·confirmed]
- **白色二维码角线在相机画面上会消失**：近白角线（#EDEAE3/#FFF）叠在明亮相机画面上最坏只有 1.1-1.3:1；圆角扫描框必须先画黑色衬底再画白线，否则扫码框在浅色场景下「消失」。[设计决策·实测截图]
- **Flutter 测试环境没有 MaterialIcons/CJK 字体**：golden 渲染中文需 `FontLoader` 加载 `NotoSansCJK-Regular.ttc`（本机可用），图标字形在 golden 里显示为方块属正常；因此 golden 只用于本地人工核对配色，不提交进 CI（跨平台字体差异会导致 flaky）。[环境·实测]
- **本机 PC 单测环境退化**：系统 Python 3.12 缺 `websockets/qrcode/pyautogui`，`python3 -m unittest` 报 8 个 ImportError；PC 本轮只改 APP_VERSION，`py_compile` 通过，依赖在 CI 安装后跑测试，不能据此判断代码回归。[环境·实测]


## 2026-12-05 v2.10.5 发布与安装发现

- **本机 git 代理 127.0.0.1:7897 会卡死大流量 git 操作**：`git fetch` 300s SSL timeout、`git push` 长时间挂起；`curl` 直连 github.com 正常。修复方式：`git -c http.proxy= -c https.proxy= -c http.version=HTTP/1.1 push/pull`。后续该机器上所有 git 远端操作都应先绕代理，或修正全局代理配置。[本地命令·实测]
- **GitHub Release 资产单连接被限速 ~57KB/s**：`gh release download` 75MB 需 20+ 分钟；改用 GitHub API asset 端点（`Accept: application/octet-stream` + `Authorization: Bearer <token>`）12 路 `curl -r` Range 并行，1m51s 完成，HTTP 206 正常。[本地命令·实测]
- **发行产物四点校验链再次成立**：Release API digest `dd3ab8f6…` = SHA256SUMS 行 = 本地下载文件 SHA256；DEB 内 `/opt/voicing/voicing` 与安装后二进制均为 `9a7633c5…` = Release `voicing-linux-x86_64` 资产 digest，可证明本机装的是官方 v2.10.5 产物。[本地命令·confirmed]
- **桌面端重启方式**：本机 Voicing 由 GNOME autostart `~/.config/autostart/voicing.desktop`（Exec=/opt/voicing/voicing）拉起，不是 systemd user service；`dpkg` 覆盖安装后必须杀旧进程再 `setsid /opt/voicing/voicing` 才会跑新版二进制。[本地命令·实测]


## 2026-12-05 v2.10.6 状态语义与网络推送发现

- **状态颜色应该「灯承载颜色、文字承载信息」**：把整行状态文字染成红/黄/绿会让「未连接」看起来像报错，视觉噪音大。正确做法是文字始终纸白，颜色只给 10px 状态灯；绿色 `#5CB87A` 恢复后对 surface `#212120` 仍有 6.59:1，作为灯/对勾完全够用。[设计决策·实测]
- **「框内文字」统一微调必须收敛成一个常量**：`_textVerticalOffset = -1` 一处定义、六处引用（顶部状态/更多功能操作/两个菜单项构建器/设备名/空态），用 `Transform.translate` 只移动渲染位置，不参与布局，所以行高、间距、点击区域全部不变。[代码·confirmed]
- **本机 GitHub 访问出现三层差异**：`api.github.com` 正常（200/0.4s）、`github.com:443` 超时（DNS 被污染到 20.6.7.17 / 57.155.223.240）、`ssh.github.com:443` 与 `github.com:22` TCP 可通但无可用 SSH key（现有 key 是其他服务器的，GitHub publickey denied）。因此 **git push 与 curl 下载 Release 资产都会失败，但 gh api 一切正常**。[本地命令·实测]
- **Git Data API 可以完整替代 git push 且不产生分叉**：按本地 commit 的 `tree / parent / author / committer / message` 逐字段通过 API 重建（blob → tree with base_tree → commit → PATCH ref），若内容、父提交、作者身份与时间戳完全一致，服务端算出的 tree 与 commit SHA 会和本地一模一样（本次 `7d0b466c…` / `e1fa0a9…` 均匹配），后续网络恢复时本地无需 rebase / reset。[API·实测]
- **Release 资产下载仍要 12 路并行**：单连接约 57KB/s（75MB 需 20+ 分钟），12 路 `curl -r` 走 API asset 端点 3m39s 完成，且 SHA256 与 Release digest 一致。[本地命令·实测]



## 2026-12-09 退出卡死根因与排查手法（v2.10.7）

- **现象链**：托盘「退出应用」→ `tray_ui.quit_app` 置 `state.running=False` 并 `QApplication.quit()` → main 返回后进入解释器退出；只要有一个 `asyncio.to_thread` 工作线程卡住（非 daemon），`concurrent.futures.thread._python_exit` 里的 `Thread.join()` 就永不返回 → 进程存活、单实例 flock 不释放 → 再次启动只弹「Voicing 已经在运行」。日志表现为 server 线程打完「closing listeners / server closed」后再无输出。[实测·confirmed]
- **稳定复现诀窍**：把 `voice_coding.type_text` 换成 `time.sleep(60)` 即可复现（dev wrapper 设 `state.ws_port=19527`，不干扰在用实例）；抓栈用 py-spy 0.4.4（可读 PyInstaller onefile 的 Python 栈；ptrace_scope=1 需 sudo）。[本地命令·实测]
- **托盘菜单可脚本化**：比 pyatspi 更稳的做法是 DBusMenu —— `org.kde.StatusNotifierItem-<pid>-2` 的 `/MenuBar` 上 `GetLayout(0,-1,[])` 拿菜单树，`Event(id,"clicked",v,0)` 触发点击，「退出应用」id=1；可用于退出链路的自动化回归验收。[本地命令·实测]
- **退出兜底必须用 `os._exit`**：只修 `wait_closed` 超时不够，解释器仍会 join 卡住的 to_thread 非 daemon 线程。正确顺序：有界 join server 线程 → `logging.shutdown()` flush → `os._exit(0)`；flock 由内核随进程退出释放。[设计决策·confirmed]
- **同类分支一并修**：网络接口变化触发的监听重绑走同一段 finally，旧实现同样可能被卡住的连接处理器拖死（表现为手机在线时重绑后再也没有监听）；本次共用 `_close_servers_bounded` 一并覆盖。[代码·confirmed]
- **参数落点**：项目 PC 端参数统一在 `pc/voicing_tuning.py`（PyInstaller onefile 运行时无稳定可写外部 YAML，故用 `VOICING_*` 环境变量覆盖 + 启动日志打印生效值），本次两个新参数按同一约定加入，不引入第二套配置机制。[代码·confirmed]

- **v2.10.7 实机验收数据**：DBusMenu 点「退出应用」后 0.63s 进程消失、9527 监听清零、flock 释放；再次启动监听恢复、无单实例弹窗；退出日志完整（监听已全部关闭 / server 线程已退出 / Voicing 退出）。DEB 下载在单连 ~80KB/s 条件下用 12 路并行 + 分片断点续传（两片中途断流后按已有字节续传）到齐。[实机·confirmed]

## 2026-12-10 16:28:12 +0800 — Voicing 拓扑审计结论

- 分类轴：按「桌面端 `pc/` + 移动端 `android/voice_coding/` + 共享协议 `protocol/` + CI 发版 `.github/workflows/`」；版本双处一致规则保持不变。
- Agent md 本地化是仓库既有设计：`.gitignore` 第 107-108 行显式忽略 `AGENTS.md`/`CLAUDE.md`，因此拓扑文档只在本地生效；若要让远端也可见，需用户确认后改忽略策略。
- 审计空目录噪音来自忽略的 Android 构建目录；不影响源码仓库拓扑判定，未清理。

## 2026-12-16 18:09:03 +0800 — v2.10.8 自动 Enter 叉号配色回归

- 根因：v2.10.5 黑白化时 `_buildToggleIcon` 的关闭态颜色由历史 `AppColors.error` 改为 `AppColors.textSecondary`（灰白），v2.10.6 只恢复了开启态 `success` 绿色，未恢复关闭态红色。[代码·confirmed]
- 修复：颜色映射收敛到 `AppColors.autoEnterToggleIcon(bool)`（开启=success、关闭=error `#FF7060`，保留单一信号红 token，不新增第二套红）；`_buildToggleIcon` 调用它，并由 `theme_contrast_test.dart` 锁定映射与菜单浮层对比度（红叉 4.67:1、绿勾 5.18:1，均 ≥3:1）。[代码·实测]
- 兼容性：本轮仅 Android 配色（`pubspec` 2.10.8+24、`APP_VERSION` 2.10.8 同步），协议与 PC 行为零改动，新 APK 可直接连接 2.10.7 桌面端；电脑端无需重装。[代码·confirmed]
- 发布注意：`release.yml` 用 awk 在 `## [vX.Y.Z]` 后打印到第一个 `---` 为止作为 Release 正文，因此 CHANGELOG 新块英文段在第一个 `---` 前、中文段在后。[workflow·confirmed]

## 2026-12-16 18:15:45 +0800 — v2.10.8 发布核验与独立审计结论

- 独立只读审计（scope-auditor）与主智能体结论一致：改动范围仅 `_buildToggleIcon` 关闭态；设备选择对勾（`Icons.check`+success）、扫码关闭按钮（cameraForeground）、删除按钮（error）等不误改；helper+对比度测试足以锁住本轮真实映射，无需新增 widget/plugin 测试。[审查·confirmed]
- 发布核验：run `49771772852` 全绿、CI `103 tests passed`、Release `v2.10.8` 4 资产与 tag 指向均正确（详见 progress.md）；Release 正文按 workflow awk 仅含英文段，与历史一致。[CI·实测]
- 文档一致性：`README*.md`/`android/README*.md` 中「与自动 Enter 同款绿色对勾」已限定为「开启态」；CHANGELOG 说明为桌面端行为未变（仅版本号同步），避免把 `APP_VERSION` 改动误写成「代码零改动」。[代码·confirmed]

## 2026-12-16 19:43:51 +0800 — v2.10.9 独立气泡菜单设计与验证

- 「刷新连接↔更多功能操作」的既有间距是 8dp（`menuTop = 按钮 bottom + AppSpacing.sm`），不是顶部两格横向 12dp；用户要求的所有单元格间距即 8dp。横向两列保持 12dp 才能同时对齐内容区左右 16dp 边距（改 8dp 会使左列左移成 20dp）。[代码·confirmed]
- 间隙点击是独立气泡改造的新风险：原面板行间只有 1dp 分割线，改 8dp 后 5 项产生 4×8dp 死区，点间隙会穿透 backdrop 关菜单；在 `MenuCellColumn` 外层加 `GestureDetector(behavior: opaque, onTap: (){})` 吸收，子级 InkWell 优先，列外仍触发 backdrop；已用组件测试 + 真实 MainPage 探针验证。[审查+实测·confirmed]
- 单气泡阴影在 `SingleChildScrollView` 下会被视口硬裁、遮罩下几乎不可见，去掉后视觉干净且无裁切；层次由 surfaceRaised + 圆角 + 8dp 间距表达。[预览·confirmed]
- 真实 MainPage 360×780 实测：右侧 5 气泡 186..344（高 49、间距 8，首气泡 top=按钮 bottom+8）；左侧 3 设备气泡 16..174（高 49、间距 8，与右侧逐行对齐，横向间距 12）；空态气泡沿用旧文案与折行高度（约 91dp，旧面板同样折行，属既有行为）；点间隙不关菜单、点 backdrop 先收子菜单再收主菜单。[实测·confirmed]
- `auto_scroll_text_test.dart` 旧夹具仍用已删除的整块面板/旧底色；已改为真实 `MenuCell`/`MenuCellColumn` + 主题，设备行补 18dp 对勾位，保持设备行与菜单行严格等高断言。[代码·confirmed]

## 2026-12-16 19:50:38 +0800 — v2.10.9 发布核验

- run `49788824135` 全绿、CI `107 tests passed`、flutter analyze 0 issue；Release `v2.10.9` 4 资产与 tag 指向 `321fe26` 均核验通过；不下载 APK、不装 DEB。[CI·实测]
- 仅 Android UI 布局 + PC 版本号同步，PC 行为/协议零变化；本机 PC 2.10.7 继续运行，新 APK 可直接连接，电脑端无需重装。[代码·confirmed]

## 2027-01-01 10:51:24 +0800 — 双端审查基线

- origin/main 与本地 16a5a83 一致，工作区干净，已安装 2.10.9、GNOME X11、自启已开。目录审计 0 ERROR，2 项既有告警为根文档及被忽略的构建空目录。
- 已保存地址探测不比较设备身份，正式连接先设为成功才检查不匹配，ACK 只检查当前设备。桌面每 200ms 翻转候连图标、Linux 的原生操作间接依赖隐藏自定义菜单。手机暖白、暖黑和琥珀色分布于主题、遮罩、系统启动底色及状态点。
- 旧 PWF 使用二级阶段标题，不符合新版检查器的三级标题格式；按仓库规则只增量追加，不重排已完成的历史。

## 2027-01-01 11:28:45 +0800 — 2.11.0 回归记录

- 图标方框出现在测试渲染器禁用资源字体的预览中。加载真实 MaterialIcons 和中英文字体后，设备、扫码、自动回车、删除与关闭等图标均可辨。正式流程从打包字体清单提取实际字体，按构建 SDK 的码位用 fc-query 核对全部 11 个引用。
- 本机直接运行 Gradle 会沿用旧 local.properties 的 2.10.4。用 Flutter 入口构建，aapt 读取成品为 2.11.0+26。发布准备步骤按两处版本和标签交叉检查。签名成品仍须由流水线检查。
- 同一身份和地址重扫不再拆除正常会话，清空草稿隔离上一句的迟到失败。模拟重启、备注清空、设备身份补齐、改名时删除再添加、写盘失败和并发更新均有覆盖。
- 隔离 Xvfb 的 Qt 输入框与两个 WebSocket 客户端实测通过。验证了中文、表情、语音分段、单次回车、旧版/带号回执、暂停同步广播、剪贴板恢复、断开清理与网页来源限制。只使用临时回环端口和虚拟桌面。
- 桌面仍使用可信网络内的明文 WebSocket。核对目标身份与限制网页 Origin 不构成客户端认证。旧端不提供分段执行结果，建议双端一起升级。Android 实机相机、输入法及特定 ROM 的表现仍待真机核验。

## 2027-01-01 11:35:56 +0800 — v2.11.0 发布证据与部署复核

- [构建 53082362566](https://github.com/kevinlasnh/Voicing/actions/runs/53082362566) 结论 success，Prepare、Linux、Android、Publish 通过，手动发布按设计跳过 Windows。CI 的 Python 162、Flutter 137 项用例全部通过，Flutter analyze 无问题。成品检查记录为 2.11.0+26，配置与全部 11 个 MaterialIcons 字形通过。负向验证可拦截漏字及旧版本号。运行器对部分现有 Action 的 Node 20 声明有弃用提示，本次以 Node 24 成功执行。
- [Release v2.11.0](https://github.com/kevinlasnh/Voicing/releases/tag/v2.11.0) 已正式发布，标签指向 0c471a8db6e4ad21f56928d83ef012f293af5ed3，正文双语齐全。核对流水线生成的三条校验值及清单本身摘要，均与 GitHub 资产元数据一致。未下载发布 APK。
- voicing.apk 32,907,955 B，SHA-256 0b03d8d81677d493af53c715520611b0d38ac00f9b87665750f1143738469db8。
- voicing-linux-amd64.deb 76,756,062 B，SHA-256 774d7da98dbc56d394fb01cd8526c4973840c3f4b69562d58120119df33e1b5b。
- voicing-linux-x86_64 77,773,472 B，SHA-256 49fa2f3c53c3a7f3f9167eb45c50f8f54d5dbf0e85edeb9741de2d1caea5009d。与 DEB 中的二进制、安装文件和实际进程文件均一致。
- SHA256SUMS.txt 255 B，SHA-256 7d36d1dba803162a825bab0874afb3fa0559032a6206146dcacef0d6265077fa。
- 隔离 D-Bus 托盘菜单实测等待亮暗交替、暂停灰度、勾选回读、自启写入/关闭与退出。线上桌面复查只查询设置并用心跳连接测试。测试用二维码的 1、2、3 地址样例均被 ZXing 和 ZBar 完整解码，离线时无可识别二维码。OpenCV 4.6 对三地址中文名样例有一次未能解出，尚未在手机相机上核验。

## 2027-01-01 12:39:24 +0800 — 2.11.0 的二维码窗口崩溃定位

- 用户反馈点开即闪退。系统日志确认 SIGSEGV。私有 Xvfb 与独立 D-Bus 在旧安装包上复现，GDB 显示 QAction → QWidget::show → QXcbWindow::create → wmClass → argv0BaseName → QCoreApplication::arguments → strlen。离屏测试没有触发 XCB 首次建窗。参照 [Qt 5.15 的 XCB 实现](https://github.com/qt/qtbase/blob/5.15/src/plugins/platforms/xcb/qxcbintegration.cpp) 明确实例名与应用名。
- 发布包与本机 Qt 均为 5.15.19，但 PyQt5 的宽松范围让 CI 解析到了 5.15.13，本地为 5.15.11。最小事件循环对照中，前者在显示窗口后读取到 0 个参数，后者在两种 SIP 下均能读取到传入参数。Linux 固定本地实测的绑定与运行库组合，保留其他平台约束。
- 仅禁用 GLX 时旧包仍会崩。只传 -name voicing 即可两次开关成功。单文件包自带 C++ 库另与本机 Mesa 依赖冲突，Qt 控件走 xcb 的普通绘制路径并防止影响外部编辑器。已用当前会话临时标识恢复实际程序，现场解码验证了设备标识与两处监听地址，手机已重连。
- 新版打包后使用私有托盘宿主真实点击菜单、用 Esc 关闭、重开并通过菜单退出。单测外增加 Linux 成品检查，避免源代码和发布包环境不一致。桌面含已运行实例时测试副本无法占用相同端口，验证的是等待网络状态的窗口，正式替换后另验实际二维码。

### 输入法确认与截图隐私（2027-01-01 12:50:19 +0800）

- Android [InputConnection](https://developer.android.com/reference/android/view/inputmethod/InputConnection) 用 composing region 标记尚可修改的文字。Flutter [TextEditingValue.composing](https://api.flutter.dev/flutter/services/TextEditingValue/composing.html) 暴露范围，[buildTextSpan](https://api.flutter.dev/flutter/widgets/TextEditingController/buildTextSpan.html) 默认给这段文字加下划线。应用读取状态变化，既不识别屏幕像素也不监听麦克风停止事件。
- 本地控制器在连接就绪、同步开启、已有有效非空组合范围、当前范围消失或折叠且前缀未改时发出新增后缀。静默计时属于收尾逻辑。新测试覆盖输入法在组合期间多次替换候选，最后仅移除标记也应立即发送一次。
- 用户授权使用真机截图并要求脱敏。公开图只保留原图的控件与键盘，替换完整状态栏和目标栏，两块保留区域的 679650 个像素与原图解码结果逐点一致。原始附件只留本地，避免从图片元数据或透明覆盖下取回设备标识。

## 2027-01-01 12:59:08 +0800 — Linux 复发原因与实机验证边界

- 旧程序临时传入窗口名只能保护当前进程。通过应用菜单重启会再次运行 2.11.0，启动日志确认了这个区别。已将修复编入程序并替换本机软件包，通过系统桌面入口启动 2.11.1。窗口名、设备身份和实际监听地址均匹配，扫码探测成功后正常自动收起。
- 验证过程中，向真实窗口模拟 Esc 时弹窗在按下时隐藏，虚拟键盘仍报告按键未松开，造成拖动被取消。已仅释放该键，复核无卡键，用户确认恢复。成品测试所有按键只在 Xvfb 与独立总线内执行，用户桌面不发送测试按键。
- 本机日志另有多次 PNG 剪贴板被当作 UTF-8 文本读取的异常，造成语音输入失败。独立 Xvfb 下用项目图标复现并验证修复，粘贴中文到真实 Qt 文本框后原图 570637 字节一致。非 PNG 解码错误及内容变化仍安全中止，禁止覆盖未知内容。

## 2027-01-01 13:05:35 +0800 — 发布依赖与实际回执

- GitHub Actions 首次运行 53091589770 在 Ubuntu 22.04 的成品验证中中断，未创建标签。打包日志列出 libxcb-icccm.so.4、libxcb-keysyms.so.1、libxcb-shape.so.0、libxcb-xinerama.so.0 未解析，XCB 插件加载失败。用本机动态链接结果与包管理器核对对应库，实跑工作流打包片段，确认构建机的 9 项运行依赖与 DEB 的 Depends 一致。
- 实际这次已连接却未输入的情况中，桌面收到了请求并明确回复 applied=false。PNG 头在旧文本剪贴板后端引起 UTF-8 解码异常，发生在按粘贴键之前。13:03:11 从正常桌面入口切换到包含 PNG 支持的本地构建后，连续四次实际语音都返回 applied=true。
- 独立 Xvfb 内使用回环 WebSocket、Qt 文本框和 PNG 做了两段增量、一次回车、一次手动输入、暂停拦截的端到端验证。返回编号、文本、原图均正确，测试结束无残留按键。

## 2027-01-01 13:14:53 +0800 — 正式发布与本机安装核验

- [发布工作流 53092257975](https://github.com/kevinlasnh/Voicing/actions/runs/53092257975) 完成，结果 success。发布时 main、标签 v2.11.1 与构建提交均为 2a81b75fe28a52aa889c57b98275e784936421c4。[正式版](https://github.com/kevinlasnh/Voicing/releases/tag/v2.11.1) 已公开，双语说明与本地对应版本一致。APK、Linux DEB、Linux 独立文件、SHA256SUMS.txt 共四项，手动发布流程按设计跳过 Windows。
- DEB 的 SHA-256 为 `023178e1add7fced207f82f85c3f4d66dc78e435e73eade631c6c085044ef91c`，含 9 项运行依赖。本机同时装有部分 i386 包，校验时按 amd64 指定架构后全部满足。包内程序、安装路径、托盘实际进程与独立发布文件的 SHA-256 均为 `613ca36a8dc81f52386131c9fee56bd4dc560f4c471b9dab75d96918a3e67d94`。
- 在独立的虚拟桌面与无外部路由的网络里验证发布程序。无网络时窗口保留，网络恢复后在原窗口出现可解码二维码，监听消失后不保留过期二维码。额外完成五次打开、解码、关闭。安装后从实际路径重测了二维码、扫码回执、文字与截图还原。未要求用户重新扫码，未用手机实拍扫码替代自动化验证。
- 真实会话观察到重启后已有一个连接，临时心跳探测期间增加到两个，退出探测后仍有一个。设备身份匹配、同步启用、连接图标亮度稳定。探测未向用户桌面发送文字或按键。

## 2027-01-01 13:29:05 +0800 — Android 扫码框居中的根因和跟踪边界

- 旧页面在识别事件未提供尺寸时取相机控制器的输出尺寸。0c471a8 拆出 PairingScanner 后只读取 capture.size，本地锁定的 mobile_scanner 5.2.3 的 Android 实现在 returnImage 关闭时仍给角点，却没有 image 字段，Dart 把缺省尺寸设为 Size.zero。因此控制器走了中央框回退，网络配对仍然成功。
- 用原生方法通道返回 400 × 600 的相机输出，事件不给图片，取景区 300 × 480。修复前首点为 (60, 150)，修复后按 0.8 倍缩放并左右各裁 10，首点为 (54, 80)。保留原有外扩留白，使四角线不盖住二维码。真实手机传感器未接入本机测试。
- 举起手机后可能持续收到同一二维码的更新。若按旧逻辑在第一次探测时拒绝所有后续帧，角标会停住。若每次检测都重启 680 毫秒的动画，角标又难以到达目标。保留首次吸附的时间线，单独用 80 毫秒平滑跟随同一设备的角点，结果变色独立执行。空帧、缺角和位置未变的重复帧均不触发重新配对。
- 本机 2.11.1 仍有一个手机连接，发布哈希前缀 613ca36a8dc8，两个 9527 监听。与该标签对比，桌面源码仅版本字符串不同，协议和 Android 原生桥无变化。保留运行中的桌面安装可避免无意义的会话中断。

## 2027-01-01 13:34:07 +0800 — 跟随时延与发布前检查

- 53094663123 在发布任务前主动取消，未创建 v2.11.2 标签。初版在角点突然平移 (80, 144) 时需要等待一帧才能追上。测试改为读取第一帧四条实际路径，原始瞬时位差为 164.73 个逻辑像素，先证实失败，再调整跟随。
- 最终参数取代此前 80 毫秒方案。一次检测返回后按四个顶点中的最大变化同步推进，最多剩 3 个逻辑像素在 40 毫秒内完成。该界限仅描述收到新角点后的软件补间，真机传感器、解码耗时和实际帧率不在本机模拟范围内。

## 2027-01-01 13:41:11 +0800 — 发布资产和离线扫码验证

- [工作流 53095179897](https://github.com/kevinlasnh/Voicing/actions/runs/53095179897) 已成功。[v2.11.2](https://github.com/kevinlasnh/Voicing/releases/tag/v2.11.2) 公开发布，标签和构建均为 e95a17b3e8d6b8bdd0602b2b4ff1e04904d1fe0b。产物核验通过 Android 2.11.2+28、打包配置、11 个图标字形、Linux X11 托盘成品和 DEB 版本。
- 正式 APK 为 32,918,702 字节，GitHub 提供的 SHA-256 为 `1a7f26a613dc09f0f93a9e477a3d795b93e483960dddc1c7dc9bb1da3347c389`。根据 APK、DEB、Linux 独立程序的发布摘要及文件名按工作流顺序复算，结果和 SHA256SUMS.txt 资产的长度及摘要一致。
- 针对 71 帧不含扫码层的模拟相机图像，ZXing 逐帧识别并核对示例内容，OpenCV 成功解码 44 帧。剔除前 320 毫秒的取景阶段后分别向 Android 事件通道回放 63 帧和 41 帧，两次均正确跟踪同一台设备，配对成功且只保存一条记录。这项验证覆盖完整帧与缺帧，不代表真机 ML Kit 识别率。

## 2027-01-01 19:07:51 +0800 — 双端绿灯与输入线程阻塞

- 本机实际运行 Linux 2.11.1。两次启动分别留下 19:02:01、19:03:23 开始的 xclip 文本读取进程。后者仍是 Voicing 的直接子进程，等待超过三分钟。新开的同类读取很快能结束。旧进程退出时有四个连接处理器尚未结束，未看到对应的文本处理完成日志。
- 2.11.1 图片路径使用有时限的 xclip，普通文本仍由 pyperclip 调用无时限的 communicate。输入工作线程只有一个，因此新连接可以完成握手和心跳，粘贴却一直排队。无法从现有记录断言最初是哪一个剪贴板来源停止了响应。
- 根目录旧计划混有多种阶段格式，整份文档的原生格式校验失败。保留历史，仅按当前格式追加阶段。目录审计基线为 0 错误、2 项提示（根文档和已有构建空目录）。

## 2027-01-01 19:17:25 +0800 — 输入线程恢复与故障边界

- 初始实测中旧版在读取超时设为 0.1 秒时，超过 0.6 秒仍在等待。新版默认一次读取合计 2 秒。隔离桌面测试中，完全不应答时 2.098 秒收到失败回执，同期另一个连接能正常完成握手和心跳。模拟只对 UTF8_STRING 不应答的来源后，改用 text/plain 读取成功，原内容恢复。
- 同一连接随后连续发 6 段中文，最终文本完全一致。仅按一次回车，手动提交成功，PNG 的 570637 字节还原。慢读取时断线且选择区换人，旧请求未打出文字和回车。应用接受粘贴后的业务结果仍由目标应用决定。
- 逐字模拟按键的替代方案在 Qt 输入框漏掉中文和表情，因此未采用。完全无法读取时不能把未知选择区当空文本覆盖。明确区分按键前剪贴板超时和按键后恢复失败，后者禁止重放。原手工提交、语音增量及老版本 ACK 兼容性均保留。
- 读取超时的早期测试暴露出根据异常命令行下标推断格式不可靠，已改为由读取处携带目标类型。当前会话的 sudo 直接调用受 no_new_privs 限制，桌面用户服务实测可按原有 sudo -n 授权执行。

## 2027-01-01 19:24:32 +0800 — 正式发布与回归证据

- [工作流 53130911944](https://github.com/kevinlasnh/Voicing/actions/runs/53130911944) 结果 success。[v2.11.3](https://github.com/kevinlasnh/Voicing/releases/tag/v2.11.3) 标签和发布构建都指向 cd952c6795519fe7ad0e5780be72af730ea044b4，已公开发布。Android 检查通过 2.11.3+29、配置和 11 个图标字形。APK、DEB、Linux 独立程序的发布摘要按工作流顺序复算，与 SHA256SUMS.txt 摘要一致。
- DEB 摘要 ea1b3f06f9e15d977bd48fb8b43a9036dcf0e06ed095524abb0e917b8ca5f3d9。包内程序、独立发布资产、安装文件和实际运行进程的 SHA-256 均为 1014de9a39768e65e49fc83bb879572d5f4c2ee33d5606c99b22c3090538e637。
- 2.10.9 以 asyncio.to_thread 调用输入逻辑，文本读取也没有时限。2.11.0 为避免不同连接交错覆盖剪贴板，改为串行工作线程，使一次老问题扩展到后续所有连接。保留串行顺序并限制读写等待，比另起多个会争用剪贴板的线程更可靠。
- 已安装的正式版在模拟完全无响应时约 2.33 秒给出本次失败回执（含首次初始化）。原连接换格式可继续发送，紧接六段、回车和手动输入均与预期一致。临时修复版曾记录实际手机一段 122 字符的桌面处理耗时 351.1 毫秒，未核对私人窗口正文。正式版重启后已核对手机自动重连，手机新版尚未由本次任务安装。
