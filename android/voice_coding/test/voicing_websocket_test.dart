import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicing/voicing_websocket.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('voicing/network');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('native wifi sink close ignores id resolution failures', () async {
    final calls = <MethodCall>[];

    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'connectWifiWebSocket') {
        throw PlatformException(
          code: 'connect_failed',
          message: 'cannot connect',
        );
      }
      return null;
    });

    final sink = NativeWifiWebSocketChannel.connect(
      Uri.parse('ws://192.168.1.2:9527'),
    ).sink;

    await sink.close();

    expect(calls.map((call) => call.method), ['connectWifiWebSocket']);
  });

  test('native wifi sink close forwards native id when available', () async {
    final calls = <MethodCall>[];

    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'connectWifiWebSocket') {
        return 7;
      }
      return null;
    });

    final sink = NativeWifiWebSocketChannel.connect(
      Uri.parse('ws://192.168.1.2:9527'),
    ).sink;

    await sink.close(1001, 'switching');

    expect(calls.map((call) => call.method), [
      'connectWifiWebSocket',
      'closeWebSocket',
    ]);
    expect(calls.last.arguments, {
      'id': 7,
      'code': 1001,
      'reason': 'switching',
    });
  });

  test('原生连接失败只通知流一次，不依赖调用方提前 await sink.close', () async {
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'offline');
    });
    final link =
        NativeWifiWebSocketChannel.connect(Uri.parse('ws://192.0.2.1:9527'));
    await expectLater(link.stream,
        emitsInOrder([emitsError(isA<PlatformException>()), emitsDone]));
    await expectLater(link.sink.add('stale'), throwsStateError);
  });

  test('主动关闭能自行结束事件流，重复 close 不重复调用原生方法', () async {
    var closes = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'connectWifiWebSocket') return call.arguments['id'];
      if (call.method == 'closeWebSocket') closes++;
      return null;
    });
    final link =
        NativeWifiWebSocketChannel.connect(Uri.parse('ws://192.0.2.1:9527'));
    final done = expectLater(link.stream, emitsDone);
    await Future.wait([link.sink.close(), link.sink.close()]);
    await done;
    expect(closes, 1);
    await expectLater(link.sink.add('late'), throwsStateError);
  });
}
