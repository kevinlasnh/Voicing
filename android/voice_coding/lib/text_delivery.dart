import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'app_logger.dart';
import 'app_settings.dart';
import 'device_link.dart';
import 'voicing_protocol.dart';
import 'voicing_websocket.dart';

/// 一次写入对应一份不可变草稿快照。区分发送目标切换和文本编辑，防止
/// A→B→A 或把内容改掉再改回来时，旧回执误清本轮输入。
class _Receipt {
  _Receipt(this.route, this.revision, this.draft, this.mode, this.sentLength);
  final int route;
  final int revision;
  final String draft;
  final String mode;
  // shadow 的 draft 是整份草稿，实际写入的只是尾段。失败后用发送时的
  // 长度找回已确认前缀，不能拿输入法此刻正在修订的新文本计算。
  final int sentLength;
  late final Timer timeout;
  bool get shadow => mode == VoicingProtocol.textSendModeShadow;
}

/// 输入框只认一个当前目标；确认队列按实际 socket 隔离。传输层 send 成功
/// 仅表示消息已入队，只有桌面确认注入成功才能清稿或自动回车。
class TextDelivery {
  TextDelivery({
    required this.editor,
    required this.settings,
    required this.active,
    required this.autoEnter,
    required this.onDisconnect,
    required this.onFeedback,
  }) : _lastValue = editor.value {
    editor.addListener(_onEdit);
  }

  final TextEditingController editor;
  final AppSettings settings;
  final DeviceLink? Function() active;
  final bool Function() autoEnter;
  final void Function(DeviceLink, int) onDisconnect;
  final ValueChanged<String?> onFeedback;

  final _pending = <VoicingWebSocketChannel, Map<int, _Receipt>>{};
  final _history = <String>[];
  int? _recallIndex;
  String lastSentText = '';
  int _nextId = 0;
  int _revision = 0;
  int _route = 0;
  TextEditingValue _lastValue;
  String _shadow = '';
  ({String draft, bool canReplace})? _failedShadow;
  Timer? _quiet;
  bool _finalizeRequested = false;
  bool _disposed = false;

  DeviceLink? get _ready {
    final link = active();
    if (_disposed ||
        link == null ||
        link.disposed ||
        !link.connected ||
        !link.syncEnabled ||
        link.channel == null) {
      return null;
    }
    return link;
  }

  Iterable<_Receipt> _current(DeviceLink link) =>
      _pending[link.channel]?.values.where((r) => r.route == _route) ??
      const <_Receipt>[];

  bool _composing(TextEditingValue value) =>
      value.composing.isValid && !value.composing.isCollapsed;

  void _onEdit() {
    final previous = _lastValue;
    final value = _lastValue = editor.value;
    if (previous.text == value.text &&
        _composing(previous) == _composing(value)) {
      return;
    }
    _revision++;
    _cancelFinalize();
    onFeedback(null);
    if (value.text.isEmpty) {
      // 主动清空输入框是新一轮编辑的边界。保留旧队列用于匹配无编号
      // 回执，但上一句迟来的失败不能取消下一句话的自动回车或清稿。
      _resetRoute();
      return;
    }
    // 语音输入法可能在上次异步 send 完成之前再次结束 composing。
    // 前缀在发起写入时就预占，绝不按过时的长度拆分 emoji 或重复粘贴。
    final link = _ready;
    if (link == null || !_composing(previous) || _composing(value)) return;
    final failed = _failedShadow;
    if (failed != null) {
      // 仅整句替换才是新一轮语音。原句或它的续写可能已经执行过 Ctrl+V，
      // 多段中间失败也无法知道后续哪些字已落地，均保留草稿等待手动提交。
      if (!failed.canReplace ||
          previous.composing.start != 0 ||
          previous.composing.end != previous.text.length ||
          value.text.startsWith(failed.draft) ||
          failed.draft.startsWith(value.text)) {
        return;
      }
      _failedShadow = null;
    }
    if (!value.text.startsWith(_shadow)) {
      // 电脑已有部分内容，协议没有编辑/回删指令。保留修订稿，由用户明确提交。
      onFeedback('已修改发送过的内容，请核对电脑后手动发送');
      return;
    }
    if (value.text.trim().isEmpty) return;
    final increment = value.text.substring(_shadow.length);
    _shadow = value.text;
    if (increment.isNotEmpty) {
      unawaited(_write(link, increment, VoicingProtocol.textSendModeShadow));
    }
    _quiet = Timer(settings.shadowQuiet, () {
      _finalizeRequested = true;
      unawaited(_finalize());
    });
  }

  Future<void> submit() async {
    final link = _ready;
    final draft = editor.text;
    if (draft.trim().isEmpty || link == null) return;
    if (_current(link).any((r) => !r.shadow && r.revision == _revision)) return;
    _cancelFinalize();
    onFeedback(null);
    _failedShadow = null;
    if (_shadow.isNotEmpty && draft.startsWith(_shadow)) {
      // 用户手动发送时语音前缀可能已粘贴；只补尚未发送的尾部。
      final suffix = draft.substring(_shadow.length);
      _shadow = draft;
      _finalizeRequested = true;
      if (suffix.isNotEmpty) {
        await _write(link, suffix, VoicingProtocol.textSendModeShadow);
      }
      return _finalize();
    }
    await _write(link, draft.trim(), VoicingProtocol.textSendModeSubmit,
        enter: autoEnter());
  }

  Future<void> _finalize() async {
    final link = _ready;
    if (!_finalizeRequested ||
        link == null ||
        _shadow.isEmpty ||
        _shadow != editor.text ||
        _composing(editor.value) ||
        _current(link).any((r) => r.shadow)) {
      return;
    }
    _cancelFinalize();
    if (autoEnter()) {
      await _write(link, '', VoicingProtocol.textSendModeCommit, enter: true);
    } else {
      _remember(_shadow);
      editor.clear();
    }
  }

  Future<void> _write(DeviceLink link, String text, String mode,
      {bool enter = false}) async {
    final channel = link.channel!;
    final generation = link.generation;
    final id = ++_nextId;
    final receipt = _Receipt(_route, _revision, editor.text, mode, text.length);
    final queue = _pending.putIfAbsent(channel, () => {});
    queue[id] = receipt;
    // 不自动重放未确认的文字。超时关闭这一代连接，同时终止旧端的 FIFO
    // 匹配，避免下一句话的 ACK 被误配给超时请求。
    receipt.timeout = Timer(settings.receiptTimeout, () {
      if (queue[id] != receipt || _disposed) return;
      AppLogger.warning('输入确认超时: mode=$mode id=$id');
      onDisconnect(link, generation);
    });
    try {
      await channel.sink.add(jsonEncode(VoicingProtocol.buildTextMessage(
        text,
        sendMode: mode,
        autoEnter: enter,
        requestId: id,
      )));
    } catch (error, stack) {
      if (_disposed || queue[id] != receipt) return;
      AppLogger.warning('输入发送失败: mode=$mode id=$id',
          error: error, stackTrace: stack);
      onDisconnect(link, generation);
    }
  }

  void acknowledge(DeviceLink link, Map<String, dynamic> message) {
    final channel = link.channel;
    final queue = _pending[channel];
    if (queue == null || queue.isEmpty) return;
    final requestId = message['request_id'];
    // 旧桌面逐条处理帧，回执遵循 socket 内发送顺序；有编号时禁止降级
    // 匹配。未知、重复、已失效的 ACK 均不能改动当前输入。
    if (message.containsKey('request_id') && requestId is! int) return;
    // 携带错误码的残缺回执不能消耗旧版 FIFO 队首，更不能误判为 shadow 成功。
    final rejected = VoicingProtocol.rejected(message);
    if (message.containsKey('input_error') && !rejected) return;
    final receipt = queue.remove(requestId ?? queue.keys.first);
    if (receipt == null) return;
    receipt.timeout.cancel();
    if (queue.isEmpty) _pending.remove(channel);
    if (receipt.route != _route || !identical(link, active())) return;
    if (!VoicingProtocol.applied(message, shadow: receipt.shadow)) {
      // 旧的手动发送或回车失败不应打断正在编辑、已经发出的下一句。
      // 同一轮语音的多段文字仍需一起收尾，任一段失败都不要补回车。
      final currentDraft =
          receipt.revision == _revision && receipt.draft == editor.text;
      if (!currentDraft &&
          (!receipt.shadow ||
              _current(link).any((r) =>
                  r.mode == VoicingProtocol.textSendModeSubmit &&
                  r.revision == _revision))) {
        return;
      }
      // 回车请求不访问剪贴板。仅针对已知原因给出保留设备名的恢复建议，
      // 其余失败沿用原先的草稿与连接状态，不用笼统警告盖住发送目标。
      final clipboardError =
          receipt.mode != VoicingProtocol.textSendModeCommit &&
              VoicingProtocol.clipboardUnavailable(message);
      AppLogger.warning('桌面输入未完成: mode=${receipt.mode} id=$requestId '
          'clipboardUnavailable=$clipboardError');
      final failedTail = receipt.shadow &&
          rejected &&
          _shadow == receipt.draft &&
          _current(link).isEmpty;
      _resetRoute();
      if (receipt.shadow) {
        if (failedTail) {
          // 新句可能只剩清除下划线这一次通知。保留真实预编辑状态，不让
          // 旧失败抹掉这次转换。若是多段，只保留已经确认的前缀。
          _lastValue = editor.value;
          _shadow = receipt.draft
              .substring(0, receipt.draft.length - receipt.sentLength);
        }
        // 仅明确在粘贴前终止的最后一段可以等下次定稿再补尾。回执本身
        // 不触发重发，另有分段在途时仍须用户核对，避免重复或乱序。
        if (!failedTail || !clipboardError) {
          _failedShadow =
              (draft: receipt.draft, canReplace: failedTail && _shadow.isEmpty);
        }
      }
      if (currentDraft && clipboardError) {
        onFeedback('${link.server.displayName} 剪贴板无响应，请在电脑复制文字后重发');
      }
      return;
    }
    if (receipt.shadow) {
      unawaited(_finalize());
      return;
    }
    _remember(receipt.draft);
    if (message['clear_input'] == true &&
        receipt.revision == _revision &&
        receipt.draft == editor.text &&
        !_composing(editor.value)) {
      editor.clear();
    }
  }

  void _remember(String draft) {
    lastSentText = draft.trim();
    _history.add(lastSentText);
    if (_history.length > settings.historyLimit) _history.removeAt(0);
    _recallIndex = null;
  }

  bool recall() {
    if (_history.isEmpty) return false;
    _resetRoute();
    final index = _recallIndex ?? _history.length;
    _recallIndex = index > 0 ? index - 1 : 0;
    final text = _history[_recallIndex!];
    // 单次替换文本与光标，撤回本身不能触发一次 composing 结束自动发送。
    _lastValue = TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
    editor.value = _lastValue;
    onFeedback(null);
    return true;
  }

  void _cancelFinalize() {
    _quiet?.cancel();
    _quiet = null;
    _finalizeRequested = false;
  }

  void _resetRoute() {
    _route++;
    _cancelFinalize();
    _shadow = '';
    _failedShadow = null;
    _lastValue = editor.value.copyWith(composing: TextRange.empty);
  }

  void switchTarget() {
    _resetRoute();
    lastSentText = '';
    onFeedback(null);
  }

  void pause(DeviceLink link) {
    if (!identical(link, active())) return;
    // 暂停、断线和重连由连接状态栏统一呈现，不让旧提示遮住恢复后的发送目标。
    _resetRoute();
    onFeedback(null);
  }

  void detach(DeviceLink link) {
    if (_disposed || link.channel == null) return;
    pause(link);
    final queue = _pending.remove(link.channel);
    if (queue != null) {
      for (final entry in queue.values) {
        entry.timeout.cancel();
      }
      queue.clear();
    }
  }

  void dispose() {
    _disposed = true;
    editor.removeListener(_onEdit);
    _cancelFinalize();
    for (final queue in _pending.values) {
      for (final entry in queue.values) {
        entry.timeout.cancel();
      }
    }
    _pending.clear();
  }
}
