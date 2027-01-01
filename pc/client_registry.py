"""线程安全的客户端诊断记录。只管理连接元数据，不执行网络 I/O 和桌面操作。"""
from __future__ import annotations

import threading
import time
from dataclasses import dataclass, replace
from typing import Callable, Optional


def _format_remote_address(websocket) -> str:
    remote = getattr(websocket, "remote_address", None)
    if isinstance(remote, (tuple, list)) and len(remote) >= 2:
        return f"{remote[0]}:{remote[1]}"
    return str(remote or "unknown")


def _extract_user_agent(websocket) -> str:
    headers = getattr(websocket, "request_headers", None)
    if headers is None:
        return ""
    try:
        return str(headers.get("User-Agent", ""))[:120]
    except Exception:
        return ""


@dataclass
class ClientConnectionRecord:
    """单个 WebSocket 客户端的诊断信息。"""

    remote_address: str
    user_agent: str
    connected_at: float        # time.monotonic，用于算精确时长
    connected_at_local: str    # 墙钟时间，便于和日志/手机端对照
    last_activity: float
    messages_received: int = 0
    last_message_type: str = ""

    def connected_duration_sec(self, now: float) -> float:
        return max(0.0, now - self.connected_at)

    def idle_sec(self, now: float) -> float:
        return max(0.0, now - self.last_activity)


class ClientRegistry:
    """线程安全的连接注册表；server loop 内使用，诊断日志可随时读取快照。"""

    def __init__(self, clock: Optional[Callable[[], float]] = None) -> None:
        self._clock = clock or time.monotonic
        self._lock = threading.Lock()
        self._clients: dict[object, ClientConnectionRecord] = {}

    def register(self, websocket) -> ClientConnectionRecord:
        now = self._clock()
        record = ClientConnectionRecord(
            remote_address=_format_remote_address(websocket),
            user_agent=_extract_user_agent(websocket),
            connected_at=now,
            connected_at_local=time.strftime("%Y-%m-%d %H:%M:%S"),
            last_activity=now,
        )
        with self._lock:
            self._clients[websocket] = record
        return record

    def touch(
        self,
        websocket,
        *,
        message_type: str = "",
        message_size: int = 0,
    ) -> None:
        del message_size  # 目前只留最近活动，大小进 DEBUG 日志可后续扩展
        now = self._clock()
        with self._lock:
            record = self._clients.get(websocket)
            if record is None:
                return
            record.last_activity = now
            record.messages_received += 1
            if message_type:
                record.last_message_type = message_type

    def unregister(self, websocket) -> Optional[ClientConnectionRecord]:
        with self._lock:
            return self._clients.pop(websocket, None)

    def get(self, websocket) -> Optional[ClientConnectionRecord]:
        with self._lock:
            return self._clients.get(websocket)

    def snapshot(self) -> list[dict]:
        now = self._clock()
        with self._lock:
            # 浅拷贝记录而非仅拷贝引用，否则锁外格式化时可能读到混合的计数和时间。
            records = [replace(record) for record in self._clients.values()]
        return [
            {
                "remote_address": record.remote_address,
                "user_agent": record.user_agent,
                "connected_at": record.connected_at_local,
                "connected_duration_sec": round(record.connected_duration_sec(now), 1),
                "idle_sec": round(record.idle_sec(now), 1),
                "messages_received": record.messages_received,
                "last_message_type": record.last_message_type,
            }
            for record in records
        ]

    def __len__(self) -> int:
        with self._lock:
            return len(self._clients)

    def __contains__(self, websocket) -> bool:
        with self._lock:
            return websocket in self._clients
