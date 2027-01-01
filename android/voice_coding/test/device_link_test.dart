import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voicing/app_settings.dart';
import 'package:voicing/connection_recovery_policy.dart';
import 'package:voicing/connection_tuning.dart';
import 'package:voicing/network_profile.dart';
import 'package:voicing/pairing.dart';
import 'package:voicing/voicing_connection_controller.dart';

import 'support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(AppSettings.load);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('配对码与手动地址拒绝非法端点，保留有效候选顺序', () {
    final valid = {
      'type': 'voicing',
      'v': 1,
      'ip': '192.168.0.1',
      'port': 9527,
      'device_id': 'pc',
      'ips': ['10.0.0.1', 'abc', '10.0.0.1'],
    };
    expect(PairingCode.parse(jsonEncode(valid)).candidates,
        ['10.0.0.1', '192.168.0.1']);
    for (final bad in [
      {'port': 0},
      {'port': 65536},
      {'port': 12.5},
      {'port': '0x10'},
      {'ip': '192.1.2.256'},
      {'ip': '+1.2.3.4'},
      {'ip': '192.168.01.1'},
      {'ip': 'invalid'},
      {'device_id': ''},
      {'v': 2},
    ]) {
      expect(() => PairingCode.parse(jsonEncode({...valid, ...bad})),
          throwsFormatException);
    }
  });

  testWidgets('正式连接没有欢迎帧会超时，身份不符时阻止发送', (tester) async {
    final factory = FakeChannelFactory();
    final controller = VoicingConnectionController(
      networkSnapshotProvider:
          FakeNetworkSnapshotProvider(NetworkSnapshot.empty),
      channelFactory: factory.call,
      recoveryPolicy: const ConnectionRecoveryPolicy(
        normalConnectTimeout: Duration(milliseconds: 100),
      ),
    );
    try {
      await controller.initialize();
      const ip = '192.168.1.50';
      factory.behaviors[ip] =
          FakeServerBehavior(accept: true, deviceId: 'other');
      await controller.setManualServer(ip: ip, deviceId: 'mine');
      await tester.pump();
      expect(controller.status, ConnectionStatus.disconnected);
      expect(controller.savedServer!.deviceId, 'mine');
      controller.textController.text = 'keep';
      await controller.sendText();
      expect(factory.channels.last.sentMessages, isEmpty);
      expect(factory.channels.last.closed, isTrue);
      factory.behaviors[ip] = FakeServerBehavior(accept: true, silent: true);
      await controller.setManualServer(ip: ip);
      expect(controller.status, ConnectionStatus.connecting);
      await tester.pump(const Duration(milliseconds: 101));
      expect(controller.status, ConnectionStatus.disconnected);
      expect(factory.channels.last.closed, isTrue);
      expect(controller.textController.text, 'keep');
    } finally {
      controller.dispose();
    }
  });

  testWidgets('竞速跳过同地址的另一台主机，扫码探测不接受先到的 pong', (tester) async {
    final factory = FakeChannelFactory();
    factory.behaviors['192.168.1.50'] = FakeServerBehavior(
        accept: true, respondToPing: true, deviceId: 'other');
    factory.behaviors['192.168.1.51'] =
        FakeServerBehavior(accept: true, respondToPing: true, deviceId: 'mine');
    factory.behaviors['192.168.1.52'] =
        FakeServerBehavior(accept: true, pongOnly: true);
    final controller = VoicingConnectionController(
      tuning: const ConnectionTuning(
          raceStagger: Duration.zero,
          qrResultRevealDelay: Duration.zero,
          qrSuccessHoldDelay: Duration.zero),
      networkSnapshotProvider:
          FakeNetworkSnapshotProvider(NetworkSnapshot.empty),
      channelFactory: factory.call,
    );
    try {
      await controller.initialize();
      controller.enterQrScanMode();
      controller.handleQrDetected(
          jsonEncode({
            'v': 1,
            'type': 'voicing',
            'ip': '192.168.1.50',
            'port': 9527,
            'device_id': 'mine',
            'ips': ['192.168.1.52', '192.168.1.50', '192.168.1.51'],
          }),
          const []);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(controller.status, ConnectionStatus.connected);
      expect(controller.serverIp, '192.168.1.51');
      expect(
          factory.channels
              .firstWhere((c) => c.uri.host == '192.168.1.50')
              .sentMessages,
          isEmpty);
      expect(factory.channels.where((c) => !c.closed), hasLength(1));
    } finally {
      controller.dispose();
    }
  });

  test('初始化途中销毁不会重订阅网络或触发已销毁的通知器', () async {
    final provider = FakeNetworkSnapshotProvider(NetworkSnapshot.empty);
    final controller =
        VoicingConnectionController(networkSnapshotProvider: provider);
    final ready = controller.initialize();
    expect(controller.initialize(), same(ready));
    controller.dispose();
    await ready;
    expect(provider.hasListener, isFalse);
  });
}
