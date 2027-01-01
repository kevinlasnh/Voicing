"""WebSocket server 生命周期 / 客户端连接处理 / 同步状态广播。

线程模型：
    * ``run_server`` 在独立线程里跑自己的 asyncio event loop，Qt 主线程通过
      ``run_coroutine_threadsafe`` 把广播投递过来（见装配层 ``voice_coding``）。
    * 桌面注入由 voicing_messages 在单独工作线程串行执行，不阻塞 event loop。

可观测性（2026-11-20 现场需求）：
    frozen windowed 应用看不到 stdout，因此连接建立/断开/注入结果同时写 logging
    文件日志。``ClientRegistry`` 记录 remote addr / user-agent / 连接时间 / 最近活动
    / 消息计数 / 断开原因，用于排查手机跨网络重连抖动。
"""
from __future__ import annotations

import asyncio
import functools
import json
import logging
import time
from typing import Callable, Optional

from websockets.exceptions import ConnectionClosed
from websockets.server import serve

import network_interfaces
import voicing_tuning as tuning
from client_registry import ClientConnectionRecord, ClientRegistry
from voicing_messages import ClientServices, process_message
from voicing_protocol import build_connected_message, build_sync_state_message
from voicing_state import state


LOGGER = logging.getLogger(__name__)


# ============================================================
# Client handling / 客户端处理
# ============================================================
async def handle_client(
    websocket,
    *,
    services_factory: Callable[[], ClientServices],
    registry: ClientRegistry,
) -> None:
    """Handle incoming WebSocket connections / 处理传入的 WebSocket 连接。"""
    services = services_factory()
    record = registry.register(websocket)
    state.set_client_online(websocket, True)
    LOGGER.info(
        "WebSocket 客户端已连接: remote=%s ua=%r 在线=%d",
        record.remote_address,
        record.user_agent,
        len(registry),
    )

    disconnect_reason = "normal"
    try:
        # Get computer name for identification
        device_identity = services.get_identity()

        # Send welcome message with current sync state and computer name
        await websocket.send(json.dumps(build_connected_message(
            sync_enabled=state.sync_enabled,
            computer_name=device_identity.name,
            device_id=device_identity.device_id,
            os_name=device_identity.os,
        )))

        async for message in websocket:
            response = await process_message(
                message, client=websocket, services=services, record=record, registry=registry,
            )
            if response is not None:
                await websocket.send(json.dumps(response))

    except ConnectionClosed as exc:
        disconnect_reason = f"closed code={exc.code} reason={exc.reason!r}"
    except Exception as exc:  # noqa: BLE001 - 单连接异常不能拖垮 server
        disconnect_reason = f"error {type(exc).__name__}: {exc}"
        LOGGER.error(
            "WebSocket 客户端处理异常: remote=%s %s",
            record.remote_address,
            disconnect_reason,
        )
    finally:
        state.set_client_online(websocket, False)
        removed = registry.unregister(websocket)
        duration = time.monotonic() - record.connected_at
        LOGGER.info(
            "WebSocket 客户端断开: remote=%s 原因=%s 连接时长=%.1fs 消息数=%d 在线=%d",
            record.remote_address,
            disconnect_reason,
            duration,
            record.messages_received if removed is None else removed.messages_received,
            len(registry),
        )
        if removed is not None and removed.messages_received:
            LOGGER.debug(
                "断开客户端细节: ua=%r connected_at=%s last_message_type=%s 最近活动=%.1fs前",
                removed.user_agent,
                removed.connected_at_local,
                removed.last_message_type,
                removed.idle_sec(time.monotonic()),
            )


# ============================================================
# Sync broadcast / 同步状态广播
# ============================================================
async def broadcast_sync_state(registry: Optional[ClientRegistry] = None) -> tuple[int, int]:
    """Broadcast sync state to all connected clients / 广播同步状态给所有客户端。

    单连接 send 失败只记录日志，继续广播给其它客户端；返回 (成功数, 失败数)。
    """
    clients = state.client_snapshot()
    if not clients:
        return (0, 0)

    message = json.dumps(build_sync_state_message(sync_enabled=state.sync_enabled))
    async def send_one(client) -> bool:
        try:
            await client.send(message)
            return True
        except Exception as exc:  # 单台设备关闭或报错不影响其余连接。
            record = registry.get(client) if registry is not None else None
            LOGGER.warning("sync_state 广播失败: remote=%s err=%s",
                           record.remote_address if record else "unknown", exc)
            return False

    # 先把所有写入投递出去，缓慢客户端不能拖住其余手机的「同步关闭」提示。
    sent = sum(await asyncio.gather(*(send_one(client) for client in clients)))
    failed = len(clients) - sent
    LOGGER.debug(
        "sync_state 广播完成: sync_enabled=%s online=%d sent=%d failed=%d",
        state.sync_enabled,
        len(clients),
        sent,
        failed,
    )
    return (sent, failed)


# ============================================================
# Listener lifecycle / 监听生命周期
# ============================================================
class ListenerRebindDecider:
    """监听重绑防抖：同一「新快照」需要连续 N 次真实枚举确认才重绑。

    背景（2026-11-20 现场日志）：wifi 地址短暂消失/出现会让接口快照抖动，旧实现
    每 1s 强制枚举一次、发现集合变化立刻 close/rebind，出现连续两次断开。这里改成：
        * 只有新的「真实枚举」（refresh_generation 前进）才算一次采样；
        * 同一个候选 host 集合连续 ``required_confirmations`` 次采样一致才触发重绑；
        * 快照回到当前监听集合则清零，抖动期间不会误重绑；
        * 不变量不变：接口变化最终一定会重绑（确认次数有限）。
    """

    def __init__(
        self,
        bound_hosts: list[str],
        *,
        required_confirmations: Optional[int] = None,
    ) -> None:
        required = (
            tuning.REBIND_CONFIRMATIONS
            if required_confirmations is None
            else int(required_confirmations)
        )
        self._bound_hosts = tuple(dict.fromkeys(bound_hosts))
        self._required_confirmations = max(1, required)
        self._candidate: Optional[tuple[str, ...]] = None
        self._confirmations = 0
        self._last_generation: Optional[int] = None

    @property
    def required_confirmations(self) -> int:
        return self._required_confirmations

    @property
    def confirmations(self) -> int:
        return self._confirmations

    @property
    def candidate(self) -> Optional[tuple[str, ...]]:
        return self._candidate

    def observe(self, hosts: list[str], *, refresh_generation: int) -> bool:
        """喂入一次快照读数；返回 True 表示到达确认次数、可以重绑。"""
        if (
            self._last_generation is not None
            and refresh_generation <= self._last_generation
        ):
            # 同一份快照的重复读取（TTL 命中）不累计确认，避免缓存读数冒充多次采样。
            return False
        self._last_generation = refresh_generation

        candidate = tuple(dict.fromkeys(hosts))
        if set(candidate) == set(self._bound_hosts):
            if self._candidate is not None:
                LOGGER.info(
                    "网络快照回到当前监听集合，取消重绑候选: %s",
                    ", ".join(candidate) or "none",
                )
            self._candidate = None
            self._confirmations = 0
            return False

        if self._candidate is not None and set(candidate) == set(self._candidate):
            self._confirmations += 1
        else:
            self._candidate = candidate
            self._confirmations = 1
            LOGGER.info(
                "检测到新的监听地址候选集合（需 %d 次新快照确认，当前 1 次）: %s -> %s",
                self._required_confirmations,
                ", ".join(self._bound_hosts) or "none",
                ", ".join(candidate) or "none",
            )
        LOGGER.debug(
            "监听重绑防抖采样: generation=%d candidate=%s confirmations=%d/%d",
            refresh_generation,
            ", ".join(candidate) or "none",
            self._confirmations,
            self._required_confirmations,
        )
        return self._confirmations >= self._required_confirmations


def build_serve_kwargs() -> dict:
    """WebSocket 协议层参数。

    只影响「死连接发现速度」，不改变 App 层 ping/pong 契约：Android 仍按自己的
    节奏发 ``{"type": "ping"}`` 并期待 ``pong``；协议层 ping 由 websockets 库自动
    应答，手机端 WebSocket 实现无需改动。
    """
    return {
        "ping_interval": tuning.WS_PING_INTERVAL_SEC,
        "ping_timeout": tuning.WS_PING_TIMEOUT_SEC,
        "close_timeout": tuning.WS_CLOSE_TIMEOUT_SEC,
        "max_size": tuning.WS_MAX_SIZE_BYTES,
    }


async def _wait_for_stable_network_change(bound_hosts: list[str]) -> Optional[list[str]]:
    """监听期间轮询共享快照，确认接口稳定变化后返回新的地址集合。"""
    decider = ListenerRebindDecider(bound_hosts)
    last_logged_version: Optional[int] = None
    while state.running:
        await asyncio.sleep(tuning.NETWORK_SNAPSHOT_POLL_SEC)
        if not state.running:
            return None
        # 网卡枚举和 tailscale 子进程可能比较慢，心跳、回执和同步广播必须继续。
        snapshot = await asyncio.to_thread(network_interfaces.get_interface_snapshot)
        latest_hosts = network_interfaces.get_advertised_server_ips_for_snapshot(snapshot)
        if snapshot.version != last_logged_version:
            LOGGER.info(
                "网络接口快照变化: version=%d hosts=%s",
                snapshot.version,
                ", ".join(latest_hosts) or "none",
            )
            last_logged_version = snapshot.version
        if decider.observe(latest_hosts, refresh_generation=snapshot.refresh_generation):
            LOGGER.info(
                "WebSocket 监听接口稳定变化（连续 %d 次新采样一致）: %s -> %s",
                decider.confirmations,
                ", ".join(bound_hosts) or "none",
                ", ".join(latest_hosts) or "none",
            )
            return latest_hosts
    return None


async def _close_servers_bounded(
    servers: list,
    bound_hosts: list[str],
) -> None:
    """关闭所有监听，并给「等待连接处理器结束」加硬超时。

    2026-12-09 修复退出卡死（现场：手机在线时点托盘「退出应用」进程不退，再次
    启动只提示已经运行）：
        * 连接处理器里如果卡住一次文本注入（``asyncio.to_thread`` 的工作线程卡在
          剪贴板 / 键盘注入的系统调用上），``Server.close()`` 之后
          ``wait_closed()`` 会一直等这些处理器结束，可能永远不返回；
        * 退出流程走不到进程结束，单实例 flock 一直被占。

    这里把整体等待收紧到 ``SERVER_SHUTDOWN_TIMEOUT_SEC``：超时就取消等待任务继续
    往下走（卡住的注入线程由进程退出兜底处理，见 ``voice_coding.finalize_shutdown``）。
    网络变化触发监听重建时也共用这段逻辑，避免重建过程被同一个连接拖住而永远没有监听。
    """
    if not servers:
        return

    hosts_text = ", ".join(f"{host}:{state.ws_port}" for host in bound_hosts) or "none"
    LOGGER.info("WebSocket server closing listeners: %s", hosts_text)
    for server in servers:
        server.close()

    wait_tasks = [asyncio.ensure_future(server.wait_closed()) for server in servers]
    timeout = tuning.SERVER_SHUTDOWN_TIMEOUT_SEC
    try:
        # return_exceptions=True 与旧实现一致：单个 server 的关闭异常不扩散。
        await asyncio.wait_for(
            asyncio.gather(*wait_tasks, return_exceptions=True),
            timeout=timeout,
        )
    except asyncio.TimeoutError:
        LOGGER.warning(
            "WebSocket 关闭监听等待 %.1fs 超时，取消剩余关闭等待"
            "（通常是有连接处理器卡在阻塞的文本注入里）",
            timeout,
        )
        return
    LOGGER.info("WebSocket server 监听已全部关闭")


class ListenerPool:
    """按 IP 持有监听器。网卡局部变化或某条绑定失败时保留其余健康连接，
    否则原来的整体 close/rebind 会让可用网络上的所有手机反复掉线。
    """

    def __init__(self, handler, options: dict):
        self._handler = handler
        self._options = options
        self._listeners: dict[str, object] = {}

    @property
    def hosts(self) -> list[str]:
        return list(self._listeners)

    async def reconcile(self, desired: list[str]) -> None:
        desired = list(dict.fromkeys(desired))
        previous = self.hosts
        removed = {host: self._listeners.pop(host) for host in previous if host not in desired}
        try:
            for host in desired:
                if host in self._listeners or not state.running:
                    continue
                try:
                    # Voicing 手机客户端不携带网页 Origin。拒绝网页跨站发起的连接，
                    # 不影响现有原生客户端；这项限制不代替可信网络或客户端认证。
                    self._listeners[host] = await serve(
                        self._handler, host, state.ws_port, origins=[None], **self._options,
                    )
                except OSError as exc:
                    LOGGER.warning("WebSocket 绑定 %s:%d 失败: %s", host, state.ws_port, exc)
        finally:
            # 保留发现优先级。先发布能够访问的地址，再有界等待旧连接退出。
            self._listeners = {
                host: self._listeners[host] for host in desired if host in self._listeners
            }
            if previous != self.hosts:
                network_interfaces.set_bound_server_ips(self.hosts)
                LOGGER.info("WebSocket 实际监听: %s 端口=%d",
                            ", ".join(self.hosts) or "无", state.ws_port)
                if state.ui_signals is not None and state.running:
                    state.ui_signals.listeners_changed.emit()
            if removed:
                await _close_servers_bounded(list(removed.values()), list(removed))


async def start_server(
    *,
    services_factory: Callable[[], ClientServices],
    registry: ClientRegistry,
) -> None:
    """Start the WebSocket server / 启动 WebSocket 服务器。"""
    state.server_loop = asyncio.get_running_loop()
    serve_kwargs = build_serve_kwargs()
    LOGGER.info(
        "WebSocket server 参数: ping_interval=%ss ping_timeout=%ss close_timeout=%ss max_size=%sB",
        serve_kwargs["ping_interval"],
        serve_kwargs["ping_timeout"],
        serve_kwargs["close_timeout"],
        serve_kwargs["max_size"],
    )
    handler = functools.partial(
        handle_client,
        services_factory=services_factory,
        registry=registry,
    )
    pool = ListenerPool(handler, serve_kwargs)
    desired = None
    try:
        while state.running:
            try:
                if desired is None:
                    desired = await asyncio.to_thread(
                        network_interfaces.get_advertised_server_ips, refresh=True,
                    )
                if not state.running:
                    break
                await pool.reconcile(desired)
                if not pool.hosts:
                    desired = None
                    await asyncio.sleep(tuning.SERVER_RETRY_DELAY_SEC)
                    continue
                # 与实际 hosts 比较。部分绑定失败时，仅在下一次稳定确认后补绑缺失项。
                desired = await _wait_for_stable_network_change(pool.hosts)
            except Exception:
                LOGGER.exception("监听地址刷新失败，保留健康监听并重试")
                desired = None
                await asyncio.sleep(tuning.SERVER_RETRY_DELAY_SEC)
    finally:
        state.server_loop = None
        await pool.reconcile([])


def _cancel_remaining_tasks(loop: asyncio.AbstractEventLoop) -> None:
    """取消退出时 event loop 里残留的任务，避免关闭时告警或线程悬停。"""
    pending = [task for task in asyncio.all_tasks(loop) if not task.done()]
    if not pending:
        return
    LOGGER.warning("WebSocket event loop 退出前取消 %d 个未完成任务", len(pending))
    for task in pending:
        task.cancel()
    try:
        loop.run_until_complete(asyncio.gather(*pending, return_exceptions=True))
    except Exception as exc:  # noqa: BLE001 - 退出路径不再向上抛
        LOGGER.debug("取消残留任务时出现异常: %s", exc)


def run_server(
    *,
    services_factory: Callable[[], ClientServices],
    registry: ClientRegistry,
) -> None:
    """Run the server in a separate thread / 在单独线程中运行服务器。"""
    loop = asyncio.new_event_loop()
    asyncio.set_event_loop(loop)
    try:
        loop.run_until_complete(
            start_server(services_factory=services_factory, registry=registry)
        )
    finally:
        _cancel_remaining_tasks(loop)
        loop.close()
        asyncio.set_event_loop(None)
        LOGGER.info("WebSocket server 线程已退出")
