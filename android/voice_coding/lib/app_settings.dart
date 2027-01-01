import 'package:flutter/services.dart';
import 'package:yaml/yaml.dart';

/// 启动时校验一次随包配置，之后以不可变参数传给输入、扫描和日志层。
/// 缺少键时给出完整来源，避免源码与发布包使用不同的隐式默认值。
class AppSettings {
  const AppSettings._({
    required this.shadowQuiet,
    required this.historyLimit,
    required this.receiptTimeout,
    required this.qrKeyboardDelay,
    required this.qrSettle,
    required this.qrIdlePeriod,
    required this.qrLock,
    required this.qrTracking,
    required this.qrMaxTrail,
    required this.qrResultColor,
    required this.qrErrorInterval,
    required this.logLimitBytes,
  });

  static const asset = 'assets/config.yaml';
  final Duration shadowQuiet;
  final int historyLimit;
  final Duration receiptTimeout;
  final Duration qrKeyboardDelay;
  final Duration qrSettle;
  final Duration qrIdlePeriod;
  final Duration qrLock;
  final Duration qrTracking;
  final double qrMaxTrail;
  final Duration qrResultColor;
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
      shadowQuiet: ms('shadow_quiet_ms'),
      historyLimit: positive('history_limit'),
      receiptTimeout: ms('receipt_timeout_ms'),
      qrKeyboardDelay: ms('qr_keyboard_delay_ms'),
      qrSettle: ms('qr_settle_ms'),
      qrIdlePeriod: ms('qr_idle_period_ms'),
      qrLock: ms('qr_lock_ms'),
      qrTracking: ms('qr_tracking_ms'),
      qrMaxTrail: positive('qr_max_trail_dp').toDouble(),
      qrResultColor: ms('qr_result_color_ms'),
      qrErrorInterval: ms('qr_error_interval_ms'),
      logLimitBytes: positive('log_limit_bytes'),
    );
  }

  static AppSettings? _cached;
  static Future<AppSettings> load() async =>
      _cached ??= AppSettings.parse(await rootBundle.loadString(asset));
}
