# Contributing to Voicing

[English](#english) | [简体中文](#简体中文)

---

## English

Thanks for your interest in contributing to Voicing!

### How to contribute

#### Report a bug

1. Search [Issues](https://github.com/kevinlasnh/Voicing/issues) for an existing report
2. If none exists, open a new issue including:
   - A description of the problem
   - Steps to reproduce
   - Expected behavior
   - Actual behavior
   - Environment info (Windows version, Python version, etc.)

#### Suggest a feature

1. Open a new issue tagged `enhancement`
2. Describe the requirement and the use case

#### Submit code

1. Fork this repository
2. Create a feature branch: `git checkout -b feature/your-feature`
3. Commit changes — Conventional Commits preferred, e.g. `fix(android): stabilize recovery flow`
4. Push the branch: `git push origin feature/your-feature`
5. Open a Pull Request

### Code style

- Python code follows PEP 8
- Dart / Flutter code preserves the existing theme tokens and controller layout
- Use meaningful names for variables and functions
- Add comments only when the WHY is non-obvious (bilingual is fine)
- Keep code concise
- Any change to user-visible behavior must update `CHANGELOG.md`, `README.md`, and the relevant subdirectory docs in the same PR

### Build, test and release

[Set up the desktop](docs/development.md#desktop) or [run Android](docs/development.md#android). The guide includes the exact build and test commands for each platform.

1. Run the Python compilation and unit tests, Flutter analysis and Flutter tests for the parts you change.
2. Exercise the packaged Linux tray when changing Qt, packaging or QR behavior. Verify both opening and reopening the window.
3. Test an input from the phone to a blank document. Check for premature or duplicate text and make sure an inactive device receives nothing.
4. Reinstall a complete APK after native Android, manifest or Gradle changes. Hot restart only reloads Dart.

For public screenshots, use sample names and remove identifiable content from the file itself, including metadata. Never publish a live pairing code. Check both languages of the project and Android READMEs.

Maintainers can follow the [release checklist](docs/development.md#releases). A manual run creates its own tag.

---

## 简体中文

感谢您有兴趣为 Voicing 做出贡献！

### 如何贡献

#### 报告 Bug

1. 在 [Issues](https://github.com/kevinlasnh/Voicing/issues) 中搜索是否已有相同问题
2. 如果没有，创建新 Issue，包含：
   - 问题描述
   - 复现步骤
   - 期望行为
   - 实际行为
   - 环境信息（Windows 版本、Python 版本等）

#### 提交功能建议

1. 创建新 Issue，标记为 `enhancement`
2. 描述功能需求和使用场景

#### 提交代码

1. Fork 本仓库
2. 创建功能分支：`git checkout -b feature/your-feature`
3. 提交更改：优先使用 Conventional Commits，例如 `fix(android): stabilize recovery flow`
4. 推送分支：`git push origin feature/your-feature`
5. 创建 Pull Request

### 代码规范

- Python 代码遵循 PEP 8
- Dart / Flutter 代码保持现有主题 token 与控制器拆分结构
- 使用有意义的变量名和函数名
- 添加必要的注释（中英双语优先）
- 保持代码简洁
- 涉及用户可见行为的改动，需要同步更新 `CHANGELOG.md`、`README.md` 和相关子目录文档

### 构建、测试与发布

[配置桌面端](docs/development.zh-CN.md#桌面端)或[运行 Android](docs/development.zh-CN.md#android)。指南列出了各平台的构建与测试命令。

1. 对改动涉及的部分运行 Python 编译与单测、Flutter 分析与测试。
2. 改动 Qt、打包或二维码逻辑时，在打包后的 Linux 程序上检查托盘，验证首次打开和关闭后重新打开。
3. 从手机输入一句话到电脑空白文档。检查是否提前发送、重复粘贴，以及其他未选中设备是否保持不变。
4. Android 原生代码、Manifest 或 Gradle 有变动时，重新安装完整 APK。热重启只更新 Dart。

公开截图使用示例设备名，从文件和元数据中直接移除身份信息。不要发布可用于连接的真实二维码。核对项目首页和 Android 指南的中英文版本。

维护者请参阅[发布清单](docs/development.zh-CN.md#发布)。手动运行工作流会自动创建版本标签。

---

Thanks again for your contribution! / 再次感谢您的贡献！
