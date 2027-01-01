import 'dart:async';
import 'dart:collection';

import 'app_logger.dart';
import 'connection_recovery_policy.dart';
import 'device_link.dart';
import 'saved_server.dart';

/// 单台已配对设备的只读 UI 状态（2026-11-22 多设备新增）。
///
/// 「设备选择」子菜单直接消费这个列表：每台设备带自己的连接状态、同步状态，
/// 以及它是否是当前发送目标（[isActive]）。
class PairedDeviceState {
  const PairedDeviceState({
    required this.server,
    required this.status,
    required this.isActive,
    required this.instance,
    required this.syncEnabled,
  });

  final SavedServer server;
  final ConnectionStatus status;
  final bool isActive;
  final Object instance;
  final bool syncEnabled;

  String get deviceKey => server.deviceKey;
  String get displayName => server.displayName;
  bool get connected => status == ConnectionStatus.connected;
}

/// 记录配对顺序、原名与本地备注以及当前目标。连接协调器只在身份变化时
/// 切换路由，地址和名称变化均不需要拆掉其它已经在线的设备。
class DeviceDirectory {
  DeviceDirectory(this._store);

  final SavedServerStore _store;
  final _links = <String, DeviceLink>{};
  late final links = UnmodifiableMapView(_links);
  String? activeKey;
  int _epoch = 0;
  bool _writing = false;
  PairedDevicesSnapshot? _next;
  Completer<bool>? _waiting;

  DeviceLink? get activeLink {
    final key = activeKey;
    if (key == null) {
      return null;
    }
    final link = _links[key];
    if (link == null || link.disposed) {
      return null;
    }
    return link;
  }

  /// 已配对设备列表（配对顺序稳定；含各自连接状态与当前活跃标记）。
  List<PairedDeviceState> get pairedDevices {
    return _links.values
        .map(
          (link) => PairedDeviceState(
            server: link.server,
            instance: link.instance,
            status: link.status,
            isActive: link.deviceKey == activeKey,
            syncEnabled: link.syncEnabled,
          ),
        )
        .toList(growable: false);
  }

  /// 查找本次待并入设备对应的已有链接（deviceKey 命中优先，其次旧数据升级）。
  ///
  /// 旧版手动 IP 记录的 deviceKey 是 `legacy:ip:port`，扫码/正式 connected 后
  /// 才能拿到 PC 的 `device_id`。这里额外按候选地址重叠匹配，避免同一台 PC
  /// 在 key 升级时被当成新设备重复加进列表。
  DeviceLink? findExisting(SavedServer incoming) {
    final direct = _links[incoming.deviceKey];
    if (direct != null) {
      return direct;
    }
    for (final link in _links.values) {
      if (link.disposed) {
        continue;
      }
      final existing = link.server;
      if (incoming.hasDeviceId && existing.deviceId == incoming.deviceId) {
        return link;
      }
      if (incoming.hasDeviceId &&
          !existing.hasDeviceId &&
          existing.port == incoming.port &&
          existing.candidateIps.any(incoming.candidateIps.contains)) {
        return link;
      }
    }
    return null;
  }

  String? keyByAddress(String ip, int port) {
    for (final entry in _links.entries) {
      if (entry.value.server.port == port &&
          entry.value.server.candidateIps.contains(ip)) {
        return entry.key;
      }
    }
    return null;
  }

  /// 弹窗打开后，设备可能刚完成旧版身份升级，也可能已被删除并重新添加。
  /// 只把操作应用到打开时的那条配对，不按名称或复用的 IP 猜测。
  String? resolveDevice(PairedDeviceState snapshot) {
    for (final link in _links.values) {
      if (!link.disposed && identical(link.instance, snapshot.instance)) {
        return link.deviceKey;
      }
    }
    return null;
  }

  void add(DeviceLink link) {
    _links[link.deviceKey] = link;
  }

  /// 手动地址首次握手可能补齐 PC 的持久身份。替换键时保留原始顺序，
  /// 如已存在相同电脑，返回保留的链接，由协调器回收重复连接。
  DeviceLink rekey(DeviceLink link, String oldKey) {
    final newKey = link.deviceKey;
    if (newKey == oldKey) return link;
    if (activeKey == oldKey) activeKey = newKey;
    final existing = _links[newKey];
    if (existing != null && !identical(existing, link)) {
      existing.server = existing.server.mergeAddressHistoryFrom(link.server);
      _links.remove(oldKey);
      return existing;
    }
    final ordered = _links.values.toList(growable: false);
    _links.clear();
    for (final entry in ordered) {
      add(entry);
    }
    return link;
  }

  DeviceLink? remove(String key) {
    final removed = _links.remove(key);
    if (activeKey == key) activeKey = _firstFallbackDeviceKey();
    return removed;
  }

  List<DeviceLink> takeAll() {
    _epoch++;
    final prior = _links.values.toList(growable: false);
    _links.clear();
    activeKey = null;
    return prior;
  }

  String? _firstFallbackDeviceKey() {
    String? firstKey;
    String? connectedKey;
    for (final link in _links.values) {
      firstKey ??= link.deviceKey;
      if (link.connected) {
        connectedKey = link.deviceKey;
        break;
      }
    }
    return connectedKey ?? firstKey;
  }

  Future<void> restore() async {
    final epoch = _epoch;
    try {
      final snapshot = await _store.loadSnapshot();
      if (epoch != _epoch) return;
      for (final server in _normalized(snapshot.servers)) {
        _links.putIfAbsent(server.deviceKey, () => DeviceLink(server: server));
      }
      if (_links.isNotEmpty) {
        activeKey ??= _links.containsKey(snapshot.activeDeviceKey)
            ? snapshot.activeDeviceKey
            : _links.keys.first;
      }
      AppLogger.info('加载已配对设备: count=${_links.length}');
    } catch (error, stack) {
      AppLogger.warning('加载已配对设备失败', error: error, stackTrace: stack);
    }
  }

  /// 读盘归一化：同 deviceKey 的重复记录合并地址簿，保留最近连接的那份主信息。
  List<SavedServer> _normalized(List<SavedServer> servers) {
    final merged = <String, SavedServer>{};
    for (final server in servers) {
      final existing = merged[server.deviceKey];
      if (existing == null) {
        merged[server.deviceKey] = server;
        continue;
      }
      final newer = server.lastConnectedTs >= existing.lastConnectedTs
          ? server
          : existing;
      final older = identical(newer, server) ? existing : server;
      merged[server.deviceKey] = newer.mergeAddressHistoryFrom(older);
    }
    return merged.values.toList(growable: false);
  }

  /// 并行连接多台 PC 会在同一帧多次更新地址历史。保留一个在写快照和
  /// 最后一份待写快照，让调用者收到实际写入结果，避免旧数据覆盖刚改的名称。
  Future<bool> persist() {
    _next = PairedDevicesSnapshot(
      servers: _links.values
          .where((link) => !link.disposed)
          .map((link) => link.server)
          .toList(growable: false),
      activeDeviceKey: activeKey ?? '',
    );
    final waiting = _waiting ??= Completer<bool>();
    if (!_writing) {
      _writing = true;
      scheduleMicrotask(_flush);
    }
    return waiting.future;
  }

  Future<void> _flush() async {
    while (_next != null) {
      final snapshot = _next!;
      final waiting = _waiting!;
      _next = null;
      _waiting = null;
      try {
        if (snapshot.servers.isEmpty) {
          await _store.clear();
        } else {
          await _store.saveAll(snapshot.servers,
              activeDeviceKey: snapshot.activeDeviceKey);
        }
        waiting.complete(true);
      } catch (error, stack) {
        AppLogger.warning('保存设备列表失败', error: error, stackTrace: stack);
        waiting.complete(false);
      }
    }
    _writing = false;
  }
}
