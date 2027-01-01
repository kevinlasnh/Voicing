import 'dart:async';
import 'dart:math' show max, min, pi, sin;

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'app_settings.dart';
import 'app_theme.dart';
import 'pairing.dart';
import 'voicing_connection_controller.dart';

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
  Size _scannerSize = Size.zero;
  Timer? _settle;
  Timer? _errorCooldown;
  ({Size size, List<Offset> corners, PairingCode code})? _pending;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _waitForFocus();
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
    _foreground = state == AppLifecycleState.resumed;
    // 锁屏期间停止消费旧画面。恢复后重新等待对焦，防止离屏启动配对。
    _pending = null;
    _settle?.cancel();
    if (_foreground) _waitForFocus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settle?.cancel();
    _errorCooldown?.cancel();
    super.dispose();
  }

  void _onQrDetected(BarcodeCapture capture) {
    if (!mounted ||
        !_foreground ||
        !widget.controller.qrScanMode ||
        widget.controller.lastQrCorners != null) {
      return;
    }
    String? error;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (barcode.format != BarcodeFormat.qrCode || raw == null) continue;
      try {
        // 一帧可能含多个二维码，先找有效配对码，不能让左上角的无关码抢走焦点。
        final code = PairingCode.parse(raw);
        _pending = (size: capture.size, corners: barcode.corners, code: code);
        if (_settle == null) _consumePending();
        return;
      } on FormatException catch (e) {
        error ??= e.message;
      }
    }
    if (error == null || _errorCooldown != null || _pending != null) return;
    final interval = widget.settings.qrErrorInterval;
    _errorCooldown = Timer(interval, () => _errorCooldown = null);
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error), duration: interval));
  }

  void _consumePending() {
    final pending = _pending;
    _pending = null;
    if (!mounted ||
        !_foreground ||
        pending == null ||
        !widget.controller.qrScanMode ||
        widget.controller.lastQrCorners != null) {
      return;
    }
    final offsets = _mapBarcodeCornersToScanner(
          pending.corners,
          captureSize: pending.size,
        ) ??
        _centerFrameCorners(_scannerSize, _QrScanOverlay.defaultSize);
    if (_errorCooldown != null) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
    }
    widget.controller.pairCode(pending.code, offsets);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(fit: StackFit.expand, children: [
        // 由插件自有控制器管理恢复、相机停止和监听注销。错误页没有取景框，
        // 手动输入按钮不会被角标遮住或拦截点击。
        MobileScanner(
          onDetect: _onQrDetected,
          errorBuilder: (_, error, __) => _buildQrScannerError(error),
          overlayBuilder: (context, constraints) {
            _scannerSize = constraints.biggest;
            return IgnorePointer(
              child: Stack(fit: StackFit.expand, children: [
                if (controller.lastQrCorners != null)
                  const ColoredBox(color: AppColors.cameraSuccessScrim),
                _QrScanOverlay(
                  targetCorners: controller.lastQrCorners,
                  scannerSize: _scannerSize,
                  result: controller.qrPairingFailed
                      ? _QrScanResult.failure
                      : controller.qrPairingSucceeded
                          ? _QrScanResult.success
                          : _QrScanResult.none,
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

  List<Offset>? _mapBarcodeCornersToScanner(
    List<Offset> corners, {
    required Size captureSize,
  }) {
    if (corners.length != 4 || _scannerSize.isEmpty) {
      return null;
    }

    final sourceSize = captureSize;
    if (sourceSize.isEmpty ||
        !sourceSize.isFinite ||
        corners.any((p) => !p.isFinite)) {
      return null;
    }

    final scale = max(
      _scannerSize.width / sourceSize.width,
      _scannerSize.height / sourceSize.height,
    );
    final fittedWidth = sourceSize.width * scale;
    final fittedHeight = sourceSize.height * scale;
    final dx = (_scannerSize.width - fittedWidth) / 2;
    final dy = (_scannerSize.height - fittedHeight) / 2;

    return corners.map((corner) {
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
    required this.result,
  });

  static const double defaultSize = 180;

  final List<Offset>? targetCorners;
  final Size scannerSize;
  final _QrScanResult result;

  @override
  State<_QrScanOverlay> createState() => _QrScanOverlayState();
}

class _QrScanOverlayState extends State<_QrScanOverlay>
    with TickerProviderStateMixin {
  static const Duration _lockDuration = Duration(milliseconds: 680);
  static const Duration _resultColorDuration = Duration(milliseconds: 520);

  late final AnimationController _ctrl;
  late final AnimationController _resultCtrl;
  late List<Offset> _fromCorners;
  late List<Offset> _toCorners;
  List<Offset>? _lastTargetCorners;
  bool _locked = false;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _ctrl.stop();
      _ctrl.value = _locked ? 1 : 0;
    } else if (!_locked) {
      _ctrl.repeat();
    }
  }

  _QrScanResult _lastResult = _QrScanResult.none;

  @override
  void initState() {
    super.initState();
    _fromCorners = _idleCorners(widget.scannerSize, 0);
    _toCorners = _fromCorners;
    _ctrl = AnimationController(
      duration: _lockDuration,
      vsync: this,
    )..repeat();
    _resultCtrl = AnimationController(
      duration: _resultColorDuration,
      vsync: this,
    );
    _syncTarget(initial: true);
    _syncResult(initial: true);
  }

  @override
  void didUpdateWidget(covariant _QrScanOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTarget(initial: widget.scannerSize != oldWidget.scannerSize);
    _syncResult();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _resultCtrl.dispose();
    super.dispose();
  }

  void _syncTarget({bool initial = false}) {
    if (widget.targetCorners == null) {
      if (_locked || initial) {
        _locked = false;
        _lastTargetCorners = null;
        _lastResult = _QrScanResult.none;
        _resultCtrl.reset();
        _fromCorners = _idleCorners(widget.scannerSize, _ctrl.value);
        _toCorners = _fromCorners;
        _ctrl.duration = const Duration(milliseconds: 2000);
        if (!_reduceMotion) _ctrl.repeat();
      }
      return;
    }

    if (_lastTargetCorners == widget.targetCorners && !initial) {
      return;
    }

    _fromCorners = _locked
        ? _interpolateCorners(_fromCorners, _toCorners, _ctrl.value)
        : _idleCorners(widget.scannerSize, _ctrl.value);
    _toCorners = _normalizedCorners(widget.targetCorners!, widget.scannerSize);
    _lastTargetCorners = widget.targetCorners;
    _locked = true;
    _ctrl.duration = _lockDuration;
    if (_reduceMotion) {
      _ctrl.value = 1;
    } else {
      _ctrl.forward(from: 0);
    }
  }

  void _syncResult({bool initial = false}) {
    if (_lastResult == widget.result && !initial) {
      return;
    }

    _lastResult = widget.result;
    if (widget.result == _QrScanResult.none) {
      _resultCtrl.reset();
      return;
    }

    _resultCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_ctrl, _resultCtrl]),
        builder: (context, _) {
          final progress = _locked
              ? Curves.easeInOutCubicEmphasized.transform(_ctrl.value)
              : 0.0;
          final resultProgress =
              Curves.easeInOutCubic.transform(_resultCtrl.value);
          return CustomPaint(
            painter: _QrScanOverlayPainter(
              fromCorners: _fromCorners,
              toCorners: _toCorners,
              idleCorners: _idleCorners(widget.scannerSize, _ctrl.value),
              progress: progress,
              locked: _locked,
              result: widget.result,
              resultProgress: resultProgress,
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
  if (from.length != 4 || to.length != 4) {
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
    required this.fromCorners,
    required this.toCorners,
    required this.idleCorners,
    required this.progress,
    required this.locked,
    required this.result,
    required this.resultProgress,
  });

  final List<Offset> fromCorners;
  final List<Offset> toCorners;
  final List<Offset> idleCorners;
  final double progress;
  final bool locked;
  final _QrScanResult result;
  final double resultProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final corners = locked
        ? _interpolateCorners(fromCorners, toCorners, progress)
        : idleCorners;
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
    return oldDelegate.progress != progress ||
        oldDelegate.locked != locked ||
        oldDelegate.result != result ||
        oldDelegate.resultProgress != resultProgress ||
        oldDelegate.fromCorners != fromCorners ||
        oldDelegate.toCorners != toCorners ||
        oldDelegate.idleCorners != idleCorners;
  }
}
