import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'app_logger.dart';
import 'connection_race.dart';
import 'connection_recovery_policy.dart';
import 'saved_server.dart';
import 'voicing_protocol.dart';
import 'voicing_websocket.dart';

/// 建链工厂（可注入接缝）。
///
/// 默认使用生产实现 [VoicingWebSocketConnector.connect]；单元测试注入 fake
/// channel 即可完全脱离真实 socket。探测与正式连接都走同一条工厂，因此测试
/// 可以用「同一 IP 第 N 次连接返回什么」来驱动完整流程。
typedef VoicingChannelFactory = VoicingWebSocketChannel Function(
  Uri uri, {
  Duration? connectTimeout,
  bool preferNativeWifi,
});

/// 单台设备的运行时连接句柄（2026-11-22 多设备重构）。
///
/// 旧实现把「一台设备」的全部状态（channel/心跳/重连 timer/竞速句柄/
/// generation）摊在 controller 的成员变量里；多设备后每台设备各持一份，
/// 互不干扰。generation 只在本设备内递增，用来丢弃旧 socket / 旧竞速回调。
class DeviceLink {
  DeviceLink({required this.server}) : currentIp = server.ip;

  SavedServer server;

  // 一次配对的内存身份，跨换址和旧记录补齐 device_id 保持不变。不会发给电脑。
  final Object instance = Object();

  /// 最近一次用于建链的候选地址（竞速 winner / 正式连接地址）。
  String currentIp;

  ConnectionStatus status = ConnectionStatus.disconnected;
  bool syncEnabled = true;
  VoicingWebSocketChannel? channel;
  StreamSubscription<dynamic>? subscription;
  int generation = 0;
  int reconnectAttempt = 0;
  Timer? reconnectTimer;
  Timer? handshakeTimer;
  RaceHandle? race;
  DateTime? lastPong;
  DateTime? connectedSince;
  DateTime? connectStartedAt;
  bool disposed = false;

  String get deviceKey => server.deviceKey;
  bool get connected => status == ConnectionStatus.connected;

  /// 先清空句柄再异步回收。正在关闭的旧 socket 绝不能取消下一次建链的超时。
  void closeChannel() {
    handshakeTimer?.cancel();
    handshakeTimer = null;
    final previous = channel;
    final listener = subscription;
    subscription = null;
    channel = null;
    releaseChannel(previous, listener);
  }

  void cancelRace() {
    final previous = race;
    race = null;
    previous?.cancel();
  }

  void dispose() {
    disposed = true;
    generation++;
    reconnectTimer?.cancel();
    reconnectTimer = null;
    cancelRace();
    closeChannel();
  }
}

/// 取消订阅与底层 close 都可能异步失败，不能让前者阻止后者，也不能把旧连接
/// 的清理错误交给新一轮重连处理。探测和正式会话共用同一条释放路径。
void releaseChannel(VoicingWebSocketChannel? channel,
    StreamSubscription<dynamic>? subscription) {
  Future<void> release(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (error, stackTrace) {
      AppLogger.warning('关闭 WebSocket 资源失败',
          error: error, stackTrace: stackTrace);
    }
  }

  if (subscription != null) unawaited(release(subscription.cancel));
  if (channel != null) unawaited(release(channel.sink.close));
}

/// 已配对主机必须返回同一设备 ID。手动地址及旧数据没有 ID，第一次连接
/// 仍可从欢迎帧升级。校验在探测和正式连接各执行一次，覆盖两次拨号间的变化。
bool acceptsWelcome(SavedServer expected, Map<String, dynamic> message) {
  final sync = message['sync_enabled'];
  final id = message['device_id'];
  return message['type'] == VoicingProtocol.typeConnected &&
      (sync == null || sync is bool) &&
      (id == null || id is String) &&
      (!expected.hasDeviceId ||
          SavedServer.readString(id) == expected.deviceId);
}

Uri endpointUri(String ip, int port) => Uri(scheme: 'ws', host: ip, port: port);

/// 只负责一次临时探测；竞速器负责总预算、单路超时和取消。每条 QR 路径
/// 必须先校验 connected，发送扫码 ping 后才接受 pong，普通重连只需欢迎帧。
class ConnectionProbe {
  const ConnectionProbe(this.connect);
  final VoicingChannelFactory connect;

  Future<bool> run({
    required SavedServer server,
    required String ip,
    required Duration timeout,
    required RaceCancellation cancellation,
    required bool qr,
  }) async {
    if (cancellation.isCancelled) return false;
    final result = Completer<bool>();
    void finish(bool success) {
      if (!result.isCompleted) result.complete(success);
    }

    cancellation.whenCancelled(() => finish(false));
    VoicingWebSocketChannel? channel;
    StreamSubscription<dynamic>? listener;
    var awaitingPong = false;
    void fail(Object error, StackTrace stack) {
      if (!result.isCompleted) {
        AppLogger.warning('候选握手失败: ip=$ip qr=$qr',
            error: error, stackTrace: stack);
        finish(false);
      }
    }

    try {
      final socket = channel = connect(endpointUri(ip, server.port),
          connectTimeout: timeout, preferNativeWifi: Platform.isAndroid);
      listener = socket.stream.listen((message) {
        if (result.isCompleted) return;
        try {
          final data = VoicingProtocol.decodeMessage(message);
          if (data == null) return;
          if (data['type'] == VoicingProtocol.typeConnected) {
            if (!acceptsWelcome(server, data)) {
              AppLogger.warning('候选设备身份或欢迎帧不符，跳过 $ip');
              finish(false);
            } else if (!qr) {
              finish(true);
            } else if (!awaitingPong) {
              awaitingPong = true;
              unawaited(socket.sink
                  .add(jsonEncode(VoicingProtocol.buildQrScanProbeMessage()))
                  .catchError(fail));
            }
          } else if (awaitingPong && data['type'] == VoicingProtocol.typePong) {
            finish(true);
          }
        } on FormatException {
          // 不在日志里输出对端发来的内容。
          finish(false);
        }
      }, onError: fail, onDone: () => finish(false));
      return await result.future;
    } catch (error, stack) {
      fail(error, stack);
      return false;
    } finally {
      releaseChannel(channel, listener);
    }
  }
}
