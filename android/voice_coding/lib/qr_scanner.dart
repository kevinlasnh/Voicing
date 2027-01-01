import 'dart:async';
import 'dart:math' show max, min, pi, sin;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'app_logger.dart';
import 'app_settings.dart';
import 'app_theme.dart';
import 'pairing.dart';
import 'voicing_connection_controller.dart';

// 保留相机坐标，旋转或分屏改变取景区比例时按新的裁剪范围重算四个顶点。
typedef _QrFrame = ({Size size, List<Offset> corners});

/// 一次打开相机对应一个扫描会话。退出后待锁定的结果与定时器一起释放，
/// 上次拍到的码不能在下次开相机时发起配对。
class PairingScanner extends StatefulWidget {
  const PairingScanner({
    super.key,
    required this.controller,
    required this.settings,
    required this.onManual,
  });

  final VoicingConnectionController controller;
  final AppSettings settings;
  final VoidCallback onManual;

  @override
  State<PairingScanner> createState() => _PairingScannerState();
}

class _PairingScannerState extends State<PairingScanner>
    with WidgetsBindingObserver {
  // Android 插件全局只有一份相机纹理。快速关闭、重开或弹权限框时，
  // 等上次启动和释放完成再打开，避免旧会话的 stop 关掉新预览。
  static Future<void>? _cameraQueue;
  late final MobileScannerController _camera;
  late final StreamSubscription<BarcodeCapture> _captures;
  Size _scannerSize = Size.zero;
  Timer? _settle;
  Timer? _errorCooldown;
  final _frame = ValueNotifier<_QrFrame?>(null);
  PairingCode? _target;
  late bool _foreground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _camera = MobileScannerController(
      autoStart: false,
      formats: const [BarcodeFormat.qrCode],
      detectionTimeoutMs: widget.settings.qrTracking.inMilliseconds,
    );
    _captures = _camera.barcodes.listen(_onQrDetected);
    if (_foreground) {
      _syncCamera();
      _waitForFocus();
    }
  }

  void _syncCamera({bool close = false}) {
    final start = _foreground && !close;
    final operation = (_cameraQueue ?? Future<void>.value()).then((_) async {
      if (start) {
        if (mounted && _foreground) await _camera.start();
      } else {
        try {
          await _camera.stop();
        } finally {
          if (close) await _camera.dispose();
        }
      }
    }).catchError((Object error, StackTrace stack) {
      // 清理失败也要让后续扫码会话能打开，日志不含图像或配对内容。
      AppLogger.error('扫码相机状态切换失败', error: error, stackTrace: stack);
    });
    _cameraQueue = operation;
    operation.whenComplete(() {
      if (identical(operation, _cameraQueue)) _cameraQueue = null;
    });
  }

  void _waitForFocus() {
    _settle?.cancel();
    _settle = Timer(widget.settings.qrSettle, () {
      _settle = null;
      _consumePending();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_foreground == resumed) return;
    _foreground = resumed;
    _syncCamera();
    // 锁屏期间停止消费旧画面。恢复后重新等待对焦，防止离屏启动配对。
    if (widget.controller.lastQrCorners == null) {
      _target = null;
      _frame.value = null;
    }
    _settle?.cancel();
    if (_foreground) _waitForFocus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settle?.cancel();
    _errorCooldown?.cancel();
    unawaited(_captures.cancel());
    _frame.dispose();
    _syncCamera(close: true);
    super.dispose();
  }

  void _onQrDetected(BarcodeCapture capture) {
    if (!mounted || !_foreground || !widget.controller.qrScanMode) {
      return;
    }
    String? error;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (barcode.format != BarcodeFormat.qrCode || raw == null) continue;
      try {
        // 一帧可能含多个二维码，先找有效配对码，不能让左上角的无关码抢走焦点。
        final code = PairingCode.parse(raw);
        // 从第一次有效识别起就显示吸附，后续帧只跟随该电脑。即使探测已开始，
        // 仍可移动四个角；禁止再次发起配对或被同框的另一台电脑抢走目标。
        if (_target != null &&
            _target!.server.deviceId != code.server.deviceId) {
          continue;
        }
        _target ??= code;
        _trackCorners(capture.size, barcode.corners);
        if (_settle == null && widget.controller.lastQrCorners == null) {
          _consumePending();
        }
        return;
      } on FormatException catch (e) {
        error ??= e.message;
      }
    }
    if (error == null || _errorCooldown != null || _target != null) return;
    final interval = widget.settings.qrErrorInterval;
    _errorCooldown = Timer(interval, () => _errorCooldown = null);
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error), duration: interval));
  }

  void _trackCorners(Size size, List<Offset> corners) {
    // 识别偶尔只返回内容或缺角时保留最后一个完整轮廓，避免闪回中央。
    if (corners.length != 4 ||
        corners.any((p) => !p.isFinite) ||
        corners.toSet().length != 4) {
      return;
    }
    final previous = _frame.value;
    if (previous?.size == size && listEquals(previous?.corners, corners)) {
      return;
    }
    if (previous == null) {
      AppLogger.info('扫码四角锁定：坐标来源=${size.isEmpty ? "相机" : "识别帧"}');
    }
    _frame.value = (size: size, corners: corners);
  }

  void _consumePending() {
    final pending = _target;
    if (!mounted ||
        !_foreground ||
        pending == null ||
        !widget.controller.qrScanMode ||
        widget.controller.lastQrCorners != null) {
      return;
    }
    // 控制器只保存发起配对时的快照。移动时直接重绘扫码层，无需刷新整页。
    final offsets = _mapBarcodeCornersToScanner(_frame.value) ??
        _centerFrameCorners(_scannerSize, _QrScanOverlay.defaultSize);
    if (_errorCooldown != null) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
    }
    widget.controller.pairCode(pending, offsets);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(fit: StackFit.expand, children: [
        // 订阅和生命周期由本会话统一管理。错误页没有取景框，
        // 手动输入按钮不会被角标遮住或拦截点击。
        MobileScanner(
          controller: _camera,
          fit: BoxFit.cover,
          errorBuilder: (_, error, __) => _buildQrScannerError(error),
          overlayBuilder: (context, constraints) {
            _scannerSize = constraints.biggest;
            return IgnorePointer(
              child: Stack(fit: StackFit.expand, children: [
                if (controller.lastQrCorners != null)
                  const ColoredBox(color: AppColors.cameraSuccessScrim),
                ValueListenableBuilder(
                  valueListenable: _frame,
                  builder: (_, frame, __) => _QrScanOverlay(
                    targetCorners: _mapBarcodeCornersToScanner(frame) ??
                        controller.lastQrCorners,
                    scannerSize: _scannerSize,
                    settings: widget.settings,
                    result: controller.qrPairingFailed
                        ? _QrScanResult.failure
                        : controller.qrPairingSucceeded
                            ? _QrScanResult.success
                            : _QrScanResult.none,
                  ),
                ),
              ]),
            );
          },
        ),
        Positioned(
          top: 0,
          right: 0,
          child: IconButton(
            tooltip: '关闭扫码',
            onPressed: controller.exitQrScanMode,
            icon: const CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.cameraControlScrim,
              child: Icon(Icons.close,
                  color: AppColors.cameraForeground, size: 18),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildQrScannerError(MobileScannerException error) {
    final bool permissionDenied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Container(
      color: AppColors.inputFill,
      padding: const EdgeInsets.all(AppSpacing.lg),
      // 2026-12-05 UI 缺陷修复：横屏 + 大字体时错误页内容会超出相机区域
      // 被裁掉，包一层滚动保证说明文字与「手动输入 IP」始终可达。
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                permissionDenied ? Icons.videocam_off : Icons.error_outline,
                color: AppColors.textHint,
                size: 36,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                permissionDenied ? '权限被拒绝，请去系统设置开启相机权限' : '相机不可用，请重试',
                textAlign: TextAlign.center,
                style: AppTextStyles.label,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () {
                  widget.onManual();
                },
                child: const Text('手动输入 IP'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Offset>? _mapBarcodeCornersToScanner(_QrFrame? frame) {
    if (frame == null || _scannerSize.isEmpty) return null;

    // mobile_scanner 5.2.3 在 Android 默认不回传整张 PNG，事件尺寸是
    // Size.zero，但角点仍是相机坐标。使用预览采用的输出尺寸和居中裁剪，
    // 无需为了定位每帧编码、传输照片。事件自身带尺寸时优先使用该帧尺寸。
    final sourceSize = frame.size.isEmpty || !frame.size.isFinite
        ? _camera.value.size
        : frame.size;
    if (sourceSize.isEmpty || !sourceSize.isFinite) return null;

    final scale = max(
      _scannerSize.width / sourceSize.width,
      _scannerSize.height / sourceSize.height,
    );
    final fittedWidth = sourceSize.width * scale;
    final fittedHeight = sourceSize.height * scale;
    final dx = (_scannerSize.width - fittedWidth) / 2;
    final dy = (_scannerSize.height - fittedHeight) / 2;

    return frame.corners.map((corner) {
      final x = (corner.dx * scale + dx).clamp(
        0.0,
        _scannerSize.width,
      );
      final y = (corner.dy * scale + dy).clamp(
        0.0,
        _scannerSize.height,
      );
      return Offset(x, y);
    }).toList(growable: false);
  }
}

List<Offset> _centerFrameCorners(Size size, double frameSize) {
  if (size.isEmpty) {
    return const [
      Offset.zero,
      Offset.zero,
      Offset.zero,
      Offset.zero,
    ];
  }

  // 横屏、分屏和大字号布局下，取景框也必须完整落在可见画面内。
  frameSize = min(frameSize, size.shortestSide * .80);
  final left = (size.width - frameSize) / 2;
  final top = (size.height - frameSize) / 2;
  final right = left + frameSize;
  final bottom = top + frameSize;
  return [
    Offset(left, top),
    Offset(right, top),
    Offset(right, bottom),
    Offset(left, bottom),
  ];
}

class _QrScanOverlay extends StatefulWidget {
  const _QrScanOverlay({
    required this.targetCorners,
    required this.scannerSize,
    required this.settings,
    required this.result,
  });

  static const double defaultSize = 180;

  final List<Offset>? targetCorners;
  final Size scannerSize;
  final AppSettings settings;
  final _QrScanResult result;

  @override
  State<_QrScanOverlay> createState() => _QrScanOverlayState();
}

class _QrScanOverlayState extends State<_QrScanOverlay>
    with TickerProviderStateMixin {
  // 两段运动各走自己的时钟。识别结果比首次吸附动画来得快，若每帧
  // 都把吸附进度归零，手持轻微抖动就会让四个角始终停在中央附近。
  late final AnimationController _lock;
  late final AnimationController _follow;
  late final AnimationController _result;
  late List<Offset> _origin;
  late List<Offset> _previous;
  List<Offset>? _destination;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _lock = AnimationController(vsync: this);
    _follow =
        AnimationController(vsync: this, duration: widget.settings.qrTracking);
    _result = AnimationController(
      vsync: this,
      duration: widget.settings.qrResultColor,
    );
    _syncTarget();
    _syncResult();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _lock.value = _destination == null ? 0 : 1;
      _follow.value = 1;
      _result.value = widget.result == _QrScanResult.none ? 0 : 1;
    } else if (_destination == null) {
      _lock.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _QrScanOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTarget(resized: widget.scannerSize != oldWidget.scannerSize);
    if (widget.result != oldWidget.result) _syncResult();
  }

  @override
  void dispose() {
    _lock.dispose();
    _follow.dispose();
    _result.dispose();
    super.dispose();
  }

  List<Offset> get _trackingCorners =>
      _interpolateCorners(_previous, _destination!, _follow.value);

  void _syncTarget({bool resized = false}) {
    final target = widget.targetCorners;
    if (target == null) {
      if (_destination == null && _lock.isAnimating) return;
      _destination = null;
      _follow.stop();
      _lock.duration = widget.settings.qrIdlePeriod;
      if (!_reduceMotion) _lock.repeat();
      return;
    }

    final next = _normalizedCorners(target, widget.scannerSize);
    if (_destination == null) {
      _origin = _idleCorners(widget.scannerSize, _lock.value);
      _previous = next;
      _destination = next;
      _follow.value = 1;
      _lock.duration = widget.settings.qrLock;
      if (_reduceMotion) {
        _lock.value = 1;
      } else {
        _lock.forward(from: 0);
      }
      return;
    }

    // 分屏改变布局时，原位置属于旧坐标系，不从旧屏幕的角点做插值。
    // 普通帧则从这一刻实际显示的目标出发，连续更新也不会跳回上一帧。
    if (!resized && listEquals(_destination, next)) return;
    _previous = _trackingCorners;
    _destination = next;
    if (_reduceMotion || resized) {
      _lock.value = 1;
      _follow.value = 1;
    } else {
      // 快速平移或倾斜时，如果从上一帧起点慢慢追，角线会落在黑白模块上。
      // 以移动最远的角为准同步推进四个点，既保留透视形状，又只平滑末端
      // 的小幅抖动。首次从中央吸附的进度仍由 _lock 独立控制。
      final trail = widget.settings.qrMaxTrail;
      var distance = trail;
      for (var i = 0; i < next.length; i++) {
        distance = max(distance, (next[i] - _previous[i]).distance);
      }
      _follow.forward(from: 1 - trail / distance);
    }
  }

  void _syncResult() {
    if (widget.result == _QrScanResult.none) {
      _result.reset();
    } else if (_reduceMotion) {
      _result.value = 1;
    } else {
      _result.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_lock, _follow, _result]),
        builder: (context, _) {
          final locked = _destination != null;
          final corners = locked
              ? _interpolateCorners(_origin, _trackingCorners,
                  Curves.easeInOutCubicEmphasized.transform(_lock.value))
              : _idleCorners(widget.scannerSize, _lock.value);
          return CustomPaint(
            painter: _QrScanOverlayPainter(
              corners: corners,
              locked: locked,
              result: widget.result,
              resultProgress: Curves.easeInOutCubic.transform(_result.value),
            ),
          );
        },
      ),
    );
  }
}

List<Offset> _idleCorners(Size scannerSize, double animationValue) {
  final phase = (sin(animationValue * 2 * pi - pi / 2) + 1) / 2;
  final size = _QrScanOverlay.defaultSize * (0.94 + 0.04 * phase);
  return _centerFrameCorners(scannerSize, size);
}

List<Offset> _normalizedCorners(List<Offset> corners, Size bounds) {
  if (corners.length != 4 || bounds.isEmpty) {
    return _centerFrameCorners(bounds, _QrScanOverlay.defaultSize);
  }

  final center = Offset(
    corners.map((corner) => corner.dx).reduce((a, b) => a + b) / corners.length,
    corners.map((corner) => corner.dy).reduce((a, b) => a + b) / corners.length,
  );

  return corners.map((corner) {
    final direction = corner - center;
    final expandedCorner = direction.distance == 0
        ? corner
        : corner + direction / direction.distance * 8;
    return Offset(
      expandedCorner.dx.clamp(0.0, bounds.width),
      expandedCorner.dy.clamp(0.0, bounds.height),
    );
  }).toList(growable: false);
}

List<Offset> _interpolateCorners(
  List<Offset> from,
  List<Offset> to,
  double progress,
) {
  if (progress == 1 || from.length != 4 || to.length != 4) {
    return to;
  }

  return List<Offset>.generate(
    4,
    (index) => Offset.lerp(from[index], to[index], progress) ?? to[index],
    growable: false,
  );
}

void _drawRoundedCorner(
  Canvas canvas,
  Paint paint,
  Offset corner,
  Offset dirA,
  Offset dirB,
  double armLen,
  double radius,
) {
  if (armLen <= 0 || radius <= 0) {
    return;
  }

  final start = corner + dirA * armLen;
  final arcStart = corner + dirA * radius;
  final arcEnd = corner + dirB * radius;
  final end = corner + dirB * armLen;

  final path = Path()
    ..moveTo(start.dx, start.dy)
    ..lineTo(arcStart.dx, arcStart.dy)
    ..quadraticBezierTo(corner.dx, corner.dy, arcEnd.dx, arcEnd.dy)
    ..lineTo(end.dx, end.dy);
  canvas.drawPath(path, paint);
}

enum _QrScanResult { none, success, failure }

class _QrScanOverlayPainter extends CustomPainter {
  _QrScanOverlayPainter({
    required this.corners,
    required this.locked,
    required this.result,
    required this.resultProgress,
  });

  final List<Offset> corners;
  final bool locked;
  final _QrScanResult result;
  final double resultProgress;

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) {
      return;
    }

    final targetColor = switch (result) {
      _QrScanResult.success => AppColors.success,
      _QrScanResult.failure => AppColors.error,
      _QrScanResult.none => AppColors.textPrimary,
    };
    final color = Color.lerp(
      AppColors.textPrimary,
      targetColor,
      result == _QrScanResult.none ? 0.0 : resultProgress,
    )!;
    final double strokeWidth = locked ? 3.5 : 3;

    // 2026-12-05 UI 缺陷修复：相机画面亮度不可控，近白角线叠在浅色画面上
    // 几乎看不见。先画一层加粗黑色衬底，再画信号色角线，保证任何画面下
    // 都清晰可见；角线的位置、长度、圆角完全不变。
    final haloPaint = Paint()
      ..color = AppColors.cameraHaloScrim
      ..strokeWidth = strokeWidth + 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    _drawCornerSet(canvas, corners, haloPaint);
    _drawCornerSet(canvas, corners, linePaint);
  }

  void _drawCornerSet(Canvas canvas, List<Offset> corners, Paint paint) {
    _drawCorner(canvas, paint, corners[0], corners[1], corners[3]);
    _drawCorner(canvas, paint, corners[1], corners[0], corners[2]);
    _drawCorner(canvas, paint, corners[2], corners[1], corners[3]);
    _drawCorner(canvas, paint, corners[3], corners[0], corners[2]);
  }

  void _drawCorner(
    Canvas canvas,
    Paint paint,
    Offset corner,
    Offset edgeA,
    Offset edgeB,
  ) {
    final lenA = (edgeA - corner).distance;
    final lenB = (edgeB - corner).distance;
    if (lenA == 0 || lenB == 0) {
      return;
    }

    final armA = min(32.0, lenA * 0.3);
    final armB = min(32.0, lenB * 0.3);
    final radius = min(10.0, min(armA, armB) * 0.5);
    final dirA = (edgeA - corner) / lenA;
    final dirB = (edgeB - corner) / lenB;

    _drawRoundedCorner(
        canvas, paint, corner, dirA, dirB, min(armA, armB), radius);
  }

  @override
  bool shouldRepaint(covariant _QrScanOverlayPainter oldDelegate) {
    return oldDelegate.locked != locked ||
        oldDelegate.result != result ||
        oldDelegate.resultProgress != resultProgress ||
        !listEquals(oldDelegate.corners, corners);
  }
}
