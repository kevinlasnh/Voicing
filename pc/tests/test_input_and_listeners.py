"""保证异步监听、桌面输入和回执互相隔离。用假监听器与线程事件，不接触真实键盘。"""
import asyncio
import json
import subprocess
import sys
import threading
import unittest
from pathlib import Path
from unittest.mock import ANY, AsyncMock, MagicMock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import platform_keyboard
import voice_coding
import voicing_messages
import voicing_server
from voicing_state import AppState


class InputAndListenerTests(unittest.IsolatedAsyncioTestCase):
    def setUp(self):
        self.state = AppState()
        for module in (voice_coding, voicing_messages, voicing_server):
            mock = patch.object(module, "state", self.state)
            mock.start()
            self.addCleanup(mock.stop)
        self.client = MagicMock(closed=False)
        self.services = voicing_messages.ClientServices(
            type_text=MagicMock(return_value=True),
            press_enter_after_settle=MagicMock(return_value=True),
            get_identity=MagicMock(),
            notify_qr_probe=MagicMock(),
        )

    async def message(self, data, client=None):
        return await voicing_messages.process_message(
            json.dumps(data) if isinstance(data, dict) else data,
            client=client or self.client, services=self.services,
            record=MagicMock(remote_address="sample"), registry=MagicMock(),
        )

    async def test_receipt_identifies_success_failed_shadow_and_disabled(self):
        data = dict(type="text", content="测试", request_id=5, auto_enter=True)
        self.assertEqual(await self.message(data), {
            "type": "ack", "message": "Text received and typed", "clear_input": True, "request_id": 5, "applied": True,
        })
        data.update(send_mode="shadow", request_id=6)
        shadow = await self.message(data)
        self.assertFalse(shadow["clear_input"])
        self.assertTrue(shadow["applied"])
        self.services.type_text.assert_called_with("测试", False, may_continue=ANY)
        self.services.type_text.return_value = False
        self.assertFalse((await self.message(data))["applied"])
        self.state.set_sync_enabled(False)
        disabled = await self.message(data)
        self.assertEqual(disabled["type"], "sync_disabled")
        self.assertEqual(disabled["request_id"], 6)

    async def test_bad_frames_have_no_side_effects_and_plain_text_still_works(self):
        with self.assertLogs("voicing_server.messages", "WARNING"):
            for data in [b"binary", "{bad", "[]", "[1]", {"type": "ping_bad"},
                         {"type": "text", "content": "x", "auto_enter": "false"},
                         {"type": "text", "content": ["x"]},
                         {"type": "text", "content": "x", "request_id": True},
                         {"type": "text", "content": "x", "send_mode": "unknown"}]:
                self.assertIsNone(await self.message(data))
        self.services.type_text.assert_not_called()
        self.services.press_enter_after_settle.assert_not_called()
        self.assertIsNone(await self.message("plain hello"))
        self.services.type_text.assert_called_once_with("plain hello", False, may_continue=ANY)

    async def test_worker_serializes_requests_and_pause_invalidates_queued_input(self):
        # 用事件让第一条占住唯一输入通道，此时第二个客户端仍可收到心跳，
        # 而已排队的文本即便恢复同步也不能被重新执行。
        loop = asyncio.get_running_loop()
        entered = asyncio.Event()
        release = threading.Event()
        def inject(*_, may_continue):
            self.assertTrue(may_continue())
            loop.call_soon_threadsafe(entered.set)
            return release.wait(1)
        self.services.type_text.side_effect = inject
        first = asyncio.create_task(self.message(dict(type="text", content="A")))
        try:
            await asyncio.wait_for(entered.wait(), timeout=1)
            second = asyncio.create_task(self.message(
                dict(type="text", content="B", request_id=1), MagicMock(closed=False)))
            await asyncio.sleep(0)
            self.assertFalse(second.done())
            self.assertEqual((await self.message({"type": "ping"}))["type"], "pong")
            self.state.set_sync_enabled(False)
            self.state.set_sync_enabled(True)
        finally:
            release.set()
        self.assertTrue((await first)["clear_input"])
        self.assertFalse((await second)["applied"])
        self.services.type_text.assert_called_once()

    async def test_pause_during_enter_delay_and_already_closed_socket(self):
        def pause(_):
            self.state.set_sync_enabled(False)
            self.state.set_sync_enabled(True)
            return False
        with (
            patch.object(self.state.shutdown_event, "wait", side_effect=pause),
            patch("voice_coding.press_enter") as enter,
        ):
            self.assertFalse(voice_coding.press_enter_after_settle())
            enter.assert_not_called()
        self.client.closed = True
        receipt = await self.message(dict(type="text", content="late", request_id=1))
        self.assertFalse(receipt["applied"])
        self.services.type_text.assert_not_called()

    async def test_hung_x11_read_returns_failure_then_next_request_uses_same_worker(self):
        # 手机保持原连接。第一次模拟 xclip 连续无响应，下一次必须能走完整
        # 写入、校验、热键与恢复，失败的那条不得清稿或在后面补按回车。
        self.services = voice_coding._build_client_services()
        backend = platform_keyboard._X11ClipboardBackend()
        backend._display = MagicMock()
        timeout = subprocess.TimeoutExpired("xclip", 1)
        with (
            patch("platform_keyboard.ensure_runtime_supported"),
            patch("platform_keyboard._get_clipboard_backend", return_value=backend),
            patch("platform_keyboard.tuning.X11_CLIPBOARD_READ_ATTEMPTS", 2),
            patch("platform_keyboard.tuning.TEXT_INPUT_RESTORE_DELAY_SEC", 0),
            patch.object(backend, "_xclip", side_effect=[
                b"UTF8_STRING", timeout, b"UTF8_STRING", timeout,
                b"UTF8_STRING", b"old", b"", b"UTF8_STRING", b"new", b"UTF8_STRING", b"new", b"",
            ]) as xclip,
            patch("platform_keyboard.paste_from_clipboard") as paste,
            patch("platform_keyboard.press_enter") as enter,
            self.assertLogs(level="INFO") as logs,
        ):
            failed = await self.message(dict(type="text", request_id=8, content="未发送的内容", auto_enter=True))
            self.assertFalse(failed["applied"])
            self.assertFalse(failed["clear_input"])
            self.assertEqual(failed["input_error"], "clipboard_unavailable")
            self.assertEqual(failed["request_id"], 8)
            self.assertEqual((await self.message({"type": "ping"}))["type"], "pong")
            ok = await self.message(dict(type="text", request_id=9, content="new", send_mode="shadow"))
            self.assertTrue(ok["applied"])
            self.assertNotIn("input_error", ok)
            self.assertEqual(ok["request_id"], 9)
        self.assertEqual([c.kwargs["data"] for c in xclip.call_args_list if "data" in c.kwargs],
                         [b"new", b"old"])
        paste.assert_called_once()
        enter.assert_not_called()
        self.assertNotIn("未发送的内容", "\n".join(logs.output))

    async def test_socket_closed_during_read_or_commit_never_types_into_new_window(self):
        self.services = voice_coding._build_client_services()
        clipboard = MagicMock()
        def disconnect(*_):
            self.client.open = False
            return False
        clipboard.paste.side_effect = disconnect
        with (
            patch("platform_keyboard.ensure_runtime_supported"),
            patch("platform_keyboard._get_clipboard_backend", return_value=clipboard),
            patch("platform_keyboard.paste_from_clipboard") as paste,
            patch.object(self.state.shutdown_event, "wait", side_effect=disconnect),
            patch("voice_coding.press_enter") as enter,
            self.assertLogs(level="ERROR"),
        ):
            result = await self.message(dict(type="text", content="late", request_id=1))
            self.assertFalse(result["applied"])
            self.client.open = True
            result = await self.message(dict(type="text", send_mode="commit", request_id=2, auto_enter=True))
            self.assertFalse(result["applied"])
        clipboard.copy.assert_not_called()
        paste.assert_not_called()
        enter.assert_not_called()

    async def test_partial_rebind_retries_without_interrupting_healthy_hosts(self):
        a, b = "192.0.2.9", "192.0.2.10"
        first, second = MagicMock(), MagicMock()
        first.wait_closed = AsyncMock()
        second.wait_closed = AsyncMock()
        pool = voicing_server.ListenerPool(MagicMock(), {})
        with (
            patch("voicing_server.serve", new=AsyncMock(
                side_effect=[first, OSError("busy"), second])) as serve,
            patch("network_interfaces.set_bound_server_ips") as publish,
        ):
            with self.assertLogs("voicing_server", "WARNING"):
                await pool.reconcile([a, a, b])
            publish.assert_called_once_with([a])
            self.assertEqual(serve.await_args.kwargs["origins"], [None])
            await pool.reconcile([b, a])
            self.assertEqual(pool.hosts, [b, a])
            first.close.assert_not_called()
            await pool.reconcile([b])
            first.close.assert_called_once()
            second.close.assert_not_called()
            await pool.reconcile([])
            second.close.assert_called_once()
            publish.assert_called_with([])
            self.assertEqual(serve.await_count, 3)
