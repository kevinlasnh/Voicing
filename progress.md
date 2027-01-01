# 进度日志

## 会话：2026-06-13 18:25 CST

### 阶段 1：仓库元信息与长期记忆
- **状态：** complete
- **开始时间：** 2026-06-13 18:25 CST
- 执行的操作：
  - 按启动规则确认当前目录不在 L2 vault 下。
  - 读取 planning-with-files-zh skill 说明。
  - 检查仓库根目录，确认此前缺少 `task_plan.md`、`progress.md`、`findings.md`。
  - 读取 PWF 模板并查看仓库顶层结构。
- 创建/修改的文件：
  - 新增 `task_plan.md`
  - 新增 `findings.md`
  - 新增 `progress.md`

## 测试结果
| 测试 | 输入 | 预期结果 | 实际结果 | 状态 |
|------|------|---------|---------|------|
| Python 语法编译 | `python3 -m py_compile pc/voice_coding.py pc/voicing_protocol.py pc/device_identity.py pc/network_recovery.py pc/platform_utils.py pc/platform_keyboard.py pc/platform_autostart.py pc/platform_instance.py` | 无语法错误 | 通过，无输出 | pass |
| PC 单元测试 | `python3 -m unittest discover -s pc/tests` | 全部测试通过 | 29 个测试运行，27 个通过，2 个因缺少 `PyQt5` 导入失败 | blocked |
| Android 本地测试环境 | `command -v flutter` / `command -v dart` / `java -version` | 工具链可用 | Flutter、Dart、Java 未在 PATH 中发现 | blocked |

## 错误日志
| 时间戳 | 错误 | 尝试次数 | 解决方案 |
|--------|------|---------|---------|
| 2026-06-13 18:25 CST | 更新 PWF 时补丁上下文未匹配 | 1 | 重新读取三件套后使用更精确补丁 |
| 2026-06-13 18:25 CST | PC 单元测试导入 `voice_coding.py` 时缺少 `PyQt5` | 1 | 未安装依赖；记录为当前环境限制 |

## 五问重启检查
| 问题 | 答案 |
|------|------|
| 我在哪里？ | 阶段 5：交付总结 |
| 我要去哪里？ | 目录结构、核心代码、验证与总结 |
| 目标是什么？ | 全面说明当前仓库是在做什么 |
| 我学到了什么？ | 见 findings.md |
| 我做了什么？ | 见上方记录 |

### 阶段 2：目录结构与依赖梳理
- **状态：** complete
- 执行的操作：
  - 读取 `README.md`、`README.zh-CN.md`、`android/README.md`、`android/README.zh-CN.md`。
  - 读取 `pc/requirements.txt`、`android/voice_coding/pubspec.yaml`、`android/voice_coding/android/app/build.gradle`。
  - 读取 `protocol/voicing_protocol_contract.json`。
  - 查看 Android、PC 顶层文件列表和代码行数。
- 创建/修改的文件：
  - 更新 `findings.md`
  - 更新 `progress.md`
  - 更新 `task_plan.md`

### 阶段 3：核心代码阅读
- **状态：** complete
- 执行的操作：
  - 阅读 PC 端 `voice_coding.py` 中文本输入、WebSocket server、QR payload、主入口相关逻辑。
  - 阅读 PC 端 `voicing_protocol.py`、`device_identity.py`、`network_recovery.py`、`platform_utils.py`。
  - 阅读 Android 端 `voicing_connection_controller.dart`、`saved_server.dart`、`voicing_websocket.dart`、`connection_recovery_policy.dart`。
  - 阅读 Android 原生层 `MainActivity.kt` 和 Manifest。
  - 阅读协议契约测试、网络接口测试、保存设备测试。

### 阶段 4：验证与风险检查
- **状态：** complete
- 执行的操作：
  - 检查本地工具链：`python3` 可用；`python`、Java、Flutter/Dart 未在 PATH 中发现。
  - 检查 Python 依赖：当前环境缺少 `PyQt5`、`websockets`、`pyautogui`、`pyperclip`、`qrcode`、`psutil`，`PIL` 可用。
  - 执行 `python3 -m py_compile`，PC 端主要 Python 文件语法编译通过。
  - 执行 `python3 -m unittest discover -s pc/tests`，29 个测试中 27 个通过，2 个因缺少 `PyQt5` 导入失败。
  - 检查 `.gitignore`，发现 PWF 和仓库 agent markdown 当前被忽略。

### 阶段 5：交付总结
- **状态：** complete
- 执行的操作：
  - 准备向用户汇总项目用途、架构、运行方式、验证结果和风险点。
  - 完成中文总结交付。

### 阶段 6：初始化仓库级 Agent 配置
- **状态：** complete
- 执行的操作：
  - 确认仓库根此前没有 `CLAUDE.md` / `AGENTS.md`。
  - 新增 `CLAUDE.md` 与 `AGENTS.md`，内容基于已完成的仓库检查结果。
  - 配置内容覆盖项目定位、目录结构、核心运行行为、协议、开发命令、测试期望、发布规则和 agent 工作注意事项。
  - 运行 `diff -u <(tail -n +2 CLAUDE.md) <(tail -n +2 AGENTS.md)`，确认除 H1 外正文一致。
  - 运行 `git status --short --ignored --untracked-files=all`，确认两份文件当前被 `.gitignore` 忽略。
- 创建/修改的文件：
  - 新增 `CLAUDE.md`
  - 新增 `AGENTS.md`
  - 更新 `task_plan.md`
  - 更新 `findings.md`
  - 更新 `progress.md`

### 阶段 7：Ubuntu/Linux 可用性 Review
- **状态：** complete
- 执行的操作：
  - 阅读 `pc/platform_utils.py`、`pc/platform_keyboard.py`、`pc/platform_autostart.py`、`pc/voice_coding.py` 中 Linux 相关逻辑。
  - 阅读 README 中 Linux 支持说明和 GitHub Actions Linux 构建步骤。
  - 检查当前系统：Ubuntu 24.04.4 LTS、GNOME、Wayland，会话不满足项目当前 X11 运行前提。
  - 检查 X11 登录项，确认系统存在 `Ubuntu on Xorg`。
  - 检查 Python 依赖，确认当前环境缺少 PC 端 runtime 依赖且没有 `python3 -m pip`。
  - 检查系统依赖，确认 `libxcb-cursor0`、`xclip`、`xsel` 缺失。
  - 执行 `python3 pc/voice_coding.py --dev`，失败于缺少 `PyQt5`。
  - 执行 `PYTHONPATH=pc python3` 调用 `ensure_runtime_supported()`，确认 Wayland 下会主动报错。
  - 执行 Linux 相关纯单元测试 27 个，通过。
- 测试结果：
  - `python3 pc/voice_coding.py --dev`：blocked，缺少 `PyQt5`。
  - `ensure_runtime_supported()`：blocked，当前会话是 Wayland。
  - `python3 -m unittest pc.tests.test_platform_utils pc.tests.test_platform_autostart pc.tests.test_platform_keyboard pc.tests.test_network_recovery pc.tests.test_device_identity pc.tests.test_protocol_contract`：27 tests OK。

### 阶段 8：下次继续 Ubuntu 实机可用性修复
- **状态：** pending
- **记录时间：** 2026-06-13 19:28 CST
- 待做事项：
  - 用户决定本次先记录进度，下次继续完成 Ubuntu 可用性修复。
  - 下次应先让用户切换到 `Ubuntu on Xorg` 会话，再验证 `XDG_SESSION_TYPE=x11`。
  - 需要补齐系统依赖：至少 `libxcb-cursor0`，建议同时安装 `xclip` 或 `xsel`。
  - 需要建立可用 Python 运行环境并安装 `pc/requirements.txt`。
  - 完成后运行 `python3 pc/voice_coding.py --dev`，再用 Android 端扫码配对做端到端验证。
- 本次未执行的操作：
  - 未使用 sudo 安装系统包。
  - 未修改系统登录会话。
  - 未创建 Python 虚拟环境或安装 Python 包。

### 阶段 8：Ubuntu 环境复查
- **状态：** in_progress
- **记录时间：** 2026-06-17 CST
- 执行的操作：
  - 检查当前桌面会话变量，确认仍为 `XDG_SESSION_TYPE=wayland`、`DESKTOP_SESSION=ubuntu`。
  - 检查 Python 工具链，确认 `python3`、`pip3`、`python3 -m pip` 已可用。
  - 检查系统包，确认 `python3-pip`、`python3-venv`、`python3-pyqt5`、`python3-psutil`、`python3-pil` 已安装。
  - 检查 Linux 运行依赖，确认 `libxcb-cursor0`、`xclip`、`xsel` 仍未安装。
  - 检查 `pc/requirements.txt` 对应 Python 包导入和版本约束。
- 当前结论：
  - 仍需切换到 X11 会话。
  - 仍建议建立项目 venv 并安装 `pc/requirements.txt`，当前系统 Python 包版本与项目约束不完全一致。

### 阶段 8：Linux 当前系统代码适配讨论
- **状态：** in_progress
- **记录时间：** 2026-06-17 CST
- 执行的操作：
  - 阅读 `pc/platform_utils.py`，确认 Wayland 启动门禁集中在 `ensure_runtime_supported()`。
  - 阅读 `pc/platform_keyboard.py`，确认粘贴和 Enter 当前走 `pyautogui` 模拟按键。
  - 阅读 `pc/voice_coding.py::type_text()` 和 WebSocket 文本处理路径，确认手机端发送协议无需改动。
  - 搜索 README 和 Android 目录，确认现有文档明确 Linux 为 `Ubuntu 22.04+ GNOME X11`，Android 前端不参与桌面输入实现。
- 当前结论：
  - 为当前 Linux/Wayland 运行而改动时，优先范围是 PC 端后端/平台适配层。
  - 不应先动 Android Flutter UI 或协议。
  - 仅删除 Wayland 检查不够，必须替换或扩展 Linux 文本注入实现。

### 阶段 9：GNOME Wayland 同等 Windows 体验改造方案
- **状态：** in_progress
- **记录时间：** 2026-06-17 CST
- 执行的操作：
  - 使用 plan 工具拆解任务：现状确认、网络调研、方案对比、改造计划、PWF 同步。
  - 采样当前系统：Ubuntu 24.04.4 LTS、GNOME Shell 46.0、Wayland；portal 服务均已运行。
  - 通过 D-Bus introspection 确认 RemoteDesktop portal 支持键盘/鼠标/触摸，版本为 2。
  - 使用宿主 Web Search 与 `tavily-search` fallback 检索 XDG RemoteDesktop portal、libei、ydotool、wtype、GNOME Remote Desktop 相关资料。
  - 对照当前代码行号，确认现有输入链路为 `pyperclip` 写剪贴板 + `pyautogui` 触发 Ctrl+V/Enter。
- 当前结论：
  - Windows 同等效果要求自动写入当前光标、可自动 Enter、对 Android 端透明。
  - GNOME Wayland 下不应只删除启动门禁；必须引入新的 Linux 输入后端。
  - 推荐产品化方案是 RemoteDesktop portal 键盘会话；快速本机方案是 `wl-copy` + `ydotool` fallback。

#### 阶段 9 详细方案记录：让 Voicing 在当前 GNOME Wayland 上达到 Windows 同等效果
- **目标定义：**
  - 手机端扫码、连接、发送文本的行为保持不变。
  - PC 端在当前光标所在应用中自动输入手机发来的中文/英文文本。
  - Android 端 Auto Enter 语义保持不变：需要提交时，PC 端自动补发一次 Enter。
  - 尽量保持现有剪贴板恢复行为：写入临时文本、粘贴、短暂等待后恢复原剪贴板。
  - 对 Android Flutter UI、双端协议和 WebSocket/QR 连接模型透明，不引入新的手机端交互。

- **为什么不能只删除 Wayland 检查：**
  - 当前 `pc/platform_utils.py::ensure_runtime_supported()` 会在 Wayland 下直接阻断启动。
  - 即便删除这个阻断，`pc/voice_coding.py::type_text()` 仍依赖 `pyperclip.copy/paste` 写剪贴板，并调用 `platform_keyboard.paste_from_clipboard()`。
  - `pc/platform_keyboard.py` 当前用 `pyautogui.hotkey("ctrl", "v")` 和 `pyautogui.press("enter")` 模拟全局按键；这条路径适合 X11/Windows/macOS，但在 GNOME Wayland 下不可靠。
  - 因此核心不是“允许程序启动”，而是“替换 Linux Wayland 文本注入后端”。

- **代码改造边界：**
  - 主要修改 PC 端：
    - `pc/platform_utils.py`：把 Wayland 一刀切拒绝改为输入后端能力检测。
    - `pc/platform_keyboard.py`：从固定 `pyautogui` 改为可选择的输入 backend。
    - `pc/voice_coding.py::type_text()`：把剪贴板写入、粘贴、回车、恢复剪贴板封装到平台输入层，避免主业务函数知道 X11/Wayland 差异。
    - `pc/tests/test_platform_utils.py`、`pc/tests/test_platform_keyboard.py`：更新 Wayland 测试预期和新增 backend 选择测试。
  - 暂不修改：
    - Android Flutter UI。
    - Android 连接状态机。
    - `protocol/voicing_protocol_contract.json`。
    - QR payload/WebSocket 消息结构。

- **推荐架构：输入后端分层：**
  - 新增或重构为 `TextInputBackend`/`ClipboardBackend`/`KeyboardBackend` 组合。
  - 提供统一能力：
    - `type_text(text: str, auto_enter: bool)`
    - `paste_from_clipboard()`
    - `press_enter()`
    - `is_available()`
    - `describe_unavailable_reason()`
  - 后端选择顺序建议：
    - Windows：保留现有剪贴板 + Windows SendInput/pyautogui fallback。
    - macOS：保留现有剪贴板 + Command+V/Enter。
    - Linux X11：保留现有 `pyperclip + pyautogui`。
    - Linux GNOME Wayland：优先 RemoteDesktop portal keyboard backend。
    - Linux GNOME Wayland fallback：可选 `wl-copy`/剪贴板 + `ydotool` 发送 Ctrl+V/Enter。

- **产品化首选方案：XDG RemoteDesktop portal backend：**
  - 当前系统已经暴露 `org.freedesktop.portal.RemoteDesktop`，`AvailableDeviceTypes=7`，其中 bitmask `1` 是 KEYBOARD。
  - RemoteDesktop portal 支持 `NotifyKeyboardKeycode`、`NotifyKeyboardKeysym` 和 `ConnectToEIS`。
  - 第一版可优先使用 portal 的 `NotifyKeyboardKeycode`/`NotifyKeyboardKeysym` 发送 Ctrl+V 与 Enter，不直接接入 libei。
  - 典型流程：
    - 创建 RemoteDesktop session。
    - `SelectDevices` 请求 KEYBOARD。
    - `Start` session，接受 GNOME 授权提示。
    - 持有 session handle，后续粘贴时发送 Ctrl 按下、V 按下、V 释放、Ctrl 释放；Auto Enter 时发送 Enter 按下/释放。
  - 优点：
    - 符合 GNOME Wayland 安全模型。
    - 不需要 root，也不需要全局 `/dev/uinput` 权限。
    - 更适合作为 Voicing 的正式 Linux Wayland 支持方向。
  - 风险：
    - 首次启动或首次输入可能出现 GNOME 授权提示。
    - session 生命周期要处理好：portal session 被关闭、用户拒绝授权、锁屏/注销后断开。
    - D-Bus Request/Response 是异步模型，Python 实现要谨慎处理超时和错误。
    - `NotifyKeyboardKeysym`/`NotifyKeyboardKeycode` 对组合键和键码映射要做实机验证。

- **后续增强方案：libei / ConnectToEIS：**
  - 当前系统已有 `libei1` 和 `liboeffis1`，Ubuntu 包说明里 `libei` 是 Wayland emulated input client library，`oeffis` 用于 XDG RemoteDesktop portal D-Bus 通信。
  - `ConnectToEIS` 是更现代的输入事件通道；官方文档说明建立 EIS connection 后应只通过 EIS 发送输入事件，不能再混用 Notify*。
  - 不建议第一版直接做，因为 Python binding/ctypes/cffi 接入成本更高，测试面更大。
  - 可在 portal Notify* 后端跑通后作为第二阶段优化。

- **快速本机 fallback：`wl-copy` + `ydotool`：**
  - `wl-copy` 已存在，可用于 Wayland 剪贴板写入。
  - Ubuntu 仓库有 `ydotool`，它通过 Linux `/dev/uinput` 创建设备，能在 X11/Wayland 上模拟键盘输入。
  - 使用方式上可以让 Voicing 写剪贴板，然后调用 `ydotool key` 发送 Ctrl+V，Auto Enter 时发送 Enter。
  - 优点：
    - 实现快。
    - 效果最接近 Windows：全局当前焦点、自动粘贴、自动回车。
  - 风险：
    - 需要 `ydotoold` 常驻。
    - `ydotoold` 通常需要 `/dev/uinput` 权限，可能涉及 root、udev/group 或 systemd service 配置。
    - 安全边界较粗，因为它是系统级虚拟输入设备。
    - 不适合作为默认产品方案，但适合当前本机快速验证。

- **不推荐方案：`wtype`：**
  - `wtype` 依赖 Wayland compositor 支持 `virtual-keyboard` 协议。
  - 当前资料和 GNOME Mutter issue 均显示 GNOME 不支持该协议，因此不适合作为 Ubuntu GNOME 46 的主路径。

- **剪贴板实现建议：**
  - 第一版可以保留 `pyperclip`，但 Wayland 下优先探测 `wl-copy`/`wl-paste` 或 Qt Clipboard。
  - 更理想是把剪贴板读写抽象进 PC 平台层：
    - X11/Windows/macOS：现有 `pyperclip`。
    - Wayland：优先 `wl-copy`/`wl-paste` 或 Qt clipboard。
    - 若读取旧剪贴板失败，只记录 warning，不影响输入。
  - 粘贴本身不应由剪贴板模块触发，而应由 keyboard backend 负责。

- **启动检查改造建议：**
  - 当前 `ensure_runtime_supported()` 不应继续表达为“Wayland 不支持”。
  - 改为：
    - 检测当前平台和 session。
    - 在 Linux Wayland 下检查是否存在可用输入后端：RemoteDesktop portal 可用，或 fallback `ydotool` 可用。
    - 若没有可用后端，报明确错误：当前是 Wayland，但未能初始化 RemoteDesktop portal 键盘授权，也未找到可用 fallback。
  - 错误信息应指导用户如何处理，但不再默认要求切 X11。

- **测试计划：**
  - 单元测试：
    - Wayland 不再直接触发 RuntimeError。
    - RemoteDesktop portal 可用时 backend 选择 portal。
    - portal 不可用但 `ydotool` 可用时选择 fallback。
    - 两者都不可用时返回明确不可用原因。
    - `paste_from_clipboard()` 对不同 backend 调用正确。
    - `press_enter()` 对不同 backend 调用正确。
  - 本机集成测试：
    - 启动 PC 端，不再因 Wayland 直接退出。
    - Android 扫码连接成功。
    - VS Code 输入框、浏览器输入框、终端至少各测试一次文本输入。
    - 中文文本、英文文本、标点、换行/Auto Enter 分别测试。
    - 剪贴板恢复测试：输入前复制一段文本，Voicing 输入后确认剪贴板内容恢复。
    - 锁屏/解锁或 portal session 失效后，确认能重新初始化或给出清晰错误。

- **执行顺序建议：**
  - 第一步：先做输入后端抽象，不改变 Android 和协议。
  - 第二步：实现并 mock 测试 RemoteDesktop portal backend。
  - 第三步：实现 `ydotool` fallback，作为本机验证和失败兜底。
  - 第四步：修改 `ensure_runtime_supported()` 为能力检测。
  - 第五步：实机跑 PC 端 + Android 端端到端验证。
  - 第六步：若确认体验达标，再更新 README/CHANGELOG，把 Linux 支持从 “GNOME X11” 调整为 “GNOME X11 + GNOME Wayland beta” 或类似表述。

### 阶段 9：记录方案后准备提交与推送
- **状态：** in_progress
- **记录时间：** 2026-06-17 CST
- 执行的操作：
  - 用户要求“完成之后 push”。
  - 检查 Git 状态，确认当前 `task_plan.md`、`progress.md`、`findings.md` 被 `.gitignore` 忽略且未被 Git 跟踪。
  - 根据仓库全局 PWF 规则和本次 push 要求，准备从 `.gitignore` 中移除 PWF 三件套忽略规则。
  - 保持 `CLAUDE.md`、`AGENTS.md`、Python cache 等本地 agent/config/artifact 文件继续忽略，不纳入提交。

### 阶段 9：GNOME Wayland 输入后端实现
- **状态：** complete
- **记录时间：** 2026-06-18 CST
- 执行的操作：
  - 按用户确认的稳定推荐方案，在 PC 端实现 GNOME Wayland RemoteDesktop portal 键盘后端。
  - `pc/platform_keyboard.py` 新增统一 `type_text_at_cursor()`、Wayland `wl-copy`/`wl-paste` 剪贴板路径、RemoteDesktop portal Ctrl+V/Enter 后端。
  - `pc/platform_utils.py` 将 Wayland 启动门禁改为 RemoteDesktop portal 键盘能力检测，不再一刀切阻断 Wayland。
  - `pc/voice_coding.py` 移除业务层直接 `pyperclip` 操作，改为调用平台输入层。
  - 更新 `pc/tests/test_platform_keyboard.py`、`pc/tests/test_platform_utils.py` 覆盖 Wayland portal、剪贴板恢复、后端分支和启动能力检测。
  - 更新 `README.md`、`README.zh-CN.md`、`CHANGELOG.md` 记录 GNOME Wayland 支持与首次 RemoteDesktop 授权提示。
  - 建立 `.venv` 并安装 `pc/requirements.txt`；系统级安装 `libxcb-cursor0`、`xclip`、`xsel`。
  - 安装 Flutter 3.27.0 到 `~/development/flutter-3.27.0`，安装 Android SDK 到 `~/Android/Sdk`。
- 测试结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/platform_utils.py pc/platform_keyboard.py pc/platform_autostart.py pc/platform_instance.py pc/network_recovery.py pc/voicing_protocol.py pc/device_identity.py`：通过。
  - `.venv/bin/python -m unittest discover -s pc/tests`：63 tests OK。
  - `flutter analyze --no-fatal-infos --no-fatal-warnings`：通过，仍有 4 个既有 `withOpacity` info。
  - `flutter test`：通过。
  - `timeout 5s .venv/bin/python pc/voice_coding.py --dev`：启动到 WebSocket 监听 `192.168.50.113:9527` 后被 timeout 主动结束，证明当前 Wayland 会话下启动前置已通过。
  - `git diff --check`：通过。
  - `flutter build apk --debug`：用户询问后确认本次未改 Android native/Gradle，不需要继续；后台构建已停止，并还原由工具造成的 `pubspec.lock` 与 `gradlew` 权限变化。
- 当前结论：
  - 代码与前置验证已到 Android 实机扫码配对测试之前的状态。
  - 下一步应运行 PC 端常驻进程，并用 Android 手机验证扫码连接、文本输入、Auto Enter 与剪贴板恢复。

### 阶段 10：Android 实机扫码与端到端输入验证
- **状态：** pending
- **记录时间：** 2026-06-18 CST
- 待做事项：
  - 启动 `.venv/bin/python pc/voice_coding.py --dev` 并保持运行。
  - Android 端扫码当前 PC QR 或使用已保存设备连接。
  - 验证普通文本、中文文本、Auto Enter、空 commit 回车与剪贴板恢复。
  - 首次 Wayland 输入时如出现 GNOME RemoteDesktop 键盘授权提示，需要用户批准。

### 阶段 10：托盘菜单弹出修复
- **状态：** complete
- **记录时间：** 2026-06-18 CST
- 问题：
  - 用户反馈 PC 端启动后右键托盘不弹菜单。
- 执行的操作：
  - 检查 `ModernTrayIcon`，发现此前只在 `QSystemTrayIcon.Context` 激活原因下弹出自定义菜单。
  - GNOME/Ubuntu 托盘宿主不稳定地把托盘点击映射为 `Trigger` / `DoubleClick` / `Context`，只监听 `Context` 会导致右键或点击完全无反应。
  - 在 Linux 下为 `QSystemTrayIcon` 设置原生 `QMenu` 作为右键 fallback。
  - 将自定义菜单触发兼容 `Trigger`、`DoubleClick`、`Context`。
  - 新增 `pc/tests/test_voice_coding_tray.py` 覆盖托盘激活原因判断。
- 测试结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/tests/test_voice_coding_tray.py`：通过。
  - `.venv/bin/python -m unittest pc.tests.test_voice_coding_tray pc.tests.test_platform_keyboard pc.tests.test_platform_utils`：37 tests OK。
  - `.venv/bin/python -m unittest discover -s pc/tests`：65 tests OK。
  - `git diff --check`：通过。
- 注意：
  - 当前 9527 端口被 `python` pid 136115 占用，说明已有旧 PC 端实例在运行；需要重启 PC 端才能加载托盘修复。

### 阶段 10：记录进度并准备提交推送
- **状态：** in_progress
- **记录时间：** 2026-06-18 CST
- 执行的操作：
  - 用户要求先记录进度，然后 push。
  - 检查当前分支为 `main`，远端为 `origin`。
  - 检查待提交改动集中在 GNOME Wayland 输入后端、托盘菜单 fallback、测试、README/CHANGELOG 和 PWF 三件套。
  - 运行 `git diff --check`，结果通过。
- 待完成：
  - 创建 Git commit。
  - 推送到 `origin/main`。

## 会话：2026-06-18（晚）CST

### Linux 托盘前端交互修复（自定义菜单 → 原生菜单）
- **状态：** complete
- 问题：GNOME Wayland 上托盘右键弹两个菜单、图标每 200ms 抖动、启动左上角闪黑框。
- 执行的操作：
  - 细颗粒度审查 `pc/voice_coding.py` 托盘链路；定位 P0 双菜单回归来自上次 `c2bcf71` 同时设 `setContextMenu` + Context 触发自定义菜单。
  - 决策（用户选定）：Linux 改用系统原生 `QMenu`，自定义 Fluent 菜单仅 Windows/macOS 保留。
  - `on_tray_activated` 平台分流：Linux 右键交给 `setContextMenu`/宿主，左键/双击才 `_popup_native_menu()`，杜绝双菜单。
  - `update_icon` 加 `_current_icon_key` 去重，状态未变不 `setIcon`，消除 Linux SNI/AppIndicator 每 200ms 抖动。
  - Linux 跳过自定义菜单预热；QR 预热改为 `ensurePolished()` 不 `show()`，消除 Wayland 启动黑闪。
- 测试结果：
  - `unittest discover -s pc/tests` 69 OK；新增/更新托盘原生菜单路径测试。
  - 用户实机确认托盘交互正常（右键单菜单、左键同菜单、无黑闪）。

### GNOME Wayland portal 输入修复（D-Bus uint32 序列化）
- **状态：** complete
- 问题：手机端发文本触发 `RuntimeError: RemoteDesktop portal SelectDevices 调用失败: Expected type 'u' for option 'types', got 'i'`；后续 `NotifyKeyboardKeysym` 的 `state` 也有同样 `'u' vs 'i'` 问题。
- 执行的操作：
  - 探测 PyQt5 QtDBus：`QDBusArgument.add(value, QMetaType.UInt)` 生成 uint32。
  - 实证（对 live portal）：`SelectDevices.types` 用 `QVariant(QDBusArgument(uint))`；`NotifyKeyboardKeysym.state` 用裸 `QDBusArgument(uint)`，keysym 保持普通 int（本机 portal 内省期望 `(oa{sv}iu)`）。两者均经 live portal 验证通过。
  - 新增 `_dbus_uint()` / `_dbus_uint_variant()` 助手；更新 `pc/tests/test_platform_keyboard.py` 锁定新的类型化传参。
- 测试结果：
  - `py_compile` 通过；`unittest discover -s pc/tests` 69 OK。
  - 实机：portal 授权弹窗出现 = SelectDevices→Start 链路成功，uint 修复有效。

### GNOME portal 永久授权调研与决策
- **状态：** complete
- 调研（修好 tvly SSL 后联网）：GNOME `xdg-desktop-portal-gnome` 不保留 RemoteDesktop 授权，每次启动/重启必弹授权；无 `persist_mode`、无预授权 API（`persist_mode` 只对屏幕捕获生效）。GNOME 官方 issue #175 确认；KDE Plasma 6.3+ 已有预授权；GNOME 尚无，Chrome Remote Desktop 团队在推进标准 API。
- 决策（用户选定）：保持 portal 原样，接受每次启动一次授权点击。综合评估 portal 全面优于 ydotool（安全/零部署/可分发/跨发行版/前瞻性）；ydotool 仅"无弹窗"占优，代价是 `/dev/uinput` 权限降级 + 每用户都要配，不可作为已发布应用默认。ydotool 仅作可选 opt-in 留记，未实现。

### tvly CLI 代理修复（仓库外）
- 现象：宿主自带 WebSearch 实际未联网；tavily 走 clash-verge（127.0.0.1:7897）对 `api.tavily.com` SSL EOF（分流劫持到坏出口），但 tavily 直连本就可达。
- 修复：`~/.bashrc` 增加 `tvly()` 包装函数去掉代理变量直连 tavily；不影响其他工具走代理。

## 会话：2026-06-18（深夜）CST — 自定义菜单美化 + 原生菜单分隔条 + QR 闪烁修复迭代

### 自定义 Fluent 菜单（Windows/macOS）美化
- **状态：** complete（代码已落地；本机 Linux 走原生菜单，无法在当前环境肉眼确认，待 Windows 实机复核）
- 问题：菜单宽度偏大与文字不匹配；项之间有横条分隔。
- 执行的操作：
  - 实测 `ModernMenuWidget`：`sizeHint=164`，但 `adjustSize()` 给出 `200`（多约 36px）→ 右侧留白。
  - `show_at_position` 增加 `self.setFixedWidth(self.sizeHint().width())`，宽度收紧到 164（随最长文字自适应）。
  - `setup_ui` 删除 4 个 separator（qr/sync、sync/startup、startup/log、log/quit 之间）。
  - `_finish_open_animation` 第一版尝试 reorder（先 resize 再 show container）→ **未解决 QR 闪烁**（假设错根因）。
- 测试：新增 `CustomMenuLayoutTests`（无分隔条恰好 5 项、宽度收紧到 sizeHint）；`unittest discover` 71 OK。
- 注意：这些改动对 Linux 原生菜单无效（Linux 不走 ModernMenuWidget）。

### Linux 原生菜单分隔条
- **状态：** complete + 用户实机确认
- 问题：用户在 Linux 看到的分隔条来自 `_setup_native_context_menu` 的 4 个 `addSeparator()`。
- 修复：删除原生菜单 4 个 `addSeparator()`，菜单变平铺无横条。
- 用户确认：菜单正常，无分隔符。✅

### QR 弹窗闪烁修复（迭代两版）
- **状态：** in_progress（第一版无效；第二版消除"下方第二个 QR"，但"到达中心时自身闪动"仍存）
- 现象：点「显示 QR 码」→ QR 从右上角飞到中心，到达瞬间在中心 QR 下方闪出第二个 QR 再消失。
- **第一版（无效）**：`_finish_open_animation` reorder（先 `_restore_dialog_geometry` 再 `container.show()`）→ 用户反馈仍闪，假设错根因。
- **第二版（部分成功）**：新理论——打开动画期间顶层窗口是大 `canvas_rect`（QR 在旧缓冲中部约 y400），收尾时窗口**可见状态下** resize+move（原点从托盘→中心），Mutter 把上一帧旧缓冲按**新原点**重显 → QR 出现在「中心+偏移」= 中心下方。
  - 修法：收尾先 `hide()` 解除 surface 映射，不可见时 `_restore_dialog_geometry`，再 `show()` 出容器；期间保持 `_animation_mode=True` 让 `focusOutEvent` 延迟关闭检查直接 return。
  - 用户确认：**下方第二个 QR 不再闪** ✅，但**到达中心时自身会闪动一次**（新现象，待继续处理）。

### 待办（本次未解决）
- [ ] Linux 原生菜单宽度仍不自适应（用户反馈"宽度没有自适应"）。注：GNOME QMenu 理论上按文字自适应，需复核用户看到的具体表现（是否文字被截断 / 有多余留白 / emoji 导致偏宽）。
- [ ] QR 到达中心时自身闪动一次（第二版修复引入或暴露的新现象）。

### 原生菜单宽度收紧（用户反馈"右边空白多"）
- **状态：** complete（代码落地，待用户肉眼确认；padding 值可微调）
- 诊断：`actionGeometry` 显示每项占满整菜单宽（168px），但文本仅 84px → 默认 QMenu item 水平 padding 过大。
- 修复：`_setup_native_context_menu` 给 `native_menu` 加 `QMenu::item { padding: 6px 12px 6px 20px; }`（左 20 留勾选框位、右 12 收窄；不改颜色/边框，保留 GTK 原生外观）。offscreen 实测 168→134。
- 测试：`unittest discover` 71 OK。

### QR 自身闪动 — 整体梳理完成，方案待用户定（A/B）
- **状态：** in_progress（仅梳理，未改码；太晚了留到下次）
- 整体梳理结论：两个闪动同根——"从右上角飞入"效果要求动画期窗口是大 canvas（托盘→中心），收尾缩到 end_rect；而 Wayland 上**任何收尾的 resize 或 hide/show remap 都会闪**（可见 resize 闪重影 / hide-show 闪自身）。
- 两条整体改造路：A 改成"窗口恒定 end_rect 尺寸 + 位置移动 + 内容缩放 + 淡入"（无 resize，保留飞入，中等改动需重写动画）；B 砍飞入改"原地缩放+淡入"（最稳，无飞入）。待用户选。

## 会话：2026-06-19 CST — QR 弹窗改为中心直接出现

### QR 飞入动画移除
- **状态：** implemented，待用户手动启动肉眼确认
- 用户选择 B 方案：砍掉从托盘/右上角飞入，QR 弹窗直接在屏幕中心出现即可。
- 执行的操作：
  - `QRCodeDialog.show_from()` 不再构造 start rect，也不再调用旧 `_start_dialog_animation()`。
  - QR 窗口始终保持最终尺寸和中心几何，直接 `show()`，避免 Wayland/Mutter 上跨 canvas resize/remap 带来的重影和自身闪动。
  - 关闭路径也改为直接隐藏，不再飞回托盘锚点，避免关闭时复用同类几何动画问题。
  - 清理 `QRCodeDialog` 中旧飞行动画、快照 pixmap、`contentRect`、收尾 hide/show remap 等遗留代码；保留扫码成功态对勾动画。
  - 新增 `QRCodeDialogOpenTests`，锁定 QR 打开直接落在中心 rect，不走旧动画路径。
- 测试结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/tests/test_voice_coding_tray.py`：通过。
  - `.venv/bin/python -m unittest discover -s pc/tests`：72 tests OK。
  - `git diff --check`：通过。
- 待确认：
  - 用户手动启动 PC 端，检查「显示 QR 码」是否直接在中心出现且无闪动。
  - 顺便复核 Linux 原生菜单宽度收紧是否满足视觉预期。

## 会话：2026-06-19 CST — 整体前端逻辑 Review

### PC + Android 前端审查
- **状态：** complete
- 用户要求不继续改托盘，全面 review 整体前端代码是否还有逻辑错误。
- 检查范围：
  - PC：`pc/voice_coding.py` 的 PyQt 托盘、自定义菜单、Linux 原生菜单、QR 弹窗、QR 成功态、同步开关广播、run_tray UI 信号。
  - Android：`lib/main.dart`、`voicing_connection_controller.dart`、`voicing_websocket.dart`、`saved_server.dart`、`connection_recovery_policy.dart` 与 Kotlin native WebSocket bridge。
- 验证结果：
  - `.venv/bin/python -m unittest discover -s pc/tests`：72 tests OK。
  - `flutter test`：22 tests OK。
  - `flutter analyze --no-fatal-infos --no-fatal-warnings`：通过；仅 4 个既有 `withOpacity` info。
- 主要 review 发现：
  - Android native WebSocket `sink.add()` 是 fire-and-forget MethodChannel 调用，上层 `sendText()`/ping/shadow 的 try/catch 捕不到异步发送失败；可能出现输入被记录/清空但消息未发送到 PC。
  - PC 同步开关广播在新的 asyncio loop/thread 中对 `websockets` 连接对象执行 `send()`，这些连接对象属于 server loop；跨 loop 发送有兼容风险，可能导致 Android 端收不到即时 `sync_state`，只能等下一次 pong/文本响应同步。
  - Android QR 新设备替换确认发生在成功态展示之后；用户取消替换时，体验上会先看到成功再取消退出，语义不严谨但不是数据破坏问题。
  - PC QR 弹窗中心直接出现路径代码上成立，但仍待用户真实 GNOME Wayland 手测视觉效果。

## 会话：2026-06-19 CST — 整体前端 Review 问题修复

### 修复 review 发现的前端逻辑问题
- **状态：** implemented + verified，待 push
- 执行的操作：
  - Android `VoicingWebSocketSink.add()` 改为 `Future<void>`；native WiFi WebSocket 发送现在等待 MethodChannel 返回，`sendWebSocketMessage` 返回非 `true` 或 native 报错时会向上抛异常。
  - Kotlin `sendWebSocketMessage` 在 OkHttp `webSocket.send(message)` 返回 `false` 时返回 `send_failed`，成功时明确返回 `true`。
  - Android controller 的 `sendText()`、ping、shadow increment、commit auto-enter 路径改为 await 发送；发送失败时不再记录/清空已发送文本，必要时触发断开重连。
  - QR 连通性 probe 的探测消息发送改为处理 nullable future，并把发送失败记录为 probe 失败，避免未捕获异步错误。
  - Android QR 替换设备流程改为先执行 `_confirmScannedServer()`，用户接受后才展示扫码成功态、保存并重连；取消时不再先展示成功。
  - PC `AppState` 记录 WebSocket server 所属 `asyncio` event loop；同步开关即时广播用 `asyncio.run_coroutine_threadsafe()` 投递回 server loop，不再新建 loop/thread 操作已有 websocket 连接。
  - 新增 PC tray 测试覆盖 QR 中心直接打开，以及同步状态广播使用 server loop/loop 缺失时跳过。
- 测试结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/tests/test_voice_coding_tray.py`：通过。
  - `.venv/bin/python -m unittest discover -s pc/tests`：74 tests OK。
  - `~/development/flutter-3.27.0/bin/flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0；仅保留既有 4 个 `withOpacity` info。
  - `~/development/flutter-3.27.0/bin/flutter test`：22 tests passed。
  - `git diff --check`：通过。
- 用户约束：
  - 本轮未执行 APK 编译。
  - 本轮未执行 deb 编译。

### 提交与推送
- **状态：** complete
- Git commit：`0349c64 Fix frontend send and sync state handling`
- Push 结果：已推送 `main -> origin/main`

## 会话：2026-06-19 CST — Linux terminal 输入失效调查

### 普通输入框可输入但 terminal 不生效
- **状态：** investigation complete，待用户确认修复策略
- 执行的操作：
  - 阅读 `pc/platform_keyboard.py`，确认 GNOME Wayland 当前通过 RemoteDesktop portal 发送 `Ctrl+V` 来触发剪贴板粘贴。
  - 检查本机 GNOME Terminal schema，确认默认 paste keybinding 是 `<Control><Shift>v`。
  - 联网检索 GNOME Terminal 官方快捷键、XDG RemoteDesktop portal `NotifyKeyboardKeysym` 文档、GNOME Shell Introspect 权限限制。
  - 本机调用 GNOME Shell `GetWindows` / `GetRunningApplications`，均返回 `AccessDenied`，说明不能默认依赖该私有接口识别当前焦点窗口。
  - 探测 AT-SPI 和 wl-clipboard primary selection：AT-SPI 可列出应用但焦点识别不够稳定；`wl-copy --primary` / `wl-paste --primary` 可用。
- 结论：
  - 根因是 terminal 默认粘贴快捷键不是 `Ctrl+V`，而是 `Ctrl+Shift+V`；当前程序对所有 Wayland 目标都只发 `Ctrl+V`。
  - 推荐后续修复：为 Linux Wayland portal 后端增加 paste strategy（`ctrl-v` / `ctrl-shift-v` / `shift-insert`），并在写剪贴板时同时写 CLIPBOARD 与 PRIMARY。短期若只修用户当前 terminal，可让 Wayland terminal 模式发送 `Ctrl+Shift+V`。

## 会话：2026-06-19 CST — GNOME Wayland Terminal 粘贴模式实现

### AT-SPI Auto 检测 + 手动粘贴模式
- **状态：** implemented + verified，待用户手动启动测试
- 执行的操作：
  - `pc/platform_keyboard.py` 新增 `PasteMode`：`AUTO` / `NORMAL` / `TERMINAL` / `COMPAT`。
  - GNOME Wayland RemoteDesktop portal 粘贴序列改为按模式选择：
    - Auto：通过 AT-SPI 读取焦点 accessible；role/app 命中 terminal 时发送 `Ctrl+Shift+V`，否则发送 `Ctrl+V`。
    - 普通：固定 `Ctrl+V`。
    - 终端：固定 `Ctrl+Shift+V`。
    - 兼容：固定 `Shift+Insert`。
  - 当前 venv 没有 `gi`，因此检测器先尝试当前进程，失败后调用 `/usr/bin/python3` 只读查询 AT-SPI；查询失败时静默回退普通 `Ctrl+V`。
  - Wayland 写剪贴板时同时写 CLIPBOARD 和 PRIMARY，以支持 `Shift+Insert` 兼容模式；粘贴后尽量恢复原 PRIMARY。
  - Linux 原生托盘菜单和 Windows/macOS 自定义菜单都新增“粘贴模式”项，点击按自动 → 普通 → 终端 → 兼容循环。
  - 更新 README / README.zh-CN / CHANGELOG 的 GNOME Wayland 粘贴说明。
  - 新增/更新 `pc/tests/test_platform_keyboard.py` 和 `pc/tests/test_voice_coding_tray.py` 测试。
- 验证结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/platform_keyboard.py pc/tests/test_platform_keyboard.py pc/tests/test_voice_coding_tray.py`：通过。
  - `.venv/bin/python -m unittest discover -s pc/tests`：85 tests OK。
  - `git diff --check`：通过。
  - 本轮未执行 APK 编译。
  - 本轮未执行 deb 编译。
- 待用户手测：
  - 启动 PC 端后，默认粘贴模式显示“自动粘贴”。
  - 在普通输入框接收手机文本，应继续粘贴成功。
  - 在 terminal 接收手机文本，Auto 若识别到 terminal 应自动走 `Ctrl+Shift+V`；若未识别，托盘切到“终端粘贴”再测。
  - Auto Enter 仍由手机端设置控制，粘贴后再触发 Enter。

### 收尾复核
- **状态：** ready for manual test，未提交
- 收紧 AT-SPI fallback：只有 focused 对象缺失或明显落在 `gnome-shell` / 桌面壳层时，才扫描 ACTIVE terminal 兜底；若 focused 已是 Chrome/编辑器等普通应用，则按普通输入框处理，避免误发 `Ctrl+Shift+V`。
- 新增单元测试覆盖普通 focused app 不被 ACTIVE terminal 覆盖。
- 最终验证：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/platform_keyboard.py pc/tests/test_platform_keyboard.py pc/tests/test_voice_coding_tray.py`：通过。
  - `.venv/bin/python -m unittest discover -s pc/tests`：86 tests OK。
  - `git diff --check`：通过。
  - 本轮未执行 APK 编译。
  - 本轮未执行 deb 编译。

### 用户实测确认
- **状态：** complete，准备提交并 push
- 用户手动启动 PC 端测试后确认：当前版本在 terminal 里面也能自动输入。
- 该结果说明 GNOME Wayland Auto 粘贴模式在用户当前 terminal 环境中可识别 terminal 焦点并正确走 `Ctrl+Shift+V` 路径；普通输入框路径此前保持可用。

## 会话：2026-06-19 CST — 最新 PC / Android 代码全面逻辑复查

### 全面 review 与边界修复
- **状态：** implemented + verified，待用户确认是否提交/push
- 复查范围：
  - PC：`voice_coding.py` WebSocket 消息处理、ACK 清空策略、同步状态广播、托盘/QR、`platform_keyboard.py` 剪贴板/Wayland portal 粘贴路径。
  - Android：`voicing_connection_controller.dart` 连接/重连/扫码/shadow/commit 状态机、`voicing_websocket.dart` native WiFi WebSocket wrapper、Kotlin native bridge、主 UI 绑定。
- 修复的确定问题：
  - PC 输入层：若剪贴板已写入新文本后粘贴或 Auto Enter 失败，旧剪贴板/PRIMARY 可能不恢复；已将恢复逻辑放入 `finally`。
  - PC WebSocket ACK：文本注入失败时仍可能返回默认 `clear_input=true`，导致手机端清空尚未成功到达 PC 的输入；已改为仅注入成功时清空。
  - Android native WebSocket：重连/释放时调用 `close()`，若 native 连接尚未返回 id 或连接已失败，可能留下未处理 Future 错误；已改为 best-effort 幂等关闭。
- 新增测试：
  - `pc/tests/test_platform_keyboard.py` 覆盖粘贴失败仍恢复剪贴板。
  - `pc/tests/test_voice_coding_server.py` 覆盖 PC 注入失败时 ACK 不清空手机输入。
  - `android/voice_coding/test/voicing_websocket_test.dart` 覆盖 native sink `close()` 在 id 失败和 id 可用两种情况下的行为。
- 验证结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/platform_utils.py pc/platform_keyboard.py pc/platform_autostart.py pc/platform_instance.py pc/network_recovery.py pc/voicing_protocol.py pc/device_identity.py pc/tests/test_platform_keyboard.py pc/tests/test_voice_coding_server.py`：通过。
  - `.venv/bin/python -m unittest discover -s pc/tests`：88 tests OK。
  - `~/development/flutter-3.27.0/bin/flutter test`：24 tests passed。
  - `~/development/flutter-3.27.0/bin/flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0；仍只有既有 4 个 `withOpacity` info。
  - `git diff --check`：通过。
  - `dart format --output=none --set-exit-if-changed lib/voicing_websocket.dart test/voicing_websocket_test.dart`：通过。
- 本轮未执行 APK 编译。
- 本轮未执行 deb 编译。

## 会话：2026-06-19 CST — v2.9.5 Release 触发准备

### GitHub Actions APK / DEB 构建触发
- **状态：** ready to commit and push tag
- 确认 `.github/workflows/release.yml` 仅在推送 `v*` tag 时触发 release 构建；直接 push `main` 不会编 APK / Linux 包。
- 准备新版本 `v2.9.5`，因为现有最新 tag `v2.9.4` 已存在，不能复用。
- 已更新版本号：
  - PC `APP_VERSION=2.9.5`
  - Android `pubspec.yaml version=2.9.5+6`
  - README / README.zh-CN 徽章与 release tag 示例更新为 `2.9.5`
  - CHANGELOG 增加 `2.9.5` bilingual release block
- 已补 GitHub Actions Linux `.deb` 打包：
  - `build-linux` 继续上传 `voicing-linux-x86_64`
  - 新增 `voicing-linux-amd64.deb`
  - Release notes、SHA256SUMS 和 GitHub Release assets 均加入 `.deb`
- 本地验证：
  - `py_compile`：通过
  - `flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0，仅既有 4 个 `withOpacity` info
  - `flutter test`：24 tests passed
  - `dart format --output=none --set-exit-if-changed lib/voicing_websocket.dart test/voicing_websocket_test.dart`：通过
  - `git diff --check`：通过
- 按用户要求，本地未编 APK / deb；将通过 GitHub Actions 编译。

### GitHub Actions Linux CI 修复
- **状态：** implemented + verified，准备提交并重新触发 release workflow
- 已推送 `v2.9.5` tag 并触发 GitHub Actions run `27815558477`。
- 旧 run 结果：
  - Android APK：成功，release APK 已构建并上传 workflow artifact。
  - Windows EXE：成功。
  - macOS DMG：成功。
  - Linux binary / DEB：失败前被跳过。
  - Publish GitHub Release：因 Linux job failure 被跳过。
- 失败根因：
  - Linux job 在 `Run desktop validation` 执行 `python -m unittest discover -s tests` 时，headless runner 无图形会话，Qt 尝试加载 `xcb` 平台插件并 abort。
- 修复内容：
  - `.github/workflows/release.yml` 的 `build-linux` job 增加 `QT_QPA_PLATFORM=offscreen`。
  - `pc/tests/test_voice_coding_tray.py` 在导入 PyQt 前设置 `os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")`。
- 本地验证：
  - `../.venv/bin/python -m py_compile ... tests/test_voice_coding_tray.py`：通过。
  - `QT_QPA_PLATFORM=offscreen ../.venv/bin/python -m unittest discover -s tests`：88 tests OK。
  - `QT_QPA_PLATFORM=offscreen ../.venv/bin/python -c "from voice_coding import calculate_broadcast_addresses, get_all_local_interfaces; ..."`：通过。
  - `git diff --check`：通过。
- 本轮仍未在本地编译 APK 或 deb。

### v2.9.5 Release 发布完成
- **状态：** complete
- 已提交并推送 `ab749bf Fix Linux release validation on headless CI` 到 `main`。
- 已将 `v2.9.5` tag 更新到 `ab749bf` 并 force push 重新触发 release workflow；原因是旧 tag run 失败且 GitHub Release 尚未创建。
- 新 GitHub Actions run：
  - Run ID：`27815951469`
  - URL：`https://github.com/kevinlasnh/Voicing/actions/runs/27815951469`
  - 结论：success
- 发布页面：
  - `https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.5`
- 已确认 Release assets：
  - `voicing.apk`
  - `voicing-linux-amd64.deb`
  - `voicing-linux-x86_64`
  - `voicing-windows-x64.exe`
  - `voicing-macos-arm64.dmg`
  - `SHA256SUMS.txt`
- 本轮没有在本地执行 APK 或 DEB 编译，所有发布产物均由 GitHub Actions 构建。

## 会话：2026-06-19 CST — v2.9.6 Linux deb 启动修复

### deb 运行时误报修复
- **状态：** implemented + verified，准备提交并触发 `v2.9.6`
- 用户反馈：安装 `v2.9.5` 的 `voicing-linux-amd64.deb` 后，GNOME Wayland 启动弹出“没有可用的 RemoteDesktop portal 键盘能力”。
- 本机确认：
  - `dpkg -s voicing` 显示已安装版本为 `2.9.5`。
  - `/usr/bin/gdbus ... AvailableDeviceTypes` 返回 `(<uint32 7>,)`，portal 键盘能力本身可用。
  - `/opt/voicing/voicing --dev` 可复现打包版误报。
- 已按用户要求卸载错误 deb：
  - `sudo -n apt-get remove -y voicing`
  - 卸载后 `/opt/voicing` 与 `/usr/bin/voicing` 不再存在。
  - 未清理用户配置、日志或源码目录。
- 修复内容：
  - 新增 `platform_utils.system_subprocess_env()`，用于恢复/清理 PyInstaller frozen app 的 `LD_LIBRARY_PATH`。
  - `platform_utils` 的 `gdbus` portal 能力探测改用系统命令环境。
  - `platform_keyboard` 的 `wl-copy`、`wl-paste` 和系统 Python AT-SPI helper 也改用系统命令环境。
  - 版本更新到 `2.9.6`：PC `APP_VERSION=2.9.6`，Android `pubspec.yaml version=2.9.6+7`，README / README.zh-CN / CHANGELOG 对齐。
- 验证结果：
  - `../.venv/bin/python -m py_compile ...`：通过。
  - `QT_QPA_PLATFORM=offscreen ../.venv/bin/python -m unittest discover -s tests`：92 tests OK。
  - `~/development/flutter-3.27.0/bin/flutter analyze --no-fatal-infos --no-fatal-warnings`：No issues found。
  - `~/development/flutter-3.27.0/bin/flutter test`：24 tests passed。
  - 本地临时 PyInstaller frozen smoke test：能进入 WebSocket 监听阶段，不再报 portal 键盘能力不可用；offscreen 下系统托盘不可用为预期。
  - `git diff --check`：通过。
- 本轮未在本地打 APK 或 DEB；后续通过 GitHub Actions 产出 `v2.9.6`。

### v2.9.6 Release 发布完成
- **状态：** complete
- 已提交并推送 `cb12a21 Fix packaged Linux portal detection` 到 `main`。
- 已推送 `v2.9.6` tag 触发 GitHub Actions release workflow。
- GitHub Actions run：
  - Run ID：`27817118952`
  - URL：`https://github.com/kevinlasnh/Voicing/actions/runs/27817118952`
  - 首次结果：macOS `Create DMG` 因 `hdiutil: create failed - Resource busy` 失败；Android、Linux、Windows 均成功。
  - 处理方式：执行 failed-job rerun。
  - 最终结论：success。
- 发布页面：
  - `https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.6`
- 已确认 Release assets：
  - `voicing.apk`
  - `voicing-linux-amd64.deb`
  - `voicing-linux-x86_64`
  - `voicing-windows-x64.exe`
  - `voicing-macos-arm64.dmg`
  - `SHA256SUMS.txt`
- 已复核本机错误 deb 卸载状态：`dpkg-query` 无 `voicing` 包记录，`/opt/voicing` 和 `voicing` 命令入口均不存在；未清理用户配置、日志或源码目录。
- 本轮没有在本地执行 APK 或 DEB 编译，所有发布产物均由 GitHub Actions 构建。

## 会话：2026-06-19 17:42 CST — 公开文档同步 Linux 使用说明

### README / Android README / CHANGELOG 更新
- **状态：** complete
- 按用户要求更新公开文档，范围：
  - `README.md`
  - `README.zh-CN.md`
  - `android/README.md`
  - `android/README.zh-CN.md`
  - `CHANGELOG.md`
- 更新内容：
  - 说明 Linux/GNOME Wayland 日常推荐保持桌面端"自动粘贴"。
  - 说明自动粘贴会对普通输入框发送 Ctrl+V，对 terminal 焦点发送 Ctrl+Shift+V。
  - 说明托盘菜单包含粘贴模式，可手动切换自动 / 普通 / 终端 / 兼容。
  - 修正 Linux 开机自启说明：Ubuntu GNOME 通过 `~/.config/autostart/voicing.desktop` 登录后启动，不是 Windows 注册表。
  - 说明 GNOME Wayland 下程序可以自启，但 RemoteDesktop 键盘授权仍可能在登录或启动后要求用户手动允许。
  - Android README 补充手机端用户在 Linux/GNOME Wayland 桌面端配合使用时需要知道的自动粘贴与授权提示。
- 验证结果：
  - `git diff --check -- README.md README.zh-CN.md android/README.md android/README.zh-CN.md CHANGELOG.md`：通过。
  - `rg` 检查确认旧的"注册表方式" Linux 自启描述已移除。

## 会话：2026-06-19 CST — GNOME Wayland Auto 粘贴稳定性修复

### Terminal 偶发退回 Ctrl+V 调查与修复
- **状态：** complete
- 用户反馈：PC 端输入在 terminal 里仍偶发执行 `Ctrl+V`，没有稳定使用 `Ctrl+Shift+V`。
- 执行的操作：
  - 恢复 PWF 上下文，确认此前阶段 16 已实现 AT-SPI Auto terminal 检测和手动粘贴模式。
  - 复查 `pc/platform_keyboard.py`、`pc/voice_coding.py`、`pc/tests/test_platform_keyboard.py` 中 Auto 粘贴分支。
  - 本机 GNOME Wayland 下连续探测 `_get_focused_accessible_info()`，复现 AT-SPI 查询偶发 `None`，导致旧 Auto 逻辑把未知状态当普通输入框并发送 `Ctrl+V`。
  - 按用户“稳定识别最高优先级”的要求修改 `pc/platform_keyboard.py`：
    - AT-SPI helper timeout 从 `0.35s` 提高到 `0.8s`。
    - Auto 模式最多重试 3 次焦点检测。
    - 最近确认过 terminal 时保留短期 terminal 记忆。
    - 明确普通 app 才走 `Ctrl+V`；焦点未知或不可靠时走终端安全的 `Ctrl+Shift+V`。
    - 扩展 terminal app 名称集合，并同步系统 Python AT-SPI helper 内的识别表。
  - 更新 `README.md`、`README.zh-CN.md`、`android/README.md`、`android/README.zh-CN.md`、`CHANGELOG.md`，说明 Auto 模式在无法稳定确认焦点时会优先使用 terminal-safe `Ctrl+Shift+V`。
  - 补充 `pc/tests/test_platform_keyboard.py`，覆盖 retry、terminal cache、明确普通 app 清缓存、未知焦点 terminal-safe 等行为。
- 验证结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/platform_utils.py pc/platform_keyboard.py pc/platform_autostart.py pc/platform_instance.py pc/network_recovery.py pc/voicing_protocol.py pc/device_identity.py pc/tests/test_platform_keyboard.py`：通过。
  - `.venv/bin/python -m unittest pc.tests.test_platform_keyboard`：39 tests OK。
  - `.venv/bin/python -m unittest discover -s pc/tests`：97 tests OK。
  - `git diff --check`：通过。
  - 本机 GNOME Wayland terminal 焦点压力测试：连续 12 次 `_resolve_auto_paste_mode()` 均返回 `terminal`。
- 本轮未执行 Android analyze/test，也未执行 APK 或 DEB 编译。

## 会话：2026-06-19 CST — v2.9.7 Release 发布

### GitHub Actions release workflow
- **状态：** complete
- 执行的操作：
  - 更新版本号：PC `APP_VERSION=2.9.7`，Android `pubspec.yaml version=2.9.7+8`。
  - 更新 README / README.zh-CN 的版本徽章与 release tag 示例。
  - 将 CHANGELOG 的 Unreleased 修复说明落到 `2.9.7` 发布块。
  - 本地验证：
    - `.venv/bin/python -m py_compile ...`：通过。
    - `.venv/bin/python -m unittest discover -s pc/tests`：97 tests OK。
    - `~/development/flutter-3.27.0/bin/flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0，仍有既有 4 个 `withOpacity` info。
    - `~/development/flutter-3.27.0/bin/flutter test`：24 tests passed。
    - `git diff --check`：通过。
  - 提交并推送 `30854a1 Improve Linux terminal paste detection` 到 `origin/main`。
  - 推送 `v2.9.7` tag 触发 GitHub Actions。
- Actions 结果：
  - Run ID：`27824263798`
  - URL：`https://github.com/kevinlasnh/Voicing/actions/runs/27824263798`
  - 结论：success。
  - Windows EXE、macOS DMG、Linux binary/DEB、Android APK 和 Publish GitHub Release jobs 均成功。
- 发布页面：
  - `https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.7`
- 已确认 Release assets：
  - `voicing.apk`
  - `voicing-linux-amd64.deb`
  - `voicing-linux-x86_64`
  - `voicing-windows-x64.exe`
  - `voicing-macos-arm64.dmg`
  - `SHA256SUMS.txt`
- 本轮没有在本地执行 APK 或 DEB 编译，所有发布产物均由 GitHub Actions 构建。

## 会话：2026-06-19 CST — Auto Enter 可靠性修复

### Android commit / PC Enter ACK 链路修复
- **状态：** complete，未提交
- 用户反馈：自动 Enter 仍有问题，要求再次检查代码。
- 执行的操作：
  - 复查 PC `handle_client()`、`type_text()`、`press_enter()`、Wayland portal Enter 发送路径。
  - 复查 Android `sendText()`、shadow increment、`_finalizeShadowInput(forceEnter:)` 和 ACK 处理路径。
  - 查看本机 PC 日志，未发现近期 `press_enter` 相关异常；日志主要是此前 portal 能力探测和无托盘环境错误。
  - 修复 PC：
    - `AUTO_ENTER_SETTLE_DELAY_SEC` 从 `0.15` 提高到 `0.35`。
    - 新增 `press_enter_after_settle()`，粘贴稳定窗口后再发送 Enter，并把异常转换为 `False`。
    - WebSocket commit 分支现在 Enter 成功才 ACK `clear_input=true`；失败 ACK `clear_input=false`，不再让异常直接打断 handler。
  - 修复 Android：
    - `_finalizeShadowInput(forceEnter: true)` 发出空 commit 后不再立即清空输入框。
    - 成功清空改为等待 PC ACK，复用现有 `_handleMessage()` 对 `clear_input=true` 的清空逻辑。
  - 更新 `CHANGELOG.md` 的 Unreleased 修复说明。
  - 补充 `pc/tests/test_voice_coding_server.py` 覆盖 commit Auto Enter 成功/失败 ACK。
- 验证结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/tests/test_voice_coding_server.py`：通过。
  - `.venv/bin/python -m unittest pc.tests.test_voice_coding_server pc.tests.test_platform_keyboard`：42 tests OK。
  - `.venv/bin/python -m unittest discover -s pc/tests`：99 tests OK。
  - `~/development/flutter-3.27.0/bin/dart format --output=none --set-exit-if-changed lib/voicing_connection_controller.dart`：通过。
  - `~/development/flutter-3.27.0/bin/flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0，仍只有既有 4 个 `withOpacity` info。
  - `~/development/flutter-3.27.0/bin/flutter test`：24 tests passed。
  - `git diff --check`：通过。
- 本轮未执行 APK 或 DEB 编译。

## 会话：2026-06-19 CST — Android 到 PC 发送核心链路最终审查

### 发送后端审查
- **状态：** complete，未提交
- 用户实测 Auto Enter “还算不错”后，要求最终检查 Android 到 PC 的发送核心后端逻辑。
- 审查范围：
  - Android controller：`sendText()`、`_sendShadowIncrement()`、`_finalizeShadowInput()`、`_handleMessage()`、断线重连。
  - Android WebSocket：Dart `VoicingWebSocketSink`、native WiFi WebSocket wrapper。
  - Kotlin native bridge：`connectWifiWebSocket`、`sendWebSocketMessage`、OkHttp listener 事件回传。
  - PC：`handle_client()`、`type_text()`、`press_enter_after_settle()`、平台输入层 Enter/Paste。
  - 协议：Android/Python constants 与 `protocol/voicing_protocol_contract.json`。
- 审查结论：
  - Submit 发送：Android 发送成功后等待 PC ACK 清空；PC 注入失败时 ACK `clear_input=false`，不会误清手机输入。
  - Shadow 发送：increment 发送成功后才推进 `_lastSentLength`；PC 对 shadow ACK 不清空。
  - Auto Enter commit：Android 发送空 commit 后等待 PC ACK；PC Enter 成功才 ACK 清空，失败保留输入。
  - Native 发送：Kotlin `webSocket.send()` 返回 false 或未连接时会报错，Dart `sink.add()` 可捕获；不再 fire-and-forget。
  - 断线：connection generation 会丢弃旧连接消息，failure/closed 会触发重连路径。
  - 协议字段一致，无需更新 contract。
- 发现：
  - 未发现新的阻断级发送核心逻辑问题。
  - 残余非阻断点：commit 发送成功后 Android 会先记录 sent history，再等 PC ACK；如果 PC ACK false 后用户重试，历史可能重复，但不会丢文本。
- 本轮复用此前刚完成的验证结果：
  - PC `unittest discover -s pc/tests`：99 tests OK。
  - Flutter analyze：退出码 0，仍只有既有 `withOpacity` info。
  - Flutter test：24 tests passed。
  - `git diff --check`：通过。

## 会话：2026-06-19 CST — GNOME Wayland Auto 粘贴普通窗口误判修复

### 自动粘贴普通窗口回归修复
- **状态：** complete，未提交
- 用户反馈：自动粘贴模式下 terminal 能粘贴，但普通窗口不能粘贴。
- 执行的操作：
  - 复查 `pc/platform_keyboard.py` 的 `_resolve_auto_paste_mode()`、AT-SPI focused/active fallback 和系统 Python helper。
  - 确认根因：未知焦点无近期 terminal 缓存时仍默认返回 `PasteMode.TERMINAL`，导致普通窗口收到 `Ctrl+Shift+V`。
  - 修改 `pc/platform_keyboard.py`：
    - `_scan_atspi_desktop()` 在 focused 信息不可靠时返回 active accessible 信息，不再只找 active terminal。
    - `_resolve_auto_paste_mode()` 仅在明确 terminal 或近期 terminal 缓存有效时走终端粘贴；完全未知且无 terminal 缓存时走普通粘贴。
    - 同步 `_ATSPI_FOCUS_HELPER`，让系统 Python helper 也返回 active 普通窗口信息。
  - 更新 `pc/tests/test_platform_keyboard.py`，覆盖未知焦点默认普通、近期 terminal 缓存仍走终端、shell 焦点下 active 普通窗口走普通等路径。
  - 更新 `README.md`、`README.zh-CN.md`、`android/README.md`、`android/README.zh-CN.md`、`CHANGELOG.md` 的当前行为说明。
- 验证结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/platform_utils.py pc/platform_keyboard.py pc/platform_autostart.py pc/platform_instance.py pc/network_recovery.py pc/voicing_protocol.py pc/device_identity.py pc/tests/test_platform_keyboard.py pc/tests/test_voice_coding_server.py`：通过。
  - `.venv/bin/python -m unittest pc.tests.test_platform_keyboard pc.tests.test_voice_coding_server`：44 tests OK。
  - `.venv/bin/python -m unittest discover -s pc/tests`：101 tests OK。
  - `git diff --check`：通过。

## 会话：2026-06-19 CST — v2.9.8 Release 发布

### 发布前版本与验证
- **状态：** complete
- 用户要求更新并推送新的 GitHub Actions release。
- 执行的操作：
  - 检查 `.github/workflows/release.yml`，确认 release workflow 由 `v*` tag 触发，且要求 `CHANGELOG.md` 中存在对应版本块。
  - 将 `CHANGELOG.md` 的 Unreleased 内容落到 `2.9.8`。
  - 更新 `pc/voice_coding.py` 的 `APP_VERSION` 到 `2.9.8`。
  - 更新 `android/voice_coding/pubspec.yaml` 到 `2.9.8+9`。
  - 更新 README / README.zh-CN 的版本徽章和 release tag 示例到 `v2.9.8`。
  - 保留 Flutter 3.27.0 刷新的 `android/voice_coding/pubspec.lock`。
- 发布前验证结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/platform_utils.py pc/platform_keyboard.py pc/platform_autostart.py pc/platform_instance.py pc/network_recovery.py pc/voicing_protocol.py pc/device_identity.py pc/tests/test_platform_keyboard.py pc/tests/test_voice_coding_server.py`：通过。
  - `.venv/bin/python -m unittest discover -s pc/tests`：101 tests OK。
  - `~/development/flutter-3.27.0/bin/dart format --output=none --set-exit-if-changed lib/voicing_connection_controller.dart`：通过，0 changed。
  - `~/development/flutter-3.27.0/bin/flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0，仅既有 4 个 `withOpacity` info。
  - `~/development/flutter-3.27.0/bin/flutter test`：24 tests passed。
- 提交与推送：
  - 提交：`b80a398 Release v2.9.8 input fixes`
  - 已推送 `main`：`4733cce..b80a398`
  - 已推送 tag：`v2.9.8`
- Actions 结果：
  - Run ID：`27833313385`
  - URL：`https://github.com/kevinlasnh/Voicing/actions/runs/27833313385`
  - 结论：success。
  - Android APK、Windows EXE、macOS DMG、Linux binary/DEB 和 Publish GitHub Release jobs 均成功。
- 发布页面：
  - `https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.8`
- 已确认 Release assets：
  - `voicing.apk`
  - `voicing-linux-amd64.deb`
  - `voicing-linux-x86_64`
  - `voicing-windows-x64.exe`
  - `voicing-macos-arm64.dmg`
  - `SHA256SUMS.txt`

## 会话：2026-06-20 CST — 本机安装与自启验证记录

### v2.9.8 deb 与 GNOME autostart 检查
- **状态：** complete
- 用户要求卸载当前电脑上的 Voicing：
  - 检测到本机安装 `voicing 2.9.7 install ok installed`，入口 `/usr/bin/voicing`，实际文件 `/opt/voicing/voicing`。
  - 未发现正在运行的 Voicing 进程，未发现用户自启项。
  - 执行 `sudo -n apt-get remove -y voicing` 成功卸载旧 deb 包。
  - 复查确认 `dpkg-query` 无 `voicing` 记录，`command -v voicing` 无输出，`/opt/voicing` 不存在，未清理用户数据/日志。
- 用户随后安装从 GitHub 下载的最新 deb，并要求检查版本和开机自启：
  - `dpkg-query` 确认本机为 `voicing 2.9.8 install ok installed`。
  - GitHub latest release 确认为 `v2.9.8`。
  - `/usr/bin/voicing` 指向 `/opt/voicing/voicing`，实际二进制存在且可执行。
  - `~/.config/autostart/voicing.desktop` 存在，启用 `X-GNOME-Autostart-enabled=true`，并指向 `/opt/voicing/voicing`。
  - 当前桌面为 `ubuntu:GNOME` / Wayland，匹配 `OnlyShowIn=GNOME;`。
- 结论：
  - 本机已安装最新 `v2.9.8` deb。
  - GNOME 登录后自动启动已配置好；这不是系统服务级开机前启动，仍属于用户登录后的 autostart。

## 会话：2026-06-22 CST — Auto 粘贴 AT-SPI 稳定性调研

### GNOME Wayland 自动识别逻辑复查
- **状态：** complete，未改代码
- 用户反馈：当前自动粘贴仍不够稳定，要求先调研现有自动识别逻辑及改法。
- 执行的操作：
  - 阅读 `pc/platform_keyboard.py` 中 `PasteMode`、`_resolve_wayland_paste_sequence()`、`_resolve_auto_paste_mode()`、AT-SPI in-process/system-python helper、active fallback 和 terminal cache 逻辑。
  - 阅读 `pc/voice_coding.py` 中托盘粘贴模式切换逻辑，确认菜单仅循环切换 Auto/Normal/Terminal/Compat。
  - 本机采样 raw AT-SPI：Chrome 前台时 `FOCUSED` 连续返回 `gnome-shell/window`，`ACTIVE` 返回 Chrome。
  - 本机采样项目封装后的 `_get_focused_accessible_info()`：Chrome 前台 20/20 返回 Chrome/normal；Ghostty 前台 80/80 返回 ghostty/terminal，单次耗时约 289-575ms。
  - 联网查阅 AT-SPI/GNOME/RemoteDesktop portal 资料，确认 portal 只负责键盘事件，不能提供目标窗口类型；GNOME 私有窗口 introspection 不适合作为普通应用默认方案。
- 调研结论：
  - AT-SPI raw focused 不是稳定真相；当前 active fallback 在本机常用应用中有效，但“一次明确结果立刻决策”仍容易被短暂旧窗口/错误窗口影响。
  - 推荐把 `_resolve_auto_paste_mode()` 改成小时间窗口采样 + terminal/normal/uncertain 分类投票，保留 terminal cache 作为打平/全不确定兜底。

## 会话：2026-06-22 CST — GNOME Wayland Auto 粘贴采样投票实现

### 500ms 窗口采样投票
- **状态：** complete，未提交
- 用户确认采用 500ms 时间窗口，在稳定基础上窗口内能采几次采几次，并要求实现和测试。
- 执行的操作：
  - 修改 `pc/platform_keyboard.py`：
    - 新增 500ms AT-SPI 采样窗口、40ms 采样间隔、最多 8 个样本。
    - `_resolve_auto_paste_mode()` 改为对 `terminal` / `normal` / `uncertain` 分类投票，terminal 多数走 `Ctrl+Shift+V`，normal 多数走 `Ctrl+V`。
    - 票数打平或全不确定时保留 3 秒 terminal cache 作为兜底；明确 normal 多数会清 terminal cache。
    - 系统 Python AT-SPI helper 改为一次子进程内循环采样并输出 JSON list，避免每个样本重复启动 Python 导致 500ms 窗口实际只能采到 1 次。
  - 更新 `pc/tests/test_platform_keyboard.py`，覆盖 terminal 多数、normal 多数、打平使用 terminal cache、系统 helper 多样本解析、采样窗口 max samples 等路径。
  - 更新 `CHANGELOG.md`、`README.md`、`README.zh-CN.md`、`android/README.md`、`android/README.zh-CN.md`。
- 验证结果：
  - `.venv/bin/python -m unittest pc.tests.test_platform_keyboard`：45 tests OK。
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/platform_utils.py pc/platform_keyboard.py pc/platform_autostart.py pc/platform_instance.py pc/network_recovery.py pc/voicing_protocol.py pc/device_identity.py pc/tests/test_platform_keyboard.py pc/tests/test_voice_coding_server.py`：通过。
  - `.venv/bin/python -m unittest discover -s pc/tests`：105 tests OK。
  - `git diff --check`：通过。
  - 本机 sanity check：系统 Python helper 单次进程内采到 3 个 Ghostty 样本，Auto 判定 terminal；当前安装版 `/opt/voicing/voicing` 正在运行并占用 9527，因此未启动源码版覆盖用户当前会话。

## 会话：2026-06-22 CST — v2.9.9 Release 发布准备

### 版本同步与发布前验证
- **状态：** complete
- 用户要求推送 Actions，并确认 Android 代码是否更新。
- 结论：Android 业务代码未更新；本次只改了 Android README 文档和 `android/voice_coding/pubspec.yaml` 版本元数据，以便 release 产物版本同步到 `2.9.9+10`。
- 执行的操作：
  - `CHANGELOG.md` 新增 `2.9.9` 发布块。
  - `pc/voice_coding.py` `APP_VERSION` 更新为 `2.9.9`。
  - `android/voice_coding/pubspec.yaml` 更新为 `2.9.9+10`。
  - README / README.zh-CN 版本徽章和 tag 示例更新为 `v2.9.9`。
- 发布前验证结果：
  - `.venv/bin/python -m py_compile pc/voice_coding.py pc/platform_utils.py pc/platform_keyboard.py pc/platform_autostart.py pc/platform_instance.py pc/network_recovery.py pc/voicing_protocol.py pc/device_identity.py pc/tests/test_platform_keyboard.py pc/tests/test_voice_coding_server.py`：通过。
  - `.venv/bin/python -m unittest discover -s pc/tests`：105 tests OK。
  - `~/development/flutter-3.27.0/bin/flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0，仅既有 4 个 `withOpacity` info。
  - `~/development/flutter-3.27.0/bin/flutter test`：24 tests passed。
  - `git diff --check`：通过。
- 提交与推送：
  - 提交：`d57313b Release v2.9.9 paste stability`
  - 已推送 `main`：远端 `refs/heads/main` 指向 `d57313be0c19082b6bf2cd0e5ae63be44b9d2ea4`。
  - 已推送 tag：`v2.9.9`，远端 `refs/tags/v2.9.9` 指向同一提交。
- Actions 结果：
  - Run ID：`27927791710`
  - URL：`https://github.com/kevinlasnh/Voicing/actions/runs/27927791710`
  - 结论：success。
- 发布页面：
  - `https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.9`
- 已确认 Release assets：
  - `voicing.apk`
  - `voicing-linux-amd64.deb`
  - `voicing-linux-x86_64`
  - `voicing-windows-x64.exe`
  - `voicing-macos-arm64.dmg`
  - `SHA256SUMS.txt`

## 会话：2026-06-22 CST — 本机旧版卸载与 v2.9.9 安装确认

### PC deb 卸载与重装状态记录
- **状态：** complete
- 用户要求先卸载当前 PC 端 Voicing，以便下载新版；随后要求记录进度并 push。
- 卸载前状态：
  - `dpkg-query` 显示本机安装 `voicing 2.9.8 install ok installed`。
  - `command -v voicing` 返回 `/usr/bin/voicing`。
  - 发现两个运行中的 `/opt/voicing/voicing` 进程：`3260`、`3751`。
  - `~/.config/autostart/voicing.desktop` 存在，指向 `/opt/voicing/voicing`。
- 执行的卸载操作：
  - 先向旧的 `/opt/voicing/voicing` 进程发送 `SIGTERM`，复查后旧进程已停止。
  - 执行 `sudo -n apt-get remove -y voicing`，成功移除 `voicing 2.9.8` deb 包。
  - 复查确认当时 `voicing` 包不存在、`voicing` 命令不存在、`/opt/voicing` 不存在。
  - 删除旧的 `~/.config/autostart/voicing.desktop`，未删除用户数据或日志。
- 记录进度前复核到的新状态：
  - 用户已安装新版，`dpkg-query` 显示 `voicing 2.9.9 install ok installed`。
  - `command -v voicing` 返回 `/usr/bin/voicing`。
  - `/opt/voicing` 已恢复存在。
  - 当前运行中的新版进程为 `/opt/voicing/voicing`，PID：`57593`、`57596`。
  - GNOME 用户级自启文件已恢复存在，内容包含 `Exec=/opt/voicing/voicing`、`TryExec=/opt/voicing/voicing`、`OnlyShowIn=GNOME;`、`X-GNOME-Autostart-enabled=true`。
- 结论：
  - 旧版 `2.9.8` 已卸载完成。
  - 本机当前已安装并运行 `voicing 2.9.9`。
  - 自启项已经随新版恢复。

---
*每个阶段完成后或遇到错误时更新此文件*

## 会话：2026-07-28 CST — 阶段 33 续接与发布前收敛

### 上下文恢复与当前基线复核
- **状态：** in_progress
- 已重新完整读取 `planning-with-files-zh` skill，并运行 session catchup；恢复脚本未报告遗漏上下文。
- 已确认当前目录 `/home/kevinlasnh/Projects/Voicing` 未命中 Second Brain Path Guard，当前 goal 仍为 active，分支为 `main`。
- 当前未提交业务改动仍为 `.github/workflows/release.yml`、`pc/platform_keyboard.py`、`pc/tests/test_platform_keyboard.py` 与 PWF 三件套；根 `AGENTS.md` / `CLAUDE.md` 保持本地忽略且全文一致。
- 基线验证结果：
  - `.venv/bin/python -m unittest pc.tests.test_platform_keyboard`：55 tests OK。
  - `.venv/bin/python -m unittest discover -s pc/tests`：115 tests OK。
  - `git diff --check`：通过。
- 已确认两份本地 Agent Markdown 中仍有两处过时说明：system helper 已不再重复维护 terminal 名单，阶段 31 的修复也已经实施；发布前需同步更正。
- 决定补充 GNOME Wayland 启动时只读 AT-SPI 预热：后台采样并记录 readiness，不启动 Portal、不缓存粘贴模式、不发送按键，降低首次真实粘贴才初始化探测链的冷启动成本。

### 启动时只读 AT-SPI 预热
- **状态：** complete
- `pc/platform_keyboard.py` 新增 `start_wayland_focus_prewarm()`：仅 GNOME Wayland 创建 daemon thread，后台运行只读焦点采样；worker 只记录脱敏 readiness/votes/sample 元数据，异常不阻断应用启动。
- `pc/voice_coding.py` 在 runtime 支持检查通过后、网络与 WebSocket 启动前触发预热；该路径不会实例化 RemoteDesktop Portal backend、不会发送按键，也不会缓存后续粘贴模式。
- `pc/tests/test_platform_keyboard.py` 新增非 Wayland 跳过、daemon thread、脱敏日志和非致命失败测试；`pc/tests/test_voice_coding_tray.py` 新增启动顺序测试。
- 真实 Wayland 预热线程验证：6/6 样本均为当前 ACTIVE Chrome，`readiness=ready`，线程正常结束，`portal_backend_created=False`。
- 验证结果：
  - 键盘专项：59 tests OK。
  - 托盘/启动专项：13 tests OK。
  - 完整 PC suite：120 tests OK。
  - `py_compile` 与 `git diff --check`：通过。

### 发布配置、版本点与 Android 工具链复核
- **状态：** in_progress
- 已完整读取仓库根 Agent Markdown 和 Release workflow 的 Linux/发布段，确认验证矩阵、tag 发布顺序和 Release 资产清单。
- 已确认 Linux runner 与 DEB 控制文件均已加入 AT-SPI、system Python GI 和 `wl-clipboard` 依赖。
- 已定位 v2.9.10 需要同步的版本点：PC `APP_VERSION`、Android `pubspec.yaml`、CHANGELOG、根 README 版本徽章/tag 示例，以及四份中英文使用文档中的 Wayland Auto 语义。
- 当前 `flutter` 不在 PATH，历史固定 SDK 路径也不存在；正在继续定位本机 Flutter/JDK 17 工具链。

### v2.9.10 版本、文档与 Linux 产物
- **状态：** in_progress
- 已同步 PC `2.9.10`、Android `2.9.10+11`、CHANGELOG、根 README 徽章/tag 示例，以及根/Android 中英文 Wayland Auto 行为说明。
- 新文档明确：Auto 只依据当前 ACTIVE 窗口的可靠证据发送 Ctrl+V 或 Ctrl+Shift+V；unresolved/冲突时不发快捷键，并通过失败 ACK 保留手机文本。
- 根 `AGENTS.md` / `CLAUDE.md` 已同步修正 helper/terminal 名单和阶段 31 的过时说明；两份 SHA-256 一致，H1 正确，仍保持本地 ignore。
- 使用 `.venv` PyInstaller 6.19.0 完成 Linux onefile 构建，生成 59 MiB x86-64 ELF； standalone 副本摘要与原始 `Voicing` 一致。
- 首次按旧 workflow 方式构建 DEB 时发现包内容为 `kevinlasnh/kevinlasnh` 且 desktop 文件受 umask 成为 0664；已修改 workflow 固定元数据 0644，并使用 `dpkg-deb --root-owner-group`。
- 修复后本地 `voicing-linux-amd64.deb` 为版本 2.9.10、amd64，依赖包含 AT-SPI/Python GI/`wl-clipboard`，内容全部 `root/root`，可执行文件 0755、desktop/icon 0644。
- 发布链路复查发现 `voice_coding.type_text()` 仍显式传入 `restore_delay_sec=0.1`，覆盖了平台层新增的 Wayland 350ms 默认值；已删除该覆盖，使真实 WebSocket 路径按平台选择等待时间。
- 新增平台层 Wayland 默认恢复延迟测试与 server 调用契约测试；键盘专项现为 60 tests OK，server 专项 4 tests OK，`py_compile` / `git diff --check` 通过。由于此修复发生在首次 PyInstaller 构建后，最终发布前必须重建 Linux binary/DEB。

### Android 本地工具链恢复
- **状态：** in_progress
- 已安装 OpenJDK 17.0.19 与 aria2；未执行 `apt autoremove` 或删除其他系统包。
- 从官方地址下载并校验 Flutter 3.27.0 archive（MD5 `eb98aed421434e23be8869e66ea9db70`）与 Android command-line tools 12.0（ZIP integrity 通过）。
- Flutter 安装到 `/home/kevinlasnh/development/flutter-3.27.0`，Android SDK 根为 `/home/kevinlasnh/Android/Sdk`；已关闭 Flutter analytics 并接受 Android SDK licenses。
- 正在安装 API 35 platform/build-tools、platform-tools 与项目锁定的 NDK `27.0.12077973`。
- Android toolchain 最终由 `flutter doctor -v` 确认为 API 35、Build Tools 35.0.0、JDK 17、licenses 全部可用；Android Studio 与 Linux desktop clang/GTK 警告不影响 APK 构建。
- `flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0，仅 4 条既有 `withOpacity` info。
- `flutter test`：24 tests passed。
- `flutter build apk --debug`：成功，版本名 2.9.10、versionCode 11，APK 签名验证通过。
- `flutter build apk --release -Pvoicing.allowDebugReleaseSigning=true`：本地测试 release 构建成功，31.7 MB；ZIP 完整性、版本 2.9.10/11 与 v1/v2 签名验证通过。该 APK 使用明确允许的 Android Debug 证书，仅用于本地编译验证；正式 GitHub Release 仍由 CI Secrets 签名。
- Flutter 构建曾自动把已跟踪 `android/gradlew` mode 改为 executable；已恢复原始 0644，未夹带该无关改动。

### 最终自动化与 Linux 产物复核
- **状态：** complete（真实终端/普通输入框粘贴仍待用户配合）
- 最终源码重新验证：
  - `pc.tests.test_platform_keyboard`：60 tests OK。
  - 完整 PC suite：122 tests OK。
  - PC `py_compile`：通过。
  - `git diff --check`：通过。
- 在最终源码上重新运行 PyInstaller；最终 `Voicing` 与 `voicing-linux-x86_64` SHA-256 均为 `b15426135a60593587a8cb01309bfc2a6dfcda0ae5ff2aa2613e63c9d6c3be98`。
- 最终 DEB SHA-256 为 `92882486ad4dde80f22bf1b3f371bbb124c0359b3f348e7d4dbd346a310e927d`；包内二进制与 standalone 逐字节一致，版本/架构/依赖、`root/root` ownership 和 mode 均通过。
- `apt-get -s install` 确认本机可从已安装 2.9.9 升级到本地 2.9.10，所有新增运行依赖已满足；没有实际安装本地包。
- 最终 frozen smoke 在 offscreen/当前 Wayland 会话成功到达启动、网络枚举与 AT-SPI prewarm；prewarm 返回 ACTIVE Chrome，未创建 Portal。端口 9527 与系统托盘错误来自已运行的 2.9.9 和 offscreen 环境，是本次受控 smoke 的预期限制；timeout 后无最终 binary 残留进程。
- 普通窗口最终 20 轮压力采样：20/20 decision=normal，每轮 5—6 个可靠样本，全部为 Google Chrome `source=active_window`，0 terminal、0 uncertain。
- Release workflow YAML 解析通过，v2.9.10 changelog 提取模拟通过；版本点、UTF-8/LF、Agent Markdown 同步/ignore 与无旧公开语义扫描均通过。

## 会话：2026-07-28 CST — 全仓逐文件审查与 Agent Markdown 初始化

### 阶段 32：启动与上下文恢复
- **状态：** in_progress
- 已归一化当前工作目录为 `/home/kevinlasnh/Projects/Voicing`，未命中 Second Brain Path Guard。
- 已完整读取 `planning-with-files-zh` skill，并运行 session catchup；恢复脚本未报告未同步上下文。
- 已确认仓库根目录、PWF 三件套均存在，当前分支为 `main`，与 `origin/main` 同步，工作区启动时干净。
- 已确认当前根目录缺少 `AGENTS.md` 与 `CLAUDE.md`，尽管历史 PWF 曾记录过两份本地忽略文件；本次将依据当前仓库重新初始化。
- 下一步：排除 `.git/` 内部数据库后建立完整文件清单，逐文件检查并记录结论。

### 阶段 32：顶层文件与发布配置检查
- **状态：** in_progress
- 已建立完整清单：工作树 86 个文件、约 2.21 MB，启动时全部已跟踪。
- 已完整阅读 `.claude/` 的本机权限与热重启 Skill、`.github/workflows/release.yml`、根 `.gitignore`、中英文根 README、Android README、CONTRIBUTING 和 LICENSE。
- 已记录版本、架构、测试/发布命令、文档同步规则、仓库 Skill 历史例外与 `.gitignore` 约束。
- 下一步：检查 CHANGELOG、Android 工程全部配置/源码/测试、PC 全部源码/测试、协议和二进制资源元数据。

- 已逐行检查 CHANGELOG 1—660 行，确认 2.5.0—2.9.9 的架构、协议、平台、Release 与 Linux Wayland 演进；剩余历史版本继续核对。
- 已完成 CHANGELOG 余下历史版本检查，并完整阅读 Android 工程的 Flutter/Gradle/Manifest/XML/依赖锁/启动脚本等配置文件。
- 已完整阅读 Android 日志/主题/恢复策略/保存设备/协议/WebSocket 抽象，以及 `main.dart` 前 900 行 UI、菜单、输入框与扫码锁定逻辑。
- 已读完 `main.dart` 余下扫码校验、角点映射、动画 painter；已阅读 controller 前 400 行扫码 probe、替换确认和候选 IP 保存流程。
- 已读完 `voicing_connection_controller.dart`：保存地址候选轮询、generation 隔离、前台恢复、心跳、shadow/commit、ACK 清空、Auto Enter 与清理逻辑均已核对。
- 已完整阅读 Kotlin `MainActivity.kt` 和全部 Android 测试，核对 native WiFi 选路、OkHttp/EventChannel 生命周期、IME inset 以及当前测试覆盖/缺口。
- 已完整阅读 PC spec、依赖、设备身份、网络兼容、自启、单实例、平台工具、协议，以及 `platform_keyboard.py` 前 360 行输入/剪贴板/portal 初始化入口。
- 已读完 `platform_keyboard.py`：portal request/session、D-Bus uint、键序列、Auto 投票、AT-SPI in-process/system helper 和 Windows SendInput 均已核对。
- 已阅读 `voice_coding.py` 前 860 行，完成全局状态、日志、跨平台网络枚举/过滤/排序、QR 实际绑定 IP 优先与 WebSocket text/commit ACK 入口核对。
- 已继续阅读 `voice_coding.py` 861—1720 行，核对 ping/sync 广播、listener 动态重绑、自定义托盘菜单定位、粘贴模式切换与 QR dialog payload/动画前半。
- 已读完 `voice_coding.py` 和共享协议契约，完成 Linux 原生菜单、图标缓存、QR 成功态、主入口/单实例以及协议字段同步规则核对。
- 已阅读 PC 测试第一组：身份、自启、网络恢复、server ACK、三平台接口解析和 platform utils/portal/frozen 环境覆盖。
- 已完整阅读 576 行 `test_platform_keyboard.py`，确认 clipboard/PRIMARY、portal uint、键序列、AT-SPI 投票/cache/fallback 与 Windows Enter 的回归覆盖。
- 已读完 PC protocol/tray 测试，并完成全部 14 个二进制资源的类型、尺寸、摘要及 Gradle wrapper archive/manifest 检查。
- 已补读 `progress.md` 历史第 261—650 行，核对 Wayland、托盘、QR、Android 发送、Release 修复的实际演进与当前实现一致。
- 已补读 `progress.md` 余下历史与 `findings.md` 全文；PWF 历史上下文恢复完成。
- 已检查全部文本编码/换行、Git mode、软链接、敏感凭据标记与 ignore 规则：72 个文本均为有效 UTF-8/LF，14 个二进制已核验；未发现私钥或签名文件。

### 阶段 32：仓库级 Agent Markdown 初始化与验证
- **状态：** complete
- 已在仓库根创建本地 `AGENTS.md` 与 `CLAUDE.md`，两份文件均为 123 行、10885 字节，H1 均为 `# Repository Agent Markdown`。
- 两份配置基于本次逐文件审查整理了项目定位、目录职责、QR/WebSocket/ACK 数据流、Android 与 PC 分层、GNOME Wayland/托盘边界、按改动范围验证矩阵、Release、PWF/Git/凭据规则及已知风险。
- 已显式记录 `.claude/settings.local.json` 与 `.claude/skills/pc-hot-restart/` 为历史跟踪例外；未来仓库 Skill 需要 `.agents/skills/` 与 `.claude/skills/` 两份实体副本同步，且禁止写入凭据。
- `.gitignore` 已正确忽略根 `CLAUDE.md` / `AGENTS.md`、`.workflows/` 和 `.tmp/`，PWF 三件套仍保持跟踪，因此本次无需修改 `.gitignore`，也不会 force-add 两份本地 Agent 文档。
- 配置验证结果：
  - `cmp -s AGENTS.md CLAUDE.md`：通过，两份 SHA-256 均为 `bca0747cd9d42114573e179f80e89ffd09cdfd9e2b24c09c571e8dd39e0ac8f6`。
  - H1 检查：两份均为 `# Repository Agent Markdown`。
  - `git check-ignore -v AGENTS.md CLAUDE.md`：通过，分别命中根 `.gitignore` 第 108、107 行。
  - `file -bi`、CR 扫描和末尾字节检查：两份均为 UTF-8、无 CR、以 LF 结尾。
  - `git diff --check`：通过。
- 本次没有修改 PC、Android、协议或 Release 业务文件，按仓库验证矩阵不运行无关的 PC/Flutter 全套测试；提交范围仅为 PWF 三件套，两份 Agent Markdown 保持本地忽略。
- 已准备提交阶段 32 的 PWF 记录并推送 `main`；推送后将核验本地 HEAD、远端 `origin/main` 与最终工作区状态。

## 会话：2026-07-21 CST — GNOME Wayland 冷启动 terminal 粘贴误判重型调研

### Heavy Research 启动
- **状态：** in_progress
- 用户报告：开机后若未先在 terminal 手动触发一次 Ctrl+Shift+V，手机首次发送文本会走 Ctrl+V，且后续发送持续走 Ctrl+V。
- 已按 heavy-research 流程完成阶段 A 范围确认，限定为当前仓库的 GNOME Wayland PC 输入链路；本轮先调研并形成 deployment plan，不直接修改业务代码。
- 已创建会话目录 `.workflows/2026-07-21-175636/`，准备并行调查联网、源码和长期记忆三个维度。

### Heavy Research 三维取证与校验
- **状态：** complete，等待阶段 C 用户确认
- 并行完成 `web.md`、`source.md`、`memory.md`；三份报告的 `run_id` 均为 `2026-07-21-175636`。
- 联网报告首轮因一处代码参数使用省略号而触发格式校验失败，按流程自动重跑一次后通过。
- 三份报告均覆盖 12/12 叶节点，子问题优先级、三个必需小节、置信度、元数据和占位符检查全部通过。
- 已综合出首选方向：先补无文本内容的结构化诊断，随后采用 tri-state readiness gate、有界重采样和 portal 建会话前后成对采样；保留显式粘贴模式作为降级，不双发快捷键。
- 当前关键缺口：尚无现场日志证明失败时程序实际选择的是 Ctrl+V，还是选择 Ctrl+Shift+V 后 Shift 在 portal/terminal 侧未生效；必须在 deployment plan 中作为先诊断再修复的门槛。

### Deployment plan 生成与阶段收尾
- **状态：** complete
- 用户已明确接受 P0/P1 关键缺口，并授权生成 deployment plan、记录进度和 push。
- 已按 Heavy Research 阶段 D 模板生成 `.workflows/2026-07-21-175636/deployment-plan.md`。
- 计划采用诊断优先的分支部署：先记录 raw AT-SPI samples、helper 状态、最终 sequence 和 portal press/release；再根据证据只进入 classifier、portal chord 或 clipboard 中的一个修复分支。
- 计划明确禁止 unknown 全局默认为 terminal、禁止 Ctrl+V 与 Ctrl+Shift+V 双发；unresolved 超时改为保留 Android 文本并使用显式粘贴模式降级。
- 计划包含 13 个执行分支、逐步回滚、权限/数据/依赖风险，以及 10 次干净 GNOME 登录的实机验收门槛。
- 模板校验通过：无尖括号或省略号占位；所有可逆性和风险等级字段合法；`git diff --check` 待提交前统一执行。

## 会话：2026-07-28 CST — Ubuntu 22.04 GNOME Wayland 终端识别稳定性修复与 v2.9.10 发布

### 阶段 33：启动与证据恢复
- **状态：** in_progress
- 用户要求全面修复终端/非终端自动识别不稳定、terminal 中误发 Ctrl+V 并粘贴图片的问题；必须反复修复和测试，最终记录进度、推送并触发新的 GitHub Actions Release，全部资产成功后才能完成目标。
- 已归一化仓库路径为 `/home/kevinlasnh/Projects/Voicing`，未命中 Second Brain Path Guard；已完整读取仓库 Agent Markdown 与 `planning-with-files-zh` skill，并运行 session catchup，未报告未同步上下文。
- 启动时 `main` 与 `origin/main` 同步，已跟踪工作区干净；仅根 `AGENTS.md` / `CLAUDE.md` 作为忽略的本地配置存在。
- 已恢复阶段 31 的诊断优先结论：不能把 unknown 粗暴映射成 terminal、不能双发快捷键；应先区分 classifier、portal modifier 与 clipboard 根因，并在 unresolved 时保留 Android 文本。
- 已建立六步执行计划：实证基线 → 全链路审查 → 修复与测试 → Ubuntu Wayland 重复验证 → 版本/文档/推送/tag → Actions/Release 资产核验。
- 已确认当前实机环境为 Ubuntu 22.04 + GNOME Shell 42.9 + Wayland，系统 AT-SPI 依赖可导入；已安装应用仍为 v2.9.9。
- 已检查当日 Voicing 日志：当前版本完全缺少焦点样本、helper 状态、AUTO 决策和 portal 键事件诊断，无法从历史日志裁决现场故障分支。
- 已确认本机未安装 `wl-clipboard`、`xclip` 或 `xsel`；后续将把 clipboard backend 与文本写入成功纳入验证，避免旧图片剪贴板干扰判断。
- 已完整阅读 `platform_keyboard.py` 的剪贴板、portal、AUTO 投票、AT-SPI 主进程/system helper 与键序列实现，确认至少五个需要修复的边界：无 unresolved 状态、全 None 不 fallback、DFS stale focused 风险、首次 portal 前后证据丢失、键序列异常不补偿释放。
- 已完整阅读 576 行 `test_platform_keyboard.py` 与 Linux release/deb 配置，确认现有测试固化了 unresolved→Ctrl+V 和普通 focused 不查 ACTIVE 的旧行为，且 deb 未声明 AT-SPI 与 `wl-clipboard` 运行依赖。
- 已在当前真实 AT-SPI desktop tree 中复现跨应用 stale FOCUSED：钉钉仍标记 focused，而另一个窗口才标记 active；现有扫描器选择了钉钉并判 NORMAL。根因已从“可能”提升为实机确认。

### 阶段 33：第一轮实现
- **状态：** in_progress
- 已在 `pc/platform_keyboard.py` 实现 ACTIVE-window-first 扫描骨架：过滤 GNOME Shell/portal，按非 shell ACTIVE 应用选定目标，只在该 ACTIVE 子树内使用 focused 控件；跨应用多 ACTIVE 或无可靠 ACTIVE 时返回带原因的 unresolved。
- 已引入内部 terminal/normal/unresolved 三态与最小可靠票数/票差门槛，取消全 uncertain 自动退化为 Ctrl+V；超时 unresolved 会抛出输入失败，沿现有 ACK 语义保留手机文本。
- 已为首次 portal session 增加授权前/授权后两阶段识别与冲突 reconciliation；可靠 pre + post unresolved 可保留 pre，可靠结果冲突则安全取消。
- 已增加不含用户正文的 attempt 级日志：clipboard backend/文本长度、焦点样本 app/role/source/reason、投票、最终模式和 portal sequence。
- 已为 portal 部分键序列失败增加已按下按键的 best-effort 释放，并在失败时清 session。
- 已将 Wayland clipboard 改为要求 `wl-clipboard`，复制后回读校验；旧 clipboard 文本读取失败时不再错误恢复为空字符串，默认恢复等待提升到 350ms。
- `python3 -m py_compile pc/platform_keyboard.py` 已通过。
- 第一轮实机只读采样验证：修复后连续 5 个样本全部稳定选择真实 ACTIVE 的 Google Chrome frame，未再混入此前 stale 的钉钉 focused；投票为 normal 5、terminal 0、uncertain 0。
- 第一轮运行 `python3 -m unittest pc/tests/test_platform_keyboard.py` 时，45 项均因旧测试 `setUp()` 调用已移除的 terminal cache API 而失败；这是测试契约尚未迁移，不是运行代码导入失败。已记录并进入测试重写阶段，不重复运行同一旧测试。
- 已把 `test_platform_keyboard.py` 扩展到 52 项，覆盖 ACTIVE-first/stale-focused、三态置信门槛、稀疏/冲突/unresolved、重采样、portal 前后 reconciliation、unresolved 禁止发键、modifier 补偿释放、system helper fallback、clipboard 回读与缺少 wl-clipboard 的安全失败。
- 测试迁移后的首轮仅剩 1 项失败：只有 `role=terminal` 而 app 为空的有效样本被过早归为 uncertain；已把分类顺序改为“显式 unresolved reason → terminal role/app → shell/空 app uncertain”。
- 第二轮 `python3 -m unittest pc/tests/test_platform_keyboard.py`：52 tests OK。错误日志中的 portal failure traceback 来自刻意注入的补偿释放测试，测试本身通过。
- 首轮扩大到完整 PC suite 时共运行 88 项，键盘等已执行测试通过，但 4 个 test module 因系统 Python 缺少 `qrcode` 导入失败；这是依赖环境不足，已记录，下一步创建本地 `.venv` 安装锁定依赖后重跑。
- 首次 `python3 -m venv .venv` 因 Ubuntu 未安装 `python3.10-venv` / ensurepip 失败；命令留下的仅是忽略目录内局部 venv 骨架，计划安装系统包后用 `python3 -m venv --clear .venv` 安全重建。
- 已通过 `sudo -n apt-get` 安装 `python3.10-venv` 与 `wl-clipboard`，随后用 `python3 -m venv --clear .venv` 重建隔离环境并成功安装 `pc/requirements.txt` 全部锁定依赖。
- 使用 `.venv` 重跑完整 PC suite：112 tests OK；覆盖 ACK、网络、协议、托盘、平台层及新增 52 项键盘测试。输出中的 portal traceback 与 offscreen Qt warning 均来自预期测试分支，无失败。
- 已在与 PyInstaller 相同的“venv 无 gi → `/usr/bin/python3` helper”路径实机验证：in-process 样本为空，system helper 连续返回 5 个真实 ACTIVE 的 Google Chrome frame，最终稳定判 NORMAL。
- `wl-paste --list-types` 确认当前真实 Wayland clipboard 提供 UTF-8/text MIME，可在不暴露正文的前提下进行写入、回读和恢复验证。
- 已在进程内保存原文本剪贴板，使用随机 token 执行真实 `wl-copy` → `wl-paste` 相等校验，再恢复原文本并复核相等；`wl_clipboard_roundtrip=ok`。
- 对普通窗口 helper 路径执行 20 轮连续实机压力采样：20/20 决策为 normal，共 116 个样本全部来自真实 `active_window` 的 Google Chrome，0 个 unresolved reason，未再出现 stale 钉钉或 GNOME Shell 混入。
- 首次尝试通过 `gnome-terminal` 启动 45 秒临时窗口进行 terminal 压力采样，但 GNOME 的 focus-stealing prevention 没有把前台焦点从 Chrome 转给新窗口，因此 20/20 仍正确判为 Chrome normal；该轮不能作为 terminal 验收证据，已停止复用同一方法。
- 已确认临时 GNOME Terminal 的 AT-SPI frame 可见且 app 名为 `gnome-terminal-server`，但其 ACTIVE 状态会随桌面焦点时序变化；下一步改用 AT-SPI component focus 或用户真实点击建立可证明的终端前台状态。
- 继续尝试 AT-SPI frame `grab_focus()` 返回 false；查询 frame action 接口出现 AT-SPI Get 错误，深层遍历 terminal child 的 focus 尝试又超时。已按三次失败协议停止重复自动抢焦点方案，保留后续由用户真实点击终端后执行采样/粘贴验收的门槛。
- 第二轮代码审查进一步收紧多 ACTIVE 处理：优先 dialog/alert，其次 frame、window；同优先级出现多个真实窗口时返回 unresolved，不按同 app 名盲选。system helper 同步相同逻辑。
- system helper 不再复制 terminal 名单，helper 只返回 ACTIVE-first 证据，由主进程统一分类，减少双份名单漂移风险。
- 新增日志隐私测试，确认 app/role/source 可诊断但窗口标题不进入日志；新增 active window 内 terminal 控件识别测试。
- 第二轮完整 PC suite：115 tests OK。

### 阶段 33：终端实机验收续接检查点
- **状态：** in_progress
- 续接后再次执行当前前台只读探测，6/6 个可靠样本均来自 `Google Chrome/frame/active_window`，决策为 normal。
- 为避免误发，使用“20 轮全部判 terminal 才允许粘贴”的硬门槛进行定时验收；实际 20/20 轮仍为 Chrome normal，因此脚本按设计以 `FAILED_NO_KEYS_SENT` 退出，未改写剪贴板、未创建 Portal 会话、未发送任何按键。
- 随后启动基于 `/tmp/voicing-terminal-ready-v2910-7f3c` 的用户终端握手，等待约 90 秒未收到标记；已主动中断后台等待进程，没有遗留输入动作。
- 当前唯一未完成门槛仍是真实 terminal 前台采样与实际 Ctrl+Shift+V 粘贴验收；下一步由用户在空白终端执行就绪 `touch` 命令后再继续，不重复自动抢焦点路线。
- 在新的 15 分钟后台双场景验收器等待期间，基于当前工作树重跑完整 PC suite：122 tests OK；随后 `py_compile` 与 `git diff --check` 同样通过。
- 已再次逐段审阅 `pc/platform_keyboard.py` 的完整 diff，确认 pre/post Portal reconciliation、unresolved 零按键、ACTIVE-first/system helper 同步、clipboard 回读与恢复、modifier 逆序补偿和隐私日志之间没有发现新的发布阻断。
- 发布物一致性审计发现根中英文 README 仍写旧的约 21 MB APK 体积，而本地 v2.9.10 release APK 为 31.7 MB；已同步修正为约 32 MB，并全仓搜索确认其余 `2.9.9` 命中均为 PWF/CHANGELOG 历史记录。
- 后台双场景验收器连续跨三个目标回合都未收到用户在真实终端创建的 sentinel；为避免其稍后意外触发输入，已主动发送中断并确认进程以 130 退出，期间未创建 Portal 会话、未改写剪贴板、未发送按键。
- 当前所有可自动完成的代码审查、122 项 PC 测试、Android 测试/构建、Linux 构建、版本/文档/工作流与发布物审计均已完成；唯一剩余前置条件是用户参与的真实 Wayland terminal/normal 双场景验收。按目标三次阻塞协议，本轮在此标记 blocked，不提交、不 push、不打 tag。

### 阶段 33：Ghostty `Unnamed/frame` 实机根因与第三轮修复
- **状态：** in_progress
- 用户恢复目标并在真实终端触发新握手后，20/20 轮样本都稳定为 `Unnamed/frame/active_window`，决策均为 normal；全通过门槛正确输出 `FAILED_NO_KEYS_SENT`，没有创建 Portal 会话、写剪贴板或发送按键。
- 在用户停止操作后对同一 ACTIVE frame 进行只读身份诊断：AT-SPI PID 对应的 `/proc` `exe`、`comm`、`cmd0` basename 均为 `ghostty`，toolkit 为 GTK 4.14.5；子树仅 13 个节点（1 个 frame、12 个 panel），没有 FOCUSED、EDITABLE 或 terminal 角色。
- 根因由“焦点不稳定”进一步收敛为 Ghostty 的可访问性身份缺失：其 AT-SPI app name 为 `Unnamed` 且没有可用于分类的 terminal role。下一步新增只读取可执行文件 basename 的 `process_name` 身份信号，并同步主进程与 system-Python helper、补测试后重跑实机压力验收。
- 已实现 `process_name` 第三身份：主进程和 system helper 都从 AT-SPI PID 仅解析 `/proc` 可执行 basename；统一分类器同时检查 app/process，`Unnamed` 且无 process 时改为 uncertain，避免再次默认 Ctrl+V；日志只新增安全 basename，不记录 PID、参数、标题或正文。
- 新增 7 条回归，覆盖 helper 字段归一化、PID 到 basename、application PID fallback、`Unnamed+ghostty` terminal、无进程身份 unresolved、明确普通进程 normal 与日志隐私；键盘专项现为 67 tests OK。
- 当前真实 Ghostty ACTIVE 现场中，in-process 与 venv→system helper 两条路径均返回 `Unnamed/process=ghostty/frame/active_window`；最终连续 20/20 轮全部判 terminal，每轮 5–6 个 terminal 票、0 normal、0 uncertain。
- 完整 PC suite 已提升为 129 tests OK；`py_compile` 与 `git diff --check` 同时通过。
- 使用持久 `QCoreApplication` 模拟真实产品生命周期后，普通 Chrome 空文本 Portal 验收成功：pre/post 均 5 个 normal 票，最终 `portal_sequence=ctrl_v`，Ctrl/V 4 个事件全部成对完成，剪贴板恢复 MATCH。
- 通过 Ghostty 标准 D-Bus application `Activate` 聚焦现有窗口后，终端空文本 Portal 验收成功：pre 4 个、post 5 个 terminal 票，最终 `portal_sequence=ctrl_shift_v`，Ctrl/Shift/V 6 个事件完整按下/释放，剪贴板恢复 MATCH。
- 已启动专用 Ghostty proof 窗口并确认 ACTIVE 判 terminal；第二个独立非空 Portal 会话在 `Start` 授权处超时，未发送任何键，proof 未生成。该失败是重复新建授权会话的验收编排问题，不推翻前一会话已取得的真实 terminal 键序列证据。
- 为无人值守授权临时安装 Ubuntu 官方 ydotool，并在每次发送前确认 Portal modal 期间没有非 Shell ACTIVE 窗口；500ms Enter、2s Enter、`Space→Tab→Enter` 三种方式均未使 GNOME 42 chooser 返回，已按三次失败协议停止。ydotool 已卸载，专用 Ghostty 窗口和精确 `/tmp` 标记已清理，未执行 autoremove，未留下 core/proof。
- 已停止本机运行中的 Voicing 2.9.9 scope 并重启用户级 portal 服务，清除其唯一陈旧 session，同时释放 9527；该旧版后续不自动重启，避免干扰最终 frozen smoke。
- process identity 修复后的 PyInstaller binary 已重建；首轮新 DEB 检查发现当前 umask 令目录 mode 为 0775。workflow 现新增对 package root 全部目录显式 `chmod 0755`，不再依赖 runner umask，进入重新打包。

### 阶段 33：最终本地发布验收
- **状态：** complete（等待提交、tag 与 GitHub Actions）
- 已确认验收现场无 Voicing/frozen harness 残留进程、无 9527 监听、无可见 Portal session；旧版 2.9.9 未重新启动。
- 已将根中英文 README 与 `CHANGELOG.md` 补充为最终行为：Ghostty 的通用 `Unnamed` AT-SPI frame 使用当前 accessible 进程的可执行文件 basename 识别，分类与日志不读取窗口标题或剪贴板正文；DEB 权限明确为目录/可执行文件 0755、元数据/图标 0644。
- 已同步本地忽略的 `AGENTS.md` / `CLAUDE.md`，锁定 `process_name` 隐私边界、主进程/helper 同步规则与 DEB mode 约束；两份 SHA-256 均为 `354f279cfebcf9a5dea47090a8b4688b6403a7da19372d3413354cff14166c7d`，内容完全一致。
- 最终 Linux standalone `pc/dist/Voicing` 与 `pc/dist/voicing-linux-x86_64` 完全一致，SHA-256 均为 `e687dc9d8bc27b964c88132d13395706a3773bbf27fae8635e032422644c1382`。
- 最终 `pc/dist/voicing-linux-amd64.deb` SHA-256 为 `0a9169e479f3f1c63f4b6ae4a6756b144441cbc15b590845a50da5dada1f7573`；版本 2.9.10、amd64，Depends 包含 AT-SPI/Python GI/`wl-clipboard`，包内 owner 全为 root/root，目录与二进制 0755、desktop/icon 0644。
- 最终发布前验证重新执行：完整 PC suite 129 tests OK；PC `py_compile` 通过；Flutter analyze 0 问题；Flutter test 24 tests passed；Release workflow YAML 成功解析出 6 个 jobs；`git diff --check` 通过。
- 本轮实机门槛已判定完成：普通 Chrome 20/20 为 normal，真实 Ghostty 修复后 20/20 为 terminal；两侧真实 Portal 分别发送完整 `ctrl_v` 4 事件与 `ctrl_shift_v` 6 事件，所有 modifier 释放且 clipboard restore 均 MATCH。无人值守非空 proof 因 GNOME 42 授权 chooser 无法安全自动确认而停止，不再重复该失败路线。

### 阶段 33：首轮 GitHub Release 审计与 checksum 路径修复
- **状态：** complete
- 发布提交 `fa09391` 已推送到 `origin/main`，lightweight tag `v2.9.10` 指向同一提交；Actions run `30330984843` 的 Android、Windows、macOS、Linux、Release Notes 与 Publish Release 六个 job 全部成功。
- Release 已发布六个预期资产。独立下载后发现 `SHA256SUMS.txt` 虽包含五个正确摘要，但文件名保留 `android/`、`windows/`、`macos/`、`linux/` CI artifact 子目录，而 GitHub Release 资产为扁平 basename，导致标准 `sha256sum -c SHA256SUMS.txt` 无法找到文件。
- 使用仅移除路径前缀的流式校验后，五个 payload 均为 OK，证明二进制摘要本身正确。进一步核验：APK 为 2.9.10/versionCode 11、v1/v2 正式 RSA 4096 签名且非 Android Debug；DEB 为 2.9.10 amd64、依赖完整、root/root、目录/二进制 0755、元数据 0644；Linux 为 x86-64 ELF、Windows 为 x86-64 PE32+、macOS DMG 可识别。
- 已修改 workflow，在生成 checksum 时去除 artifact 子目录并增加 5 行/无斜杠断言；本次 Release 将只覆盖 `SHA256SUMS.txt`，不改动已验证通过的五个 payload，随后重新下载执行原生 `sha256sum -c`。
- 本地将 checksum 文件仅移除五个平台路径前缀后，原生 `sha256sum -c SHA256SUMS.txt` 五项全部通过；修正版 checksum SHA-256 为 `b394e7ec05f60325ea8e3bb0462eba8f0adcf9b999c630dee72c03988f2c50bc`。
- 首次从 `/tmp` 运行 `gh release upload` 因不在 Git 仓库中无法推断 repo，命令在上传前退出，Release 未发生变化；随后显式使用 `--repo kevinlasnh/Voicing --clobber` 成功只替换 `SHA256SUMS.txt`。
- 已从远端重新下载修正版 checksum，不做 sed/路径转换直接对已下载五个资产运行 `sha256sum -c`，APK、Windows EXE、macOS DMG、Linux DEB、Linux standalone 全部 OK；GitHub API digest 与本地修正版一致。
- Release `v2.9.10` 最终状态：非 draft、非 prerelease，六个资产齐全；Actions run `30330984843` conclusion=success；发布页面为 `https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.10`。
- 阶段 33 的代码修复、实机验收、全套自动化、main/tag 推送、Actions 构建、正式 APK/DEB 与跨平台资产审计、checksum 修复均已完成。

## 会话：2026-07-28 CST — 最终进度记录与推送确认

### 阶段 34：最终 checkpoint
- **状态：** complete
- 用户再次要求在无人操作电脑的情况下记录进度并推送；本次按 `planning-with-files-zh` 规则恢复三件套并运行 session catchup，未发现未同步上下文。
- 本次开始时工作区干净，当前分支为 `main`；本地 `HEAD` 与 `origin/main` 均为 `e0c0074fd6f9a62ec725636e0d10be92d6f9b162`。
- 阶段 33 已完整结束：发布提交 `fa09391`、`v2.9.10` tag、Actions run `30330984843`、GitHub Release 六个资产及修正版扁平 `SHA256SUMS.txt` 均已完成并通过验收。
- 本次没有业务代码、版本、tag 或 Release 资产变更，不重新运行 PC/Flutter 测试，也不重新触发 Release；最终 checkpoint 仅增量更新并提交 `task_plan.md`、`progress.md`、`findings.md`。

## 会话：2026-09-25 CST — Wayland 粘贴统一 Ctrl+V 与 v2.9.11 发布

### 关键冲突发现：远端已有另一条路线的 v2.9.10
- **状态：** complete
- 本地 `main` 停在 `6fd3902`，但 `git push` 被拒；`git fetch` 后发现远端 `main` 已领先 4 个提交并附带 `v2.9.10` tag：
  - `f53b198 docs: record repository audit and agent setup`
  - `fa09391 fix(linux): stabilize terminal-aware Wayland paste`（`pc/platform_keyboard.py` 从 1046 行扩到 1571 行）
  - `e0c0074 fix(release): use flat checksum asset names`
  - `c741469 docs: record final v2.9.10 checkpoint`
- 核实 `gh release view v2.9.10`：`created=2026-07-28T05:12:31Z`，资产为 `SHA256SUMS.txt`、`voicing-linux-amd64.deb`、`voicing-linux-x86_64`、`voicing-macos-arm64.dmg`、`voicing-windows-x64.exe`、`voicing.apk`。
- 远端 v2.9.10 的内容正是阶段 31 那份 deployment plan 的实施（ACTIVE 窗口优先、Ghostty 进程 basename 识别、三态判定、portal 授权前后协调、DEB 加 AT-SPI/GI/wl-clipboard 依赖），与本次「删除终端探测、统一 Ctrl+V」方向完全相反。
- 用户确认：作为 `v2.9.11` 发布，保留远端打包修复；本机安装新发布的版本。

### 实施方式：revert 而非手工删除
- **状态：** complete
- 先把本次删除工作保护到分支 `keep/unify-ctrl-v`（`6e9351a`），再 `git reset --hard origin/main`。
- 用 `git revert --no-commit fa09391` 撤销 AT-SPI 强化：5 个代码/文档文件精确回到 `6fd3902` 基线（行数逐文件核对一致），只有 3 个 PWF 文件冲突。
- PWF 冲突按「保留远端完整历史」处理：`git checkout HEAD -- findings.md progress.md task_plan.md`。
- 从远端取回需要保留的改进：`release.yml`（`--root-owner-group`、0755/0644 规范化、`SHA256SUMS.txt` 平铺命名）与 `CHANGELOG.md`，再手工移除其中的 AT-SPI/GI/wl-clipboard 依赖声明。
- 文档取远端最新版（保留 APK 约 32MB、桌面端 50–60MB 等事实更新）后重新应用改写，避免丢失远端的事实性更新。
- 代码文件从 `keep/unify-ctrl-v` 取回，`android/voice_coding/pubspec.yaml` 因 revert 退回到 `2.9.9+10`，从远端取回后再升到 `2.9.11+12`。

### 代码改动
- **状态：** complete
- `pc/platform_keyboard.py`（1571 → 490 行）彻底删除：`PasteMode` / `_FocusKind` / `_AutoPasteDecision` / `_AutoPasteResolution`、`PASTE_MODE_LABELS`、`TERMINAL_APP_NAMES` / `IGNORED_ATSPI_APP_NAMES` / `UNRELIABLE_ATSPI_APP_NAMES`、全部 `ATSPI_*` 与 `AUTO_PASTE_*` 常量、`start_wayland_focus_prewarm`、`_prewarm_wayland_focus_probe`、`_resolve_wayland_paste_sequence`、`_ctrl_shift_v_sequence`、`_shift_insert_sequence`、`_sequence_name`、三态判定与重试、`_reconcile/_log/summarize` 诊断、整段 AT-SPI 采样与进程名解析链路、`_ATSPI_*_HELPER` 脚本常量。
- `RemoteDesktopPortalKeyboardBackend.paste_from_clipboard()` 固定调用 `_ctrl_v_sequence()`；`_ctrl_v_sequence()` 保留。
- `pc/voice_coding.py`：删除 `start_wayland_focus_prewarm` 导入与 `main()` 中的预热调用、粘贴模式菜单项、`cycle_paste_mode()` 与相关状态同步。
- 测试：`test_platform_keyboard.py`（935 → 340 行）、`test_voice_coding_tray.py`、`test_voice_coding_server.py` 同步删除 AT-SPI 用例，新增三个回归用例。

### 验证结果
- **状态：** complete（本机 Ubuntu 24.04.4 LTS / GNOME Wayland / Python 3.12.3）
- `.venv/bin/python -m py_compile`（PC 主模块 + 全部测试模块）：通过。
- `.venv/bin/python -m unittest discover -s pc/tests`：86 tests OK。
- `flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0，仅既有 4 个 `withOpacity` info。
- `flutter test`：24 tests passed。
- PyInstaller frozen 冒烟（offscreen）：启动到 `server listening on 192.168.50.113:9527`，无 AT-SPI 相关报错。
- Python 3.10 兼容性静态扫描：无 3.11+/3.12+ 专属语法或标准库成员。
- Ubuntu 22.04 本地容器验证受宿主代理与 TLS 拦截阻塞（`502 Bad Gateway`、证书不受信任），用户已确认只需保证本机可用，22.04 交由 CI 的 `ubuntu-22.04` runner 覆盖。

### 文档与版本
- **状态：** complete
- `CHANGELOG.md`：保留 v2.9.10 历史块，新增双语 `2.9.11` 块（Changed / 变更 + Notes / 说明，说明本版取代 v2.9.10 的终端感知行为）。
- `README.md` / `README.zh-CN.md`：特性行、Linux 安装依赖说明、使用流程段落、托盘菜单表格行、工作原理第 10 条、FAQ 全部改写；徽章与 tag 示例升到 `v2.9.11`。
- `android/README.md` / `android/README.zh-CN.md`：第 7 条同步。
- 版本号：PC `2.9.11`，Android `2.9.11+12`。

### v2.9.11 发布与本机安装
- **状态：** complete
- 提交 `8607d60 Release v2.9.11: unify Wayland paste on plain Ctrl+V` 已推送 `main`（`c741469..8607d60`）；tag `v2.9.11` 已推送并触发 Actions run `36130314847`。
- Actions 结果：6/6 job 全部 success（Prepare Release Notes、Build macOS App、Build Windows EXE、Build Linux Desktop Binary、Build Android APK、Publish GitHub Release）。
  - 其中 `Build Linux Desktop Binary` 在 `ubuntu-22.04` runner 上完整跑过 `python -m unittest discover -s tests` 与 PyInstaller/DEB 构建，这就是 Ubuntu 22.04 的权威验证（本地容器方案因宿主代理与 TLS 拦截而放弃）。
- Release `v2.9.11`（created 2026-09-25T11:36:23Z）资产齐全：`SHA256SUMS.txt`、`voicing-linux-amd64.deb`、`voicing-linux-x86_64`、`voicing-macos-arm64.dmg`、`voicing-windows-x64.exe`、`voicing.apk`。
- 本机安装流程：
  - `gh release download v2.9.11` 下载 deb 与 `SHA256SUMS.txt`，`sha256sum -c` 校验通过。
  - `sudo -n apt-get install -y /tmp/voicing-install/voicing-linux-amd64.deb` 从 `2.9.9` 升级到 `2.9.11`，`dpkg-query` 确认 `voicing 2.9.11 install ok installed`，`/usr/bin/voicing` 指向 `/opt/voicing/voicing`。
  - 四个 DEB 依赖（`libegl1`、`libdbus-1-3`、`libxkbcommon-x11-0`、`libxcb-cursor0`）本机均已安装。
  - 写入 `~/.config/autostart/voicing.desktop`（`Exec=/opt/voicing/voicing`、`TryExec`、`OnlyShowIn=GNOME;`、`X-GNOME-Autostart-enabled=true`、`Terminal=false`，权限 0644），`desktop-file-validate` 通过。
- 真实桌面会话验证：本机当前会话实际为 **X11**（`XDG_SESSION_TYPE=x11`、`DISPLAY=:1`、`loginctl Type=x11`），并非此前记录的 GNOME Wayland。用会话环境变量启动 `/opt/voicing/voicing` 后进程常驻、`192.168.50.113:9527` 监听成功、日志无托盘错误、无任何 AT-SPI 记录。

## 会话：2026-09-25 CST — Android 端 VPN 场景 WiFi 连接修复与 v2.9.12 发布

### 问题与根因
- **状态：** complete
- 用户报告：手机开启 Tailscale 后连不上电脑端的 Voicing，并希望「不论开什么 VPN 都按 WiFi 判断网络连通性」。
- 根因定位在 `android/voice_coding/android/app/src/main/kotlin/com/voicecoding/app/MainActivity.kt` 的 `findCurrentWifiNetwork()`：候选网络必须**同时**满足 `hasTransport(TRANSPORT_WIFI)` 与 `hasCapability(NET_CAPABILITY_NOT_VPN)`，且调用方（`connectWifiWebSocket`）在返回 null 时**直接报 "Physical WiFi network is unavailable" 并结束，没有任何回退路径**。
- 联网核实：Android 9 起 VPN 调用 `setUnderlyingNetworks()` 后，系统会把底层网络的 transport 传播给 VPN 网络，capability 组合因此不再稳定；Tailscale 侧另有「Block connections without VPN 会阻止本地设备访问」（tailscale#13407）、exit node 下 Allow LAN access 失效（tailscale#16187、#17720）等已知限制。
- 注意：代码用 `network.socketFactory` + `network.getAllByName()` 强制绑定所选网络的写法本身是正确的（可绕过 VPN 路由表），问题纯粹出在「挑网络」这一步过于严格。

### 代码改动
- **状态：** complete
- `MainActivity.kt` 新增 `wifiCapabilityTier()`：把候选网络分级而不是过滤 —— tier 0 纯物理 WiFi（`WIFI && !VPN && NOT_VPN`）、tier 1 有 WiFi transport 但 capability 异常、tier 2 VPN 网络继承了 WiFi transport；与 WiFi 无关的网络返回 null 不参与。
- `findCurrentWifiNetwork()` 改为同时维护「命中目标网段的最佳 tier」与「全局最佳 tier」两个候选，优先返回命中所连网段的那个。
- `connectWifiWebSocket()` 在没有任何 WiFi 候选时回退 `connectivityManager.activeNetwork`，只有连 activeNetwork 都没有时才失败。
- 新增 `describeCapabilities()`，把每个候选网络的 transport（wifi/cell/vpn/eth）与 capability（not_vpn/internet/validated）写进日志，便于一次 logcat 定位。
- 未改动 Dart 侧、PC 端与协议；PC 端本次仅同步版本号字符串。

### 验证结果
- **状态：** complete
- 本地 `flutter build apk --debug`：**成功构建** `build/app/outputs/flutter-apk/app-debug.apk`（Kotlin 编译通过，这是本次改动的关键验证）。
- `flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0，仅既有 4 个 `withOpacity` info。
- `flutter test`：24 tests passed。
- `.venv/bin/python -m py_compile` + `unittest discover -s pc/tests`：86 tests OK。
- 构建过程自动给 `android/gradlew` 加了可执行位（mode 100644 → 100755），与本任务无关，已 `chmod 644` 还原以保持 diff 干净。

### 文档与版本
- **状态：** complete
- `CHANGELOG.md`：新增双语 `2.9.12` 块（Fixed / 修复 + Notes / 说明），明确写出 PC 端无改动、以及「阻止不经过 VPN 的连接」属系统级限制。
- `README.md` / `README.zh-CN.md`：特性行「物理网卡优先」与工作原理第 7 条改写为「即使开着 VPN 也按 WiFi 连接，候选分级而非过滤」。
- `android/README.md` / `android/README.zh-CN.md`：原生 WebSocket 说明同步。
- 版本号：PC `2.9.12`，Android `2.9.12+13`。

### v2.9.12 发布结果
- **状态：** complete
- 提交 `72ef1c5 Release v2.9.12: keep using WiFi when a VPN is active` 已推送 `main`（`db8a61f..72ef1c5`）；tag `v2.9.12` 已推送并触发 Actions run `36141549843`。
- 推送过程记录：前两次 `git push` 因网络失败（`Failed to connect to github.com port 443`、`Failure when receiving data from the peer`），第三次成功。期间发现并修正了重试脚本的退出码判断 bug —— 原写法 `if git push ... | tail -3` 判断的是 `tail` 的退出码（永远为 0），会误报成功；改为 `if out=$(git push ...)` 后判断正确。
- Actions 结果：6/6 job 全部 success（Prepare Release Notes、Build macOS App、Build Windows EXE、Build Linux Desktop Binary、Build Android APK、Publish GitHub Release）。
- Release `v2.9.12`（created 2026-09-25T13:24:35Z）资产齐全：`SHA256SUMS.txt`、`voicing-linux-amd64.deb`、`voicing-linux-x86_64`、`voicing-macos-arm64.dmg`、`voicing-windows-x64.exe`、`voicing.apk`。
- 本机 PC 端保持 v2.9.11 运行不变（本次 PC 端无功能改动，无需重装）；待办为用户安装新 APK 并在开启 Tailscale 的情况下实测。
- 实机排查指引：诊断日志 tag 为 `VoicingNativeWs`，关键行包括 `WiFi candidate network=... tier=... iface=... transports=... caps=...`、`Selected routed WiFi network=...`、`Selected best-effort WiFi network=...`、`No WiFi candidate ... falling back to activeNetwork=...`、`No WiFi-capable network found among N networks`。

## 会话：2026-09-25 CST — Tailscale 双通道连接修复与 v2.9.13 发布

### v2.9.12 实机验证失败与真正根因
- **状态：** complete
- 用户装上 v2.9.12 APK 后反馈：手机开着 Tailscale 仍然连不上 PC。说明 v2.9.12 的分级选网只覆盖了「Android 允许绕过 VPN」的情形。
- 复查本机发现关键事实：**PC 上装有 Tailscale 并正在运行**，自身地址 `100.102.136.4`（接口 `tailscale0`，`/32`），而 Voicing 只监听 `192.168.50.113:9527`。
- 根因是 `pc/voice_coding.py` 的**三重过滤**把 `tailscale0` 完全排除在服务接口之外：
  1. `_is_vpn_or_virtual_interface()`：`unix_vpn_prefixes` 含 `"tailscale"` → 命中即排除。
  2. `_is_discoverable_private_ip()`：`100.102.136.4` 属 `100.64.0.0/10`（CGNAT），`is_private=False` → 排除。
  3. 前缀长度要求 `1 <= prefix <= 30`，而 tailscale0 是 `/32` → 排除。
- 结果：Android 在 VPN lockdown 下无法绕过 VPN 访问局域网，而唯一可达的隧道地址 Voicing 既不监听也不广播，手机无路可走。

### PC 端改动
- **状态：** complete
- 新增 `_is_tailscale_cgnat_ip()`、`_get_tailscale_ipv4()`（经 `tailscale ip -4`，带 3 秒超时与异常兜底）、`_append_tailscale_interface()`。
- `refresh_server_interfaces()` 在计算完广播地址后追加 Tailscale 地址（`/32` 无广播地址，用空字符串占位）。
- 采用「纯追加」而不是放开三重过滤：不触碰被多个 release 修过的物理网卡枚举与排序逻辑，回归风险最低。
- 新增 `import shutil`（探测 CLI）与 `system_subprocess_env` 导入（打包态调用系统命令需清理 `LD_LIBRARY_PATH`）。
- 端到端验证：`get_qr_advertised_server_ips()` 返回 `['192.168.50.113', '100.102.136.4']`，`get_primary_server_ip()` 仍是局域网 IP。

### Android 端改动
- **状态：** complete
- `MainActivity.kt` 新增 `isTailscaleCgnatHost()`：用 `100.64.0.0/10` 掩码（`0xFFC00000` 的有符号 Int 为 `-4194304`，基址 `0x64400000`）判断目标。
- `connectWifiWebSocket()` 改为按目标分路：Tailscale CGNAT 目标用 `activeNetwork`（即 VPN 隧道），其它目标沿用 v2.9.12 的分级 WiFi 选择；两者的网络能力都写进日志。

### 验证结果
- **状态：** complete
- `.venv/bin/python -m unittest discover -s pc/tests`：**92 tests OK**（新增 6 个 Tailscale 用例；另给既有 3 个精确列表断言补了 `_get_tailscale_ipv4` 屏蔽，避免结果随运行环境变化）。
- 本地 `flutter build apk --debug`：成功（71.3 秒，Gradle 缓存已热）。
- `flutter analyze --no-fatal-infos --no-fatal-warnings`：退出码 0，仅既有 4 个 `withOpacity` info。
- `flutter test`：24 tests passed。

### 文档与版本
- **状态：** complete
- `CHANGELOG.md`：新增双语 `2.9.13` 块，写清三重过滤根因、Android 分路策略与三种 VPN 情形下的行为。
- `README.md` / `README.zh-CN.md`：特性行改为「物理网卡优先 + Tailscale 兜底」，工作原理第 7 条同步。
- `android/README.md` / `android/README.zh-CN.md`：原生 WebSocket 说明同步。
- 版本号：PC `2.9.13`，Android `2.9.13+14`。

### v2.9.13 发布与本机安装
- **状态：** complete
- 提交 `eb43ffe Release v2.9.13: reach the desktop over Tailscale when a VPN blocks LAN` 已推送 `main`（`d15d55b..eb43ffe`，第 2 次重试成功，首次为 `gnutls_handshake` 失败）；tag `v2.9.13` 首次即推送成功。
- Actions run `36146092747`：6/6 job 全部 success，Release `v2.9.13`（created 2026-09-25T14:13:24Z）六项资产齐全。
- 本机安装：`sha256sum -c` 校验通过；先 `pkill -TERM -x voicing` 停掉旧进程（注意：首次用 `pkill -f "/opt/voicing/voicing"` 误杀了执行命令的 shell 自身，因为该模式也匹配到自己的命令行，已改用 `-x` 精确匹配进程名）；`apt-get install` 从 `2.9.11` 升级到 `2.9.13`，`~/.config/autostart/voicing.desktop` 保持不变。
- 重启后实测（真实 X11 桌面会话）：
  - 进程常驻，`ss -ltnp` 显示**两个**监听：`100.102.136.4:9527` 与 `192.168.50.113:9527`。
  - 日志：`QR/WS 网络接口刷新: none -> 192.168.50.113, 100.102.136.4`、`server listening on 192.168.50.113:9527`、`server listening on 100.102.136.4:9527`。
  - `ss -tnp` 显示手机 `192.168.50.56` 已建立连接（当前经局域网地址）。
- 待用户完成：安装 v2.9.13 APK 后**必须重新扫描一次 QR 码** —— 旧配对记录里只保存了 `192.168.50.113`，不重新配对就不会把 Tailscale 地址纳入候选池。

## 会话：2026-09-28 CST — 同步云端最新内容 + 本机安装 v2.9.13 + 开机自启

### 阶段 38：云端同步与本机落地
- **状态：** complete
- 起始状态：工作区干净、无未跟踪文件、无本地未推送提交；本地 `main` 为 `c741469`（v2.9.10 时代的最终 checkpoint），`origin/main` 为 `3f8341b`，落后 7 个提交（含 `v2.9.11`、`v2.9.12`、`v2.9.13` 三个 release 提交及其记录提交）。
- 执行 `git pull --ff-only origin main`，快进 `c741469..3f8341b`（17 个文件变更，+778/−1948）；`git fetch` 同时拉入 tag `v2.9.11`、`v2.9.12`、`v2.9.13`。同步后版本号自检：PC `APP_VERSION = "2.9.13"`、Android `2.9.13+14`。
- 从 GitHub Release `v2.9.13` 下载 `voicing-linux-amd64.deb`（75,726,794 字节）与 `SHA256SUMS.txt` 到 `/tmp/voicing-v2913/`：`sha256sum -c SHA256SUMS.txt` 对 deb 报 `OK`，且与 Release API digest `sha256:0135b75223f9e5ece7cc7d2e1c2596a6fec6ee65991df3feacf7203a605abbb5` 完全一致（其余四项未下载而 skip，属预期）。
- 安装：`sudo -n dpkg -r voicing`（卸载 2.9.10）→ `sudo -n dpkg -i` 安装 2.9.13。`dpkg -l` 显示 `voicing 2.9.13`；`/usr/bin/voicing -> /opt/voicing/voicing`，包内 owner 全为 `root/root`、二进制 0755；已安装二进制 SHA-256 为 `b958f4c8a1f13adc918c5638d5f5b0e0c8e35aa73f1acd1b15d48988c19b6d0d`，与 Release 的 `voicing-linux-x86_64` 资产完全一致。
- 开机自启：本机此前**没有** `~/.config/autostart/voicing.desktop`。第一次直接用仓库 `.venv` 调用 `set_startup_enabled(True)`，写出的是源码开发命令（`Exec=.../.venv/bin/python .../pc/voice_coding.py`），这不是已安装应用该有的自启项；改为模拟 PyInstaller frozen 运行态（`sys.frozen=True`、`sys.executable="/opt/voicing/voicing"`）重新写入，使条目与托盘「开机自启」在同一条命令下生成的完全一致：`Exec=/opt/voicing/voicing`、`TryExec=/opt/voicing/voicing`、`OnlyShowIn=GNOME;`、`X-GNOME-Autostart-enabled=true`、`Terminal=false`。`desktop-file-validate` 通过，`is_startup_enabled()` 返回 `True`。
- 启动验证：本机当前为 **X11** 会话（`XDG_SESSION_TYPE=x11`、`DISPLAY=:1`、`XDG_CURRENT_DESKTOP=ubuntu:GNOME`），`setsid nohup /opt/voicing/voicing` 启动后进程常驻（主进程及其 PyInstaller onefile 子进程）。
- 监听与日志：`ss -ltnp` 显示三个地址监听 9527 —— `10.10.0.225`（wifi `wlp0s20f3`）、`172.17.0.1`（docker0）、`100.104.201.81`（Tailscale CGNAT）。日志 `/home/kevinlasnh/.local/share/Voicing/logs/voice_coding_20260928.log` 无任何 ERROR/WARNING，QR 候选接口刷新与三处 `server listening` 均正常。
- 本次未改动任何业务代码与版本号，也未触发 Release；动作范围是同步仓库、替换安装包、修正自启项并启动运行。

### 用户实机验证通过 —— 任务闭环
- **状态：** complete
- 用户反馈：安装 v2.9.13 APK 并重新扫码配对后，**在开启 Tailscale 的情况下连接正常**，问题解决。
- 至此本次「手机开 VPN 连不上 PC」的完整链路闭环：v2.9.12 修 Android 分级选网（覆盖允许绕过 VPN 的情形）→ 实测不足 → v2.9.13 补齐 PC 端 Tailscale 广播/绑定与 Android 隧道分路（覆盖禁止绕过 VPN 的情形）→ v2.9.13 实机通过。
- 本次交付物汇总：
  - 代码：`pc/voice_coding.py`（Tailscale 地址读取与追加）、`pc/tests/test_network_interfaces.py`（6 个新用例）、`android/.../MainActivity.kt`（CGNAT 目标分路）。
  - 文档：`CHANGELOG.md`（2.9.12 与 2.9.13 双语块）、`README.md`、`README.zh-CN.md`、`android/README.md`、`android/README.zh-CN.md`、`android/voice_coding/pubspec.yaml`。
  - 提交：`72ef1c5`（v2.9.12 代码）、`d15d55b`（v2.9.12 记录）、`eb43ffe`（v2.9.13 代码）、`26a7b77`（v2.9.13 记录）。
  - Release：`v2.9.12` 与 `v2.9.13`，Actions run `36141549843`、`36146092747` 均 6/6 全绿。
  - 本机：已安装 v2.9.13，双地址监听（`192.168.50.113:9527` + `100.102.136.4:9527`），GNOME 开机自启保留。

## 会话：2026-11-20 CST — 阶段 39：全面重构优化与跨网络快速配对

### 起始基线与侦察（2026-11-20 14:29–14:40）
- 起始状态：`main` = `origin/main` = `f7c00b2`（v2.9.13 收口提交），工作区仅有本次 PWF 计划改动；本机已安装 `voicing 2.9.13` 且 `/opt/voicing/voicing` 正在运行，日志目录 `~/.local/share/Voicing/logs/`，GNOME 自启 `~/.config/autostart/voicing.desktop` 指向 `/opt/voicing/voicing`；会话为 X11。
- 基线验证：PC 全套单测通过（0.65s）；Flutter `analyze` 仅 4 条既有 `withOpacity` info；`flutter test` 24 项通过（含 `pub get` 共 24.9s）；Flutter 3.27.0 在 `~/development/flutter-3.27.0`，JDK 17、Android SDK 34/35 可用，无 adb 真机连接。
- 现状缺口：`SavedServer` v1 只存 `ip`+`ips` 候选、无网络画像；扫码 probe 串行 3s/候选、已保存重连串行 2s/候选 + backoff，候选顺序不随当前网络自适应，这是跨网络重连慢的直接原因。
- 实时日志证据（2026-11-20 12:07–14:31）：接口快照存在抖动（wifi `10.157.198.41` 出现/消失导致监听反复 rebind），手机 WebSocket 连接在 `open`/`closed` 之间频繁抖动（14:25–14:31 多次秒级断开重连），而 server 的 connected/disconnected 只有 `print` 到控制台、没有进日志文件。
- 团队任务：task-1（Android 跨网络配对与重构）、task-2（PC 模块化与性能优化）并行开发，task-3（QA 全量验证）依赖两者；PWF 阶段 39 计划已写入 `task_plan.md`。

### 实现与第一轮验证（2026-11-20 15:00–15:25）
- Android（task-1，android-dev 中途失败后由 lead 接手收尾）：新增 `network_profile.dart`、`server_address_book.dart`、`connection_race.dart`、`connection_tuning.dart`；`saved_server` 升级 schema v2（v1 原地迁移，每个候选记录 networkKey/成功失败计数/最近成功时间）；控制器扫码与已保存重连改为 Happy Eyeballs 并行竞速（120ms stagger、最多 3 路、单候选 1.2s/2s、整体 2.8s）、网络快照变化时断线/连接中立即重排重连；原生新增 `getNetworkSnapshot` 与 `voicing/network_state_events` 桥（`MainActivity.kt` +264 行），无新增权限。
- 修复的问题：① 竞速句柄完成私有 Completer 导致 `await handle.done` 永久挂起（14 个新用例超时）；② 同子网 LAN 候选被 Tailscale 兜底地址反超的评分 bug；③ v2 地址簿 fromJson 合并刷新 success 时间导致 round-trip 不等；④ controller 用例缺少 SharedPreferences 隔离导致跨用例污染；⑤ Kotlin 缺 `LinkProperties` import 导致 APK 编译失败。
- Android 验证：`flutter analyze` 仅 4 条既有 `withOpacity` info；`flutter test --no-pub` **51 项全绿 2.9s**；`flutter build apk --debug` 成功（`app-debug.apk` 101,982,803 字节）。
- PC（task-2，pc-dev）：2185 行入口拆为 7 个模块（`network_interfaces` 991 / `voicing_server` 564 / `tray_ui` 771 / `qr_dialog` 481 / `voicing_tuning` 190 / `voicing_state` 46，入口 425 行），保留兼容导出与旧测试 patch 语义；PC 单测 **138 项 0.539s 全绿**；性能实测：接口刷新中位 7.77→0.24ms、QR payload 9.59→0.26ms、启动到托盘就绪 406→约 196ms；新增容器网桥过滤、连接注册表文件日志、监听重绑连续 2 次新枚举确认防抖。
- 版本/文档：PC 与 Android 版本升到 `2.9.14`（Android `2.9.14+15`），CHANGELOG 2.9.14 双语条目，README 中英、Android 中英文档同步跨网络机制、项目结构与升级说明。
- QA 已启动（qa-verify，task-3）：PC 测试、Flutter 测试、协议契约零变更、APK/DEB 构建、协议 E2E 冒烟、冻结二进制验证。

### QA 独立验证与本机 v2.9.14 安装（2026-11-21 10:53–11:00）
- QA 子代理（qa-verify）完成大部分验证后因上下文耗尽退出、未留下收尾报告；从 `.tmp/qa-*.log` 回收证据并由 lead 复跑关键项闭环：
  - PC：`py_compile` OK；`Ran 138 tests in 0.820s` → `OK`（lead 复跑）；`git diff --check` OK；`protocol/`、`pc/voicing_protocol.py`、`android/.../voicing_protocol.dart` 零变更。
  - Android：`flutter analyze` 仅 4 条既有 withOpacity info（2.4s）；`flutter test --no-pub` **51 项全绿 3.3s**；`flutter build apk --debug` 成功（8.95s，`app-debug.apk` 101,982,803 B）。
  - 协议 E2E（`.tmp/qa-e2e.log`）：connected 字段、qr_scan ping→pong、notify 回调、submit/commit ACK 的 clear_input 语义、裸文本注入、commit auto_enter 共 11 项断言全部通过（0.12s）。
  - QR payload（`.tmp/qa-qr.log`）：13 项断言通过，字段集合与 schema 不变，候选 IP 为 `10.157.198.41` + `100.104.201.81`，不含 docker0/loopback；qrcode pixmap 230x230 生成成功。
  - 冻结二进制启动（`.tmp/qa-frozen-startup-slice.log`）：参数生效表、接口枚举 9.77ms、仅 wifi+Tailscale、server 参数与 listening 正常；offscreen 无系统托盘报 ERROR 属预期。
  - DEB：`Version: 2.9.14`、依赖与 workflow 一致，全部 `root/root`，二进制 0755、desktop/icon 0644、`/usr/bin/voicing -> /opt/voicing/voicing`；deb SHA256 `10f33acf…2c5bda`、二进制 SHA256 `50311d2f…441a17`。
- 本机安装（2026-11-21 10:54）：`pkill -TERM -x voicing` → `sudo -n dpkg -i pc/dist/voicing-linux-amd64.deb`，由 2.9.13 升级到 **2.9.14**；`dpkg -l`、`/opt/voicing/voicing` SHA256 与产物一致（root:root 0755）。用 `systemctl --user start app-voicing@autostart.service`（与登录自启同一路径）启动：主进程 17409 + 子进程，监听 `10.10.0.225:9527` + `100.104.201.81:9527`（不含 docker0），日志出现「托盘就绪」，当日日志 0 ERROR/WARNING；用户级自启 `.desktop` 与生成单元均 active。
- 收尾：PWF 三件套更新后提交并 push `origin/main`；本轮不创建 tag（用户未要求发布 Release）。

### 阶段 40：v2.9.14 GitHub Release 发布与官方产物安装（2026-11-21 11:00–11:15）
- 用户要求触发新的 GitHub Actions 发布，于是推送 annotated tag `v2.9.14`（首轮指向 `948b91d`），触发 run `44858906939`：Android / Windows / Linux / Prepare Release Notes 均成功，但 `Build macOS App` 在排队 1 秒后被取消并报 `The configuration 'macos-14-arm64-us-default' is not supported`；因依赖未满足，`Publish GitHub Release` 被跳过，未产生 Release。
- 根因（联网确认）：GitHub 已于 **2026-11-02 正式下线 macOS 14 runner 镜像**，官方 changelog 建议改用 `macos-latest`（macos-26）/ `macos-15` 等 arm64 标签。CI 修复提交 `1eebfa6` 把 `.github/workflows/release.yml` 的 `runs-on: macos-14` 改为 `macos-15` 并加注释说明原因；push main 后删除并重建 `v2.9.14` tag 指向修复提交（此前确认无 Release，移动 tag 安全）。
- 重新触发 run `44859445886`：**6/6 job 全部 success**（约 6 分钟），GitHub Release `v2.9.14` 创建：6 项资产齐全（APK / Windows EXE / macOS DMG / Linux DEB / Linux standalone / SHA256SUMS.txt），release notes 正确提取 CHANGELOG 2.9.14 双语内容。
- 资产校验：下载 `voicing.apk` 与 `voicing-linux-amd64.deb` 到 `~/Downloads/Voicing-2.9.14/`，`sha256sum -c` OK；`SHA256SUMS.txt` 5 行扁平校验和与 Release API 各资产 digest 逐一相同；DEB 内二进制 SHA256 `75c2de42…b6239` 与 `voicing-linux-x86_64` standalone 资产 digest 完全一致。
- 本机改用官方产物：停止运行中的本地构建（PID 17409/17412）→ `sudo -n dpkg -i` 官方 DEB（2.9.14，75,794,776 B）→ `/opt/voicing/voicing` SHA256 `75c2de42…b6239`、root:root 0755；`systemctl --user start app-voicing@autostart.service` 启动后主进程 29815 常驻，监听 `10.10.0.225:9527` + `100.104.201.81:9527`（无 docker0），日志含「托盘就绪」、该次启动 0 ERROR/WARNING，自启单元 active。
- 用户侧：官方 APK 已下载到 `~/Downloads/Voicing-2.9.14/voicing.apk`（SHA256 `9b7634c6…23a4f`），可直接安装手机；安装后旧配对数据自动迁移，无需重扫。
- 备注：CI 用 Python 3.12 构建的二进制 76.8MB，本机 venv Python 3.10 本地构建为 61.2MB，同源码但产物不同；本机现已运行官方 Release 资产。

## 会话：2026-11-22 CST — 阶段 41：同步云端进度 + 本机安装 v2.9.14 + 推送

### 云端同步（11:33–11:34）
- 起始：`main` = `3f8341b`（v2.9.13 收口提交），工作区干净、无未跟踪文件；`git fetch --all --prune` 后 `origin/main` = `9040709`，本地落后 5 个提交，同时拉入 tag `v2.9.14`。
- `git pull --ff-only` 快进 `3f8341b..9040709`：35 个文件、+8803/−2211，新增 `connection_race.dart`、`network_profile.dart`、`server_address_book.dart`、`pc/voicing_server.py`、`pc/tray_ui.py`、`pc/qr_dialog.py`、`pc/voicing_tuning.py` 等 2.9.14 模块与测试。
- 版本自检：`pc/voice_coding.py` `APP_VERSION = "2.9.14"`、`android/voice_coding/pubspec.yaml` `2.9.14+15`、最新 tag `v2.9.14`；GitHub API `releases/latest` = v2.9.14（published 2026-11-21T03:13:03Z，6 项资产）。

### 官方 2.9.14 本机安装（11:34–11:40）
- 安装前事实：`dpkg-query` 显示 `voicing 2.9.13`，`/opt/voicing/voicing` 76,739,144 B、SHA-256 `b958f4c8…b6d0d`（2.9.13 产物），进程 3786/4504 正在监听 `192.168.50.113:9527` + `100.102.136.4:9527`；即本机从未落地 2.9.14，仓库 2026-11-21 的「已安装 2.9.14」不适用于这台机器。
- 下载：`gh release download v2.9.14 --pattern voicing-linux-amd64.deb --pattern SHA256SUMS.txt` 到 `/tmp/voicing-v2914/`（约 5 分钟）；`sha256sum -c --ignore-missing SHA256SUMS.txt` → `OK`，DEB SHA-256 `69b5bd7d…631789` 与 Release API digest 一致。
- 安装：`pkill -TERM -x voicing` 停旧进程并轮询 `pgrep -x voicing` 确认无残留（`-x` 精确匹配，避免误杀执行命令的 shell）→ `sudo -n dpkg -i` 由 2.9.13 覆盖升级到 2.9.14，`Setting up voicing (2.9.14)` 与 gnome-menus / desktop-file-utils / hicolor 触发器均正常。
- 校验：`dpkg-query` = `voicing 2.9.14 amd64`；`/opt/voicing/voicing` 76,805,904 B、`root:root` 0755、SHA-256 `75c2de42…6b6239`，与 Release `voicing-linux-x86_64` 资产完全一致。
- 启动：`systemctl --user start app-voicing@autostart.service`（xdg-autostart 生成单元）→ `active`；主进程 22192 + PyInstaller onefile 子进程 22202 常驻。
- 监听与日志：`ss -ltnp` 显示 `192.168.50.113:9527`（wifi `wlp0s20f3`，接口枚举 9.86ms）与 `100.102.136.4:9527`（Tailscale）两个监听，无 docker0；`voice_coding_20261122.log` 出现 2.9.14 新增的「可调参数生效值」块、「托盘就绪: 图标定时器 200ms 已启动」、带 `remote`/`ua`/在线数的结构化连接日志，当日 0 ERROR/WARNING。
- 自启：`~/.config/autostart/voicing.desktop` 保持 `Exec=/opt/voicing/voicing`、`TryExec=/opt/voicing/voicing`、`OnlyShowIn=GNOME;`、`X-GNOME-Autostart-enabled=true`，`dpkg` 升级不改动用户目录。
- 手机连通：重启后 11:39:15 手机 `192.168.50.56`（`okhttp/4.12.0`）自动重连，okhttp 在首连后立即以新端口重建一次（code 1006、0 msg），随后保持 ESTAB 在线数 1 —— 已保存地址簿免重扫逻辑在实机生效。

### 收尾
- 本轮不改业务代码、不改版本号、不触发 Release；提交内容仅为 PWF 三件套增量记录，随后 push 到 `origin/main`。


## 会话：2026-11-22 CST — 阶段 42：v2.10.0 多设备并发 + 设备选择菜单 + CI/文档改造

### 需求与侦察（14:19–14:24）
- 用户需求：同一 WiFi 下手机可同时配对/连接多台 PC；「更多功能操作」最下方（扫码连接下）新增「设备选择」，点击向左弹出同风格二级菜单，选择哪个设备就发往哪个；不再覆盖已有配对。前端风格延续。完成后记录进度、push、触发 Action 编译新 APK/Linux 包；更新仓库级 Agents Markdown（推送后自动触发 Action、重装/发版重新触发、不要 macOS Action）。
- 侦察基线：`main`=origin/main=`bd77773`，工作区干净；版本 2.9.14；Flutter 3.27.0 在 `~/development/flutter-3.27.0`；PC 测试用 `.venv/bin/python`（ambient python3 缺 PyQt5）；现有 controller 1701 行单设备状态机、`SavedServerStore` 单设备存储、release.yml 四平台 tag 发布。
- 任务拆分：根代理做核心 Android 数据层+状态机+UI；子代理 ci-agents 做 release.yml+AGENTS/CLAUDE；子代理 docs-zh 做 5 份双语文档；子代理 qa-verify 独立验证。

### 实现（14:24–14:46）
- `saved_server.dart`：新增 `PairedDevicesSnapshot`/`deviceKey`；`SavedServerStore` 升级 schema v3（`saved_servers` 列表 + `active_device_key`），`loadSnapshot/saveAll` 支持旧 v1/v2/手动 IP 迁移，继续回写单设备 `saved_server` 兼容降级；修复迁移递归。
- `voicing_connection_controller.dart`：重写为 `_DeviceLink` 多设备并发模型（每设备独立 channel/generation/竞速/reconnect/心跳状态），扫码改为追加或按 device_id 合并，新增 `pairedDevices/activeDeviceKey/selectDevice/removeDevice`，文本/shadow/commit/ACK 全部按活跃设备路由；修复 deviceKey 不变量与手动地址身份保留。
- `main.dart`：删除旧的「替换设备」确认框；「扫码连接」下方新增「设备选择」项，向左二级菜单复刻主菜单 surface/圆角/阴影/分隔线/行样式，带状态点、当前勾选、空态提示；头部显示「状态 · 设备名」；修复二级菜单收起后命中穿透。
- CI/AGENTS：release.yml 删除 build-macos 与相关资产，新增 workflow_dispatch 手动构建（APK+Linux artifact，不发布 Release），tag 发布保留三平台 4 资产；AGENTS.md/CLAUDE.md 重写为 36 行/2137 字符/370 汉字、H1 `# Repository Agent Markdown`、逐字节一致。
- 文档：CHANGELOG 新增 [2.10.0] 双语块；README/README.zh-CN/android README 中英同步多设备、设备选择、schema v3、CI 三平台/手动构建；版本升 `2.10.0` / `2.10.0+16`。

### 本地验证（14:40–14:50）
- `flutter analyze --no-fatal-infos --no-fatal-warnings`：仅 5 条既有 `withOpacity` info；无 error/warning。
- `flutter test --no-pub`：60 项全绿（含新增多设备并发/路由/ACK/QR 追加合并/身份升级/v3 存储用例）。
- `flutter build apk --debug`：成功（Gradle assembleDebug 82.9s）。
- PC：`.venv/bin/python -m unittest discover -s tests` → `Ran 138 tests in 0.810s OK`；全部模块 `py_compile` OK；`git diff --check` OK。
- 回归清理：Flutter build 给 `android/gradlew` 加了可执行位（git mode 100644→100755），已 `chmod 644` 恢复，避免无关 diff。
- 待 QA（qa-verify）独立复跑与代码审查，通过后提交推送并触发 Action。


### 独立 QA 与修复复验（14:52–15:12）
- QA v1（qa-verify）：PASS，1 Medium + 5 Low + 2 nit。全绿证据：analyze 5 info（含新增 1 条 withOpacity）、`flutter test` 60 项、debug APK 17s、PC 138 项 1.012s、workflow PyYAML/19 pin/4 资产、文档与 AGENTS 合规。
- 根代理按报告修复：① 设备行尾新增删除按钮+确认框（可解绑，含 active 回退与持久化同步删除单测）；② v3 列表与降级单设备镜像对账（同 key 合并/新 key 追加/更新则切 active，全损坏回退镜像，损坏镜像清理）并新增 2 个 store 测试；③ dispose 递增 QR generation + 清扫码态 + `_finishQrPairing` disposed 守卫；④ 同设备重扫/手动改地址仅在活跃目标变化时重置 shadow；⑤ release.yml 发布类条件收紧为 `event_name == 'push' && ref_type == 'tag'`；⑥ 新代码 withValues、文档补解绑说明与中文措辞。
- QA v2（复验）：PASS。analyze 回到 4 条既有 info、`flutter test` 64 项全绿 5s、debug APK 5s、workflow 条件/19 pin/文档均确认；另用 CountingStore 临时脚本实证镜像对账「正常启动连续两次 loadSnapshot 0 写盘、对账首次写第二次 0 写」无循环。
- QA 残留（Low，未阻断）：镜像写序在两次 SharedPreferences 写之间被杀时理论上可能复活刚删设备（概率极低，未做 tombstone）；镜像对账现已吸收同设备更新身份字段。QA 建议的 mounted 检查与旧 deviceKey 重解析已补，dispose 测试加 `pairedDevices isEmpty` 断言，新增同设备镜像身份测试。
- 最终本地验证：`flutter test --no-pub` **65 项全绿 4.49s**（≤5s）；`flutter analyze` 4 条既有 withOpacity info；`flutter build apk --debug` 成功（11.5s）；PC `.venv` **138 项 0.503s OK**；`git diff --check` OK；`android/gradlew` 已恢复 644；无 untracked 意外文件。
- 待：commit + push main + `gh workflow run release.yml --ref main` 手动构建，下载核对 APK/DEB。


### 收尾：GitHub Action 手动构建 + Linux 安装 + Agent 规则更新（15:03–15:28）
- push 完成后触发 `gh workflow run release.yml --ref main` → run `44996455255`，结论 **success**；手动构建版本 `v2.10.0`（release=false），Android/Linux 成功、Windows 与 Release 按设计 skipped，产出 `android-apk`/`linux-deb`/`linux-bin` 三个 artifact。
- 用户新指示：不下载 APK（手机自行下载安装），只需安装 Linux 包；据此更新 `AGENTS.md` 与 `CLAUDE.md`（37 行/2451 字符/487 汉字，逐字节一致）新增「不下载 APK、重装 Linux 时只取 linux-deb」规则，同时更新多设备语义红线。
- artifact CDN 单连接下载约 26KB/s，改为 12 路 HTTP Range 并行下载，75,772,960B 约 3 分钟完成；`voicing-linux-amd64.deb` Version 2.10.0、SHA256 `0bb98679…fa4a1`。
- 安装：停 `app-voicing@autostart.service` 与旧进程 22192/22202 → `sudo -n dpkg -i` 由 2.9.14 升级 2.10.0 → 启动后进程 89094/89096；`/opt/voicing/voicing` 76,805,920B root:root 0755，SHA256 `57d44239…b2d1d` 与 DEB 内载荷一致；监听 wifi + Tailscale 两个 9527，启动日志 0 ERROR/WARNING。
- 兼容性实机验证：旧版手机 APK 在 15:28:06 自动重连新版桌面端成功（okhttp/4.12.0，在线 1），说明协议/QR 零变更的兼容承诺成立。
- 交付物：本机 `~/Downloads/Voicing-2.10.0/voicing-linux-amd64.deb`；APK 由用户从 run artifact 下载。PWF 本次记录后提交 push。


## 会话：2026-11-22 CST — 阶段 43：手动 Action 自动发布 GitHub Release（v2.10.1）

### 需求理解（15:34）
- 用户明确：每次完成更新/全部任务后就应该发新的 GitHub Release；推送 Action 后不应只停留在 workflow artifact。并要求继续用待办/目标工具规划、再次更新仓库级 Agent Markdown。
- 新目标已创建（goal-7329a93b）；方案：手动 workflow_dispatch 自动建 tag `v<版本>` 并发布 Release（APK + Linux DEB/standalone + SHA256SUMS，无 Windows）；tag 推送保留完整三平台发布。

### 实现（15:35–15:40）
- release.yml publish-release：`if: always() && prepare/android/linux 成功 && (windows 成功或 skipped)`；新增 `release_tag` 输出；softprops/action-gh-release 使用 `tag_name=${ needs.prepare-release.outputs.release_tag }` + `target_commitish=${ github.sha }` + `make_latest=true`；Windows EXE 只在 tag 路径用 `gh release upload --clobber` 追加；手动构建不带 Windows。
- prepare-release：两条路径都执行 CHANGELOG 提取（缺失对应双语块直接失败）；下载说明表格按触发路径动态包含 Windows 行；手动 Release 正文注明自动发布不含 Windows。
- 版本 2.10.1：`APP_VERSION=2.10.1`、pubspec `2.10.1+17`；CHANGELOG 新增 [2.10.1] 双语块；README/README.zh/android README 中英更正「手动构建不发布 Release」为自动 Release，版本徽章与示例 tag 同步 2.10.1。
- AGENTS.md/CLAUDE.md 重写：新增「每轮全部任务完成必须发新 Release」六步流程（升版本→CHANGELOG→文档→push→触发 Action→核验 run 与 release assets），保留「不下载 APK、只在重装 Linux 时下载 DEB」规则；37 行/2656 字符/552 汉字，两份逐字节一致。
- 本地模拟验证：手动模式 resolve 输出 version=v2.10.1/release_tag=v2.10.1/is_release=false；release notes 手动 45 行无 Windows、tag 模式含 Windows；PyYAML/job 结构/19 个 action pin 断言通过；PC 138 测试 0.77s OK；Android 65 测试全绿。
- 提交 push：`acd54ed`（远端 main）；触发 Action run `44998948373`，等待 build+自动发布 Release。


### 收尾：自动 Release v2.10.1 + Linux 安装验证（15:40–15:46）
- run `44998948373` success：Prepare（v2.10.1、release_tag=v2.10.1、is_release=false）→ Android/Linux 构建成功、Windows skipped → Publish GitHub Release 成功（18s）；workflow 自动创建 tag `v2.10.1` 并发布 **Voicing v2.10.1**（latest），资产 APK/DEB/standalone/SHA256SUMS 齐全，手动发布按设计不含 Windows。
- 资产核对：APK 32,389,748B（sha256 72633867…b8d8）、DEB 75,795,356B（8d385048…eb48）、standalone 76,806,040B（89da4949…b86d6）；`gh api releases/latest` = v2.10.1。
- Linux 重装：Release DEB 用 12 路 Range 并行下载 (~3 分钟)，`dpkg -i` 由 2.10.0 → **2.10.1**；DEB 内与安装后二进制哈希均 `89da4949…b86d6`（= standalone 资产 digest）；服务 active、双地址 9527 监听、启动 0 ERROR/WARNING；手机旧版 APK 自动重连成功。
- AGENTS/CLAUDE 已更新「每轮任务完成必须自动发新 Release」六步红线（37 行/2656 字符/552 汉字，逐字节一致）。PWF 收尾后提交 push。


## 会话：2026-11-22 CST — 阶段 44：设备选择 UI 收敛（v2.10.2）

### 需求（16:34）
- header「已连接」不显示设备名；更多功能菜单「设备选择」只保留统一图标+四字文本（无名字/箭头，高度与其他行一致）。
- 左侧设备子菜单与顶部「已连接」格同宽，与右侧更多功能菜单同款样式、同间距、同单元格高度；只保留状态灯+设备名，去掉绿色对勾和删除按钮；当前目标用与右侧菜单点击相同的高亮常驻表示；长按单元格弹确认框删除；设备名过长时音乐播放器式缓慢来回滚动。

### 实现（16:35–16:40）
- `main.dart`：header 删除设备名拼接；`_buildDeviceSelectorMenuItem` 改为直接复用 `_buildMenuItem`（统一图标+文本+bottom 圆角），彻底移除当前设备名与 chevron；子菜单左边距从 `sm` 改为 `componentGap`（与主界面两按钮间距一致），宽度继续取 `size.width`（= 顶部状态格宽度），容器样式不变。
- 设备单元格：删除 check 与行尾删除 IconButton；Material 常驻底色 `0x0DFFFFFF`（与右侧菜单 InkWell highlightColor 相同）并按首/尾行圆角裁剪；`onLongPress` 打开「删除已配对设备？」确认框（取消/删除），删除时按当前列表重新解析 deviceKey。
- 新增私有 `_AutoScrollText`：LayoutBuilder 测量文本宽度，只有溢出才启动 AnimationController；TweenSequence 实现「停 1.8s→滚 4.2s→停 1.8s→滚回 4.2s」共 12s/循环；ClipRect + Transform.translate + OverflowBox，不改变行高；短名字保持静止；post-frame 才 setState/启停动画避免 build 中重建。
- 版本 2.10.2（`2.10.2+18`）+ CHANGELOG [2.10.2] 双语块 + README/README.zh/android README 中英更新（header 纯状态、无勾选/删除按钮、常驻高亮、长按删除、名称滚动）；AGENTS/CLAUDE 版本更新为 2.10.2。
- 本地验证：flutter analyze 仅 4 条既有 withOpacity info；flutter test 65 项全绿；debug APK 构建成功；PC 138 测试 0.68s OK。待 qa-ui 独立复核后提交发版。


### QA 发现 High 级布局缺陷并修复（16:48–17:00）
- qa-ui 首轮报告 FAIL：`_AutoScrollText` 的 `OverflowBox` 默认 fit=max 在设备子菜单真实无界高度约束链下必现 "RenderBox was given an infinite size during layout"（16 个异常链），debug 断言、release 下尺寸传播导致子菜单不可用；静态分析和现有测试无法发现。
- 修复：`fit: OverflowBoxFit.deferToChild`；把组件抽到 `lib/auto_scroll_text.dart` 公开为 `AutoScrollText`；补正式 widget 回归测试 `test/auto_scroll_text_test.dart`（真实约束链无异常、设备行/菜单行等高、短名静止、长名滚动）。
- 同步处理 QA Low/Nit：设备行加 `minHeight 18` 实现像素级等高；复刻顶部状态格 +2px 光学位移；滚动文本包 `RepaintBoundary` 并加 `ValueKey(deviceKey)`；子菜单面板加 `clipBehavior: Clip.antiAlias`；空态行改用 label 字号/行高；确认框按钮文案「取消/删除」。
- 验证：flutter analyze 4 条既有 info；`flutter test --no-pub` 67 项全绿（新 widget 测试单跑 3.96s，全套约 7.9s 受多 suite 启动开销影响）；debug APK 构建成功；PC 138 测试 OK；`git diff --check` 干净。
- 待：qa-ui 最终复验 PASS 后 commit/push，触发 Action 自动发布 v2.10.2 Release。


### v2.10.2 QA 最终 PASS 与收尾修复（17:00–17:10）
- qa-ui 最终结论 PASS（基于冻结快照）：需求 1–6、8 全 PASS；需求 7 High 已修复并复验通过；残留 1 Low（长名端点测量少 merge DefaultTextStyle，尾部裁 14px）。
- 已修 Low：`AutoScrollText` 测量改用 `DefaultTextStyle.of(context).style.merge(widget.style)` + `locale`；widget 测试新增端点尾部不越界断言；选中行按压取消双层高亮；CHANGELOG EN 改 cancel/delete；`dart format` 格式化；minHeight 注释修正。
- 最终本地验证：`flutter test --no-pub` 67 项全绿（全套约 8.0s，新 widget 测试单跑 3.9s）；`flutter analyze` 4 条既有 info；debug APK 构建成功；PC 138 测试 0.68s OK；`git diff --check` 干净；gradlew 644。
- 提交 push：`e510088`（含新增 `lib/auto_scroll_text.dart` 与 `test/auto_scroll_text_test.dart`）；触发 Action run `45005709784`，等待自动发布 v2.10.2 Release。


### v2.10.2 自动 Release 收尾（17:08–17:10）
- Action run `45005709784` success：Prepare（v2.10.2, is_release=false）→ Android/Linux 构建成功，Windows skipped → Publish GitHub Release 成功；workflow 自动创建 tag `v2.10.2`（`e510088`）并发布 Voicing v2.10.2（latest）。
- Release 资产：APK 32,397,149B（f8bf7d82…f7e9）、Linux DEB 75,795,354B（d1ee9b41…275f）、Linux standalone 76,806,640B（0477ece2…2ea8）、SHA256SUMS.txt；手动发布无 Windows，符合设计。
- 按用户要求：APK 不由 agent 下载；Linux DEB 本轮未重装（PC 运行时代码未变，仅版本号，无需重装）。本机继续运行 2.10.1，行为与 2.10.2 完全一致。
- PWF 收尾后提交并 push。


## 会话：2026-11-22 CST — 阶段 45：设备选择点选后菜单保持展开（v2.10.3）

### 需求（17:12）
- 点击左侧设备子菜单里的设备单元格时，不要收起整个菜单；只有点击非菜单区域才收起，和右侧「更多功能操作」菜单其他项的交互一致。

### 实现与验证（17:13–17:20）
- `main.dart` `_handleDeviceSelected` 去掉 `_closeMenu()`，只调用 `_controller.selectDevice(deviceKey)`；主/子菜单保持展开，选中行高亮由 controller notify 触发重建；backdrop 逻辑未改（第一次点收子菜单，再点收主菜单）。
- 版本 2.10.3（pubspec `2.10.3+19`、APP_VERSION 2.10.3）+ CHANGELOG [2.10.3] 双语块 + README/README.zh/android README 中英补充「点选后菜单保持展开，只有点击菜单外才关闭」+ AGENTS/CLAUDE 版本更新。
- 验证：dart format 无改动；flutter analyze 4 条既有 withOpacity info；`flutter test --no-pub` 67 项全绿；debug APK 构建成功；PC 138 测试 0.65s OK；`git diff --check` 干净。
- 提交 push：`017c55e`；触发 Action run `45006994328`，等待自动发布 v2.10.3 Release。


### v2.10.3 自动 Release 收尾（17:26）
- run `45006994328` success：Prepare（v2.10.3, is_release=false）→ Android/Linux 构建成功、Windows skipped → Publish GitHub Release 成功；workflow 自动建 tag `v2.10.3` 并发布 Voicing v2.10.3（latest）。
- Release 资产：APK 32,397,083B（4200e3b7…85d3）、Linux DEB 75,795,484B（1e532144…8449）、standalone 76,805,824B（760d3368…9212）、SHA256SUMS.txt。
- 按规则未下载 APK、未重装 Linux DEB（桌面运行时代码未变）。PWF 收尾后提交 push。


## 会话：2026-11-22 CST — 阶段 46：选中设备显示绿色对勾（v2.10.4）

### 需求（17:35）
- 左侧设备子菜单选中单元格时，在单元格右侧与「自动 Enter」相同位置/样式显示绿色对勾；所有设备行文本区为对勾预留固定宽度；未选中行留空；保留常驻高亮、长按删除、长名滚动。完成发新 Release 并安装新 DEB。

### 实现与验证（17:36–17:38）
- `main.dart` 设备行 Row 末尾新增固定 `SizedBox(width: 18, height: 18)` 槽位：`device.isActive` 时放 `Icon(Icons.check, color: AppColors.success, size: 18)`，否则 child 为空；与前一项之间用 `SizedBox(width: AppSpacing.sm)`，与右侧「自动 Enter」行尾布局（Expanded + sm + 18px 图标）一致；所有行宽度一致，文字用 `AutoScrollText` 自动按变窄后的宽度滚动。
- 版本 2.10.4（pubspec `2.10.4+20`、APP_VERSION 2.10.4）+ CHANGELOG [2.10.4] 双语块 + README/README.zh/android README 中英补充「行尾绿色对勾、预留位置、文本不抖动」+ AGENTS/CLAUDE 版本更新。
- 验证：dart format 无改动；flutter analyze 4 条既有 info；`flutter test --no-pub` 67 项全绿；debug APK 构建成功；PC 138 测试 0.58s OK；`git diff --check` 干净。
- 提交 push：`c28d5c1`；触发 Action run `45008347766`，等待自动发布 v2.10.4 Release，随后下载安装新 DEB。


### v2.10.4 自动 Release + Linux 安装（17:38–17:45）
- run `45008347766` success：Prepare（v2.10.4, is_release=false）→ Android/Linux 构建成功、Windows skipped → Publish GitHub Release 成功；workflow 自动建 tag `v2.10.4` 并发布 Voicing v2.10.4（latest）。
- Release 资产：APK 32,397,428B（bf7d92ec…652b）、Linux DEB 75,795,182B（93886147…c7e5）、standalone 76,805,960B（43f5f986…4e7f）、SHA256SUMS.txt。
- Linux 安装（用户要求本次安装）：Release DEB 12 路 Range 下载，SHA256 与 SHA256SUMS 一致；`dpkg -i` 由 2.10.1 升级 2.10.4；DEB 内/安装后二进制 SHA256 `43f5f986…4e7f` = standalone 资产 digest；启动后 service active、双地址 9527 监听、0 ERROR/WARNING；旧手机 APK 17:44:08 自动重连成功（在线 1）。
- 本机安装包：`~/Downloads/Voicing-2.10.4/voicing-linux-amd64.deb`。PWF 收尾后提交 push。


### v2.10.5 黑白解构配色 + 手机端 UI 缺陷修复（19:11）
- 依据用户「黑白解构 + 久看舒适」要求先做配色调研：派 `color-researcher` 子智能体抓取 22 条来源（WCAG 2.2、APCA、Material 3 dark elevation、Trimble dark mode halation、deconstructivist 参考配方等），产出 `/tmp/voicing-color-research.md`（401 行）；结论与本地方案一致，采纳三条修正：正文从近纯白降到纸白 #EDEAE3、遮罩改 72% 墨黑、分割线提到 10% 白。
- `lib/app_theme.dart` 全量重写：纸面四级阶梯（#080807/#121211/#212120/#333331）、文字三级（#EDEAE3/#B8B7B1/#9D9D97）、单一信号红（#FF7060）、success 改纯白；ColorScheme 全部槽位显式定义 + `surfaceTint: transparent`；补充 Dialog/SnackBar/FilledButton/TextButton/InputDecoration/TextSelection/Divider/Icon/Card 主题。
- `lib/main.dart`：硬编码颜色全部 token 化（splash/highlight/backdrop/shadow/相机遮罩/关闭按钮），菜单面板改 surfaceRaised，删除按钮改信号红，自动 Enter 关闭态由红改灰，新增 `AnnotatedRegion` 系统栏样式与 `PopScope` 分级返回键。
- UI 缺陷修复（审查 + 自测共同发现）：启动白闪（launch drawable/styles）、横屏+高键盘溢出（键盘 inset 上限）、主/子菜单越界（自适应限高+滚动）、扫码关闭按钮 48dp、对话框与扫码错误页可滚动、二维码角线黑衬底、320dp 菜单折行、对话框输入框边界 4.9:1。
- 新增 `test/theme_contrast_test.dart`：33 条对比度/设计约束断言。
- 验证：`flutter analyze` 0 issue；`flutter test --no-pub` 100 项全绿；临时 golden 渲染真实主界面+菜单人工核对（截图确认黑白灰+红点观感）；16 个尺寸/字体/键盘场景无溢出；`dart format` 3 文件 0 改动；`git diff --check` 干净；PC `py_compile` OK。
- 版本：pubspec `2.10.5+21`、`APP_VERSION "2.10.5"`、CHANGELOG [2.10.5] 双语块、README/README.zh-CN badge 与 tag 示例同步、仓库 AGENTS/CLAUDE 版本更新（忽略文件）。
- 提交 `9a0c23b`，push 与 Action 待执行。

### v2.10.5 Action 发布与本机 Linux 安装（19:12–19:25）
- push 绕坑：git 配置的代理 `http://127.0.0.1:7897` 对大流量超时（fetch 300s SSL timeout / push 挂起）。改用 `git -c http.proxy= -c https.proxy= -c http.version=HTTP/1.1 push` 直连成功：`adf2a70..9a0c23b`，PWF 提交 `98a9e3d`。
- 触发 Action `gh workflow run release.yml --ref main` → run `47513271981`（head `98a9e3d`，手动发布不含 Windows）。全绿：Prepare v2.10.5 → Build Android APK success → Build Linux Binary success → Windows skipped → Publish GitHub Release success（19:18）。
- Release `v2.10.5` 资产：`voicing.apk` 32,420,219B（bdf431b1…）、`voicing-linux-amd64.deb` 75,798,480B（dd3ab8f6…）、`voicing-linux-x86_64` 76,810,432B（9a7633c5…）、`SHA256SUMS.txt`。
- 下载排障：gh/curl 单连接受限 57.5KB/s（75MB 需 22 分钟），改为 API asset 12 路 Range 并行下载，1m51s 完成；`sha256sum -c` 与 SHA256SUMS 一致。
- 安装：`dpkg-deb -f` 确认包 Version 2.10.5；`sudo -n dpkg -i` 由 **2.10.4 → 2.10.5**；`/opt/voicing/voicing` SHA256 `9a7633c5…` = Release standalone digest；76810432B root:root 0755。
- 重启：停掉旧进程 3797/4479，`setsid /opt/voicing/voicing` 启动新版；pid 98428/98429，双地址 `192.168.50.113:9527` + `100.102.136.4:9527` 监听；启动日志 0 ERROR/WARNING，托盘就绪；`~/.config/autostart/voicing.desktop` 仍指向 `/opt/voicing/voicing`，自启动行为未变。
- 配色预览截图（本地生成、不入库）：`~/Downloads/Voicing-2.10.5-preview/preview_main.png`、`preview_menu.png`。


### v2.10.6 状态文字白色 + 绿色已连接灯 + 框内文字上移 1px（20:40）
- `lib/app_theme.dart`：`success` 由纯白恢复为绿色 `#5CB87A`（注释明确它只用于状态灯/对勾/扫码角线，文字不再跟随）。
- `lib/main.dart`：顶部连接状态文字改 `AppColors.textPrimary`（红/黄/绿只由左侧灯表达）；新增统一常量 `_textVerticalOffset = -1` 替换 `_headerTextVerticalOffset`，并应用到顶部状态、更多功能操作、`_buildMenuItem`、`_buildToggleMenuItem`、设备行设备名、设备子菜单空态共 6 处；只改 Transform 渲染位置，尺寸/行高/布局零变化。
- 版本 2.10.6+22 / APP_VERSION 2.10.6 / CHANGELOG [2.10.6] 双语块 / README 同步 / 本地 AGENTS+CLAUDE 版本更新。
- 验证：`flutter analyze` 0 issue；`flutter test --no-pub` 100 项全绿；`dart format` 0 改动；`git diff --check` 干净；golden 预览确认未连接态为「红点 + 白字」。
- 推送排障：GitHub 主站 HTTPS/DNS 被阻断（443 超时、DNS 返回 20.6.7.17 等异常 IP），git push 与普通 curl 均失败；`api.github.com` 正常。改用 Git Data API 逐文件 blob → tree → commit → PATCH ref，tree SHA `7d0b466c…` 与 commit SHA `e1fa0a9…` 均与本地一致，远端 main 无分叉前移。
- Action run `47520074590` 全绿（Prepare v2.10.6 → Android/Linux success → Windows skipped → Release success）。Release `v2.10.6` 资产：APK 32,420,814B（2a38e378…）、DEB 75,798,846B（7f535b91…）、standalone 76,810,680B（eccbf26c…）、SHA256SUMS。
- 安装：DEB 12 路并行 Range 下载 3m39s，SHA256 与 Release digest 一致；`dpkg -i` 2.10.5 → **2.10.6**；二进制 SHA256 `eccbf26c…` = standalone digest；`pkill -x voicing` 后 `setsid /opt/voicing/voicing` 启动，pid 115309/115314，双地址 9527 监听、托盘就绪、0 ERROR/WARNING。
- 注意：本机 `pkill -f /opt/voicing/voicing` 会把执行该命令的 shell 自身一起杀掉（命令行也匹配），必须用 `pkill -x voicing`。



### v2.10.7 修复「手动退出后进程不退、再次启动提示已运行」（2026-12-09 09:44–10:00）
- 触发：09:44:41 托盘「退出应用」后旧进程（3876/4719）存活 4+ 分钟，9527 无监听；之后两次启动只弹「Voicing 已经在运行」，因为卡住的进程仍持有 `~/.local/share/Voicing/voicing.lock`（flock）。
- 定位手法（可复用）：appindicator 的 DBusMenu 暴露在 `org.kde.StatusNotifierItem-<pid>-2` 的 `/MenuBar`，用 PyGObject 调 `com.canonical.dbusmenu.GetLayout/Event` 就能列出并点击「退出应用」（退出项 id=1），无需鼠标；py-spy 0.4.4 可附着 PyInstaller onefile 进程打印 Python 线程栈（ptrace_scope=1，需 sudo）。
- 复现：dev 实例（真实 `main()` 流程，端口 19527 避开在用实例）+ 假客户端；把 `voice_coding.type_text` 换成 `time.sleep(60)`，假客户端发一条 text 后点退出 → 12s 后进程仍存活。py-spy 栈：MainThread 卡在 `concurrent/futures/thread._python_exit` → `Thread.join`；server 线程 event loop 空闲；日志停在关闭监听之后。
- 根因：① 连接处理器卡住时 `Server.wait_closed()` 可能永久等待；② `asyncio.to_thread` 工作线程是非 daemon，解释器退出会 join 它 → 进程永不退出 → flock 不释放 → 再次启动失败。
- 修复：`voicing_server._close_servers_bounded`（`wait_for` 上限 2s，超时取消等待并继续）；`run_server` finally 取消残留任务并 close loop；`voice_coding.finalize_shutdown`（有界 join server 线程 3s → `logging.shutdown()` flush → `os._exit`）；`__main__` finally 调用；`AppState.ws_thread`；新调参 `SERVER_SHUTDOWN_TIMEOUT_SEC=2.0`、`APP_EXIT_JOIN_TIMEOUT_SEC=3.0`（沿用 `VOICING_*` 环境变量体系）。
- 回归测试：新增 `pc/tests/test_voicing_shutdown.py` 5 项（0.57s）：卡住 wait_closed 超时返回、正常关闭不触发超时、残留任务取消、子进程中非 daemon 线程卡住时进程 <2s 退出、退出等待 ≥ 关闭等待的参数关系。
- 闭环验证（真实 dev 链路 + DBusMenu 点击退出）：卡住注入场景 2.44s 退出、exit_code=0；正常场景 0.41s 退出、exit_code=0；两者日志都出现「WebSocket server 线程已退出」「=== Voicing 退出 ===」。
- 全量检查：143 tests / 1.0s 全绿（wall 1.15s ≤5s）；PC 全量 py_compile 通过；release.yml YAML 解析通过；`git diff --check` 干净。
- 版本：pubspec 2.10.7+23 / APP_VERSION 2.10.7 / CHANGELOG [2.10.7] 双语块 / README badge 与 tag 示例同步；Android 代码零改动（APK 仅版本号同步）。
- 待办：commit + push → 触发 release → 下载 DEB 安装 → 真实进程退出/重启验收。


### v2.10.7 发版与本机安装验收（2026-12-09 10:00–10:26）
- push：`aa27347..81144d5` 直连成功（本轮代理可用，未用 Git Data API 兜底）。
- Action run `48209580429`（head 81144d5，手动发布不含 Windows）全绿；Release `v2.10.7` 资产：APK 32,420,819B（a2ef1bbb…）、Linux DEB 75,802,458B（33731a56…）、standalone 76,812,760B（77f8b434…）、SHA256SUMS。
- DEB 下载：单连接仅 ~80KB/s，12 路并行 + 分片断点续传（其中 2 片中途断流，按已有字节续传到齐）后 10:24 完成；`sha256sum -c SHA256SUMS.txt` OK；`dpkg-deb -f` Version 2.10.7。
- 安装：`sudo -n dpkg -i` 2.10.6 → **2.10.7**；`/opt/voicing/voicing` SHA256 `77f8b434…` = Release standalone digest；`systemd-run --user --unit=voicing-manual` 拉起，pid 30030/30032，双地址 9527 监听、托盘就绪、启动 0 ERROR/WARNING。
- 真实「退出→再次启动」验收（DBusMenu 点「退出应用」，等价托盘点退出）：退出耗时 **0.63s**，进程全部消失、9527 监听清零、`voicing.lock` 已释放；日志出现「WebSocket server 监听已全部关闭」「WebSocket server 线程已退出」「=== Voicing 退出 ===」；随后再次启动成功（pid 30193/30195，双地址监听、托盘就绪），没有出现「Voicing 已经在运行」。
- 限制：卡住注入的极端场景无法在实机人为制造，已由 143 项单测（含子进程非 daemon 线程卡住时进程 <2s 退出用例）与 dev 真实链路（2.44s 退出、exit 0）覆盖；实机验证的是正常退出/重启路径。
- 手机端 APK 未重装（Android 代码零改动，协议未变）；手机 App 在前台时会自动重连新版 PC。
- 10:28:07 手机 App 自动重连新版 PC（okhttp，10.10.0.221:36400，在线=1）；同时用本机 WebSocket 探针验证 v2.10.7 服务端握手（connected 消息）与 ping/pong 正常。

## 2026-12-10 16:28:12 +0800 — 仓库拓扑整洁整理（repo-topology-hygiene-zh，personal-agent Phase 183）

- 根 `AGENTS.md` / `CLAUDE.md` 的「关键目录」升级为「目录拓扑」，补齐 `pc/`、`android/voice_coding/`、`protocol/`、`.github/workflows/`、根文档与本地运行态说明。
- 本仓规则明确 `AGENTS.md` / `CLAUDE.md` 被 `.gitignore` 忽略、禁止提交：本次只更新本地文件（两份逐字节一致），PWF/提交仅含进度记录；未改 `.gitignore` 策略。
- 验证：`pc/` 单测 77 项 0.32s，其中 9 个 Error 是环境缺 `websockets` / `qrcode` 依赖（既存环境问题，非本轮文档改动）；仓库审计 ERROR 0。
- 审计 WARN：根 `CHANGELOG.md`/`CONTRIBUTING.md`/`README.zh-CN.md` 属标准文档（预期）；103 个空目录全在忽略的 Android `.gradle/`/`build/` 构建产物内，不清理。
- 本次无代码行为变化；commit + push PWF。

## 2026-12-16 18:09:03 +0800 — v2.10.8 自动 Enter 关闭态叉号恢复红色

- 用户反馈：自动 Enter 菜单项行尾叉号仍为黑白色，应为红色；绿色对勾正常无需改动；修复后发新 Release，用户在手机安装新 APK，并询问电脑端是否不用重装。
- 代码：`android/voice_coding/lib/app_theme.dart` 新增 `AppColors.autoEnterToggleIcon(bool)`（true→`success`，false→`error`）；`lib/main.dart` 的 `_buildToggleIcon` 改用该映射，关闭态由 `textSecondary` 灰白改回信号红 `#FF7060`，开启态绿色对勾与图标尺寸/布局/动画不变。
- 测试：`test/theme_contrast_test.dart` 新增「自动 Enter 开关行尾图标配色」3 项断言（颜色映射 + 菜单浮层对比度 ≥3:1）。
- 文档：版本 2.10.8+24 / APP_VERSION 2.10.8；CHANGELOG [2.10.8] 双语块；中英文根 README 与 Android README 同步图标颜色说明、badge 与 tag 示例；本地 AGENTS/CLAUDE 同步版本（忽略不提交）。
- 验证：`flutter analyze` 0 issue；`flutter test --no-pub test/theme_contrast_test.dart` 36 项全绿（2.75s）；全量 `flutter test --no-pub` 103 项全绿（5.75s）；PC `py_compile` OK、`.venv` 143 tests 1.016s OK；release.yml YAML 解析 OK；CHANGELOG 2.10.8 提取模拟 OK；`git diff --check` 干净；拓扑审计 ERROR 0（WARN 为既有基线）。
- 待办：commit/push → `gh workflow run release.yml --ref main` → 核验 run 与 Release 资产 → 回填。

## 2026-12-16 18:15:45 +0800 — v2.10.8 发版与资产核验

- 独立只读审计（scope-auditor）复核：确认仅应改 `_buildToggleIcon` 关闭态颜色、设备选择对勾/扫码关闭按钮等不得误改；确认 helper+主题对比度测试是本轮最轻锁定方案；确认协议/PC 行为零影响、新 APK 可直连 2.10.7 PC；提示「与自动 Enter 同色」文档措辞需限定为开启态、CHANGELOG 应写「桌面端行为未变（仅版本号同步）」，均已采纳修正。
- commit：`ebdaf7d fix(android): restore red cross on disabled Auto Enter toggle (v2.10.8)`；`4284f53 docs(pwf): record ...`；直连 push `f321517..4284f53`（未用代理）。
- Action：`gh workflow run release.yml --ref main` → run `49771772852`（head `4284f53`），全绿（Prepare / Build Android APK / Build Linux / Publish success；Windows skipped）。CI 日志 `103 tests passed`、`flutter analyze` 0 issue。
- Release `v2.10.8`：tag 指向 `4284f53`；资产 4 项齐全：`voicing.apk` 32,419,494B sha256 `d961b93b73034d6f…`、`voicing-linux-amd64.deb` 75,808,306B `53d96638…`、`voicing-linux-x86_64` 76,820,192B `5e5c6e57…`、`SHA256SUMS.txt` 255B `4f2116b6…`；Release 正文含 `[2.10.8]` 英文块。
- 收口：按红线未下载 APK、未安装 DEB；`dpkg-query` 确认本机 PC 仍为 2.10.7 且 `/opt/voicing/voicing` 进程存活（2825/3827），电脑端无需重装；手机端由用户自行下载新 APK。

## 2026-12-16 19:43:51 +0800 — v2.10.9 独立气泡单元格改造

- 用户要求：更多功能操作下拉菜单由整块面板+分割线改为 5 个独立气泡单元格；设备选择左侧每台设备一个独立气泡；所有间距与「更多功能操作」→「刷新连接」一致（8dp），两侧风格统一；完成后发新版 Release。
- 实现：新增 `lib/menu_cell.dart`（`menuCellGap=8dp`、`MenuCell`、`MenuCellColumn` 间隙/点击吸收）；`lib/main.dart` 两套菜单改用气泡列、去面板/Divider/首尾圆角特判，空态也成气泡，左右列横向间距保持 12dp；选中高亮用 `overlayColor` 叠 `selectedTint`；去单气泡阴影。
- 测试：新增 `test/menu_cell_test.dart` 4 项；`test/auto_scroll_text_test.dart` 改用真实 `MenuCell`/`MenuCellColumn` 夹具；全量 107 项全绿 6.97s；analyze 0 issue。
- 真实 `MainPage` 探针（临时，已删）：360×780 + 3 设备验证右侧 5 气泡/左侧 3 气泡坐标、8dp 间距、49dp 等高、无 Divider、间隙吸收、backdrop 分级关闭；预览图保存在 `~/Downloads/agent-tmp/voicing-v2.10.9-preview/`。
- 独立审计 layout-auditor 确认 8dp 纵向/12dp 横向判断，并指出间隙点击穿透风险与阴影裁剪问题，均已修复。
- 文档：版本 2.10.9+25 / APP_VERSION 2.10.9；CHANGELOG [2.10.9] 双语块；4 份 README 同步气泡/间距描述、badge、tag、目录树；本地 AGENTS/CLAUDE 同步。
- 待办：commit/push → 触发 release → 核验资产 → 回填。

## 2026-12-16 19:50:38 +0800 — v2.10.9 发版与资产核验

- commit：`321fe26 feat(android): independent bubble cells for menu and device list (v2.10.9)`（含代码/文档/PWF；原计划 PWF 单独提交因已随代码提交合并为同一提交）；直连 push `7410baf..321fe26`。
- Action：`gh workflow run release.yml --ref main` → run `49788824135`（head `321fe26`）全绿（Prepare / Build Android APK / Build Linux / Publish success；Windows skipped）；CI `107 tests passed`、`flutter analyze` 0 issue。
- Release `v2.10.9`：tag 指向 `321fe26`；资产 4 项齐全：`voicing.apk` 32,420,560B sha256 `8c0d685a95e6c397…`、`voicing-linux-amd64.deb` 75,806,110B `f6f49b623d3d4757…`、`voicing-linux-x86_64` 76,817,944B `1207dc8ba87fe58c…`、`SHA256SUMS.txt` 255B `5901868f0485a6d4…`；Release 正文含 `[2.10.9]` 英文块。
- 收口：按红线未下载 APK、未安装 DEB；`dpkg-query` 确认本机 PC 仍为 2.10.7 且 `/opt/voicing/voicing` 进程存活（2825/3827）；手机端由用户自行从 Release 下载新 APK。

## 2027-01-01 11:28:45 +0800 — v2.11.0 双端改进、设备改名与后端分层

- 以 origin/main 16a5a83 为基线，保留扫码配对与多台电脑并发在线。手机长按任意设备可编辑本机名称，清空保存恢复原名。改名不改变目标或连接，删除移入二次确认。保留字体、双列气泡和长名称滚动，改冷色玻璃高光，修正键盘、横屏、扫码、返回和状态提示。
- Linux 原生菜单按真实状态更新，候连图标亮、暗各 850ms，过滤短连接，连接常亮、暂停灰显。登录时等待托盘扩展，二维码只列可用监听，保留已配对身份与原自启配置。
- 拆分设备目录、握手、输入回执、原生网络与套接字，桌面拆分监听池、连接记录和输入队列。串行注入，保护用户新剪贴板内容。更新协议契约、双端配置、两组双语 README、CHANGELOG 和成品检查。
- 本地编译及 Flutter analyze 通过。全部 14 个 Flutter 测试文件预编译后与 Python 并行执行，137 + 162 个用例，实测 3.19 秒。隔离 X11 联调通过。完整 debug APK 构建通过，核对版本 2.11.0+26、配置和 11 个图标字形，未下载或安装手机 APK。
- 检查准备发布的两个正常触发路径、版本不匹配拒绝和双语说明提取。目录审计 0 ERROR，2 项既有告警为必需的根文档和忽略的构建空目录，未跟踪文件 0。下一步推送、触发发布、核验资产和本机升级。

## 2027-01-01 11:35:56 +0800 — 2.11.0 发布和本机升级完成

- 提交 0c471a8 推送 main 后手动触发工作流，确认发布成功，v2.11.0 与构建提交一致。核验两端测试结果、成品版本 2.11.0+26、11 个 Material 图标字形与 4 项发布资产。核验数据见 findings.md。
- 只下载了 Linux DEB。校验包版本、架构、依赖、SHA-256 和包内可执行文件后，按已有 sudo 授权从桌面用户会话无交互升级 2.10.9 至 2.11.0。原生菜单正常退出旧版，确认端口与单实例锁释放后启动新版。
- 实机核对安装路径与运行文件、单实例、5 个菜单项、同步与自启勾选、两处 9527 监听。候连实测约 0.87 秒切换一帧，连接后常亮，断开后恢复候连。OkHttp 与 Dart 两个客户端分别完成欢迎帧、心跳和正常断开。设备身份、自启文件哈希与升级前一致。没有向真实光标发送文字。
- 已清理本轮临时包、预览夹具和联调脚本，保留交付预览。目录审计 135 个跟踪文件、0 个未跟踪文件、0 ERROR，WARN 仍为原有必需根文档和忽略的构建空目录。Android 真机安装由用户负责。

## 2027-01-01 12:59:08 +0800 — v2.11.1 桌面修复与双语图解

- 从 d0fb9c7 开始。修复 X11 首次建窗的崩溃及 PNG 截图留在剪贴板时无法粘贴的问题。为发布流水线增加独立 X11 桌面和托盘宿主，实际验证成品窗口首次打开、关闭、重开和退出。
- 因旧版重新启动后再次崩溃，先安装本机打包的 2.11.1 窗口修复版。系统菜单正常启动，已验证窗口解码、扫码回执与手机重连。真实桌面测试曾遗留按下的 Esc，已释放并确认恢复，此后涉及模拟按键的测试均放入私有显示。
- 中英文首页从开启、结束手机输入法语音两步讲起。电脑和手机分别使用横、竖版 SVG，展示组合区下划线消失、自动粘贴、回执与用户提交的区别。同步两种语言的 Android、开发指南和贡献入口。公开素材只使用已脱敏的实机截图和示例设备。
- 验证本地编译、Flutter analyze、169 个 Python 测试、138 个 Flutter 用例、打包托盘回归和文档校验。预编译后的并行自测实测 3.00 秒。对照实际消息构建器核对协议样例，核查 7 篇文档中的 154 处链接和引用、双语对应、4 份动画和 3 张截图。390px 与 974px 浏览器预览、减少动态效果及 Mermaid 渲染通过。
- 目录审计 0 ERROR、2 项既有提示（根文档与忽略的构建空目录）。准备推送 main、发布并用正式 DEB 覆盖本地构建。

## 2027-01-01 13:05:35 +0800 — 安装截图修复、移除误导提示、补齐构建运行库

- c606ae0 已推送。GitHub 在线中英文页面返回的图片实测可按手机、电脑宽度切换，状态栏和设备名脱敏。
- 本机托盘已切换至包括 QR 与 PNG 两项修复的 2.11.1，原手机可用。Android 去掉笼统的未确认提示和遮挡目标的中断提示，允许原连接直接重发，上一笔手动操作的失败回执不会取消后续语音。
- 首次发布的 X11 成品检查拦截了缺库问题。已将运行依赖统一到工作流环境变量并用于 DEB 声明，更新双语说明。套件实测 2.87 秒，169 个 Python、140 个 Flutter 用例、成品开关和 156 处文档引用通过，Flutter 静态分析通过。目录审计仍为 0 ERROR、2 项既有告警。

## 2027-01-01 13:14:53 +0800 — v2.11.1 已发布，Linux 正式包已替换本机验证版

- 完成阶段 53。修复和文档随 c606ae0、2a81b75 推送，版本 2.11.1，Android 构建号 27。核对了正式发布说明、版本标签和四项发布文件。工作图使用已脱敏真机画面，原始附件留在本地。
- 本机只下载并覆盖安装正式 DEB。13:13:55 从桌面启动器重启，运行中的二进制与发布版一致，原配对身份和开机自启文件未变。托盘仅一个，五项菜单与开关正确，9527 在两个地址监听，手机恢复连接。实机探测仅使用握手和心跳。
- 安装后用同一文件在独立 Xvfb、D-Bus 和网络空间解码二维码并模拟扫码成功。两段输入、一次回车、一次手动发送均收到正确回执，原 PNG 逐字节还原。断网、恢复和重复开关通过。全局 Esc 已松开，指针掩码归零。
- 预编译后并行自测实测 2.87 秒，169 个 Python 和 140 个 Flutter 测试通过。正式安装后另行验收用时 4.80 秒。已清理本次临时编译、安装和测试目录，拓扑 0 错误、2 项原有提示。手机由用户自行选择是否覆盖安装，未下载 APK。

## 2027-01-01 13:29:05 +0800 — 恢复手机二维码四角跟踪，准备发布 v2.11.2

- 开工时 main 与 origin/main 同为 6ad6401，工作区干净。对照 2.10.9 与重构后的扫码页面，用 Android 事件格式复现无帧尺寸时角标停在中央的问题。
- 扫码页持有相机控制器并按前后台状态启停。首次识别有效配对码就吸附，新帧只更新同一设备的四个角，不重复探测。保持对焦时间、结果变色、手动输入入口和减少动态效果设置。相机不回传整张图片。
- 新增 7 个相机通道和界面测试，直接核对绘制路径，包含居中裁剪、斜拍、连续移动、缺角、双码、分屏、前后台、重开以及实际配对控制器只保存一台。接入 test/all.dart。
- Android 升到 2.11.2+28，桌面仅改 APP_VERSION。同步中英文首页、Android 指南、开发指南与 CHANGELOG。静态分析无问题，预编译后自测墙钟 3.01 秒，169 个 Python 测试、147 个 Flutter 测试、132 处本地文档目标和两种发布路径通过。
- 目录审计 146 个跟踪文件，0 未跟踪，0 错误。两项原有提示为根文档和被忽略的 Gradle 等构建空目录。未更改桌面程序、手机安装或原有配对，下一步推送并核验发布。

## 2027-01-01 13:34:07 +0800 — 快速跟踪与扫码实绘验收

- 0c27da1 已推送。在隔离环境从桌面程序生成仅含示例地址的二维码并离线解码，向 Flutter 主页面提供移动、倾斜的模拟相机画面和 Android 角点事件。逐帧检查时发现快速平移会拖后一帧，已在打标签前停止首次构建。
- 将检测间隔设为 40 毫秒，首次吸附仍为 680 毫秒。跟随时先完成大幅位移，只对最后最多 3 个逻辑像素做平滑处理。补充收到识别结果当下的绘制断言，71 帧预览验证了锁定、移动、变色和单次配对。
- 再次执行静态分析与全套自测。169 个 Python 和 147 个 Flutter 测试通过，预编译后并行执行及文档、版本校验总计 4.08 秒。目录审计 0 错误、2 项既有提示。

## 2027-01-01 13:41:11 +0800 — v2.11.2 发布完成

- 阶段 54 完成。扫码修复和跟随改进分别随 0c27da1、e95a17b 推送。已核对最终工作流、发布标签、双语版本说明、四项资产、APK 构建号与完整性清单。
- 使用离屏 Qt 真正生成示例配对码，模拟移动和倾斜，分别接入两组独立解码结果。两次回放都只发起一次配对。用实际 Flutter 主页面生成 98 帧的本地预览，涵盖中央取景、锁定、持续跟随、变绿和返回已连接页面。未调用用户手机相机，未使用真实配对信息。
- 本机桌面端仍为 2.11.1，端口 9527 有两个监听、一个已建立连接。桌面行为无改动，无需重装或重启。未下载 APK，用户在手机上覆盖安装即可。
- 已清理临时编译文件、模拟相机原始帧、测试依赖和日志。拓扑审计 0 错误、2 项既有提示，未新增顶层目录。

## 2027-01-01 19:17:25 +0800 — 处理绿灯下后续语音全部排队，准备发布 v2.11.3

- main 与 origin/main 均从 952ffae 开始，开工前无未提交变更。对照现场进程和日志，在私有 X11 桌面让剪贴板窗口故意不答复，复现旧版文本读取超过配置时限仍未结束。
- Linux X11 文本与 PNG 共用有限时的 xclip 命令。先查格式，读取失败可换另一种格式，只重试读取。检查选择区所有者、焦点、同步代次和连接状态。按键后的恢复失败不能诱发重复粘贴。记录入队和处理的请求编号，不记正文。
- 同步协议、两侧契约测试、Android 回执匹配与前台连接指示。只有明确未粘贴的剪贴板故障才提示电脑名和处理方法。旧失败不能抹掉新句预编辑，末段重试保留已确认前缀。更新双语首页、Android 指南、开发说明、CHANGELOG 和版本 2.11.3+29。
- Python 编译、静态分析、110 处文档引用、版本及工作流检查通过。全部 176 个 Python 与 155 个 Flutter 测试通过。全量 Flutter 单独运行含界面测试耗时 12.33 秒。本次改动覆盖的 3 份 Flutter 测试文件共 33 项，预编译后与 176 个桌面测试并行自测实测 2.11 秒。目录审计 0 错误、2 项既有提示，未增加顶层目录。
- 在隔离 Xvfb、D-Bus 和网络中启动桌面程序，使用真实 WebSocket、Qt 输入框和可控制的 X11 剪贴板窗口核对故障、恢复、连续粘贴及断线。未向用户正在使用的窗口写入测试文字。下一步发布、验证正式安装包并安装 Linux 端。

## 2027-01-01 19:24:32 +0800 — v2.11.3 发布与本机安装完成

- 修复及进度随 cd952c6 推送到 main。手动发布构建成功，核对了标签、发布说明、四项资产和校验清单。Android 版本 2.11.3+29，手机由用户自行安装。
- 构建期间从托盘正常退出 2.11.1。确认两个遗留只读进程均由已安装的 Voicing 启动后才结束它们，未重放积压请求。临时运行同一提交的程序，手机连接后有一次真实语音操作返回成功。另在隔离桌面同一连接中连续 5 轮交替阻塞和恢复，逐次比对文字及剪贴板，均通过。
- 仅下载了正式 DEB。核验版本、包名、架构、9 项依赖和 SHA-256，由桌面用户会话执行 sudo -n dpkg -i，从 2.11.1 升级到 2.11.3。用安装路径下的程序在独立网络、Xvfb 和 D-Bus 中按默认配置复测失联剪贴板、替代格式、并行心跳、连续语音、一次回车、手动提交、PNG 还原及断线保护。
- 正常退出临时程序，从桌面启动器重启安装版。二进制与运行中进程一致，托盘菜单五项、同步、自启和单实例锁正常。原配对与自启文件未变，两个地址的 9527 监听通过握手与心跳，19:24:08 手机已自行重连。未向用户真实桌面模拟粘贴或按键。
- 已按清单逐项清理本轮下载、测试与编译产物。目录审计 0 错误、2 条既有提示，无新增未跟踪文件。
