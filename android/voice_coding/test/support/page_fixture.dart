import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voicing/app_settings.dart';
import 'package:voicing/app_theme.dart';
import 'package:voicing/main.dart';
import 'package:voicing/saved_server.dart';
import 'package:voicing/voicing_connection_controller.dart';

import 'fakes.dart';

/// 菜单预览与回归测试使用相同英文主机名。真实设备名只来自配对结果。
Future<VoicingConnectionController> showPage(
  WidgetTester tester,
  AppSettings settings, {
  bool paired = true,
  FakeChannelFactory? channels,
  double textScale = 1,
  bool reduceMotion = false,
  Key? boundary,
}) async {
  const names = ['Desktop', 'Laptop', 'Workstation'];
  final factory = channels ?? FakeChannelFactory();
  final servers = <SavedServer>[];
  for (var i = 0; i < names.length; i++) {
    final ip = '192.0.2.${10 + i}';
    final name = names[i];
    servers.add(SavedServer(
        deviceId: 'pc-$i',
        ip: ip,
        port: 9527,
        name: name,
        os: 'linux',
        lastConnectedTs: 0));
    factory.behaviors[ip] = FakeServerBehavior(
        deviceId: 'pc-$i', name: name, accept: i < 2, respondToPing: true);
  }
  if (paired) {
    await seedPairedDevices(servers, activeDeviceKey: servers.first.deviceKey);
  } else {
    SharedPreferences.setMockInitialValues({});
  }
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const keyboard = MethodChannel('voicing/keyboard_insets');
  messenger.setMockMethodCallHandler(keyboard, (_) async => null);
  final controller = VoicingConnectionController(
      channelFactory: factory.call,
      tuning: fastTuning(),
      networkSnapshotProvider:
          FakeNetworkSnapshotProvider(wifiSnapshot(ip: '192.0.2.1')));
  await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: MaterialApp(
        theme: buildAppTheme(),
        debugShowCheckedModeBanner: false,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion),
          child: child!,
        ),
        home: MainPage(settings: settings, controller: controller),
      )));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 25));
  if (paired) {
    for (final link in factory.channels) {
      if (!link.closed && link.uri.host == '192.0.2.11') {
        link.reply({'type': 'sync_state', 'sync_enabled': false});
      }
    }
  }
  await tester.pump();
  addTearDown(() => messenger.setMockMethodCallHandler(keyboard, null));
  return controller;
}

Future<void> endPage(
    WidgetTester tester, VoicingConnectionController controller) async {
  await tester.pumpWidget(const SizedBox.shrink());
  controller.dispose();
  await tester.pump();
}

Future<void> tapPage(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 240));
}
