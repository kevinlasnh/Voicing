import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

abstract class VoicingWebSocketSink {
  Future<void> add(Object? data);

  Future<void> close([int? closeCode, String? closeReason]);
}

abstract class VoicingWebSocketChannel {
  Stream<dynamic> get stream;

  VoicingWebSocketSink get sink;
}

class VoicingWebSocketConnector {
  static VoicingWebSocketChannel connect(
    Uri uri, {
    Duration? connectTimeout,
    bool preferNativeWifi = true,
  }) {
    if (preferNativeWifi && Platform.isAndroid) {
      return NativeWifiWebSocketChannel.connect(
        uri,
        connectTimeout: connectTimeout,
      );
    }

    return DartIoWebSocketChannel.connect(
      uri,
      connectTimeout: connectTimeout,
    );
  }
}

class DartIoWebSocketChannel implements VoicingWebSocketChannel {
  DartIoWebSocketChannel._(this._delegate)
      : sink = _DartIoWebSocketSink(_delegate.sink);

  factory DartIoWebSocketChannel.connect(
    Uri uri, {
    Duration? connectTimeout,
  }) {
    return DartIoWebSocketChannel._(
      IOWebSocketChannel.connect(uri, connectTimeout: connectTimeout),
    );
  }

  final WebSocketChannel _delegate;

  @override
  Stream<dynamic> get stream => _delegate.stream;

  @override
  final VoicingWebSocketSink sink;
}

class _DartIoWebSocketSink implements VoicingWebSocketSink {
  const _DartIoWebSocketSink(this._delegate);

  final WebSocketSink _delegate;

  @override
  Future<void> add(Object? data) async {
    _delegate.add(data);
  }

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    await _delegate.close(closeCode, closeReason);
  }
}

class NativeWifiWebSocketChannel
    implements VoicingWebSocketChannel, VoicingWebSocketSink {
  static const _methods = MethodChannel('voicing/network');
  static const _events = EventChannel('voicing/network_events');
  static int _nextId = 1;
  static final _channels = <int, NativeWifiWebSocketChannel>{};
  static StreamSubscription<dynamic>? _subscription;

  NativeWifiWebSocketChannel._(this._id);

  factory NativeWifiWebSocketChannel.connect(
    Uri uri, {
    Duration? connectTimeout,
  }) {
    _subscription ??= _events.receiveBroadcastStream().listen(
      _dispatch,
      onError: _failAll,
      onDone: () {
        _subscription = null;
        _failAll(StateError('原生连接事件通道已关闭'), StackTrace.current);
      },
    );
    // 先登记再调用原生方法，即便 connected 早于方法返回也不会漏掉。
    // 每一代 ID 只用一次，关闭后迟到的帧直接丢弃，不再全局缓存。
    while (_channels.containsKey(_nextId)) {
      _nextId++;
    }
    final link = NativeWifiWebSocketChannel._(_nextId++);
    _channels[link._id] = link;
    link._ready = link._connect(uri, connectTimeout);
    return link;
  }

  int _id;
  final _stream = StreamController<dynamic>();
  late final Future<int?> _ready;
  Future<void>? _closing;

  @override
  Stream<dynamic> get stream => _stream.stream;
  @override
  VoicingWebSocketSink get sink => this;

  Future<int?> _connect(Uri uri, Duration? timeout) async {
    try {
      final assigned =
          await _methods.invokeMethod<int>('connectWifiWebSocket', {
        'id': _id,
        'url': uri.toString(),
        'timeoutMs': timeout?.inMilliseconds ?? 8000,
      });
      if (assigned == null ||
          (assigned != _id && _channels.containsKey(assigned))) {
        throw StateError('原生 WebSocket 返回了无效的连接编号');
      }
      // 兼容旧桥自行分配 ID。用户在等待期间关闭时只负责通知原生释放，
      // 不把已结束的流重新插回路由表。
      if (assigned != _id && !_stream.isClosed) {
        _channels.remove(_id);
        _channels[_id = assigned] = this;
      }
      return assigned;
    } catch (error, stack) {
      // 连接错误只交给订阅者一次。若尚未调用 send/close，额外抛出同一
      // Future 的错误会成为未捕获异常，反而中断正在并发的其它候选。
      _finish(error, stack);
      return null;
    }
  }

  static void _dispatch(dynamic event) {
    if (event is! Map) return;
    final channel = _channels[event['id']];
    if (channel == null) return;
    switch (event['event']) {
      case 'message':
        channel._stream.add(event['data']);
      case 'failure':
        channel._finish(PlatformException(
          code: 'native_websocket_failure',
          message: event['message']?.toString(),
        ));
      case 'closed':
        channel._finish();
    }
  }

  static void _failAll(Object error, StackTrace stack) {
    for (final link in _channels.values.toList()) {
      link._finish(error, stack);
      unawaited(link._release(1001, ''));
    }
  }

  void _finish([Object? error, StackTrace? stack]) {
    if (_stream.isClosed) return;
    if (identical(_channels[_id], this)) _channels.remove(_id);
    if (error != null) _stream.addError(error, stack);
    unawaited(_stream.close());
  }

  @override
  Future<void> add(Object? data) async {
    final id = await _ready;
    if (id == null || _stream.isClosed) throw StateError('连接已结束');
    final sent = await _methods.invokeMethod<bool>('sendWebSocketMessage', {
      'id': id,
      'message': data?.toString() ?? '',
    });
    if (sent != true) {
      throw PlatformException(
        code: 'native_websocket_send_failed',
        message: 'Native WebSocket refused the message',
      );
    }
  }

  @override
  Future<void> close([int? closeCode, String? closeReason]) {
    if (_stream.isClosed) return _closing ?? Future.value();
    _finish();
    return _closing = _release(closeCode ?? 1000, closeReason ?? '');
  }

  Future<void> _release(int code, String reason) async {
    final id = await _ready;
    if (id == null) return;
    try {
      await _methods.invokeMethod<void>('closeWebSocket', {
        'id': id,
        'code': code,
        'reason': reason,
      });
    } on PlatformException {
      // 原生侧可能已由远端关闭，Dart 流和路由均已清理。
    } on MissingPluginException {
      // Activity 已销毁；原生资源随宿主释放。
    }
  }
}
