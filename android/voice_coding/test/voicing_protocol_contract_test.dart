import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voicing/voicing_protocol.dart';

Map<String, dynamic> loadContract() {
  final contractPath = File(
    '${Directory.current.path}${Platform.pathSeparator}..${Platform.pathSeparator}..${Platform.pathSeparator}protocol${Platform.pathSeparator}voicing_protocol_contract.json',
  );
  return json.decode(contractPath.readAsStringSync()) as Map<String, dynamic>;
}

void main() {
  final contract = loadContract();

  test('ports match contract', () {
    final ports = contract['ports'] as Map<String, dynamic>;
    expect(VoicingProtocol.websocketPort, ports['websocket']);
    expect(VoicingProtocol.udpBroadcastPort, ports['udp_broadcast']);
    expect(VoicingProtocol.defaultServerIp, '192.168.137.1');
  });

  test('udp discovery type matches contract', () {
    final udpDiscovery = contract['udp_discovery'] as Map<String, dynamic>;
    expect(VoicingProtocol.udpDiscoveryType, udpDiscovery['type']);
  });

  test('client message builders match contract', () {
    final messages = contract['messages'] as Map<String, dynamic>;
    final clientMessages = messages['client_to_server'] as Map<String, dynamic>;

    expect(
      VoicingProtocol.clientMessageTypes,
      equals(clientMessages.keys.toSet()),
    );
    expect(
      VoicingProtocol.buildTextMessage('hello').keys.toSet(),
      equals((clientMessages['text'] as List<dynamic>).cast<String>().toSet()),
    );
    expect(
      VoicingProtocol.buildTextMessage('hello')['send_mode'],
      VoicingProtocol.textSendModeSubmit,
    );
    expect(
      VoicingProtocol.buildTextMessage(
        'hello',
        sendMode: VoicingProtocol.textSendModeShadow,
      )['send_mode'],
      VoicingProtocol.textSendModeShadow,
    );
    expect(
      VoicingProtocol.buildPingMessage().keys.toSet(),
      equals((clientMessages['ping'] as List<dynamic>).cast<String>().toSet()),
    );
    expect(
      VoicingProtocol.buildQrScanProbeMessage(),
      {
        'type': VoicingProtocol.typePing,
        'source': VoicingProtocol.qrScanPingSource
      },
    );
  });

  test('回执编号兼容旧版，明确区分 shadow 成功与失败', () {
    final optional = contract['optional_fields'] as Map<String, dynamic>;
    final legacy = VoicingProtocol.buildTextMessage('hello');
    final numbered = VoicingProtocol.buildTextMessage('hello', requestId: 12);
    expect(numbered.keys.toSet().difference(legacy.keys.toSet()),
        (optional['text'] as List).toSet());
    expect(numbered['request_id'], 12);
    expect(contract['text_send_modes'], [
      VoicingProtocol.textSendModeSubmit,
      VoicingProtocol.textSendModeShadow,
      VoicingProtocol.textSendModeCommit,
    ]);
    expect(optional['ack'], ['request_id', 'applied', 'input_error']);
    expect(optional['sync_disabled'], ['request_id']);
    final ack = {'type': 'ack', 'clear_input': false};
    expect(VoicingProtocol.applied(ack, shadow: true), isTrue);
    expect(VoicingProtocol.applied(ack, shadow: false), isFalse);
    expect(
        VoicingProtocol.applied({...ack, 'request_id': 12, 'applied': false},
            shadow: true),
        isFalse);
    expect(
        VoicingProtocol.applied({...ack, 'request_id': 12, 'applied': true},
            shadow: true),
        isTrue);
  });

  test('仅明确失败的编号回执能证明剪贴板在粘贴前不可用', () {
    expect(contract['input_errors'],
        [VoicingProtocol.inputErrorClipboardUnavailable]);
    final failure = {
      'type': 'ack',
      'request_id': 12,
      'applied': false,
      'clear_input': false,
      'input_error': 'clipboard_unavailable',
    };
    expect(VoicingProtocol.clipboardUnavailable(failure), isTrue);
    for (final invalid in [
      {...failure, 'type': 'sync_disabled'},
      {...failure}..remove('request_id'),
      {...failure, 'request_id': '12'},
      {...failure, 'request_id': 0},
      {...failure}..remove('applied'),
      {...failure, 'applied': true},
      {...failure}..remove('clear_input'),
      {...failure, 'clear_input': true},
      {...failure}..remove('input_error'),
      {...failure, 'input_error': 'unknown'},
    ]) {
      expect(VoicingProtocol.clipboardUnavailable(invalid), isFalse);
    }
  });

  test('server message types match contract', () {
    final messages = contract['messages'] as Map<String, dynamic>;
    final serverMessages = messages['server_to_client'] as Map<String, dynamic>;

    expect(
      VoicingProtocol.serverMessageTypes,
      equals(serverMessages.keys.toSet()),
    );
  });

  test('udp discovery parser accepts shared contract shape', () {
    final parsed = VoicingProtocol.parseUdpDiscoveryMessage(
      json.encode({
        'type': VoicingProtocol.udpDiscoveryType,
        'ip': '192.168.137.1',
        'port': VoicingProtocol.websocketPort,
        'name': 'DESKTOP',
        'device_id': 'abc123',
        'os': 'windows',
      }),
    );

    expect(parsed, isNotNull);
    expect(parsed!.ip, '192.168.137.1');
    expect(parsed.port, VoicingProtocol.websocketPort);
    expect(parsed.name, 'DESKTOP');
    expect(parsed.deviceId, 'abc123');
    expect(parsed.os, 'windows');
  });
}
