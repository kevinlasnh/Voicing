import 'dart:async';
import 'dart:math' show max, min;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_logger.dart';
import 'app_settings.dart';
import 'app_theme.dart';
import 'auto_scroll_text.dart';
import 'connection_recovery_policy.dart';
import 'device_name_dialog.dart';
import 'glass_surface.dart';
import 'manual_server_dialog.dart';
import 'menu_cell.dart';
import 'qr_scanner.dart';
import 'voicing_connection_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  AppLogger.configure(settings.logLimitBytes);
  runApp(VoicingApp(settings: settings));
}

class VoicingApp extends StatelessWidget {
  const VoicingApp({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Voicing',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: MainPage(settings: settings),
      );
}

class MainPage extends StatefulWidget {
  const MainPage({super.key, required this.settings, this.controller});

  final AppSettings settings;
  // 页面创建的控制器随页面释放。测试或宿主传入的实例仍由调用方管理。
  final VoicingConnectionController? controller;

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  static const _headerHeight = 48.0;
  static const _keyboardInsetsChannel = EventChannel('voicing/keyboard_insets');
  late final VoicingConnectionController _controller;
  late final AnimationController _menu;
  late final AnimationController _devices;
  StreamSubscription<dynamic>? _keyboardSubscription;
  double? _nativeInset;
  Timer? _openScanner;
  bool _showMenu = false;
  bool _showDevices = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = widget.controller ?? VoicingConnectionController();
    _controller.addListener(_refresh);
    _menu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
      reverseDuration: const Duration(milliseconds: 150),
    )..addStatusListener(_onAnimation);
    _devices = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 130),
    )..addStatusListener(_onAnimation);
    unawaited(_controller.initialize());
    _keyboardSubscription =
        _keyboardInsetsChannel.receiveBroadcastStream().listen(
      (event) {
        if (!mounted || event is! num || !event.isFinite || event < 0) return;
        if (_nativeInset != null && (event - _nativeInset!).abs() < .25) return;
        setState(() => _nativeInset = event.toDouble());
      },
      onError: (_) {
        if (mounted) setState(() => _nativeInset = null);
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _openScanner?.cancel();
    _keyboardSubscription?.cancel();
    _controller.removeListener(_refresh);
    if (widget.controller == null) _controller.dispose();
    _menu.dispose();
    _devices.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _cancelOpenScanner();
    unawaited(_controller.handleLifecycleState(state));
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _onAnimation(AnimationStatus status) {
    // 退场开头就停止命中，动画完成才拆掉组件。中途重新打开时沿当前进度
    // 正播，避免旧 reverse 的回调把新一轮菜单关掉。
    if (status == AnimationStatus.dismissed) _refresh();
  }

  void _toggleMenu() {
    if (_showMenu) return _closeMenu();
    _cancelOpenScanner();
    setState(() => _showMenu = true);
    _menu.forward();
  }

  void _closeMenu() {
    setState(() {
      _showDevices = false;
      _showMenu = false;
    });
    _devices.reverse();
    _menu.reverse();
  }

  void _toggleDevices() {
    if (!_showMenu) return;
    setState(() => _showDevices = !_showDevices);
    if (_showDevices) {
      _devices.forward();
    } else {
      _devices.reverse();
    }
  }

  void _back() {
    if (_showDevices) return _toggleDevices();
    if (_showMenu) return _closeMenu();
    if (_openScanner != null) return _cancelOpenScanner();
    if (_controller.qrScanMode) _controller.exitQrScanMode();
  }

  void _feedback(String message) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(message), duration: widget.settings.qrErrorInterval));
  }

  void _cancelOpenScanner() {
    if (_openScanner == null) return;
    _openScanner!.cancel();
    setState(() => _openScanner = null);
  }

  void _scan() {
    final hadKeyboard = _keyboardHeight(MediaQuery.of(context)) > 0;
    _closeMenu();
    if (_controller.qrScanMode) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!hadKeyboard) return _controller.enterQrScanMode();
    // 键盘退场时保留系统返回的取消能力，避免稍后意外弹出摄像头。
    _openScanner = Timer(widget.settings.qrKeyboardDelay, () {
      if (!mounted) return;
      _openScanner = null;
      _controller.enterQrScanMode();
    });
  }

  Future<void> _manual() async {
    _controller.exitQrScanMode();
    final endpoint = await showDialog<({String ip, int port})>(
      context: context,
      builder: (_) => ManualServerDialog(
          ip: _controller.serverIp, port: _controller.serverPort),
    );
    if (!mounted || endpoint == null) return;
    await _controller.setManualServer(ip: endpoint.ip, port: endpoint.port);
  }

  double _keyboardHeight(MediaQueryData media) =>
      (_nativeInset ?? 0) > 0 ? _nativeInset! : media.viewInsets.bottom;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: PopScope(
        canPop: !_showMenu && _openScanner == null && !_controller.qrScanMode,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-.76, -.93),
                radius: 1.22,
                colors: [Color(0xFF19283C), AppColors.background],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(builder: (context, constraints) {
                // 用同一轮布局里的安全区和键盘高度计算两列坐标。分屏、旋转
                // 或键盘弹出后无需等下一帧读取旧按钮的全局位置。
                final ime =
                    max(0.0, _keyboardHeight(media) - media.padding.bottom);
                final height = max(0.0, constraints.maxHeight - ime);
                final compact = height < 210;
                final pad = compact ? 8.0 : AppSpacing.md;
                final gap = compact ? 6.0 : AppSpacing.componentGap;
                final hintSize = media.textScaler.scale(13);
                final showHint = height > 185 + 2 * hintSize;
                final showHeader = height >= 116;
                final menuTop =
                    showHeader ? pad + _headerHeight + menuCellGap : pad;
                final usable = max(0.0, height - menuTop - pad);
                return Stack(fit: StackFit.expand, children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: height,
                    child: ExcludeSemantics(
                      excluding: _showMenu,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.md, vertical: pad),
                        child: Column(children: [
                          if (showHeader) ...[
                            _header(),
                            SizedBox(height: gap),
                          ],
                          Expanded(child: _input()),
                          if (showHint) ...[
                            const SizedBox(height: AppSpacing.md),
                            _hint(),
                          ],
                        ]),
                      ),
                    ),
                  ),
                  if (_showMenu || !_menu.isDismissed)
                    _overlay(menuTop, usable),
                ]);
              }),
            ),
          ),
        ),
      ),
    );
  }

  (Color, String) _status(ConnectionStatus status, bool sync) {
    if (status == ConnectionStatus.connecting) {
      return (AppColors.warning, '连接中…');
    }
    if (status != ConnectionStatus.connected) return (AppColors.error, '未连接');
    return sync ? (AppColors.success, '已连接') : (AppColors.paused, '同步关闭');
  }

  Widget _header() {
    final (color, status) =
        _status(_controller.displayStatus, _controller.syncEnabled);
    return SizedBox(
      height: _headerHeight,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            child: GlassSurface(
          child: Semantics(liveRegion: true, child: _row(_dot(color), status)),
        )),
        const SizedBox(width: AppSpacing.componentGap),
        Expanded(
            child: GlassSurface(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              splashColor: AppColors.pressSplash,
              highlightColor: AppColors.pressHighlight,
              onTap: _toggleMenu,
              child: _row(
                RotationTransition(
                  turns: Tween<double>(begin: 0, end: .25).animate(_menu),
                  child: const Icon(Icons.chevron_right, size: 20),
                ),
                '更多功能操作',
              ),
            ),
          ),
        )),
      ]),
    );
  }

  Widget _row(Widget leading, String text,
          {Widget? trailing, bool wrap = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          leading,
          const SizedBox(width: AppSpacing.sm),
          Expanded(
              child: wrap
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Text(text,
                          style: AppTextStyles.label.copyWith(height: 1.3)),
                    )
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(text,
                            maxLines: 1,
                            style: AppTextStyles.label.copyWith(height: 1.25)),
                      ),
                    )),
          if (trailing != null) ...[const SizedBox(width: 6), trailing],
        ]),
      );

  Widget _overlay(double top, double available) {
    final showLeft = _showDevices || !_devices.isDismissed;
    return IgnorePointer(
      ignoring: !_showMenu,
      child: ExcludeSemantics(
        excluding: !_showMenu,
        child: FadeTransition(
          opacity: _menu,
          child: Stack(fit: StackFit.expand, children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: _back,
              // 整个菜单共用一次模糊。滚动、长设备名及按压波纹都在其上绘制。
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                  child: const ColoredBox(color: AppColors.scrim),
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: top,
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: !showLeft
                        ? const SizedBox.shrink()
                        : IgnorePointer(
                            ignoring: !_showDevices,
                            child: ExcludeSemantics(
                              excluding: !_showDevices,
                              child: FadeTransition(
                                opacity: _devices,
                                child: _column(_devices, const Offset(.08, 0),
                                    min(360.0, available), _deviceCells()),
                              ),
                            ),
                          )),
                const SizedBox(width: AppSpacing.componentGap),
                Expanded(
                    child: _column(_menu, const Offset(0, -.05), available, [
                  _action(Icons.refresh, '刷新连接', () {
                    if (!_controller.hasStoredServer) {
                      _feedback('暂无已配对设备，请先扫码连接');
                      return;
                    }
                    _controller.refreshConnection();
                  }),
                  _action(Icons.undo, '撤回上次输入', () {
                    if (!_controller.recallLastText()) {
                      _feedback('还没有可撤回的输入');
                    }
                  }),
                  _action(Icons.keyboard_return, '自动 Enter',
                      _controller.toggleAutoEnter,
                      enabled: _controller.autoEnterEnabled),
                  _action(Icons.qr_code_scanner, '扫码连接', _scan),
                  _action(Icons.devices_other, '设备选择', _toggleDevices),
                ])),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _column(AnimationController motion, Offset from, double height,
          List<Widget> cells) =>
      SlideTransition(
        position: Tween<Offset>(begin: from, end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeOutCubic))
            .animate(motion),
        child: RepaintBoundary(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: height),
            child: SingleChildScrollView(
                primary: false, child: MenuCellColumn(cells: cells)),
          ),
        ),
      );

  Widget _action(IconData icon, String text, VoidCallback onTap,
          {bool? enabled}) =>
      Semantics(
        button: true,
        toggled: enabled,
        child: MenuCell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: _row(
              Icon(icon, color: AppColors.textPrimary, size: 18),
              text,
              wrap: true,
              trailing: enabled == null
                  ? null
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 160),
                      child: Icon(
                        enabled ? Icons.check : Icons.close,
                        key: ValueKey(enabled),
                        size: 18,
                        color: AppColors.autoEnterToggleIcon(enabled),
                      ),
                    ),
            ),
          ),
        ),
      );

  List<Widget> _deviceCells() {
    final devices = _controller.pairedDevices;
    if (devices.isEmpty) {
      return [
        MenuCell(
            child: _row(
          const Icon(Icons.devices_other, color: AppColors.textHint, size: 18),
          '暂无已配对设备，请先扫码连接',
          wrap: true,
        )),
      ];
    }
    return [for (final device in devices) _deviceCell(device)];
  }

  Widget _deviceCell(PairedDeviceState device) {
    final (color, status) = _status(device.status, device.syncEnabled);
    return Semantics(
      key: ValueKey(device.deviceKey),
      label: status,
      selected: device.isActive,
      button: true,
      onLongPressHint: '编辑设备名称',
      child: MenuCell(
        onTap: () => _controller.selectDevice(device.deviceKey),
        onLongPress: () => _editDevice(device),
        overlayColor: device.isActive ? AppColors.selectedTint : null,
        highlightColor:
            device.isActive ? Colors.transparent : AppColors.pressHighlight,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(children: [
            _dot(color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
                child: RepaintBoundary(
                    child: AutoScrollText(
              text: device.displayName,
              style: AppTextStyles.label.copyWith(height: 1.3),
            ))),
            const SizedBox(width: 6),
            SizedBox(
              width: 18,
              height: 18,
              child: device.isActive
                  ? const Icon(Icons.check, color: AppColors.success, size: 18)
                  : null,
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _editDevice(PairedDeviceState device) async {
    await showDialog<void>(
      context: context,
      builder: (_) => DeviceNameDialog(
        server: device.server,
        onSave: (name) async {
          if (!mounted) return false;
          final key = _controller.resolveDevice(device);
          return key != null && await _controller.renameDevice(key, name);
        },
        onDelete: () => _confirmRemoveDevice(device),
      ),
    );
  }

  Future<bool> _confirmRemoveDevice(PairedDeviceState device) async {
    if (!mounted) return false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          scrollable: true,
          title: const Text('删除已配对设备？'),
          content: Text(
            '确定要从设备选择中删除 ${device.displayName} 吗？删除后下次使用需要重新扫码配对。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              // 删除是不可逆操作：在黑白风格里唯一使用信号红实心块，
              // 与「连接」等普通白色主按钮形成危险等级区分。
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.onError,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('删除'),
            ),
          ],
        );
      },
    );
    if (!mounted || confirmed != true) return false;
    final key = _controller.resolveDevice(device);
    if (key == null) {
      _feedback('设备列表已变化，请重新选择');
    } else {
      _controller.removeDevice(key);
    }
    return true;
  }

  Widget _dot(Color color) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 10,
        width: 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            radius: .8,
            center: const Alignment(-.32, -.42),
            colors: [
              Color.lerp(color, Colors.white, .58)!,
              color,
              Color.lerp(color, Colors.black, .21)!
            ],
            stops: const [0, .42, 1],
          ),
          boxShadow: [
            BoxShadow(
                color: color.withValues(alpha: .2),
                blurRadius: 6,
                spreadRadius: 2),
          ],
        ),
      );

  Widget _input() {
    if (_controller.qrScanMode) {
      return PairingScanner(
          controller: _controller,
          settings: widget.settings,
          onManual: _manual);
    }
    return GlassSurface(
      editor: true,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.componentPadding),
        child: TextField(
          controller: _controller.textController,
          onTap: _cancelOpenScanner,
          maxLines: null,
          expands: true,
          textAlignVertical: TextAlignVertical.top,
          decoration: const InputDecoration(
            hintText: '输入文字或使用语音…',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: EdgeInsets.zero,
            isDense: true,
            hintStyle: TextStyle(color: AppColors.textHint),
          ),
          style: AppTextStyles.body.copyWith(height: 1.5),
          cursorColor: AppColors.primary,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) {
            if (_controller.textController.text.trim().isEmpty) return;
            if (_controller.status != ConnectionStatus.connected) {
              _feedback('电脑未连接，已保留草稿');
            } else if (!_controller.syncEnabled) {
              _feedback('请先在电脑托盘开启同步');
            } else {
              unawaited(_controller.sendText());
            }
          },
        ),
      ),
    );
  }

  String _hintText() {
    if (_controller.qrScanMode) {
      if (_controller.qrPairingFailed) return '连接失败，请检查电脑网络和二维码';
      if (_controller.qrPairingSucceeded) return '已配对';
      return _controller.lastQrCorners == null ? '请扫描电脑托盘中的二维码' : '正在验证设备…';
    }
    final feedback = _controller.deliveryFeedback;
    if (feedback != null) return feedback;
    if (!_controller.hasStoredServer) return '请从「更多功能操作」扫码连接电脑';
    final name = _controller.activeDeviceName;
    if (_controller.status == ConnectionStatus.connecting) {
      return '正在连接 · $name';
    }
    if (_controller.status != ConnectionStatus.connected) return '未连接 · $name';
    if (!_controller.syncEnabled) return '同步关闭 · $name';
    return '语音自动发送至 $name';
  }

  Widget _hint() => Column(mainAxisSize: MainAxisSize.min, children: [
        const Divider(),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          liveRegion: true,
          child: Text(
            _hintText(),
            style: AppTextStyles.hint.copyWith(height: 1.35),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ]);
}
