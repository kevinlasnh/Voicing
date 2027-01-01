import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voicing/app_settings.dart';
import 'package:voicing/connection_recovery_policy.dart';
import 'package:voicing/network_profile.dart';
import 'package:voicing/voicing_connection_controller.dart';

import 'support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppSettings settings;
  setUpAll(() async {
    settings = await AppSettings.load();
  });

  // 通过真实控制器走完编辑、发送和回执，仅替换网络和时钟。每个场景最后
  // 销毁控制器，Flutter 的 pendingTimers 检查同时覆盖超时、静默及心跳清理。
  void scenario(
      String name,
      Future<void> Function(WidgetTester, VoicingConnectionController,
              FakeVoicingWebSocketChannel)
          body) {
    testWidgets(name, (tester) async {
      SharedPreferences.setMockInitialValues({});
      final factory = FakeChannelFactory();
      const ip = '192.168.0.9';
      factory.behaviors[ip] = FakeServerBehavior(accept: true);
      final controller = VoicingConnectionController(
        networkSnapshotProvider:
            FakeNetworkSnapshotProvider(NetworkSnapshot.empty),
        channelFactory: factory.call,
      );
      try {
        await controller.initialize();
        await controller.setManualServer(ip: ip);
        await tester.pump();
        expect(controller.status, ConnectionStatus.connected);
        await body(tester, controller, factory.channels.last);
      } finally {
        controller.dispose();
      }
    });
  }

  void compose(TextEditingController editor, String value) {
    editor.value = TextEditingValue(
        text: value, composing: TextRange(start: 0, end: value.length));
    editor.clearComposing();
  }

  void clipboardFailure(FakeVoicingWebSocketChannel socket, int index) {
    socket.reply({
      'type': 'ack',
      'request_id': socket.sent(index)['request_id'],
      'applied': false,
      'clear_input': false,
      'input_error': 'clipboard_unavailable',
    });
  }

  scenario('语音预编辑期间不发，结束时即使文字未变也自动发送一次', (tester, c, socket) async {
    // 输入法先给出候选再修订。即使停顿已超过自动回车的等待时间，带有
    // composing 标记的候选也不能发给电脑，否则用户会看到两份不同的文字。
    final editor = c.textController;
    const sentence = '把「发送」改成「提交」。';
    for (final draft in ['把「发送」改成「提教」', sentence]) {
      editor.value = TextEditingValue(
          text: draft, composing: TextRange(start: 0, end: draft.length));
      await tester.pump(settings.shadowQuiet);
      expect(socket.sentMessages, isEmpty);
    }

    // 模拟用户结束键盘语音。没有按发送键，也没有新的字符，只有下划线
    // 对应的预编辑范围消失。此时应当立即发出最终文本，默认不按 Enter。
    editor.clearComposing();
    expect(socket.sentMessages, hasLength(1));
    expect(socket.sent(0)['content'], sentence);
    expect(socket.sent(0)['send_mode'], 'shadow');
    expect(socket.sent(0)['auto_enter'], isFalse);
    socket.confirm(0);
    await tester.pump(settings.shadowQuiet);
    expect(editor.text, isEmpty);
    expect(socket.sentMessages, hasLength(1));
  });

  scenario('两次提交相互隔离，旧 ACK、重复 ACK 和无请求 ACK 都不能清框', (tester, c, socket) async {
    c.textController.text = '一';
    socket.emitAck();
    await tester.pump();
    expect(c.textController.text, '一');
    await c.sendText();
    await c.sendText();
    expect(socket.sentMessages, hasLength(1));
    c.textController.text = '二';
    await c.sendText();
    socket.confirm(0);
    socket.confirm(0);
    await tester.pump();
    expect(c.textController.text, '二');
    socket.confirm(1);
    await tester.pump();
    expect(c.textController.text, isEmpty);
    expect(c.recallLastText(), isTrue);
    expect(c.textController.text, '二');
    c.recallLastText();
    expect(c.textController.text, '一');
    expect(socket.sentMessages, hasLength(2));
  });

  scenario('旧版回执按序匹配，编辑后恢复相同文字仍是新草稿', (tester, c, socket) async {
    c.textController.text = 'A';
    await c.sendText();
    c.textController.text = 'B';
    c.textController.text = 'A';
    socket.emitAck();
    await tester.pump();
    expect(c.textController.text, 'A');
    await c.sendText();
    socket.emitAck();
    await tester.pump();
    expect(c.textController.text, isEmpty);
  });

  scenario('A→B→A 后旧目标 ACK 不得清掉新一轮相同草稿', (tester, c, socket) async {
    c.textController.text = '保留';
    await c.sendText();
    await c.setManualServer(
        ip: '192.168.0.10', deviceId: 'pc-2', reconnect: false);
    c.selectDevice('pc-1');
    socket.confirm(0);
    await tester.pump();
    expect(c.textController.text, '保留');
    expect(c.activeDeviceKey, 'pc-1');
  });

  scenario('连续语音只发送增量，静默后仍须等到所有分段确认才能回车', (tester, c, socket) async {
    await c.toggleAutoEnter();
    compose(c.textController, '你');
    compose(c.textController, '你好🌙 ');
    expect(socket.sent(0)['content'], '你');
    expect(socket.sent(1)['content'], '好🌙 ');
    socket.confirm(1);
    await tester.pump(settings.shadowQuiet);
    expect(socket.sentMessages, hasLength(2));
    socket.confirm(0);
    await tester.pump();
    expect(socket.sent(2)['send_mode'], 'commit');
    expect(socket.sent(2)['auto_enter'], true);
    await c.sendText();
    expect(socket.sentMessages, hasLength(3));
    expect(c.textController.text, '你好🌙 ');
    socket.confirm(2);
    await tester.pump();
    expect(c.textController.text, isEmpty);
    expect(c.lastSentText, '你好🌙');
  });

  scenario('手动清空后上一句的迟到失败不能阻止新语音确认', (tester, c, socket) async {
    await c.toggleAutoEnter();
    compose(c.textController, '旧草稿');
    c.textController.clear();
    compose(c.textController, '新草稿');
    socket.confirm(0, applied: false);
    socket.confirm(1);
    await tester.pump(settings.shadowQuiet);
    expect(socket.sent(2)['send_mode'], 'commit');
    socket.confirm(2);
    await tester.pump();
    expect(c.textController.text, isEmpty);
    expect(c.lastSentText, '新草稿');
    expect(c.deliveryFeedback, isNull);
  });

  scenario('旧端 shadow 成功后静默清稿，不重复发送前后空格', (tester, c, socket) async {
    compose(c.textController, ' hi ');
    socket.emitAck(clearInput: false);
    await tester.pump();
    expect(c.textController.text, ' hi ');
    await tester.pump(settings.shadowQuiet);
    expect(c.textController.text, isEmpty);
    expect(socket.sentMessages, hasLength(1));
    expect(c.lastSentText, 'hi');
  });

  scenario('已连接时粘贴失败后可直接重发，不遮挡目标或强制重连', (tester, c, socket) async {
    compose(c.textController, '重试这句');
    socket.confirm(0, applied: false);
    await tester.pump();
    expect(c.status, ConnectionStatus.connected);
    expect(socket.closed, isFalse);
    expect(c.deliveryFeedback, isNull);
    expect(c.textController.text, '重试这句');
    await c.sendText();
    expect(socket.sent(1)['content'], '重试这句');
    socket.confirm(1);
    await tester.pump();
    expect(c.textController.text, isEmpty);
    expect(socket.sentMessages, hasLength(2));
  });

  scenario('当前剪贴板故障提示保留设备名和草稿，主动提交或编辑即清除', (tester, c, socket) async {
    final editor = c.textController;
    compose(editor, '留在手机');
    clipboardFailure(socket, 0);
    await tester.pump(settings.shadowQuiet);
    expect(c.deliveryFeedback, '${c.activeDeviceName} 剪贴板无响应，请在电脑复制文字后重发');
    expect(c.status, ConnectionStatus.connected);
    expect(editor.text, '留在手机');
    expect(socket.sentMessages, hasLength(1));
    await c.sendText();
    expect(c.deliveryFeedback, isNull);
    clipboardFailure(socket, 1);
    await tester.pump();
    expect(c.deliveryFeedback, contains('剪贴板'));
    editor.text = '编辑后的内容';
    expect(c.deliveryFeedback, isNull);
    await c.sendText();
    socket.confirm(2);
    await tester.pump();
    expect(editor.text, isEmpty);
    expect(c.deliveryFeedback, isNull);
  });

  scenario('明确未按粘贴时等下一次定稿，只补失败尾段与续写', (tester, c, socket) async {
    final editor = c.textController;
    compose(editor, '甲🌙');
    socket.confirm(0);
    await tester.pump();
    compose(editor, '甲🌙乙');
    editor.value = const TextEditingValue(
        text: '甲🌙乙丙', composing: TextRange(start: 4, end: 5));
    clipboardFailure(socket, 1);
    await tester.pump(settings.shadowQuiet);
    expect(c.deliveryFeedback, isNull);
    expect(socket.sentMessages, hasLength(2));
    editor.clearComposing();
    expect(socket.sent(2)['content'], '乙丙');
    socket.confirm(2);
    await tester.pump(settings.shadowQuiet);
    expect(socket.sentMessages, hasLength(3));
    expect(editor.text, isEmpty);
    expect(c.lastSentText, '甲🌙乙丙');
  });

  scenario('无编号错误不消费请求，旧语音的剪贴板故障不影响新手动提交', (tester, c, socket) async {
    compose(c.textController, '旧语音');
    socket.reply({
      'type': 'ack',
      'clear_input': false,
      'input_error': 'clipboard_unavailable',
    });
    await tester.pump(settings.shadowQuiet);
    expect(c.textController.text, '旧语音');
    expect(c.deliveryFeedback, isNull);
    c.textController.text = '新提交';
    await c.sendText();
    clipboardFailure(socket, 0);
    await tester.pump();
    expect(c.deliveryFeedback, isNull);
    socket.confirm(1);
    await tester.pump();
    expect(c.textController.text, isEmpty);
    expect(c.lastSentText, '新提交');
  });

  scenario('上一笔未确认时新语音立即发送，旧失败不打断新语音', (tester, c, socket) async {
    c.textController.text = '上一笔';
    await c.sendText();
    compose(c.textController, '下一笔');
    expect(socket.sent(1)['content'], '下一笔');
    socket.confirm(0, applied: false);
    socket.confirm(1);
    await tester.pump(settings.shadowQuiet);
    expect(c.deliveryFeedback, isNull);
    expect(c.textController.text, isEmpty);
    expect(c.lastSentText, '下一笔');
    expect(socket.sentMessages, hasLength(2));
  });

  scenario('旧语音失败恰逢整句替换，输入法只撤掉下划线也能发送新句', (tester, c, socket) async {
    final editor = c.textController;
    compose(editor, '旧句');
    editor.value = const TextEditingValue(
        text: '新句', composing: TextRange(start: 0, end: 2));
    socket.confirm(0, applied: false);
    await tester.pump(settings.shadowQuiet);
    expect(socket.sentMessages, hasLength(1));
    expect(c.status, ConnectionStatus.connected);
    expect(c.deliveryFeedback, isNull);
    editor.clearComposing();
    expect(socket.sent(1)['content'], '新句');
    expect(socket.sent(1)['send_mode'], 'shadow');
    socket.confirm(1);
    await tester.pump(settings.shadowQuiet);
    expect(editor.text, isEmpty);
    expect(c.lastSentText, '新句');
    expect(socket.sentMessages, hasLength(2));
  });

  scenario('尾段失败后继续语音不重放已确认前缀，手动提交仅补尾段', (tester, c, socket) async {
    await c.toggleAutoEnter();
    final editor = c.textController;
    compose(editor, '甲🌙');
    socket.confirm(0);
    await tester.pump();
    compose(editor, '甲🌙乙');
    editor.value = const TextEditingValue(
        text: '甲🌙乙丙', composing: TextRange(start: 4, end: 5));
    socket.confirm(1, applied: false);
    await tester.pump();
    editor.clearComposing();
    compose(editor, '甲🌙乙丙丁');
    await tester.pump(settings.shadowQuiet);
    expect(socket.sentMessages, hasLength(2));
    expect(editor.text, '甲🌙乙丙丁');
    expect(c.deliveryFeedback, isNull);
    await c.sendText();
    expect(socket.sent(2)['content'], '乙丙丁');
    socket.confirm(2);
    await tester.pump();
    expect(socket.sent(3)['send_mode'], 'commit');
    socket.confirm(3);
    await tester.pump();
    expect(editor.text, isEmpty);
    expect(socket.sentMessages, hasLength(4));
  });

  scenario('首段失败后不自动重发原句或续写，分段结果不明也不补回车', (tester, c, socket) async {
    await c.toggleAutoEnter();
    final editor = c.textController;
    compose(editor, '原句');
    socket.confirm(0, applied: false);
    await tester.pump();
    compose(editor, '原句');
    compose(editor, '原句续写');
    await tester.pump(settings.shadowQuiet);
    expect(socket.sentMessages, hasLength(1));

    editor.clear();
    compose(editor, '甲');
    compose(editor, '甲乙');
    socket.confirm(1, applied: false);
    socket.confirm(2);
    await tester.pump();
    compose(editor, '甲乙丙');
    await tester.pump(settings.shadowQuiet);
    expect(socket.sentMessages, hasLength(3));
    expect(editor.text, '甲乙丙');
    expect(c.deliveryFeedback, isNull);
  });

  scenario('注入失败或暂停后保持草稿，禁止补回车', (tester, c, socket) async {
    await c.toggleAutoEnter();
    compose(c.textController, '保留');
    socket.confirm(0, applied: false);
    await tester.pump();
    await tester.pump(settings.shadowQuiet);
    expect(socket.sentMessages, hasLength(1));
    expect(c.textController.text, '保留');
    expect(c.deliveryFeedback, isNull);
    c.textController.clear();
    compose(c.textController, '暂停');
    socket.confirm(1);
    socket.reply({'type': 'sync_state', 'sync_enabled': false});
    await tester.pump();
    await tester.pump(settings.shadowQuiet);
    expect(socket.sentMessages, hasLength(2));
    expect(c.textController.text, '暂停');
    expect(c.syncEnabled, isFalse);
  });

  scenario('语音后手动追加只补尾部，不会粘贴两份', (tester, c, socket) async {
    compose(c.textController, '前缀');
    c.textController.text = '前缀 + 结尾';
    await c.sendText();
    expect(socket.sent(1)['content'], ' + 结尾');
    socket.confirm(0);
    socket.confirm(1);
    await tester.pump();
    expect(c.textController.text, isEmpty);
    expect(socket.sentMessages, hasLength(2));
  });

  scenario('回执超时断开原通道，不重放且保留原稿', (tester, c, socket) async {
    c.textController.text = '核对';
    await c.sendText();
    await tester.pump(settings.receiptTimeout);
    expect(socket.closed, true);
    expect(c.status, ConnectionStatus.disconnected);
    expect(c.textController.text, '核对');
    expect(c.deliveryFeedback, isNull);
  });
}
