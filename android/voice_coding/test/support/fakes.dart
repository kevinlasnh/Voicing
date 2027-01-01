import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voicing/connection_tuning.dart';
import 'package:voicing/network_profile.dart';
import 'package:voicing/saved_server.dart';
import 'package:voicing/voicing_websocket.dart';

// ---------------------------------------------------------------------------
// fake 与辅助
// ---------------------------------------------------------------------------

NetworkSnapshot wifiSnapshot({required String ip}) {
  return NetworkSnapshot(
    interfaces: [
      NetworkInterfaceInfo(
        name: 'wlan0',
        ip: ip,
        prefixLength: 24,
        kind: NetworkInterfaceKind.wifi,
      ),
    ],
  );
}

/// 把所有等待压缩到毫秒级，保证整份测试远低于 5 秒。
ConnectionTuning fastTuning() {
  return const ConnectionTuning(
    raceStagger: Duration(milliseconds: 5),
    raceWidth: 3,
    savedRaceCandidateCount: 3,
    knownNetworkAttemptTimeout: Duration(milliseconds: 150),
    unknownNetworkAttemptTimeout: Duration(milliseconds: 150),
    raceBudget: Duration(milliseconds: 400),
    qrResultRevealDelay: Duration(milliseconds: 1),
    qrSuccessHoldDelay: Duration(milliseconds: 1),
    qrFailureHoldDelay: Duration(milliseconds: 1),
  );
}

Future<void> seedSavedServer(SavedServer server) async {
  SharedPreferences.setMockInitialValues({
    SavedServerStore.savedServerKey: jsonEncode(server.toJson()),
  });
}

Future<void> seedPairedDevices(
  List<SavedServer> servers, {
  required String activeDeviceKey,
}) async {
  SharedPreferences.setMockInitialValues({
    SavedServerStore.savedServersKey: jsonEncode({
      'schema_version': SavedServerStore.savedServersSchemaVersion,
      'servers': servers.map((server) => server.toJson()).toList(),
    }),
    SavedServerStore.activeDeviceKey: activeDeviceKey,
  });
}

Future<void> settleUntil(
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  final deadline = clock.now().add(timeout);
  while (!predicate()) {
    if (clock.now().isAfter(deadline)) {
      fail('condition not met before $timeout');
    }
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
  // 再让持久化/notify 的微任务收尾，避免断言读到中间态。
  await Future<void>.delayed(const Duration(milliseconds: 5));
}

class FakeNetworkSnapshotProvider implements NetworkSnapshotProvider {
  FakeNetworkSnapshotProvider(this._current);

  NetworkSnapshot _current;
  bool get hasListener => _changes.hasListener;
  final StreamController<NetworkSnapshot> _changes =
      StreamController<NetworkSnapshot>.broadcast();

  @override
  Future<NetworkSnapshot> snapshot() async => _current;

  @override
  Stream<NetworkSnapshot> get changes => _changes.stream;

  void emit(NetworkSnapshot snapshot) {
    _current = snapshot;
    _changes.add(snapshot);
  }

  @override
  Future<void> dispose() async {
    if (!_changes.isClosed) {
      await _changes.close();
    }
  }
}

class FakeServerBehavior {
  FakeServerBehavior({
    this.deviceId = 'pc-1',
    this.name = 'FakePC',
    this.silent = false,
    this.pongOnly = false,
    this.accept = false,
    this.connectedDelay = Duration.zero,
    this.respondToPing = false,
  });

  // 身份必须按真实 PC 配置；旧夹具让 pc-a、pc-b 都冒充 pc-1，掩盖了错连。
  String deviceId;
  final String name;
  final bool silent;
  final bool pongOnly;
  bool accept;
  final Duration connectedDelay;

  /// 收到 ping 后是否回 pong（QR 扫码探测需要；正式心跳在测试窗口内不会触发）。
  final bool respondToPing;
}

class FakeChannelFactory {
  final Map<String, FakeServerBehavior> behaviors =
      <String, FakeServerBehavior>{};
  final List<FakeVoicingWebSocketChannel> channels =
      <FakeVoicingWebSocketChannel>[];

  VoicingWebSocketChannel call(
    Uri uri, {
    Duration? connectTimeout,
    bool preferNativeWifi = true,
  }) {
    final behavior = behaviors[uri.host] ?? FakeServerBehavior();
    final channel = FakeVoicingWebSocketChannel(uri, behavior);
    channels.add(channel);
    return channel;
  }
}

class FakeVoicingWebSocketChannel implements VoicingWebSocketChannel {
  FakeVoicingWebSocketChannel(this.uri, this._behavior) {
    _controller = StreamController<dynamic>(onListen: _handleListen);
    _sink = FakeVoicingWebSocketSink(this);
  }

  final Uri uri;
  final FakeServerBehavior _behavior;
  late final StreamController<dynamic> _controller;
  late final FakeVoicingWebSocketSink _sink;
  bool closed = false;

  /// 记录本通道收到的客户端消息，多设备路由断言用。
  final List<String> sentMessages = <String>[];

  @override
  Stream<dynamic> get stream => _controller.stream;

  @override
  VoicingWebSocketSink get sink => _sink;

  void _handleListen() {
    scheduleMicrotask(() {
      if (_controller.isClosed) {
        return;
      }
      if (!_behavior.accept) {
        _controller.addError(StateError('fake connection refused'));
        return;
      }
      if (_behavior.silent) return;
      if (_behavior.pongOnly) {
        _emit(jsonEncode({'type': 'pong'}));
        return;
      }
      void emitConnected() {
        _emit(jsonEncode(_connectedMessage()));
      }

      if (_behavior.connectedDelay == Duration.zero) {
        emitConnected();
      } else {
        Timer(_behavior.connectedDelay, emitConnected);
      }
    });
  }

  void _emit(String message) {
    if (!_controller.isClosed) {
      _controller.add(message);
    }
  }

  /// 主动向客户端发送一条 ACK（模拟 PC 端注入完成），用于多设备路由断言。
  void emitAck({bool clearInput = true}) {
    _emit(
      jsonEncode({
        'type': 'ack',
        'clear_input': clearInput,
      }),
    );
  }

  void reply(Map<String, Object?> data) => _emit(jsonEncode(data));

  Map<String, dynamic> sent(int index) =>
      jsonDecode(sentMessages[index]) as Map<String, dynamic>;

  void confirm(int index, {bool applied = true}) {
    final request = sent(index);
    reply({
      'type': 'ack',
      'request_id': request['request_id'],
      'applied': applied,
      'clear_input': applied && request['send_mode'] != 'shadow',
    });
  }

  void handleSent(String message) {
    sentMessages.add(message);
    final decoded = jsonDecode(message);
    if (decoded is Map &&
        decoded['type'] == 'ping' &&
        _behavior.respondToPing) {
      _emit(jsonEncode({'type': 'pong', 'sync_enabled': true}));
    }
  }

  Future<void> closeChannel() async {
    closed = true;
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }

  Map<String, dynamic> _connectedMessage() {
    return {
      'type': 'connected',
      'message': 'ok',
      'sync_enabled': true,
      'computer_name': _behavior.name,
      'device_id': _behavior.deviceId,
      'name': _behavior.name,
      'os': 'linux',
    };
  }
}

class FakeVoicingWebSocketSink implements VoicingWebSocketSink {
  FakeVoicingWebSocketSink(this._channel);

  final FakeVoicingWebSocketChannel _channel;

  @override
  Future<void> add(Object? data) async {
    if (data is String) {
      _channel.handleSent(data);
    }
  }

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    await _channel.closeChannel();
  }
}
