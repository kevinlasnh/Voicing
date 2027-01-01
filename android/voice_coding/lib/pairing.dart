import 'dart:convert';

import 'saved_server.dart';

/// 只接受 Voicing v1 配对码。界面和后台共用解析器，先核验必要字段再锁定
/// 镜头；无效码不启动网络操作，也不把相机捕捉到的其它二维码写进日志。
class PairingCode {
  const PairingCode._(this.server, this.candidates);

  final SavedServer server;
  final List<String> candidates;

  factory PairingCode.parse(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const FormatException('二维码损坏，请重试');
    }
    if (decoded is! Map<String, dynamic> || decoded['type'] != 'voicing') {
      throw const FormatException('这不是 Voicing 的二维码');
    }
    if (decoded['v'] != 1) {
      throw const FormatException('二维码版本不兼容，请升级应用');
    }
    final ip = SavedServer.readString(decoded['ip']);
    final id = SavedServer.readString(decoded['device_id']);
    final port = SavedServer.readPort(decoded['port']);
    if (id.isEmpty || port == null || !SavedServer.validEndpoint(ip, port)) {
      throw const FormatException('二维码缺少有效的设备标识、IP 或端口');
    }
    // 沿用桌面发送的候选顺序，补回漏列的主地址；候选去重和校验由地址簿统一处理。
    final values = decoded['ips'];
    final candidates = SavedServer.normalizeIpCandidates(
      '',
      [if (values is List) ...values, ip],
    );
    return PairingCode._(
      SavedServer(
        deviceId: id,
        ip: ip,
        ips: candidates,
        port: port,
        name: SavedServer.readString(decoded['name']),
        os: SavedServer.readString(decoded['os']),
        lastConnectedTs: 0,
      ),
      candidates,
    );
  }
}
