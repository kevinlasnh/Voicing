import 'package:flutter/services.dart';
import 'package:yaml/yaml.dart';

/// 启动时校验一次随包配置，之后以不可变参数传给输入、扫描和日志层。
/// 缺少键时给出完整来源，避免源码与发布包使用不同的隐式默认值。
class AppSettings {
  const AppSettings._(
      this.shadowQuiet,
      this.historyLimit,
      this.receiptTimeout,
      this.qrKeyboardDelay,
      this.qrSettle,
      this.qrErrorInterval,
      this.logLimitBytes);

  static const asset = 'assets/config.yaml';
  final Duration shadowQuiet;
  final int historyLimit;
  final Duration receiptTimeout;
  final Duration qrKeyboardDelay;
  final Duration qrSettle;
  final Duration qrErrorInterval;
  final int logLimitBytes;

  factory AppSettings.parse(String raw) {
    final values = loadYaml(raw, sourceUrl: Uri.parse(asset));
    int positive(String key) {
      final value = values is YamlMap ? values[key] : null;
      if (value is! int || value <= 0) {
        throw FormatException('$asset 中的 $key 必须为正整数');
      }
      return value;
    }

    Duration ms(String key) => Duration(milliseconds: positive(key));
    return AppSettings._(
      ms('shadow_quiet_ms'),
      positive('history_limit'),
      ms('receipt_timeout_ms'),
      ms('qr_keyboard_delay_ms'),
      ms('qr_settle_ms'),
      ms('qr_error_interval_ms'),
      positive('log_limit_bytes'),
    );
  }

  static AppSettings? _cached;
  static Future<AppSettings> load() async =>
      _cached ??= AppSettings.parse(await rootBundle.loadString(asset));
}
