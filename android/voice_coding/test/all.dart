import 'package:flutter_test/flutter_test.dart';

import 'auto_scroll_text_test.dart' as auto_scroll_text;
import 'connection_race_test.dart' as connection_race;
import 'connection_recovery_policy_test.dart' as connection_recovery_policy;
import 'device_link_test.dart' as device_link;
import 'device_name_test.dart' as device_name;
import 'main_page_test.dart' as main_page;
import 'menu_cell_test.dart' as menu_cell;
import 'qr_scanner_test.dart' as qr_scanner;
import 'saved_server_test.dart' as saved_server;
import 'server_address_book_test.dart' as server_address_book;
import 'text_delivery_test.dart' as text_delivery;
import 'theme_contrast_test.dart' as theme_contrast;
import 'voicing_connection_controller_test.dart'
    as voicing_connection_controller;
import 'voicing_protocol_contract_test.dart' as voicing_protocol_contract;
import 'voicing_websocket_test.dart' as voicing_websocket;

/// 本地将完整回归集放在同一个 Flutter 测试进程，避免每个文件单独启动引擎。
/// 文件名不以 _test.dart 结尾，CI 默认发现每份原始用例时不会重复执行。
void main() {
  group('auto_scroll_text', auto_scroll_text.main);
  group('connection_race', connection_race.main);
  group('connection_recovery_policy', connection_recovery_policy.main);
  group('device_link', device_link.main);
  group('device_name', device_name.main);
  group('main_page', main_page.main);
  group('menu_cell', menu_cell.main);
  group('qr_scanner', qr_scanner.main);
  group('saved_server', saved_server.main);
  group('server_address_book', server_address_book.main);
  group('text_delivery', text_delivery.main);
  group('theme_contrast', theme_contrast.main);
  group('voicing_connection_controller', voicing_connection_controller.main);
  group('voicing_protocol_contract', voicing_protocol_contract.main);
  group('voicing_websocket', voicing_websocket.main);
}
