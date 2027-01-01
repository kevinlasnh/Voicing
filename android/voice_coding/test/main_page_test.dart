import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicing/app_settings.dart';
import 'package:voicing/auto_scroll_text.dart';
import 'package:voicing/device_name_dialog.dart';
import 'package:voicing/manual_server_dialog.dart';
import 'package:voicing/menu_cell.dart';
import 'package:voicing/saved_server.dart';

import 'support/fakes.dart';
import 'support/page_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppSettings settings;
  setUpAll(() async => settings = await AppSettings.load());

  Future<void> openDevices(WidgetTester tester) async {
    await tapPage(tester, '更多功能操作');
    await tapPage(tester, '设备选择');
  }

  Future<void> openEditor(WidgetTester tester, String name) async {
    // 长名称有一部分位于裁剪区外，用户长按的是整行可见区域。
    await tester.longPress(find.widgetWithText(MenuCell, name));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DeviceNameDialog), findsOneWidget);
  }

  Finder editField() => find.descendant(
      of: find.byType(DeviceNameDialog), matching: find.byType(TextField));

  testWidgets('长按编辑非活跃设备名，保留选中目标、连接、草稿和长名往返滚动', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.reset);
    final channels = FakeChannelFactory();
    final c = await showPage(tester, settings, channels: channels);
    c.textController.text = '尚未发送';
    final oldChannelCount = channels.channels.length;
    expect(find.text('语音自动发送至 Desktop'), findsOneWidget);
    await openDevices(tester);
    await openEditor(tester, 'Laptop');
    final field = tester.widget<TextField>(editField());
    expect(field.autofocus, isTrue);
    expect(field.controller!.selection.textInside(field.controller!.text),
        'Laptop');
    const alias = '公司电脑 · Kevin ThinkPad Laptop GN4 💻';
    await tester.enterText(editField(), '  $alias  ');
    await tapPage(tester, '保存');
    await tester.pump(const Duration(milliseconds: 320));
    expect(c.activeDeviceKey, 'pc-0');
    expect(c.pairedDevices[1].displayName, alias);
    expect(c.pairedDevices[1].server.name, 'Laptop');
    expect(c.textController.text, '尚未发送');
    expect(channels.channels.length, oldChannelCount);
    expect(find.widgetWithText(AutoScrollText, alias), findsOneWidget);
    final before = tester.getTopLeft(find.text(alias));
    await tester.pump(const Duration(seconds: 4));
    expect(tester.getTopLeft(find.text(alias)).dx, lessThan(before.dx));
    await tester.pump(const Duration(seconds: 8));
    expect(tester.getTopLeft(find.text(alias)).dx, closeTo(before.dx, 1));
    final snapshot = await const SavedServerStore().loadSnapshot();
    expect(snapshot.servers[1].displayName, alias);
    expect(snapshot.activeDeviceKey, 'pc-0');
    await openEditor(tester, alias);
    await tester.tap(find.byTooltip('清空名称'));
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    expect(c.pairedDevices[1].displayName, 'Laptop');
    expect(c.pairedDevices[1].server.localName, isEmpty);
    await endPage(tester, c);
  });

  testWidgets('改名取消、删除二次确认与系统返回分层关闭', (tester) async {
    final c = await showPage(tester, settings);
    await openDevices(tester);
    await openEditor(tester, 'Desktop');
    await tester.enterText(editField(), '公司电脑');
    await tapPage(tester, '取消');
    expect(c.activeDeviceName, 'Desktop');
    await openEditor(tester, 'Workstation');
    await tester.tap(find.byTooltip('删除设备'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.pairedDeviceCount, 3);
    await tapPage(tester, '删除');
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.pairedDeviceCount, 2);
    expect(find.text('Workstation'), findsNothing);
    expect(find.text('Desktop'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Desktop'), findsNothing);
    expect(find.text('刷新连接'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MenuCell), findsNothing);
    await endPage(tester, c);
  });

  testWidgets('双栏在旋转、键盘和放大字号下重排，退场不留下隐形命中区', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 680);
    addTearDown(tester.view.reset);
    final c =
        await showPage(tester, settings, textScale: 1.55, reduceMotion: true);
    await openDevices(tester);
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    tester.view.physicalSize = const Size(680, 320);
    tester.view.viewInsets = const FakeViewPadding(bottom: 136);
    await tester.pump();
    final left = tester.getRect(find.byType(MenuCellColumn).first);
    final right = tester.getRect(find.byType(MenuCellColumn).last);
    expect(left.right + 12, closeTo(right.left, .1));
    expect(left.top, right.top);
    for (final scroller in find.byType(SingleChildScrollView).evaluate()) {
      expect(tester.getBottomRight(find.byWidget(scroller.widget)).dy,
          lessThanOrEqualTo(184));
    }
    await tester.tapAt(const Offset(340, 24));
    await tester.pump();
    await tester.tapAt(const Offset(340, 24));
    await tester.pumpAndSettle();
    expect(find.byType(MenuCell), findsNothing);
    expect(tester.takeException(), isNull);
    await endPage(tester, c);
  });

  testWidgets('有键盘时点扫码后返回，在延时结束时不会重新打开相机', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.reset);
    final c = await showPage(tester, settings, paired: false);
    await tapPage(tester, '更多功能操作');
    await tester.tap(find.text('扫码连接'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(settings.qrKeyboardDelay);
    expect(c.qrScanMode, isFalse);
    expect(find.byType(TextField), findsOneWidget);
    await endPage(tester, c);
  });

  testWidgets('手动连接拒绝非法 IPv4 和端口，退出对话框不提前释放控制器', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home:
            Scaffold(body: ManualServerDialog(ip: '256.1.1.1', port: 65536))));
    await tapPage(tester, '连接');
    expect(find.text('请输入有效的 IPv4 地址'), findsOneWidget);
    expect(find.text('端口范围为 1 至 65535'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
