import 'dart:convert';

class VoicingProtocol {
  static const String defaultServerIp = '192.168.137.1';
  static const int websocketPort = 9527;
  static const int udpBroadcastPort = 9530;
  static const int heartbeatIntervalSec = 15;
  static const int heartbeatTimeoutSec = 30;
  static const int connectTimeoutSec = 8;
  static const int maxReconnectDelaySec = 30;
  static const int udpReconnectCooldownMs = 3000;

  static const String udpDiscoveryType = 'voice_coding_server';

  static const String typeText = 'text';
  static const String typePing = 'ping';
  static const String typeConnected = 'connected';
  static const String typeAck = 'ack';
  static const String typePong = 'pong';
  static const String typeSyncState = 'sync_state';
  static const String typeSyncDisabled = 'sync_disabled';
  static const String qrScanPingSource = 'qr_scan';
  static const String textSendModeSubmit = 'submit';
  static const String textSendModeShadow = 'shadow';
  static const String textSendModeCommit = 'commit';
  static const String inputErrorClipboardUnavailable = 'clipboard_unavailable';

  static const Set<String> clientMessageTypes = {
    typeText,
    typePing,
  };

  static const Set<String> serverMessageTypes = {
    typeConnected,
    typeAck,
    typePong,
    typeSyncState,
    typeSyncDisabled,
  };

  static Map<String, dynamic> buildTextMessage(
    String content, {
    bool autoEnter = false,
    String sendMode = textSendModeSubmit,
    int? requestId,
  }) {
    return {
      // 请求编号仅在当前 WebSocket 内有意义，老桌面端会忽略这个可选字段。
      if (requestId != null) 'request_id': requestId,
      'type': typeText,
      'content': content,
      'auto_enter': autoEnter,
      'send_mode': sendMode,
    };
  }

  /// 老版桌面仅有 clear_input，shadow 成功时同样为 false。
  /// 只有明确的布尔字段才能清框，拒绝残缺或形状错误的消息。
  static bool applied(Map<String, dynamic> reply, {required bool shadow}) {
    if (reply['type'] != typeAck || reply['clear_input'] is! bool) {
      return false;
    }
    if (reply.containsKey('applied')) return reply['applied'] == true;
    return !reply.containsKey('request_id') &&
        (shadow || reply['clear_input'] == true);
  }

  /// 失败原因只属于明确拒绝的编号回执。旧端 shadow 成功也不清框，
  /// 不能仅凭 clear_input 为 false 就推断桌面没有发出粘贴快捷键。
  static bool rejected(Map<String, dynamic> reply) {
    final id = reply['request_id'];
    return reply['type'] == typeAck &&
        id is int &&
        id > 0 &&
        reply['applied'] == false &&
        reply['clear_input'] == false;
  }

  static bool clipboardUnavailable(Map<String, dynamic> reply) =>
      rejected(reply) && reply['input_error'] == inputErrorClipboardUnavailable;

  static Map<String, dynamic> buildPingMessage() {
    return {'type': typePing};
  }

  static Map<String, dynamic> buildQrScanProbeMessage() {
    return {
      'type': typePing,
      'source': qrScanPingSource,
    };
  }

  static Map<String, dynamic>? decodeMessage(dynamic message) {
    if (message is! String) {
      return null;
    }

    final decoded = json.decode(message);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  static UdpDiscoveryAnnouncement? parseUdpDiscoveryMessage(String message) {
    final decoded = json.decode(message);
    if (decoded is! Map<String, dynamic>) {
      return null;
    }

    if (decoded['type'] != udpDiscoveryType) {
      return null;
    }

    final ip = decoded['ip'];
    final port = decoded['port'];
    final name = decoded['name'];
    if (ip is! String || port is! int || name is! String) {
      return null;
    }

    return UdpDiscoveryAnnouncement(
      ip: ip,
      port: port,
      name: name,
      deviceId: decoded['device_id'] is String
          ? (decoded['device_id'] as String).trim()
          : '',
      os: decoded['os'] is String ? (decoded['os'] as String).trim() : '',
    );
  }
}

class UdpDiscoveryAnnouncement {
  const UdpDiscoveryAnnouncement({
    required this.ip,
    required this.port,
    required this.name,
    this.deviceId = '',
    this.os = '',
  });

  final String ip;
  final int port;
  final String name;
  final String deviceId;
  final String os;
}
