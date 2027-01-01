<h1 align="center"><img src="android/voice_coding/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="40" alt="" align="absmiddle"> Voicing</h1>

<p align="center">
  <strong>手机说完，电脑自动粘贴。</strong><br>
  打开 Android 输入法的语音输入，说完点结束。文字自动出现在电脑光标处，无需再点「发送」。
</p>

<p align="center">
  <a href="README.md">English</a> · <b>简体中文</b><br>
  <a href="#下载安装">下载</a> · <a href="#第一次使用">快速上手</a> · <a href="#一段话是怎么送到电脑的">工作原理</a> · <a href="docs/development.zh-CN.md">开发指南</a>
</p>

<picture>
  <source media="(max-width: 640px)" srcset="docs/images/workflow-mobile.zh-CN.svg">
  <img width="100%" src="docs/images/workflow.zh-CN.svg" alt="点手机键盘上的语音键，待确认的文字带下划线。结束语音后，输入法确认文字，Voicing 自动发到选中的 Desktop 并粘贴。核对后按 Enter，编程助手给出修改建议。">
</picture>

**关键就在文字下面的那条横线。** 说话时，手机输入法可能还会改字，待确认的部分通常带下划线。结束语音输入，输入法确认这段文字，下划线消失。Voicing 就在这一刻把确认好的文字送到电脑。你只管说和停，无需复制、切换应用或点发送。

把光标放在编程助手里，说「把『发送』改成『提交』」。文字粘贴后，你可以先核对，再按回车让助手给出修改建议。把光标放在文档里，同一句话就成了笔记。

[查看脱敏真机截图](docs/images/phone.png) · [查看竖版演示](docs/images/workflow-mobile.zh-CN.svg) · 图中的示例文字和状态说明为演示叠加。

## 下载安装

安装一个手机端和一个桌面端。[查看 2.11.3 发布说明](https://github.com/kevinlasnh/Voicing/releases/tag/v2.11.3) · [最新版本校验值](https://github.com/kevinlasnh/Voicing/releases/latest/download/SHA256SUMS.txt)

| 设备 | 下载 | 使用条件 |
| --- | --- | --- |
| Android | [安装 APK](https://github.com/kevinlasnh/Voicing/releases/latest/download/voicing.apk) | Android 5.0 及以上，支持语音输入的键盘 |
| Linux 测试版 | [安装 DEB](https://github.com/kevinlasnh/Voicing/releases/latest/download/voicing-linux-amd64.deb) · [独立程序](https://github.com/kevinlasnh/Voicing/releases/latest/download/voicing-linux-x86_64) | Ubuntu 22.04+，x86-64，GNOME **X11**。独立程序需执行权限和 `xclip` |
| Windows | [源码构建](docs/development.zh-CN.md#桌面端) · [早期 EXE 版本](https://github.com/kevinlasnh/Voicing/releases/tag/v2.9.14) | Windows 10/11 x64。仅推送版本标签时构建 `voicing-windows-x64.exe` |
| macOS 测试版 | [从源码运行](docs/development.zh-CN.md#桌面端) | 需要辅助功能权限，暂无官方安装包 |

> [!IMPORTANT]
> **仅在可信网络中使用。** 手机通过局域网直接连接电脑的 TCP 9527 端口。二维码让手机认出电脑，电脑端没有对客户端做身份验证，WebSocket 也没有加密。不要把这个端口暴露到公网。Voicing 传输文字，语音识别及其联网方式取决于你选的输入法。

## 第一次使用

1. **打开电脑托盘。** 两台设备连到同一可信局域网或热点。启动桌面端，点托盘图标，确认「同步输入」已勾选，打开「显示 QR 码」。
2. **手机扫码。** 打开 Voicing，点「更多功能操作 → 扫码连接」，允许相机权限，对准电脑上的二维码。四个角标会贴合码的四角，随镜头移动。配对成功后顶部显示「已连接」，输入框下方显示「语音自动发送至 Desktop」。这里会显示你的电脑名。
3. **先在空白文档里试。** 在电脑上点一下文档，让光标闪烁。点手机输入框，开启**键盘上的「语音」**，说「明天下午三点开会」，然后结束语音输入。这句话会自动粘贴到文档里。
4. **换到日常应用。** 把光标放到聊天框或编辑器里再说话。手机会记住配对，日常打开时自动尝试重连。说话期间切换窗口，后续文字也会跟着光标走。

**默认自动传文字，自动 Enter 关闭。** 想逐句核对就保持默认。希望聊天时自动发出，可在「更多功能操作」打开「自动 Enter」。它会在电脑上按一次回车，效果由当前应用决定。

## 换电脑或改名字

每扫一台新电脑，就多一个设备并选中它。多台可以同时在线，**只有绿勾选中的那台接收文字和自动回车**。

- 在「更多功能操作 → 设备选择」点按切换。说话前看一眼输入框下方的目标。
- 长按 `Desktop`，改成「公司电脑」并保存。只有这部手机显示新名字。清空后保存可恢复原名。
- 换网络后可以重扫同一台电脑。手机合并地址并保留备注，原有的其他设备也会保留。

[看手机界面、状态灯和改名步骤 →](android/README.zh-CN.md)

## 一段话是怎么送到电脑的

输入法把还在修改的那段文字标成**组合文本（composing text，也叫预编辑文本）**。Flutter 用 [`TextEditingValue.composing`](https://api.flutter.dev/flutter/services/TextEditingValue/composing.html) 表示它的范围，并[默认画出下划线](https://api.flutter.dev/flutter/widgets/TextEditingController/buildTextSpan.html)。Voicing 直接读取这个范围。当这个范围清空或收缩到一个点时，即使最后一个字没变，也会触发发送。

有的输入法在你点结束时一次确认整句，有的会边说边确认。比如先确认「把『发送』」，再确认「改成『提交』」，第二次只发后半句。整个过程不需要 Voicing 录音或猜测你停顿了多久。

```mermaid
sequenceDiagram
    actor U as 用户
    participant K as 手机输入法
    participant M as 手机 Voicing
    participant D as 电脑 Voicing
    participant A as 当前应用
    U->>D: 打开托盘二维码
    D-->>M: 扫码读取设备标识和地址
    M->>D: WebSocket 连接 9527
    D-->>M: connected<br/>设备与同步状态
    U->>A: 点选输入框
    U->>K: 点语音键，开始说话
    K->>M: 组合文本，仍可修订
    Note over M,D: 下划线还在，暂不发送
    U->>K: 说完，结束语音输入
    loop 每段确认一次
        K->>M: 组合范围清空，下划线消失
        M->>D: shadow<br/>新增文字和请求编号
        D->>A: 临时写入剪贴板，模拟粘贴
        D-->>M: ack<br/>对应编号和处理结果
    end
    alt 默认，手动提交
        U->>A: 核对文字，按需按回车
    else 已开启自动 Enter
        M->>M: 静默 700 毫秒<br/>且分段全部成功
        M->>D: commit，只请求一次回车
        D->>A: 等待 350 毫秒后按 Enter
        D-->>M: ack，回报按键结果
    end
```

**700 毫秒只用于收尾，文字确认后立即发出。** 回执说明电脑端输入操作的结果，无法确认当前应用有没有接受粘贴、发出消息或执行任务。Voicing 会尝试恢复之前的剪贴板文本，Linux X11 也支持恢复 PNG 截图。期间你新复制的内容会保留。若传输中断或回执超时，手机保留草稿。**重发前先看电脑上已有多少文字。** 确认没有粘贴时，直接按手机键盘的发送键即可，无需手动重连。上一笔手动发送迟到的失败回执也不会打断下一句语音。

## 遇到问题

| 现象 | 先检查这里 |
| --- | --- |
| Linux 点「显示 QR 码」就退出 | 升级到 **2.11.1 或更新版本**并重新启动托盘。弹窗提示「正在等待可用网络」时，连上局域网后会自动刷新。 |
| 没有托盘图标 | 登录时选择 Ubuntu on Xorg，确认 GNOME 已启用托盘扩展。Wayland 会在启动时被拦截。 |
| 扫码后仍未连接 | 确认两台设备可以互访，访客 Wi-Fi 可能隔离设备。检查防火墙是否允许可信局域网连接 TCP 9527，再点「刷新连接」。 |
| 显示「同步关闭」 | 在电脑托盘勾选「同步输入」。等待连接时图标缓慢闪烁，连接稳定后常亮，暂停时变灰。 |
| 两端都亮绿灯，连续几句都没粘贴 | 绿灯表示连接在线。Linux 桌面端请升级到 **2.11.3** 并重启。遇到剪贴板读取卡住时，程序会限时重试，后面的语音可以继续发送。若手机提示「剪贴板无响应」，在电脑复制一小段文字，核对光标和已有内容后重发草稿。 |
| 手机上有字，电脑没有 | 先检查目标和电脑光标。部分输入法不会报告分段完成，核对后可按手机键盘的发送键。Linux 使用 Ctrl+V，许多终端使用 Ctrl+Shift+V，请先用普通编辑器测试。 |
| 想撤销刚才的输入 | 「撤回上次输入」只把历史文字取回手机。要删除电脑上的文字，请在对应应用里撤销。 |

仍有问题时，从托盘「打开日志」，删去地址、设备标识等敏感信息后[提交问题](https://github.com/kevinlasnh/Voicing/issues)。

## 参与开发

[开发与测试指南](docs/development.zh-CN.md) · [协议契约](protocol/voicing_protocol_contract.json) · [贡献指南](CONTRIBUTING.md#简体中文) · [更新日志](CHANGELOG.md) · [MIT 许可](LICENSE)

要跟一次真实输入，可以从[手机分段发送](android/voice_coding/lib/text_delivery.dart)读起，接着看[桌面消息处理](pc/voicing_messages.py)和[系统粘贴与按键](pc/platform_keyboard.py)。
