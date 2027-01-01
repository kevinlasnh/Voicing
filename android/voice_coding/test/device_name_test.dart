import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voicing/app_settings.dart';
import 'package:voicing/connection_recovery_policy.dart';
import 'package:voicing/saved_server.dart';
import 'package:voicing/voicing_connection_controller.dart';

import 'support/fakes.dart';

class _FlakyStore extends SavedServerStore {
  bool fail = true;
  int writes = 0;
  @override
  Future<void> saveAll(List<SavedServer> servers,
      {String? activeDeviceKey}) async {
    writes++;
    if (fail) throw StateError('存储暂不可用');
    await super.saveAll(servers, activeDeviceKey: activeDeviceKey);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(AppSettings.load);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const pc = SavedServer(
      deviceId: 'pc-1',
      ip: '192.0.2.10',
      port: 9527,
      name: 'Desktop',
      os: 'linux',
      lastConnectedTs: 1);

  VoicingConnectionController create(FakeChannelFactory factory,
          {SavedServerStore store = const SavedServerStore()}) =>
      VoicingConnectionController(
        channelFactory: factory.call,
        savedServerStore: store,
        tuning: fastTuning(),
        networkSnapshotProvider:
            FakeNetworkSnapshotProvider(wifiSnapshot(ip: '192.0.2.1')),
      );

  test('旧记录沿用原名，同名不合并，换 IP 保留备注，清空后使用新原名', () {
    expect(SavedServer.fromJson(pc.toJson()).displayName, 'Desktop');
    expect(pc.copyWith(name: '').displayName, pc.ip);
    final old = pc.copyWith(localName: '公司电脑');
    final next = pc.copyWith(ip: '192.0.2.23', name: 'ThinkPad GN4');
    final merged = next.mergeAddressHistoryFrom(old);
    expect(merged.displayName, '公司电脑');
    expect(merged.copyWith(localName: '').displayName, 'ThinkPad GN4');
    expect(pc.copyWith(deviceId: 'pc-2').mergeAddressHistoryFrom(old).localName,
        isEmpty);
    expect(SavedServer.fromJson(merged.toJson()), merged);
    expect(merged, isNot(merged.copyWith(localName: '不同备注')));
    expect(SavedServer.normalizeName('  研发\n 工作站💻  '), '研发  工作站💻');
  });

  testWidgets('重启、重扫和电脑主动更新原名后备注仍在，空白恢复最新原名', (tester) async {
    await seedSavedServer(pc);
    final factory = FakeChannelFactory();
    factory.behaviors[pc.ip] =
        FakeServerBehavior(name: pc.name, accept: true, respondToPing: true);
    final c = create(factory);
    await c.initialize();
    await tester.pump();
    expect(await c.renameDevice('pc-1', '公司电脑'), isTrue);
    c.dispose();
    final next = create(factory);
    await next.initialize();
    await tester.pump();
    expect(next.activeDeviceName, '公司电脑');
    const ip = '192.0.2.24';
    factory.behaviors[ip] = FakeServerBehavior(
        name: 'ThinkPad GN4', accept: true, respondToPing: true);
    next.enterQrScanMode();
    next.handleQrDetected(
        jsonEncode({
          'type': 'voicing',
          'v': 1,
          'device_id': 'pc-1',
          'ip': ip,
          'port': 9527,
          'name': 'NewName',
          'local_name': 'ignored',
        }),
        const []);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(next.pairedDeviceCount, 1);
    expect(next.activeDevice!.name, 'ThinkPad GN4');
    expect(next.activeDeviceName, '公司电脑');
    expect(await next.renameDevice('pc-1', '  '), isTrue);
    expect(next.activeDeviceName, 'ThinkPad GN4');
    expect((await const SavedServerStore().load())!.localName, isEmpty);
    next.dispose();
  });

  testWidgets('重扫同一在线端点合并地址时保留备注、会话和正在等待的回执', (tester) async {
    await seedSavedServer(pc);
    final factory = FakeChannelFactory();
    factory.behaviors[pc.ip] =
        FakeServerBehavior(name: pc.name, accept: true, respondToPing: true);
    final c = create(factory);
    await c.initialize();
    await tester.pump();
    final original = factory.channels.last;
    c.textController.text = '等待确认';
    await c.sendText();
    final sent = original.sentMessages.length - 1;
    await c.renameDevice('pc-1', '公司电脑');
    c.enterQrScanMode();
    c.handleQrDetected(
        jsonEncode({
          'type': 'voicing',
          'v': 1,
          'device_id': pc.deviceId,
          'ip': pc.ip,
          'ips': [pc.ip, '192.0.2.12'],
          'port': pc.port,
        }),
        const []);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(c.qrScanMode, isFalse);
    expect(c.pairedDeviceCount, 1);
    expect(c.activeDevice!.candidateIps, contains('192.0.2.12'));
    expect(c.activeDeviceName, '公司电脑');
    expect(c.activeDevice!.originalName, 'Desktop');
    expect(original.closed, isFalse);
    original.confirm(sent);
    await tester.pump();
    expect(c.textController.text, isEmpty);
    c.dispose();
  });

  testWidgets('旧设备编辑期间升级身份仍能保存，删除重加同一主机后旧弹窗失效', (tester) async {
    final factory = FakeChannelFactory();
    factory.behaviors[pc.ip] =
        FakeServerBehavior(name: pc.name, accept: true, respondToPing: true);
    final c = create(factory);
    await c.initialize();
    await c.setManualServer(ip: pc.ip, reconnect: false);
    final device = c.pairedDevices.single;
    expect(device.server.hasDeviceId, isFalse);
    expect(await c.renameDevice(device.deviceKey, 'Office'), isTrue);
    c.refreshConnection();
    await tester.pump();
    expect(c.resolveDevice(device), 'pc-1');
    expect(c.activeDeviceName, 'Office');
    c.removeDevice('pc-1');
    await c.setManualServer(
        ip: pc.ip, deviceId: 'pc-1', name: 'Desktop', reconnect: false);
    expect(c.resolveDevice(device), isNull);
    expect(c.activeDeviceName, 'Desktop');
    c.dispose();
  });

  testWidgets('写盘失败撤回备注，下一次保存不被上一次异常阻塞', (tester) async {
    final storage = _FlakyStore();
    final c = create(FakeChannelFactory(), store: storage);
    await c.initialize();
    await c.setManualServer(
        ip: pc.ip, deviceId: pc.deviceId, name: pc.name, reconnect: false);
    expect(await c.renameDevice(pc.deviceKey, '失败'), isFalse);
    expect(c.activeDeviceName, 'Desktop');
    storage.fail = false;
    expect(await c.renameDevice(pc.deviceKey, '重试成功'), isTrue);
    expect((await storage.load())!.displayName, '重试成功');
    c.dispose();
  });

  testWidgets('同帧改名只写最新快照，切换目标保留各自备注', (tester) async {
    final store = _FlakyStore()..fail = false;
    final c = create(FakeChannelFactory(), store: store);
    await c.setManualServer(
        ip: pc.ip, deviceId: pc.deviceId, name: pc.name, reconnect: false);
    await c.setManualServer(
        ip: '192.0.2.11', deviceId: 'pc-2', name: 'Laptop', reconnect: false);
    await tester.pump();
    final prior = store.writes;
    await Future.wait([
      c.renameDevice('pc-1', '待修改'),
      c.renameDevice('pc-1', '家里的电脑'),
      c.renameDevice('pc-2', '公司电脑'),
    ]);
    expect(store.writes, prior + 1);
    final snapshot = await store.loadSnapshot();
    expect(snapshot.servers.map((s) => s.displayName), ['家里的电脑', '公司电脑']);
    expect(snapshot.activeDeviceKey, 'pc-2');
    c.dispose();
  });

  testWidgets('短暂失焦不重连，真正回到前台才恢复会话', (tester) async {
    final factory = FakeChannelFactory();
    factory.behaviors[pc.ip] =
        FakeServerBehavior(accept: true, respondToPing: true);
    final c = create(factory);
    await c.setManualServer(ip: pc.ip, deviceId: pc.deviceId);
    await tester.pump();
    final before = factory.channels.length;
    await c.handleLifecycleState(AppLifecycleState.inactive);
    await c.handleLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(factory.channels.length, before);
    await c.handleLifecycleState(AppLifecycleState.paused);
    await c.handleLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(factory.channels.length, greaterThan(before));
    expect(c.pairedDevices.single.connected, isTrue);
    c.dispose();
  });

  testWidgets('前台重连时只按当前目标的正式欢迎帧亮绿灯，不重放未确认的草稿', (tester) async {
    final other = pc.copyWith(deviceId: 'pc-2', ip: '192.0.2.11');
    await seedPairedDevices([pc, other], activeDeviceKey: pc.deviceKey);
    final factory = FakeChannelFactory();
    factory.behaviors[pc.ip] = FakeServerBehavior(accept: true);
    factory.behaviors[other.ip] =
        FakeServerBehavior(deviceId: other.deviceId, accept: true);
    final c = create(factory);
    try {
      await c.initialize();
      await tester.pump();
      expect(c.displayStatus, ConnectionStatus.connected);
      c.textController.text = '等待回执';
      await c.sendText();
      final before = factory.channels.length;

      // 让另一台电脑先恢复，当前目标的探测和正式握手各等待一次欢迎帧。
      const delay = Duration(milliseconds: 10);
      factory.behaviors[pc.ip] =
          FakeServerBehavior(accept: true, connectedDelay: delay);
      await c.handleLifecycleState(AppLifecycleState.paused);
      await c.handleLifecycleState(AppLifecycleState.resumed);
      await tester.pump();
      expect(c.status, ConnectionStatus.connecting);
      expect(c.displayStatus, ConnectionStatus.connecting);
      await tester.pump(delay);
      expect(c.displayStatus, ConnectionStatus.connecting);
      c.selectDevice(other.deviceKey);
      expect(c.displayStatus, ConnectionStatus.connected);
      c.selectDevice(pc.deviceKey);
      expect(c.displayStatus, ConnectionStatus.connecting);

      await tester.pump(delay);
      expect(c.displayStatus, ConnectionStatus.connected);
      expect(c.textController.text, '等待回执');
      for (final channel in factory.channels.skip(before)) {
        expect(channel.sentMessages, isEmpty);
      }
    } finally {
      c.dispose();
    }
  });
}
