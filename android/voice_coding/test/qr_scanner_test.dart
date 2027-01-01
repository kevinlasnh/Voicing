import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voicing/app_settings.dart';
import 'package:voicing/connection_tuning.dart';
import 'package:voicing/qr_scanner.dart';
import 'package:voicing/voicing_connection_controller.dart';

import 'support/fakes.dart';

// 从插件的平台通道送入 Android 格式的识别结果，实际走 Barcode.fromNative、
// 相机控制器、扫码界面和配对逻辑。只替换摄像头与网络，避免假造已有尺寸的帧。
const _channel = 'dev.steenbakker.mobile_scanner/scanner';
const _first = [
  Offset(80, 100),
  Offset(200, 100),
  Offset(200, 220),
  Offset(80, 220),
];

Map<String, Object> _qr(List<Offset> corners, {String id = 'pc-1'}) => {
      'format': BarcodeFormat.qrCode.rawValue,
      'rawValue': jsonEncode({
        'v': 1,
        'type': 'voicing',
        'device_id': id,
        'ip': '192.0.2.10',
        'port': 9527,
        'name': 'Desktop',
      }),
      'corners': [
        for (final p in corners) {'x': p.dx, 'y': p.dy}
      ],
    };

class _Camera {
  late MockStreamHandlerEventSink events;
  final starts = <Map<Object?, Object?>>[];
  int stops = 0;

  void install(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('$_channel/method'),
      (call) async {
        switch (call.method) {
          case 'state':
            return MobileScannerAuthorizationState.authorized.rawValue;
          case 'start':
            starts.add(call.arguments as Map<Object?, Object?>);
            return {
              'textureId': 42,
              'size': {'width': 400.0, 'height': 600.0},
            };
          case 'stop':
            stops++;
        }
        return null;
      },
    );
    messenger.setMockStreamHandler(
      const EventChannel('$_channel/event'),
      MockStreamHandler.inline(onListen: (_, sink) {
        events = sink;
      }),
    );
  }

  Future<void> detect(WidgetTester tester, List<Map<String, Object>> codes,
      {Size? imageSize}) async {
    events.success({
      'name': 'barcode',
      'data': codes,
      if (imageSize != null)
        'image': {'width': imageSize.width, 'height': imageSize.height},
    });
    // 让事件流的微任务和随后排入的重绘分别完成，尤其是关闭系统动画时。
    await tester.pump();
    await tester.pump();
  }
}

// 直接读取圆角描边的四条路径。只检查配对控制器里的坐标，无法发现
// 画面仍在呼吸、重复识别导致动画不断归零或刚锁上又被别的 QR 抢走。
List<Offset> _paintedCorners(WidgetTester tester) {
  final overlay = find.descendant(
      of: find.byType(MobileScanner), matching: find.byType(CustomPaint));
  final canvas = TestRecordingCanvas();
  tester
      .widget<CustomPaint>(overlay)
      .painter!
      .paint(canvas, tester.getSize(overlay));
  final lines = [
    for (final call in canvas.invocations)
      if (call.invocation.memberName == #drawPath)
        (call.invocation.positionalArguments.first as Path).getBounds(),
  ];
  expect(lines, hasLength(8)); // 四条衬底和四条描边。
  return [
    lines[4].topLeft,
    lines[5].topRight,
    lines[6].bottomRight,
    lines[7].bottomLeft
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppSettings settings;
  setUpAll(() async => settings = await AppSettings.load());
  late _Camera camera;
  late VoicingConnectionController controller;
  late FakeChannelFactory channels;

  Future<void> open(WidgetTester tester, {bool reduceMotion = false}) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    SharedPreferences.setMockInitialValues({});
    camera = _Camera()..install(tester);
    channels = FakeChannelFactory();
    channels.behaviors['192.0.2.10'] =
        FakeServerBehavior(accept: true, respondToPing: true);
    controller = VoicingConnectionController(
      channelFactory: channels.call,
      networkSnapshotProvider:
          FakeNetworkSnapshotProvider(wifiSnapshot(ip: '192.0.2.1')),
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    controller.enterQrScanMode();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Center(
              child: SizedBox(
        width: 300,
        height: 480,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: ListenableBuilder(
            listenable: controller,
            builder: (_, __) => controller.qrScanMode
                ? PairingScanner(
                    controller: controller, settings: settings, onManual: () {})
                : const SizedBox.shrink(),
          ),
        ),
      ))),
    ));
    await tester.pump();
    expect(find.byType(Texture), findsOneWidget);
  }

  Future<void> close(WidgetTester tester) async {
    controller.exitQrScanMode();
    await tester.pump();
    // 在虚拟时钟内跑完已取消会话的延迟回调，确认不会误加设备。
    await tester.pump(const Duration(seconds: 3));
    expect(controller.pairedDeviceCount, 0);
    expect(camera.stops, camera.starts.length);
  }

  testWidgets('安卓只给角点时按相机尺寸与居中裁剪映射，不落回中央框', (tester) async {
    await open(tester);
    await camera.detect(tester, [_qr(_first)]);
    await tester.pump(settings.qrSettle);
    // 400 × 600 覆盖 300 × 480，按 0.8 缩放，左右各裁 10。
    expect(controller.lastQrCorners, const [
      Offset(54, 80),
      Offset(150, 80),
      Offset(150, 176),
      Offset(54, 176),
    ]);
    final options = camera.starts.single;
    expect(options['returnImage'], isFalse);
    expect(options['formats'], [BarcodeFormat.qrCode.rawValue]);
    expect(options['speed'], DetectionSpeed.normal.rawValue);
    expect(options['timeout'], settings.qrTracking.inMilliseconds);
    await close(tester);
  });

  testWidgets('对焦时开始吸附，验证中四角跟随原码移动，配对仅发起一次', (tester) async {
    await open(tester);
    final idle = _paintedCorners(tester);
    await camera.detect(tester, [_qr(_first)]);
    await tester.pump(settings.qrLock ~/ 2);
    final halfway = _paintedCorners(tester);
    expect(halfway.first.dy, lessThan(idle.first.dy));
    expect(halfway.first.dy, greaterThan(74));
    await tester.pump(settings.qrLock - settings.qrLock ~/ 2);
    final locked = _paintedCorners(tester);
    // 8 个逻辑像素的留白沿中心到顶点方向外扩，角标不压住黑白模块。
    expect(locked.first.dx, closeTo(48.34, .1));
    expect(locked.first.dy, closeTo(74.34, .1));
    expect(channels.channels, isEmpty);
    await tester.pump(settings.qrSettle - settings.qrLock);
    expect(channels.channels, hasLength(1));

    final moved = [for (final p in _first) p + const Offset(100, 180)];
    await camera.detect(tester, [_qr(_first, id: 'other'), _qr(moved)]);
    // 若等到下一帧才跟上，快速平移时角标会压入码内。检测刚返回时就
    // 检查四个可见的描边，不能等补间结束再断言。
    final moving = _paintedCorners(tester);
    for (var i = 0; i < 4; i++) {
      final target = locked[i] + const Offset(80, 144);
      expect((moving[i] - target).distance, lessThanOrEqualTo(3.01));
    }
    await tester.pump(settings.qrTracking);
    final tracked = _paintedCorners(tester);
    for (var i = 0; i < 4; i++) {
      expect((tracked[i] - locked[i]).dx, closeTo(80, .1));
      expect((tracked[i] - locked[i]).dy, closeTo(144, .1));
    }
    await camera.detect(tester, [_qr(_first, id: 'other')]);
    await tester.pump(settings.qrTracking);
    expect(_paintedCorners(tester), tracked);
    expect(channels.channels, hasLength(1));
    await close(tester);
  });

  testWidgets('连续新帧不会重播吸附，缺角或非有限坐标不会破坏上一帧', (tester) async {
    await open(tester);
    await camera.detect(tester, [_qr(_first)]);
    final step = settings.qrTracking;
    final samples = settings.qrLock.inMilliseconds ~/ step.inMilliseconds;
    for (var i = 1; i <= samples; i++) {
      await tester.pump(step);
      final moved = [for (final p in _first) p + Offset(40 * i / samples, 0)];
      await camera.detect(tester, [_qr(moved)]);
    }
    await tester.pump(step);
    final locked = _paintedCorners(tester);
    expect(locked.first.dx, closeTo(80.34, .1));
    expect(locked.first.dy, closeTo(74.34, .1));
    for (final missing in [
      _first.take(3).toList(),
      [Offset.infinite, ..._first.skip(1)],
      List.filled(4, Offset.zero),
    ]) {
      await camera.detect(tester, [_qr(missing)]);
      await tester.pump(step);
      expect(_paintedCorners(tester), locked);
    }
    await close(tester);
  });

  testWidgets('斜拍保留四边形，优先用帧尺寸，减少动态效果时直接贴合', (tester) async {
    await open(tester, reduceMotion: true);
    final before = _paintedCorners(tester);
    final unrelated = {..._qr(_first), 'rawValue': 'unrelated'};
    const tilted = [
      Offset(200, 150),
      Offset(500, 190),
      Offset(472, 542),
      Offset(156, 460)
    ];
    await camera.detect(tester, [unrelated, _qr(tilted)],
        imageSize: const Size(800, 1200));
    expect(_paintedCorners(tester), isNot(before));
    await tester.pump(settings.qrSettle);
    final mapped = controller.lastQrCorners!;
    final expected = [
      const Offset(70, 60),
      const Offset(190, 76),
      const Offset(178.8, 216.8),
      const Offset(52.4, 184)
    ];
    for (var i = 0; i < 4; i++) {
      expect((mapped[i] - expected[i]).distance, lessThan(.001));
    }
    expect(find.text('二维码损坏，请重试'), findsNothing);
    await close(tester);
  });

  testWidgets('对焦中切后台、关闭后再进均丢弃旧码，恢复时只保留一个相机', (tester) async {
    await open(tester);
    await camera.detect(tester, [_qr(_first)]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(settings.qrSettle);
    expect(camera.stops, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(settings.qrSettle);
    expect(camera.starts, hasLength(2));
    expect(channels.channels, isEmpty);
    expect(controller.lastQrCorners, isNull);
    await tester.tap(find.byTooltip('关闭扫码'));
    await tester.pump();
    controller.enterQrScanMode();
    await tester.pump();
    await tester.pump();
    expect(camera.starts, hasLength(3));
    expect(camera.stops, 2);
    await camera.detect(tester, [_qr(_first)]);
    await tester.pump(settings.qrSettle);
    expect(channels.channels, hasLength(1));
    await close(tester);
  });

  testWidgets('分屏改变取景区比例后重新裁剪，不等下一帧、不重开相机', (tester) async {
    await open(tester, reduceMotion: true);
    final moved = [for (final p in _first) p + const Offset(0, 140)];
    await camera.detect(tester, [_qr(moved)]);
    final before = _paintedCorners(tester);
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(300, 300);
    await tester.pump();
    final after = _paintedCorners(tester);
    // 300 × 480 改为 300 × 300，预览从左右各裁 10 变成上下各裁 75。
    expect(before.first.dy, closeTo(186.34, .1));
    expect(after.first.dx, closeTo(54.34, .1));
    expect(after.first.dy, closeTo(99.34, .1));
    expect(camera.starts, hasLength(1));
    await close(tester);
  });

  testWidgets('先读到内容后补齐四角，成功时仍跟随，最终只保存一台电脑', (tester) async {
    await open(tester, reduceMotion: true);
    await tester.pump(settings.qrSettle);
    await camera.detect(tester, [_qr([])]);
    expect(channels.channels, hasLength(1));
    await camera.detect(tester, [_qr(_first)]);
    final first = _paintedCorners(tester);
    expect(first.first.dy, closeTo(74.34, .1));
    const timings = ConnectionTuning();
    await tester.pump(timings.qrResultRevealDelay);
    expect(controller.qrPairingSucceeded, isTrue);
    await camera.detect(tester, [
      _qr([for (final p in _first) p + const Offset(0, 80)])
    ]);
    expect(_paintedCorners(tester).first.dy, closeTo(138.34, .1));
    await tester.pump(timings.qrSuccessHoldDelay);
    await tester.pump();
    expect(find.byType(MobileScanner), findsNothing);
    expect(camera.stops, 1);
    expect(controller.activeDeviceKey, 'pc-1');
    expect(controller.pairedDeviceCount, 1);
    final probes = channels.channels
        .expand((c) => c.sentMessages)
        .where((m) => jsonDecode(m)['source'] == 'qr_scan');
    expect(probes, hasLength(1));
    controller.dispose();
    await tester.pump();
  });
}
