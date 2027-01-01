"""输入消息边界和桌面注入调度。WebSocket 传输层只负责收发与连接生命周期。"""
from __future__ import annotations

import asyncio
import json
import logging
import time
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from typing import Callable

from platform_keyboard import ClipboardUnavailable
from voicing_protocol import (
    INPUT_ERROR_CLIPBOARD,
    QR_SCAN_PING_SOURCE, TEXT_SEND_MODE_COMMIT, TEXT_SEND_MODE_SHADOW,
    TEXT_SEND_MODE_SUBMIT, TYPE_PING, TYPE_TEXT, build_ack_message,
    build_pong_message, build_sync_disabled_message,
)
from voicing_state import state


LOGGER = logging.getLogger("voicing_server.messages")

# 剪贴板、焦点和 Enter 都是全桌面共享资源。单工作线程保证来自不同手机的
# 「保存→粘贴→恢复」不交错，也不占用网卡枚举线程。即使调用协程被取消，
# 仍要等待已开始的系统调用完成才能执行下一次注入。
_INPUT_WORKER = ThreadPoolExecutor(max_workers=1, thread_name_prefix="desktop-input")


@dataclass(frozen=True)
class ClientServices:
    """装配层注入的依赖，便于旧测试继续 patch ``voice_coding.X`` 生效。"""

    type_text: Callable[..., bool]
    press_enter_after_settle: Callable[..., bool]
    get_identity: Callable[[], object]
    notify_qr_probe: Callable[[str], None]


@dataclass(frozen=True)
class InputCommand:
    text: str
    mode: str
    auto_enter: bool
    request_id: int | None
    raw: bool = False

    @classmethod
    def parse(cls, data: dict) -> InputCommand | None:
        """老协议未传 send_mode 时按 submit。类型异常不得隐式触发按键。"""
        mode = data.get("send_mode", TEXT_SEND_MODE_SUBMIT)
        text = data.get("content", "")
        enter = data.get("auto_enter", False)
        request_id = data.get("request_id")
        if "request_id" in data and (type(request_id) is not int or request_id <= 0):
            return None
        if not isinstance(text, str) or not isinstance(enter, bool):
            return None
        if mode not in (TEXT_SEND_MODE_SUBMIT, TEXT_SEND_MODE_SHADOW, TEXT_SEND_MODE_COMMIT):
            return None
        if not text and mode != TEXT_SEND_MODE_COMMIT:
            return None
        return cls(text, mode, enter and mode != TEXT_SEND_MODE_SHADOW, request_id)

    def apply(self, services: ClientServices, generation: int, client) -> bool:
        # 任务可能已排队一段时间。关闭同步、连接已断或程序退出时，不再向
        # 当前光标发送积压文字。不能依赖刚入队时读到的开关。
        def still_current() -> bool:
            # 读取剪贴板期间手机也可能已经断开。把同一个检查传到发按键前，
            # 避免慢读取恢复时把旧连接的文字或回车送进此刻的窗口。
            return (generation == state.input_generation()
                    and getattr(client, "closed", False) is not True
                    and getattr(client, "open", True) is not False)

        if not still_current():
            return False
        if self.mode == TEXT_SEND_MODE_COMMIT:
            return self.auto_enter and services.press_enter_after_settle(may_continue=still_current)
        return services.type_text(self.text, self.auto_enter, may_continue=still_current)


async def process_message(message, *, client, services: ClientServices, record, registry):
    """一次只生产一个响应，保证旧版无编号 ACK 仍与同一连接的消息顺序一致。"""
    if not isinstance(message, str):
        LOGGER.warning("忽略非文本帧: remote=%s", record.remote_address)
        return None
    try:
        data = json.loads(message)
    except json.JSONDecodeError:
        # 历史客户端支持裸文本。损坏的对象/数组不能当作可粘贴文字执行。
        if not message.strip() or message.lstrip().startswith(("{", "[")):
            return None
        data = None
        command = InputCommand(message, TEXT_SEND_MODE_SUBMIT, False, None, raw=True)
        registry.touch(client, message_type="text(raw)", message_size=len(message))
    except (RecursionError, ValueError):
        LOGGER.warning("忽略过深或非法的 JSON 帧: remote=%s", record.remote_address)
        return None
    else:
        if not isinstance(data, dict) or not isinstance(data.get("type"), str):
            return None
        kind = data["type"]
        registry.touch(client, message_type=kind if kind in (TYPE_PING, TYPE_TEXT) else "unknown",
                       message_size=len(message))
        if kind == TYPE_PING:
            if data.get("source") == QR_SCAN_PING_SOURCE:
                services.notify_qr_probe("qr_scan_probe")
            return build_pong_message(sync_enabled=state.sync_enabled)
        if kind != TYPE_TEXT:
            return None
        command = InputCommand.parse(data)
        if command is None:
            LOGGER.warning("忽略无效输入帧: remote=%s", record.remote_address)
            return None

    generation = state.input_generation()
    if generation is None:
        LOGGER.info("收到文本但同步已暂停: remote=%s mode=%s", record.remote_address, command.mode)
        return None if command.raw else build_sync_disabled_message(request_id=command.request_id)

    started = time.perf_counter()
    LOGGER.info("文本入队: remote=%s request_id=%s mode=%s chars=%d",
                record.remote_address, command.request_id, command.mode, len(command.text))
    input_error = None
    try:
        applied = await asyncio.get_running_loop().run_in_executor(
            _INPUT_WORKER, command.apply, services, generation, client,
        )
    except ClipboardUnavailable as exc:
        # 读取预算用完也要回复本次请求。连接仍可用，不必等待手机超时重连。
        applied = False
        input_error = INPUT_ERROR_CLIPBOARD
        LOGGER.warning("粘贴前剪贴板无响应: request_id=%s %s", command.request_id, exc)
    clear = applied and command.mode != TEXT_SEND_MODE_SHADOW
    LOGGER.info(
        "文本注入处理: remote=%s request_id=%s mode=%s chars=%d auto_enter=%s applied=%s clear_input=%s 耗时=%.1fms",
        record.remote_address, command.request_id, command.mode, len(command.text), command.auto_enter, applied,
        clear, (time.perf_counter() - started) * 1000,
    )
    if command.raw:
        return None
    return build_ack_message(clear_input=clear, request_id=command.request_id,
                             applied=applied, input_error=input_error)
