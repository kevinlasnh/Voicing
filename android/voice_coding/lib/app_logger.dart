import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

class AppLogger {
  static const String _name = 'voicing';
  static int _limit = 0;
  static Future<void> _writes = Future<void>.value();

  /// Android 缓存目录由系统按应用隔离。日志串行追加、轮换一份旧档；
  /// 只写事件分类和异常类型，避免网络画像、设备名、原始报文或输入内容落盘。
  static void configure(int limitBytes) {
    if (Platform.isAndroid) _limit = limitBytes;
  }

  static void _record(String severity, String message, [Object? error]) {
    if (_limit <= 0) return;
    final event = message.split(RegExp(r'[:：\s(（]')).first;
    final kind = error == null ? '' : ' ${error.runtimeType}';
    final bytes = utf8
        .encode('${DateTime.now().toIso8601String()} $severity $event$kind\n');
    _writes = _writes.then((_) async {
      if (_limit <= 0 || bytes.length > _limit) return;
      final file = File('${Directory.systemTemp.path}/voicing.log');
      if (await file.exists() && await file.length() + bytes.length > _limit) {
        await file.rename('${Directory.systemTemp.path}/voicing.previous.log');
      }
      await file.writeAsBytes(bytes, mode: FileMode.append);
    }).catchError((Object e) {
      // 磁盘不足等错误不能阻断配对或输入，也不能递归写日志。
      _limit = 0;
      developer.log('日志文件暂不可用', name: _name, error: e);
    });
  }

  static void info(String message) {
    _record('INFO', message);
    developer.log(message, name: _name, level: 800);
  }

  static void warning(String message, {Object? error, StackTrace? stackTrace}) {
    _record('WARN', message, error);
    developer.log(
      message,
      name: _name,
      level: 900,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void error(String message, {Object? error, StackTrace? stackTrace}) {
    _record('ERROR', message, error);
    developer.log(
      message,
      name: _name,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
