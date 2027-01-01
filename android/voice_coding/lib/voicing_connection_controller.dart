import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_logger.dart';
import 'app_settings.dart';
import 'connection_race.dart';
import 'connection_recovery_policy.dart';
import 'connection_tuning.dart';
import 'device_directory.dart';
import 'device_link.dart';
import 'network_profile.dart';
import 'pairing.dart';
import 'saved_server.dart';
import 'server_address_book.dart';
import 'text_delivery.dart';
import 'voicing_protocol.dart';
import 'voicing_websocket.dart';

export 'device_directory.dart' show PairedDeviceState;
export 'device_link.dart' show VoicingChannelFactory;

/// Android 端连接状态机（2026-11-22 升级为多设备并发连接）。
///
/// 行为要点：
/// - 配对不再互相覆盖：每扫一台新 PC 就追加到设备列表，同一 `device_id`
///   重扫只合并地址簿历史；手动 IP 输入命中已有候选地址时更新该设备。
/// - 所有已配对设备并发建链（各自独立竞速/心跳/重连），不再只有一台在线。
/// - 消息只发给「当前选中设备」（[activeDeviceKey]），切换目标不改动其它
///   设备连接；设备选择子菜单读取 [pairedDevices] 展示各设备实时状态。
/// - 文本提交 / shadow 增量 / ack 清空输入全部以活跃设备为准，其它设备的
///   ack 不会误清当前输入框。
/// - 旧单设备存储（schema v1/v2）由 [SavedServerStore.loadSnapshot] 迁移成
///   设备列表，QR schema 不变；回执编号为可选扩展，兼容旧桌面。
class VoicingConnectionController extends ChangeNotifier {
  VoicingConnectionController({
    ConnectionRecoveryPolicy recoveryPolicy = const ConnectionRecoveryPolicy(
      heartbeatTimeout: Duration(
        seconds: VoicingProtocol.heartbeatTimeoutSec,
      ),
      udpReconnectCooldown: Duration(
        milliseconds: VoicingProtocol.udpReconnectCooldownMs,
      ),
      normalConnectTimeout: Duration(
        seconds: VoicingProtocol.connectTimeoutSec,
      ),
      maxReconnectDelay: Duration(
        seconds: VoicingProtocol.maxReconnectDelaySec,
      ),
    ),
    SavedServerStore savedServerStore = const SavedServerStore(),
    ConnectionTuning tuning = const ConnectionTuning(),
    NetworkSnapshotProvider? networkSnapshotProvider,
    VoicingChannelFactory channelFactory = VoicingWebSocketConnector.connect,
    Stopwatch Function() stopwatchFactory = Stopwatch.new,
  })  : _recoveryPolicy = recoveryPolicy,
        _devices = DeviceDirectory(savedServerStore),
        _tuning = tuning,
        _networkProvider = networkSnapshotProvider ??
            NetworkSnapshotProvider.platform(
              debounce: tuning.networkChangeDebounce,
              snapshotTimeout: tuning.nativeSnapshotTimeout,
            ),
        _channelFactory = channelFactory,
        _probe = ConnectionProbe(channelFactory),
        _connectionRace =
            ConnectionRace(tuning: tuning, stopwatchFactory: stopwatchFactory);

  final TextEditingController textController = TextEditingController();
  final ConnectionRecoveryPolicy _recoveryPolicy;
  final DeviceDirectory _devices;
  final ConnectionTuning _tuning;
  final NetworkSnapshotProvider _networkProvider;
  final VoicingChannelFactory _channelFactory;
  final ConnectionRace _connectionRace;
  final ConnectionProbe _probe;

  // 设备顺序、身份去重与落盘由设备目录负责，连接协调器只读索引。
  Map<String, DeviceLink> get _links => _devices.links;
  String? get _activeDeviceKey => _devices.activeKey;

  bool _syncEnabledFallback = true;
  bool _autoEnterEnabled = false;
  Timer? _heartbeatTimer;
  TextDelivery? _delivery;
  String? _deliveryFeedback;
  String? get deliveryFeedback => _deliveryFeedback;
  DateTime? _foregroundRecoveryUntil;
  Timer? _foregroundRecoveryTimer;
  bool _displayConnectedDuringForegroundRecovery = false;

  // 网络画像：初始化时拉取一次，之后订阅原生变化。
  NetworkSnapshot _networkSnapshot = NetworkSnapshot.empty;
  StreamSubscription<NetworkSnapshot>? _networkSubscription;

  // QR 并行竞速句柄；同一时刻最多一个。
  RaceHandle? _qrRace;

  bool _disposed = false;

  ConnectionStatus get status =>
      _activeLink?.status ?? ConnectionStatus.disconnected;

  ConnectionStatus get displayStatus {
    if (_displayConnectedDuringForegroundRecovery && _activeLink != null) {
      return ConnectionStatus.connected;
    }
    return status;
  }

  bool get syncEnabled => _activeLink?.syncEnabled ?? _syncEnabledFallback;
  bool get autoEnterEnabled => _autoEnterEnabled;
  String get serverIp =>
      _activeLink?.currentIp ??
      _activeLink?.server.ip ??
      VoicingProtocol.defaultServerIp;
  int get serverPort =>
      _activeLink?.server.port ?? VoicingProtocol.websocketPort;
  String get lastSentText => _delivery?.lastSentText ?? '';

  /// 当前网络画像 Key（空字符串表示未知）；供 UI/日志/测试读取。
  String get currentNetworkKey => _networkSnapshot.networkKey;

  /// 当前网络快照（测试与调试用；生产逻辑内部使用）。
  NetworkSnapshot get networkSnapshot => _networkSnapshot;

  bool _qrScanMode = false;
  List<Offset>? _lastQrCorners;
  bool _qrPairingSucceeded = false;
  bool _qrPairingFailed = false;
  int _qrPairingGeneration = 0;

  bool get qrScanMode => _qrScanMode;
  bool get hasStoredServer => _links.isNotEmpty;
  SavedServer? get savedServer => _activeLink?.server;
  List<Offset>? get lastQrCorners => _lastQrCorners;
  bool get qrPairingSucceeded => _qrPairingSucceeded;
  bool get qrPairingFailed => _qrPairingFailed;

  List<PairedDeviceState> get pairedDevices => _devices.pairedDevices;

  int get pairedDeviceCount => _links.length;
  String? get activeDeviceKey => _activeDeviceKey;

  SavedServer? get activeDevice => _activeLink?.server;

  /// 活跃设备显示名（未配对时为空字符串），输入区下方用它提示发往哪台 PC。
  String get activeDeviceName => _activeLink?.server.displayName ?? '';

  DeviceLink? get _activeLink => _devices.activeLink;

  // ---------------------------------------------------------------------------
  // QR 扫码配对
  // ---------------------------------------------------------------------------

  void enterQrScanMode() {
    if (_disposed || _qrScanMode) return;
    _qrPairingGeneration++;
    _qrRace?.cancel();
    _qrRace = null;
    _qrScanMode = true;
    _lastQrCorners = null;
    _qrPairingSucceeded = false;
    _qrPairingFailed = false;
    notifyListeners();
  }

  void exitQrScanMode() {
    if (_disposed || !_qrScanMode) return;
    _qrPairingGeneration++;
    _qrRace?.cancel();
    _qrRace = null;
    _qrScanMode = false;
    _lastQrCorners = null;
    _qrPairingSucceeded = false;
    _qrPairingFailed = false;
    notifyListeners();
  }

  void handleQrDetected(String rawValue, List<Offset> corners) {
    if (_disposed || !_qrScanMode || _lastQrCorners != null) return;
    try {
      pairCode(PairingCode.parse(rawValue), corners);
    } on FormatException catch (error) {
      AppLogger.warning('扫码内容无效：${error.message}');
    }
  }

  void pairCode(PairingCode code, List<Offset> corners) {
    if (_disposed || !_qrScanMode || _lastQrCorners != null) return;
    final generation = ++_qrPairingGeneration;
    _lastQrCorners = corners;
    _qrPairingSucceeded = false;
    _qrPairingFailed = false;
    notifyListeners();
    if (!_disposed && generation == _qrPairingGeneration) {
      unawaited(_completeQrPairing(code, generation));
    }
  }

  /// QR 配对：对全部候选并行竞速（Happy Eyeballs）。
  ///
  /// 成功后的语义从「替换唯一已保存设备」改为「新增或合并到设备列表」：
  /// - 新 PC：追加到列表并设为当前发送目标，旧设备的连接保持不变；
  /// - 同一 PC 重扫：按 `device_id` 找到原记录，合并地址簿历史，不产生重复。
  Future<void> _completeQrPairing(
    PairingCode code,
    int generation,
  ) async {
    if (!_ready) {
      await initialize();
      if (_disposed || generation != _qrPairingGeneration || !_qrScanMode) {
        return;
      }
    }
    final startedAt = DateTime.now();
    final scannedServer = code.server;
    final qrCandidateIps = code.candidates;
    // 扫描当下就能判断「哪些候选属于当前网络」，先给地址簿打网络上下文；
    // 其它候选（docker 网段、别的 WiFi 的 IP、Tailscale）保持未知，避免污染排序。
    final scannedBook = ServerAddressBook.initialBookForCandidates(
      candidateIps: qrCandidateIps,
      snapshot: _networkSnapshot,
      nowMs: startedAt.millisecondsSinceEpoch,
    );
    final serverWithBook = scannedServer.copyWith(addresses: scannedBook);
    final timeout = _attemptTimeout();

    AppLogger.info(
      'QR 并行探测开始: candidates=${qrCandidateIps.join(", ")} '
      'networkKey=${_networkKeyForLog()} '
      'attemptTimeout=${timeout.inMilliseconds}ms '
      'budget=${_tuning.raceBudget.inMilliseconds}ms',
    );
    _qrRace?.cancel();
    final handle = _connectionRace.start(
      candidates: qrCandidateIps,
      attempt: (candidate, cancellation) => _probe.run(
        qr: true,
        ip: candidate.ip,
        server: serverWithBook,
        timeout: timeout,
        cancellation: cancellation,
      ),
      isCancelled: () => generation != _qrPairingGeneration || !_qrScanMode,
      attemptTimeout: timeout,
      budget: _tuning.raceBudget,
      onAttemptStarted: (candidate, launchDelay) => AppLogger.info(
        'QR 候选探测启动: ip=${candidate.ip} '
        'stagger=${launchDelay.inMilliseconds}ms '
        'networkKey=${_networkKeyForLog()}',
      ),
      onAttemptFailed: (failure) => AppLogger.warning(
        'QR 候选探测失败: ip=${failure.candidate.ip} '
        'reason=${failure.reason.name} '
        'elapsed=${failure.elapsed.inMilliseconds}ms '
        'networkKey=${_networkKeyForLog()}',
      ),
      onWinner: (outcome) => AppLogger.info(
        'QR 候选探测 winner: ip=${outcome.candidate.ip} '
        'elapsed=${outcome.elapsed.inMilliseconds}ms '
        'attempt=${outcome.attemptElapsed.inMilliseconds}ms '
        'networkKey=${_networkKeyForLog()}',
      ),
    );
    _qrRace = handle;
    final result = await handle.done;
    if (identical(_qrRace, handle)) {
      _qrRace = null;
    }
    if (generation != _qrPairingGeneration ||
        !_qrScanMode ||
        result.cancelled) {
      return;
    }

    final winner = result.winner;
    final winnerServer = winner == null
        ? null
        : serverWithBook.copyWith(
            ip: winner.candidate.ip,
            ips: qrCandidateIps,
          );
    if (winner == null) {
      AppLogger.warning(
        'QR 并行探测全部失败: failures=${_describeRaceFailures(result.failures)} '
        'budgetExhausted=${result.budgetExhausted} '
        'networkKey=${_networkKeyForLog()}',
      );
    }
    await _finishQrPairing(
      startedAt: startedAt,
      success: winnerServer != null,
      generation: generation,
      scannedServer: winnerServer,
    );
  }

  Future<void> _finishQrPairing({
    required DateTime startedAt,
    required bool success,
    required int generation,
    SavedServer? scannedServer,
  }) async {
    if (_disposed || generation != _qrPairingGeneration || !_qrScanMode) {
      return;
    }

    final revealRemaining =
        _tuning.qrResultRevealDelay - DateTime.now().difference(startedAt);
    if (!revealRemaining.isNegative) {
      await Future<void>.delayed(revealRemaining);
    }

    if (generation != _qrPairingGeneration || !_qrScanMode) {
      return;
    }

    if (success && scannedServer != null) {
      _qrPairingSucceeded = true;
      _qrPairingFailed = false;
      notifyListeners();
      await Future<void>.delayed(_tuning.qrSuccessHoldDelay);

      if (generation != _qrPairingGeneration || !_qrScanMode) {
        return;
      }

      _qrScanMode = false;
      _lastQrCorners = null;
      _qrPairingSucceeded = false;
      _qrPairingFailed = false;
      _adoptScannedDevice(scannedServer);
      return;
    }

    AppLogger.warning(
      'QR 连通性测试未通过: networkKey=${_networkKeyForLog()}',
    );
    _qrPairingSucceeded = false;
    _qrPairingFailed = true;
    notifyListeners();
    await Future<void>.delayed(_tuning.qrFailureHoldDelay);
    if (generation != _qrPairingGeneration || !_qrScanMode) {
      return;
    }
    _qrScanMode = false;
    _lastQrCorners = null;
    _qrPairingSucceeded = false;
    _qrPairingFailed = false;
    notifyListeners();
  }

  void _syncLinkKey(DeviceLink link, String oldKey) {
    final retained = _devices.rekey(link, oldKey);
    if (identical(retained, link)) return;
    _disposeLink(link);
    if (!retained.connected && retained.status != ConnectionStatus.connecting) {
      _beginDeviceRace(retained, reason: 'merge duplicated device');
    }
  }

  /// 把扫码成功的设备并入列表并立即建立正式连接。
  ///
  /// 不再弹「替换已保存设备」确认：不同 PC 是并列新增，同一 PC 重扫只合并。
  void _adoptScannedDevice(SavedServer scannedServer) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final networkContext = _currentNetworkContext();
    var book = scannedServer.addressBook.recordSuccess(
      ip: scannedServer.ip,
      networkKey: networkContext.networkKey,
      networkKind: networkContext.networkKind,
      nowMs: nowMs,
    );
    var serverToSave = scannedServer.copyWith(
      ip: scannedServer.ip,
      ips: scannedServer.candidateIps,
      addresses: book,
    );

    // 先合并同一设备的历史再统一裁剪。向旧格式 ips 镜像只写保留的地址，
    // 防止下一次从磁盘读取时重新补回刚被裁掉的失效候选。
    var link = _devices.findExisting(serverToSave);
    // 对已验证身份且端点未变的在线设备，重扫只更新地址簿与原名。拆掉
    // 原 socket 会丢失已发语音的回执，甚至使下一段重新粘贴先前的前缀。
    final reuseConnection = link != null &&
        link.connected &&
        link.channel != null &&
        link.server.deviceId == scannedServer.deviceId &&
        link.currentIp == scannedServer.ip &&
        link.server.port == scannedServer.port;
    if (link != null) {
      serverToSave = serverToSave.mergeAddressHistoryFrom(link.server);
      if (serverToSave.name.isEmpty) {
        serverToSave = serverToSave.copyWith(name: link.server.name);
      }
    }
    book = serverToSave.addressBook.trimmed(
      nowMs: nowMs,
      maxAddresses: _tuning.addressBookMaxAddresses,
    );
    serverToSave = serverToSave.copyWith(
      addresses: book,
      ips: book.ips,
      lastConnectedTs: nowMs,
    );
    if (link == null) {
      link = DeviceLink(server: serverToSave);
      _devices.add(link);
    } else {
      final oldKey = link.deviceKey;
      link.server = serverToSave;
      link.currentIp = scannedServer.ip;
      _syncLinkKey(link, oldKey);
    }
    AppLogger.info(
        '扫码配对完成: devices=${_links.length} addresses=${book.ips.length}');

    final previousActiveKey = _activeDeviceKey;
    _devices.activeKey = link.deviceKey;
    // 只有发送目标真正变化时才重置 shadow 记账：同设备重扫不应把已发往该
    // PC 的 shadow 增量当成「新目标」重发全文，否则 PC 上可能重复粘贴。
    if (previousActiveKey != _activeDeviceKey) {
      _resetShadowStateForDeviceSwitch();
    }
    _schedulePersistDevices();
    if (reuseConnection) {
      notifyListeners();
      return;
    }
    // 探测阶段已证明该候选可达；直接对 winner 建正式连接，避免再竞速一轮。
    _connectDevice(link, reason: 'qr scan success');
  }

  // ---------------------------------------------------------------------------
  // 设备列表 / 活跃设备
  // ---------------------------------------------------------------------------

  /// 选择当前发送目标。切换只改路由，不影响其它设备的连接。
  void selectDevice(String deviceKey) {
    final link = _links[deviceKey];
    if (link == null || link.disposed) {
      return;
    }
    if (_activeDeviceKey == deviceKey) {
      // 重复点选同一台设备：若当前未连接，顺手触发一次重连，行为更符合直觉。
      if (!link.connected) {
        _beginDeviceRace(link, reason: 'active device reselected');
      }
      return;
    }

    _devices.activeKey = deviceKey;
    _resetShadowStateForDeviceSwitch();
    _schedulePersistDevices();
    AppLogger.info(
      '切换发送目标: ${link.server.name}($deviceKey) '
      'status=${link.status.name} syncEnabled=${link.syncEnabled} '
      'pairedDevices=${_links.length}',
    );
    notifyListeners();
    if (!link.connected && link.status != ConnectionStatus.connecting) {
      _beginDeviceRace(link, reason: 'device selected');
    }
  }

  String? resolveDevice(PairedDeviceState snapshot) =>
      _devices.resolveDevice(snapshot);

  /// 更新手机本地名称时不重连、不重置语音、不切换活跃设备。清空后立即
  /// 回到最新的电脑原名，下次握手或重扫仍可自动更新原名。
  Future<bool> renameDevice(String deviceKey, String value) async {
    final link = _links[deviceKey];
    if (_disposed || link == null || link.disposed) return false;
    final name = SavedServer.normalizeName(value);
    final before = link.server.localName;
    if (name == before ||
        (before.isEmpty && name == link.server.originalName)) {
      return true;
    }
    link.server = link.server.copyWith(localName: name);
    final saved = _schedulePersistDevices();
    notifyListeners();
    if (await saved) return true;
    if (!_disposed && !link.disposed && link.server.localName == name) {
      link.server = link.server.copyWith(localName: before);
      notifyListeners();
    }
    return false;
  }

  /// 从已配对列表移除一台设备（供 UI 长按/删除使用）。
  void removeDevice(String deviceKey) {
    final removedActive = _activeDeviceKey == deviceKey;
    final link = _devices.remove(deviceKey);
    if (link == null) {
      return;
    }
    _disposeLink(link);
    if (removedActive) {
      _resetShadowStateForDeviceSwitch();
    }
    AppLogger.info(
      '移除已配对设备: $deviceKey; 剩余=${_links.length} '
      'active=${_activeDeviceKey ?? "none"}',
    );
    _schedulePersistDevices();
    notifyListeners();
  }

  void _resetShadowStateForDeviceSwitch() {
    _endForegroundRecovery();
    _delivery?.switchTarget();
  }

  // ---------------------------------------------------------------------------
  // 网络快照
  // ---------------------------------------------------------------------------

  Future<NetworkSnapshot> _loadInitialNetworkSnapshot() async {
    try {
      final snapshot = await _networkProvider.snapshot();
      AppLogger.info(
        '初始化网络画像: networkKey=${snapshot.networkKey.isEmpty ? "unknown" : snapshot.networkKey} '
        'interfaces=${snapshot.interfaces.join(", ")} '
        'approximate=${snapshot.approximate} '
        'tailscale=${snapshot.hasTailscale}',
      );
      return snapshot;
    } catch (error, stackTrace) {
      AppLogger.warning(
        '初始化网络画像失败，按未知网络处理',
        error: error,
        stackTrace: stackTrace,
      );
      return NetworkSnapshot.empty;
    }
  }

  void _subscribeToNetworkChanges() {
    try {
      _networkSubscription = _networkProvider.changes.listen(
        _onNetworkSnapshotChanged,
        onError: (Object error, StackTrace stackTrace) {
          AppLogger.warning(
            '网络状态订阅失败，网络自适应降级（连接不受影响）',
            error: error,
            stackTrace: stackTrace,
          );
        },
      );
    } catch (error, stackTrace) {
      AppLogger.warning(
        '网络状态订阅异常，网络自适应降级',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// 网络快照变化（已由 provider 做 400ms 防抖）。
  ///
  /// 规则：已连接的设备不打断（只更新快照供以后排序）；未连接的设备立即用
  /// 新快照重排候选并重新竞速，不等 backoff。多设备时逐台判断，互不影响。
  void _onNetworkSnapshotChanged(NetworkSnapshot snapshot) {
    final previous = _networkSnapshot;
    _networkSnapshot = snapshot;
    if (snapshot.signature == previous.signature) {
      return;
    }
    AppLogger.info(
      '网络快照变化: networkKey=${previous.networkKey.isEmpty ? "unknown" : previous.networkKey} '
      '-> ${snapshot.networkKey.isEmpty ? "unknown" : snapshot.networkKey} '
      'interfaces=${snapshot.interfaces.join(", ")}',
    );
    if (_qrScanMode) {
      AppLogger.info('正在扫码配对，暂不触发自适应重连');
      return;
    }
    if (_links.isEmpty) {
      return;
    }
    for (final link in _links.values.toList(growable: false)) {
      if (link.disposed) {
        continue;
      }
      if (link.connected) {
        AppLogger.info(
          '设备 ${link.server.name} 已连接，忽略网络变化，不打断现有连接',
        );
        continue;
      }
      AppLogger.info(
        '网络变化触发设备 ${link.server.name} 立即重排候选并重连（跳过 backoff）',
      );
      _beginDeviceRace(link, reason: 'network changed');
    }
  }

  // ---------------------------------------------------------------------------
  // 初始化 / 生命周期 / 手动服务器
  // ---------------------------------------------------------------------------

  bool _ready = false;
  bool _paused = false;
  Future<void>? _initialization;
  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (_disposed) return;
    final settings = await AppSettings.load();
    if (_disposed) return;
    _delivery = TextDelivery(
      editor: textController,
      settings: settings,
      active: () => _activeLink,
      autoEnter: () => _autoEnterEnabled,
      onDisconnect: (link, generation) =>
          _handleDeviceDisconnect(link, connectionId: generation),
      onFeedback: (message) {
        if (_disposed || message == _deliveryFeedback) return;
        _deliveryFeedback = message;
        notifyListeners();
      },
    );
    // 配对记录与网络枚举互不依赖，避免网络画像较慢时延后加载本地名称。
    final snapshot = _loadInitialNetworkSnapshot();
    await Future.wait([_loadAutoEnterPreference(), _devices.restore()]);
    _networkSnapshot = await snapshot;
    if (_disposed) return;
    _subscribeToNetworkChanges();
    _ready = true;
    _connectAllDevices(reason: 'init');
  }

  Future<void> handleLifecycleState(AppLifecycleState state) async {
    if (_disposed) return;
    if (state == AppLifecycleState.paused) {
      _paused = true;
      _stopHeartbeatTimer();
    } else if (state == AppLifecycleState.resumed) {
      final wasPaused = _paused;
      _paused = false;
      // 系统弹窗、键盘或权限请求也会触发 inactive → resumed。
      // 仅在真正进过后台后才重连，避免改名称或批准相机时中断正常输入。
      if (!_ready ||
          !wasPaused ||
          !_recoveryPolicy.shouldForceReconnectOnResume()) {
        return;
      }
      _beginForegroundRecovery();
      _connectAllDevices(reason: 'app resumed', resetBackoff: true);
    }
  }

  /// 手动「刷新连接」：所有设备重新竞速建链（多设备下用户预期整表刷新）。
  void refreshConnection() {
    if (_links.isEmpty) {
      AppLogger.info('刷新连接：当前没有已配对设备');
      return;
    }
    for (final link in _links.values.toList(growable: false)) {
      if (link.disposed) {
        continue;
      }
      _beginDeviceRace(link, reason: 'manual refresh');
    }
  }

  Future<void> setManualServer({
    required String ip,
    int port = VoicingProtocol.websocketPort,
    String deviceId = '',
    String name = '',
    String os = '',
    bool reconnect = true,
  }) async {
    if (!_ready) await initialize();
    final normalizedIp = ip.trim();
    if (_disposed || !SavedServer.validEndpoint(normalizedIp, port)) {
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final incoming = SavedServer(
      deviceId: deviceId.trim(),
      ip: normalizedIp,
      ips: [normalizedIp],
      port: port,
      name: name.trim(),
      os: os.trim(),
      lastConnectedTs: nowMs,
      addresses: ServerAddressBook.initialBookForCandidates(
        candidateIps: [normalizedIp],
        snapshot: _networkSnapshot,
        nowMs: nowMs,
      ),
    );

    // 手动输入已有候选地址（含 QR 配对过的 PC）时更新原设备，避免出现
    // 「同一台 PC 既在 QR 列表里又有一条 legacy 手动记录」的重复项。
    // 带 device_id 的调用直接按 deviceKey 命中；手动对话框没有 device_id，
    // 才退化为按候选地址匹配，且必须保留原设备的 device_id/name/os 身份字段，
    // 否则 Map Key 会与 link.server.deviceKey 不一致。
    final matchedKey = incoming.hasDeviceId
        ? (_links.containsKey(incoming.deviceKey) ? incoming.deviceKey : null)
        : _devices.keyByAddress(normalizedIp, port);
    final mapKey = matchedKey ?? incoming.deviceKey;
    var link = _links[mapKey];
    SavedServer serverToSave = incoming;
    if (link != null) {
      final identityPreserved = incoming.copyWith(
        deviceId: incoming.deviceId.isNotEmpty
            ? incoming.deviceId
            : link.server.deviceId,
        name: incoming.name.isNotEmpty ? incoming.name : link.server.name,
        os: incoming.os.isNotEmpty ? incoming.os : link.server.os,
      );
      serverToSave = identityPreserved.mergeAddressHistoryFrom(link.server);
      final oldKey = link.deviceKey;
      link.server = serverToSave;
      link.currentIp = normalizedIp;
      _syncLinkKey(link, oldKey);
      AppLogger.info(
        '手动地址命中已有设备，更新连接信息: key=${link.deviceKey} '
        'ip=$normalizedIp:$port',
      );
    } else {
      link = DeviceLink(server: serverToSave);
      _devices.add(link);
      link.currentIp = normalizedIp;
      AppLogger.info(
        '手动新增设备: key=${link.deviceKey} ip=$normalizedIp:$port',
      );
    }

    final previousActiveKey = _activeDeviceKey;
    _devices.activeKey = link.deviceKey;
    if (previousActiveKey != _activeDeviceKey) {
      _resetShadowStateForDeviceSwitch();
    }
    _schedulePersistDevices();
    notifyListeners();
    if (reconnect) {
      _connectDevice(link, reason: 'manual server update');
    }
  }

  Future<void> clearManualServer() async {
    if (!_ready) await initialize();
    if (_disposed) return;
    final links = _devices.takeAll();
    for (final link in links) {
      _disposeLink(link);
    }
    // 清空操作也必须排进持久化队列尾部，避免之前排队的快照在 clear 之后
    // 又把旧设备列表写回本地存储。
    final saved = _devices.persist();
    _resetShadowStateForDeviceSwitch();
    _syncEnabledFallback = true;
    AppLogger.info('已清空全部配对设备');
    notifyListeners();
    await saved;
  }

  /// 并发连接全部已配对设备（每台设备内部再并行竞速候选）。
  void _connectAllDevices({
    required String reason,
    bool resetBackoff = false,
  }) {
    if (_links.isEmpty) {
      _setFallbackDisconnectedState();
      AppLogger.info('未保存二维码设备，不进行 UDP 自动发现: $reason');
      return;
    }
    for (final link in _links.values.toList(growable: false)) {
      if (link.disposed) {
        continue;
      }
      if (resetBackoff) {
        link.reconnectAttempt = 0;
      }
      _beginDeviceRace(link, reason: reason);
    }
  }

  // ---------------------------------------------------------------------------
  // 单设备竞速与建链
  // ---------------------------------------------------------------------------

  /// 单台设备的候选评分排序 → 前 N 个并行竞速 → winner 正式建链。
  void _beginDeviceRace(DeviceLink link, {required String reason}) {
    if (link.disposed || _disposed) {
      return;
    }
    if (!identical(_links[link.deviceKey], link)) {
      return;
    }

    link.reconnectTimer?.cancel();
    link.reconnectTimer = null;
    link.cancelRace();

    final generation = ++link.generation;
    _stopLinkChannel(link);
    link.lastPong = null;
    link.connectedSince = null;
    link.connectStartedAt = null;
    link.status = ConnectionStatus.connecting;
    notifyListeners();

    final ranked = _rankedDeviceCandidateIps(link.server);
    if (ranked.isEmpty) {
      AppLogger.warning(
        '设备 ${link.server.name} 没有可用候选地址，保持断开',
      );
      link.status = ConnectionStatus.disconnected;
      notifyListeners();
      _scheduleLinkBackoffReconnect(link, reason: 'no candidates');
      return;
    }
    _logDeviceCandidateRanking(link.server, ranked, reason: reason);
    final candidates =
        ranked.take(_tuning.savedRaceCandidateCount).toList(growable: false);
    final timeout = _attemptTimeout();
    AppLogger.info(
      '设备并行竞速开始: device=${link.server.name} '
      'key=${link.deviceKey} candidates=${candidates.join(", ")} '
      'networkKey=${_networkKeyForLog()} '
      'attemptTimeout=${timeout.inMilliseconds}ms '
      'budget=${_tuning.raceBudget.inMilliseconds}ms reason=$reason',
    );

    final handle = _connectionRace.start(
      candidates: candidates,
      attempt: (candidate, cancellation) => _probe.run(
        qr: false,
        ip: candidate.ip,
        server: link.server,
        timeout: timeout,
        cancellation: cancellation,
      ),
      isCancelled: () =>
          link.disposed ||
          _disposed ||
          generation != link.generation ||
          !identical(_links[link.deviceKey], link),
      attemptTimeout: timeout,
      budget: _tuning.raceBudget,
      onAttemptStarted: (candidate, launchDelay) => AppLogger.info(
        '设备候选探测启动: device=${link.server.name} '
        'ip=${candidate.ip} stagger=${launchDelay.inMilliseconds}ms '
        'networkKey=${_networkKeyForLog()}',
      ),
      onAttemptFailed: (failure) => AppLogger.warning(
        '设备候选探测失败: device=${link.server.name} '
        'ip=${failure.candidate.ip} reason=${failure.reason.name} '
        'elapsed=${failure.elapsed.inMilliseconds}ms '
        'networkKey=${_networkKeyForLog()}',
      ),
      onWinner: (outcome) => AppLogger.info(
        '设备候选探测 winner: device=${link.server.name} '
        'ip=${outcome.candidate.ip} elapsed=${outcome.elapsed.inMilliseconds}ms '
        'attempt=${outcome.attemptElapsed.inMilliseconds}ms '
        'networkKey=${_networkKeyForLog()}',
      ),
    );
    link.race = handle;
    unawaited(
      handle.done.then(
        (result) => _handleDeviceRaceCompleted(
          link: link,
          generation: generation,
          result: result,
        ),
      ),
    );
  }

  Future<void> _handleDeviceRaceCompleted({
    required DeviceLink link,
    required int generation,
    required ConnectionRaceResult result,
  }) async {
    if (link.disposed || _disposed || generation != link.generation) {
      return;
    }
    if (!identical(_links[link.deviceKey], link)) {
      return;
    }
    link.race = null;
    if (result.cancelled) {
      AppLogger.info(
        '设备 ${link.server.name} 竞速被取消（generation 变化/网络切换/移除）',
      );
      return;
    }

    final winner = result.winner;
    if (winner == null) {
      AppLogger.warning(
        '设备 ${link.server.name} 竞速全部失败: '
        'failures=${_describeRaceFailures(result.failures)} '
        'budgetExhausted=${result.budgetExhausted} '
        'networkKey=${_networkKeyForLog()}',
      );
      await _recordDeviceRaceFailures(link, result.failures);
      if (link.disposed || generation != link.generation) {
        return;
      }
      _enterLinkReconnectBackoff(link, reason: 'device race failed');
      return;
    }

    // 失败候选只累加失败计数，绝不写入成功历史；成功历史等正式 connected 后再写。
    await _recordDeviceRaceFailures(link, result.failures);
    if (link.disposed || generation != link.generation) {
      return;
    }
    link.currentIp = winner.candidate.ip;
    AppLogger.info(
      '设备 ${link.server.name} 竞速胜出，开始正式建链: '
      'ip=${link.currentIp}:${link.server.port} '
      'raceElapsed=${result.elapsed.inMilliseconds}ms '
      'networkKey=${_networkKeyForLog()}',
    );
    _connectDevice(link, reason: 'device race winner');
  }

  /// 已保存设备的候选评分排序（networkKey 命中 > 同子网 > Tailscale > ...）。
  List<String> _rankedDeviceCandidateIps(SavedServer saved) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final book = saved.addressBook;
    final ranked = <String>[];
    final seen = <String>{};
    for (final ip in book.rankedIpsFor(
      _networkSnapshot,
      nowMs: nowMs,
      weights: _tuning.addressWeights,
    )) {
      if (ip.isNotEmpty && seen.add(ip)) {
        ranked.add(ip);
      }
    }
    // 防御：地址簿万一缺失候选（旧数据被裁剪/手工改坏），仍把 ip/ips 补到末尾。
    for (final ip in saved.candidateIps) {
      if (seen.add(ip)) {
        ranked.add(ip);
      }
    }
    return ranked;
  }

  void _logDeviceCandidateRanking(
    SavedServer saved,
    List<String> ranked, {
    required String reason,
  }) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final book = saved.addressBook;
    final parts = <String>[];
    for (final ip in ranked) {
      final entry = book.addressFor(ip);
      final score = entry == null
          ? 0
          : book.scoreOf(
              entry,
              _networkSnapshot,
              nowMs: nowMs,
              weights: _tuning.addressWeights,
            );
      parts.add(
        '$ip(score=$score, key=${entry?.networkKey ?? ""}, '
        'ok=${entry?.successCount ?? 0}, fail=${entry?.failureCount ?? 0})',
      );
    }
    AppLogger.info(
      '候选评分排序 device=${saved.name} networkKey=${_networkKeyForLog()}: '
      '${parts.join(" > ")}; reason=$reason',
    );
  }

  /// 把竞速中真实探测失败的候选计入该设备的地址簿失败计数（不写成功历史）。
  Future<void> _recordDeviceRaceFailures(
    DeviceLink link,
    Iterable<RaceFailure> failures,
  ) async {
    final attempted = failures
        .where(
          (failure) =>
              failure.reason == RaceFailureReason.failed ||
              failure.reason == RaceFailureReason.timeout,
        )
        .toList(growable: false);
    if (attempted.isEmpty) {
      return;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    var book = link.server.addressBook;
    for (final failure in attempted) {
      book = book.recordFailure(ip: failure.candidate.ip, nowMs: nowMs);
    }
    book = book.trimmed(
      nowMs: nowMs,
      maxAddresses: _tuning.addressBookMaxAddresses,
    );
    final updated = link.server.copyWith(
      ips: book.ips,
      addresses: book,
    );
    if (updated == link.server) {
      return;
    }
    link.server = updated;
    AppLogger.info(
      '记录候选失败计数: device=${updated.name} '
      'ips=${attempted.map((failure) => failure.candidate.ip).join(", ")} '
      'networkKey=${_networkKeyForLog()}',
    );
    _schedulePersistDevices();
  }

  /// 对 winner 建立正式 WebSocket 连接（单设备单 channel）。
  void _connectDevice(
    DeviceLink link, {
    bool preferNativeWifi = true,
    Duration? connectTimeout,
    String reason = '',
  }) {
    if (link.disposed || _disposed) {
      return;
    }
    link.cancelRace();
    final connectionId = ++link.generation;
    final bool foregroundRecoveryActive = _isForegroundRecoveryActive();
    link.status = ConnectionStatus.connecting;
    link.reconnectTimer?.cancel();
    link.reconnectTimer = null;
    _stopLinkChannel(link);
    link.lastPong = null;
    link.connectStartedAt = DateTime.now();
    link.connectedSince = null;
    final timeout = connectTimeout ??
        _recoveryPolicy.resolveConnectTimeout(
          foregroundRecoveryActive: foregroundRecoveryActive,
        );
    AppLogger.info(
      '建立正式连接: device=${link.server.name} key=${link.deviceKey} '
      'id=$connectionId ip=${link.currentIp}:${link.server.port} '
      'timeout=${timeout.inMilliseconds}ms '
      'networkKey=${_networkKeyForLog()} reason=${reason.isEmpty ? "connect" : reason}',
    );

    try {
      final channel = _channelFactory(
        endpointUri(link.currentIp, link.server.port),
        connectTimeout: timeout,
        preferNativeWifi: preferNativeWifi,
      );
      link.channel = channel;
      // OkHttp 的连接超时只覆盖传输层。对端升级了 WebSocket 却不发欢迎帧时，
      // 心跳尚未启动，必须让该代会话自行超时并进入同一条退避路径。
      link.handshakeTimer = Timer(timeout, () {
        if (connectionId != link.generation ||
            link.disposed ||
            link.connected) {
          return;
        }
        _logDeviceConnectFailure(link, '欢迎帧超时');
        _handleDeviceDisconnect(link, connectionId: connectionId);
      });
      link.subscription = channel.stream.listen(
        (message) => _handleDeviceMessage(link, message, connectionId),
        onError: (error, stackTrace) {
          if (connectionId != link.generation || link.disposed) {
            return;
          }
          _logDeviceConnectFailure(
            link,
            'WebSocket error',
            error: error,
            stackTrace: stackTrace,
          );
          _handleDeviceDisconnect(link, connectionId: connectionId);
        },
        onDone: () {
          if (connectionId != link.generation || link.disposed) {
            return;
          }
          _logDeviceConnectFailure(link, 'WebSocket closed');
          _handleDeviceDisconnect(link, connectionId: connectionId);
        },
      );
    } catch (error, stackTrace) {
      if (connectionId != link.generation || link.disposed) {
        return;
      }
      _logDeviceConnectFailure(
        link,
        'Connection error',
        error: error,
        stackTrace: stackTrace,
      );
      _handleDeviceDisconnect(link, connectionId: connectionId);
    }
    notifyListeners();
  }

  void _logDeviceConnectFailure(
    DeviceLink link,
    String reason, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final elapsed = link.connectStartedAt == null
        ? null
        : DateTime.now().difference(link.connectStartedAt!);
    AppLogger.warning(
      '连接失败: device=${link.server.name} '
      'ip=${link.currentIp}:${link.server.port} reason=$reason '
      'elapsed=${elapsed?.inMilliseconds ?? 0}ms '
      'networkKey=${_networkKeyForLog()}',
      error: error,
      stackTrace: stackTrace,
    );
  }

  void _handleDeviceMessage(
    DeviceLink link,
    dynamic message,
    int connectionId,
  ) {
    if (connectionId != link.generation || link.disposed) {
      return;
    }

    try {
      final data = VoicingProtocol.decodeMessage(message);
      if (data == null) {
        return;
      }

      final type = data['type'];
      if (type == VoicingProtocol.typeConnected) {
        if (!acceptsWelcome(link.server, data)) {
          _logDeviceConnectFailure(link, '设备身份或欢迎帧不符');
          _handleDeviceDisconnect(link, connectionId: connectionId);
          return;
        }
        if (link.connected) return;
        link.handshakeTimer?.cancel();
        link.handshakeTimer = null;
        if (_isActiveLink(link)) _endForegroundRecovery();
        link.status = ConnectionStatus.connected;
        link.syncEnabled = data['sync_enabled'] ?? true;
        link.reconnectAttempt = 0;
        link.lastPong = DateTime.now();
        link.connectedSince = DateTime.now();
        link.reconnectTimer?.cancel();
        link.reconnectTimer = null;
        final connectElapsed = link.connectStartedAt == null
            ? null
            : DateTime.now().difference(link.connectStartedAt!);
        AppLogger.info(
          '连接成功: device=${link.server.name} '
          'key=${link.deviceKey} ip=${link.currentIp}:${link.server.port} '
          'elapsed=${connectElapsed?.inMilliseconds ?? 0}ms '
          'networkKey=${_networkKeyForLog()}',
        );
        // 只有真正收到 connected 才写成功历史 + 提升 primary。
        _maybeUpdateDeviceFromConnectedMessage(link, data);
        _ensureHeartbeatTimer();
        notifyListeners();
      } else if (!link.connected) {
        // 欢迎帧前的其他消息不具备修改输入框或连接状态的资格。
        return;
      } else if (type == VoicingProtocol.typeAck) {
        _delivery?.acknowledge(link, data);
      } else if (type == VoicingProtocol.typeSyncDisabled ||
          type == VoicingProtocol.typeSyncState ||
          type == VoicingProtocol.typePong) {
        final enabled = data['sync_enabled'];
        if (enabled is! bool) return;
        link.lastPong = DateTime.now();
        if (type == VoicingProtocol.typeSyncDisabled) {
          _delivery?.acknowledge(link, data);
        }
        // 心跳只更新时钟。同步开关没变时无需重建页面、输入框和设备菜单。
        if (link.syncEnabled != enabled) {
          link.syncEnabled = enabled;
          if (!enabled) _delivery?.pause(link);
          notifyListeners();
        }
      }
    } catch (error, stackTrace) {
      AppLogger.warning(
        'Message parse error',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  bool _isActiveLink(DeviceLink link) {
    return identical(_activeLink, link);
  }

  /// 正式 connected 后才调用：写成功历史（网络 Key + 计数）并提升 primary。
  void _maybeUpdateDeviceFromConnectedMessage(
    DeviceLink link,
    Map<String, dynamic> data,
  ) {
    final current = link.server;
    final connectedDeviceId = SavedServer.readString(data['device_id']);
    final connectedName = SavedServer.readString(data['name']).isNotEmpty
        ? SavedServer.readString(data['name'])
        : SavedServer.readString(data['computer_name']);
    final connectedOs = SavedServer.readString(data['os']);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final networkContext = _currentNetworkContext();
    final book = current.addressBook
        .recordSuccess(
          ip: link.currentIp,
          networkKey: networkContext.networkKey,
          networkKind: networkContext.networkKind,
          nowMs: nowMs,
        )
        .trimmed(
          nowMs: nowMs,
          maxAddresses: _tuning.addressBookMaxAddresses,
        );
    final updated = current.copyWith(
      deviceId: current.hasDeviceId ? current.deviceId : connectedDeviceId,
      ip: link.currentIp,
      ips: book.ips,
      port: link.server.port,
      name: connectedName.isNotEmpty ? connectedName : current.name,
      os: connectedOs.isNotEmpty ? connectedOs : current.os,
      lastConnectedTs: nowMs,
      addresses: book,
    );

    if (updated == current) {
      return;
    }

    final oldKey = current.deviceKey;
    link.server = updated;
    _syncLinkKey(link, oldKey);
    AppLogger.info(
      '记录连接成功历史: device=${updated.name} key=${updated.deviceKey} '
      'ip=${link.currentIp} networkKey=${_networkKeyForLog()} '
      'ok=${updated.addressBook.addressFor(link.currentIp)?.successCount ?? 0} '
      'networkKeys=${book.successfulNetworkKeys.join("|")}',
    );
    _schedulePersistDevices();
  }

  // ---------------------------------------------------------------------------
  // 断线重连 / 心跳
  // ---------------------------------------------------------------------------

  void _handleDeviceDisconnect(DeviceLink link, {int? connectionId}) {
    if (link.disposed || _disposed) {
      return;
    }
    if (connectionId != null && connectionId != link.generation) {
      return;
    }

    final now = DateTime.now();
    final bool foregroundRecoveryActive = _isForegroundRecoveryActive(now: now);
    link.cancelRace();
    if (link.status == ConnectionStatus.connected) {
      final connectedFor = link.connectedSince == null
          ? null
          : now.difference(link.connectedSince!);
      AppLogger.warning(
        '连接断开: device=${link.server.name} '
        'ip=${link.currentIp}:${link.server.port} '
        'connectedFor=${connectedFor?.inMilliseconds ?? 0}ms '
        'networkKey=${_networkKeyForLog()}',
      );
    }
    // 递增 generation：同一 socket 可能连续触发 onError + onDone，
    // 只有第一次进入这里会真正改变状态并安排重连。
    link.generation++;
    _stopLinkChannel(link);
    link.status = foregroundRecoveryActive
        ? ConnectionStatus.connecting
        : ConnectionStatus.disconnected;
    link.syncEnabled = true;
    link.lastPong = null;
    link.connectedSince = null;
    link.connectStartedAt = null;
    notifyListeners();
    _scheduleLinkBackoffReconnect(
      link,
      foregroundRecoveryActive: foregroundRecoveryActive,
      reason: 'connection lost',
    );
  }

  void _enterLinkReconnectBackoff(DeviceLink link, {required String reason}) {
    if (link.disposed || _disposed) {
      return;
    }
    final now = DateTime.now();
    final bool foregroundRecoveryActive = _isForegroundRecoveryActive(now: now);
    link.status = foregroundRecoveryActive
        ? ConnectionStatus.connecting
        : ConnectionStatus.disconnected;
    link.syncEnabled = true;
    notifyListeners();
    _scheduleLinkBackoffReconnect(
      link,
      foregroundRecoveryActive: foregroundRecoveryActive,
      reason: reason,
    );
  }

  void _scheduleLinkBackoffReconnect(
    DeviceLink link, {
    required String reason,
    bool? foregroundRecoveryActive,
  }) {
    if (link.disposed || _disposed) {
      return;
    }
    if (!identical(_links[link.deviceKey], link)) {
      return;
    }
    final bool activeRecovery =
        foregroundRecoveryActive ?? _isForegroundRecoveryActive();
    final reconnectDelay = _recoveryPolicy.reconnectDelay(
      reconnectAttempt: link.reconnectAttempt,
      foregroundRecoveryActive: activeRecovery,
    );
    link.reconnectAttempt = activeRecovery ? 0 : link.reconnectAttempt + 1;

    AppLogger.info(
      '计划重连: device=${link.server.name} '
      'delay=${reconnectDelay.inMilliseconds}ms '
      'attempt=${link.reconnectAttempt} reason=$reason '
      'networkKey=${_networkKeyForLog()}',
    );
    link.reconnectTimer?.cancel();
    link.reconnectTimer = Timer(
      reconnectDelay,
      () {
        if (link.disposed || _disposed) {
          return;
        }
        if (!identical(_links[link.deviceKey], link)) {
          return;
        }
        if (link.status == ConnectionStatus.connected) {
          return;
        }
        _beginDeviceRace(link, reason: reason);
      },
    );
  }

  void _ensureHeartbeatTimer() {
    if (_heartbeatTimer != null || _disposed || _paused) {
      return;
    }
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: VoicingProtocol.heartbeatIntervalSec),
      (_) => _checkHeartbeats(),
    );
  }

  void _stopHeartbeatTimer() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  void _checkHeartbeats() {
    if (_disposed || _links.isEmpty) {
      _stopHeartbeatTimer();
      return;
    }
    final now = DateTime.now();
    for (final link in _links.values.toList(growable: false)) {
      if (link.disposed || !link.connected) {
        continue;
      }
      if (_recoveryPolicy.isHeartbeatExpired(
        status: link.status,
        lastPong: link.lastPong,
        now: now,
      )) {
        final elapsed = link.lastPong == null
            ? 0
            : now.difference(link.lastPong!).inSeconds;
        AppLogger.warning(
          '心跳超时 (${elapsed}s)，判定设备 ${link.server.name} 连接死亡',
        );
        _handleDeviceDisconnect(link);
        continue;
      }
      _sendPing(link);
    }
    if (!_links.values.any((link) => !link.disposed && link.connected)) {
      _stopHeartbeatTimer();
    }
  }

  void _sendPing(DeviceLink link) {
    final generation = link.generation;
    unawaited(
      () async {
        try {
          await link.channel?.sink.add(
            json.encode(VoicingProtocol.buildPingMessage()),
          );
        } catch (error, stackTrace) {
          AppLogger.warning(
            'Ping 发送失败: device=${link.server.name}',
            error: error,
            stackTrace: stackTrace,
          );
          if (link.disposed || generation != link.generation) {
            return;
          }
          _handleDeviceDisconnect(link);
        }
      }(),
    );
  }

  // ---------------------------------------------------------------------------
  // 前台恢复
  // ---------------------------------------------------------------------------

  void _beginForegroundRecovery() {
    final now = DateTime.now();
    _foregroundRecoveryUntil = _recoveryPolicy.startForegroundRecovery(now);
    _displayConnectedDuringForegroundRecovery =
        status == ConnectionStatus.connected;
    _foregroundRecoveryTimer?.cancel();
    _foregroundRecoveryTimer = Timer(
      _foregroundRecoveryUntil!.difference(now),
      () {
        if (_displayConnectedDuringForegroundRecovery) {
          _displayConnectedDuringForegroundRecovery = false;
          notifyListeners();
        }
      },
    );
    notifyListeners();
  }

  void _endForegroundRecovery() {
    _foregroundRecoveryUntil = null;
    _foregroundRecoveryTimer?.cancel();
    _foregroundRecoveryTimer = null;
    _displayConnectedDuringForegroundRecovery = false;
  }

  bool _isForegroundRecoveryActive({DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    final active = _recoveryPolicy.isForegroundRecoveryActive(
      recoveryUntil: _foregroundRecoveryUntil,
      now: currentTime,
    );
    if (!active) {
      _foregroundRecoveryUntil = null;
    }
    return active;
  }

  // ---------------------------------------------------------------------------
  // 文本发送（只发往活跃设备）
  // ---------------------------------------------------------------------------

  bool recallLastText() => _delivery?.recall() ?? false;

  Future<void> sendText() async {
    await _delivery?.submit();
  }

  // ---------------------------------------------------------------------------
  // 持久化
  // ---------------------------------------------------------------------------

  Future<bool> _schedulePersistDevices() =>
      _disposed ? Future.value(false) : _devices.persist();

  // ---------------------------------------------------------------------------
  // 辅助
  // ---------------------------------------------------------------------------

  /// 当前网络环境上下文（记录成功历史用）：networkKey 描述手机所在网络。
  SavedAddressNetworkContext _currentNetworkContext() {
    return SavedAddressNetworkContext(
      networkKey: _networkSnapshot.networkKey,
      networkKind: _networkSnapshot.networkKey.isEmpty
          ? 'unknown'
          : _networkSnapshot.primaryKind,
    );
  }

  String _networkKeyForLog() {
    final key = _networkSnapshot.networkKey;
    return key.isEmpty ? 'unknown' : key;
  }

  Duration _attemptTimeout() {
    return _tuning.attemptTimeoutFor(networkKnown: _networkSnapshot.isKnown);
  }

  String _describeRaceFailures(Iterable<RaceFailure> failures) {
    return failures
        .map(
          (failure) => '${failure.candidate.ip}:${failure.reason.name}'
              '/${failure.elapsed.inMilliseconds}ms',
        )
        .join(', ');
  }

  void _stopLinkChannel(DeviceLink link) {
    _delivery?.detach(link);
    link.closeChannel();
  }

  void _disposeLink(DeviceLink link) {
    _delivery?.detach(link);
    link.dispose();
  }

  void _setFallbackDisconnectedState() {
    _syncEnabledFallback = true;
    notifyListeners();
  }

  /// 测试/演示用：只重置内存态，不动已持久化的设备列表。
  void resetStubForDemo() {
    _qrPairingGeneration++;
    _qrRace?.cancel();
    _qrRace = null;
    final links = _devices.takeAll();
    for (final link in links) {
      _disposeLink(link);
    }
    _resetShadowStateForDeviceSwitch();
    _qrScanMode = false;
    _lastQrCorners = null;
    _qrPairingSucceeded = false;
    _qrPairingFailed = false;
    notifyListeners();
  }

  Future<void> _loadAutoEnterPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _autoEnterEnabled = prefs.getBool('auto_enter_enabled') ?? false;
      AppLogger.info('加载自动 Enter 设置: $_autoEnterEnabled');
    } catch (error, stackTrace) {
      AppLogger.warning('加载自动 Enter 设置失败',
          error: error, stackTrace: stackTrace);
    }
  }

  Future<void> toggleAutoEnter() async {
    if (!_ready) await initialize();
    if (_disposed) return;
    _autoEnterEnabled = !_autoEnterEnabled;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('auto_enter_enabled', _autoEnterEnabled);
      AppLogger.info('保存自动 Enter 设置: $_autoEnterEnabled');
    } catch (error, stackTrace) {
      AppLogger.warning('保存自动 Enter 设置失败',
          error: error, stackTrace: stackTrace);
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    // 让在途 QR 配对流程失效：_finishQrPairing 内部有 760/1100/1700ms 的
    // reveal/hold 延时，页面在窗口内销毁时必须在每个 await 后看到 generation
    // 变化/扫码态关闭，否则会在 disposed ChangeNotifier 上 notifyListeners。
    _qrPairingGeneration++;
    _qrScanMode = false;
    _lastQrCorners = null;
    _qrPairingSucceeded = false;
    _qrPairingFailed = false;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _foregroundRecoveryTimer?.cancel();
    _foregroundRecoveryTimer = null;
    _delivery?.dispose();
    _delivery = null;
    final qrRace = _qrRace;
    _qrRace = null;
    qrRace?.cancel();
    final subscription = _networkSubscription;
    _networkSubscription = null;
    if (subscription != null) {
      unawaited(subscription.cancel());
    }
    unawaited(_networkProvider.dispose());
    final links = _devices.takeAll();
    for (final link in links) {
      _disposeLink(link);
    }
    textController.dispose();
    super.dispose();
  }
}
