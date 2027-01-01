"""PC 端跨线程共享的运行时状态（Qt 主线程 + WebSocket asyncio 线程）。

单独成模块是为了让 ``tray_ui`` / ``qr_dialog`` / ``voicing_server`` 都能拿到同一份
状态对象，又不产生循环导入：这些模块只依赖 ``voicing_state``，装配层
``voice_coding`` 再依赖它们。

注意：这里只放数据与 Qt 信号桥；不要在 ``voicing_state`` 里 import 任何本项目
的 UI / 网络模块。
"""
from __future__ import annotations

import threading

from PyQt5.QtCore import QObject, pyqtSignal

from voicing_protocol import WEBSOCKET_PORT


class UiSignals(QObject):
    """asyncio 线程 -> Qt 主线程的信号桥。"""

    qr_scan_succeeded = pyqtSignal(str)
    connections_changed = pyqtSignal()
    listeners_changed = pyqtSignal()


class AppState:
    """应用状态管理 / Application state management。"""

    def __init__(self) -> None:
        self.sync_enabled = True
        self.running = True
        self.server = None
        self.tray_icon = None
        self.ws_port = WEBSOCKET_PORT
        self.connected_clients = set()
        # 每次切换同步开关都会使旧注入任务失效，快速暂停又恢复也不能执行积压回车。
        self._input_generation = 0
        self.log_file = None  # 日志文件路径
        self.lock = threading.Lock()  # 保护共享状态
        self.shutdown_event = threading.Event()  # 用于优雅退出
        self.qr_dialog = None  # QR 码弹窗（由 tray_ui 懒加载）
        self.ui_signals = None  # Qt UI 线程信号桥
        self.server_loop = None  # WebSocket server 所属 asyncio event loop
        self.ws_thread = None  # WebSocket server 线程（退出兜底时要有界等待）

    def set_sync_enabled(self, enabled: bool) -> bool:
        with self.lock:
            if self.sync_enabled == enabled:
                return False
            self.sync_enabled = enabled
            self._input_generation += 1
            return True

    def input_generation(self) -> int | None:
        with self.lock:
            return self._input_generation if self.sync_enabled and self.running else None

    def tray_snapshot(self) -> tuple[bool, int]:
        """Qt 一次读取同步状态与在线数，不跨线程读取正在修改的集合。"""
        with self.lock:
            return self.sync_enabled, len(self.connected_clients)

    def client_snapshot(self) -> tuple:
        with self.lock:
            return tuple(self.connected_clients)

    def set_client_online(self, client, online: bool) -> None:
        with self.lock:
            if online:
                self.connected_clients.add(client)
            else:
                self.connected_clients.discard(client)
        # 锁外排队给主线程。Qt 重新读取最新快照，不会回放积压的过期状态。
        signals = self.ui_signals
        if signals is not None and self.running:
            signals.connections_changed.emit()


state = AppState()
