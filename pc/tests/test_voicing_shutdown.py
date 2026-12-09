"""退出/关闭生命周期回归测试：点「退出应用」后进程必须能退出并释放单实例锁。

2026-12-09 现场 bug（v2.10.6）：
    手机在线时点托盘「退出应用」，进程长时间不退出，单实例 flock 一直被占，
    再次启动只弹「Voicing 已经在运行」。根因有两层：
      1. 有连接处理器卡在阻塞的文本注入里时，``Server.wait_closed()`` 可能永远
         等不到处理器结束，退出流程卡在关闭监听阶段；
      2. ``asyncio.to_thread`` 的工作线程是非 daemon 线程，解释器退出时会在
         ``concurrent.futures.thread._python_exit`` 里 join 它，卡住就永远退不出去。

本文件用轻量用例覆盖两处修复点（不依赖真实网卡 / 不启动真实托盘）：
    * ``_close_servers_bounded``：卡住的 ``wait_closed`` 必须在超时后返回；
    * ``finalize_shutdown``：即使有卡住的非 daemon 线程，进程也必须立刻退出。
"""
import asyncio
import subprocess
import sys
import time
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import voice_coding
import voicing_server
import voicing_tuning


PC_DIR = Path(__file__).resolve().parents[1]


class _HangingServer:
    """close() 正常但 wait_closed 永不返回的假 server（模拟卡住的连接处理器）。"""

    def __init__(self):
        self.closed = False

    def close(self):
        self.closed = True

    async def wait_closed(self):
        await asyncio.Event().wait()


class _HealthyServer:
    def __init__(self):
        self.closed = False

    def close(self):
        self.closed = True

    async def wait_closed(self):
        return None


class BoundedServerCloseTests(unittest.TestCase):
    def test_stuck_wait_closed_returns_after_timeout(self):
        servers = [_HangingServer(), _HangingServer()]

        async def run_close():
            started = time.monotonic()
            await voicing_server._close_servers_bounded(
                servers, ["10.0.0.2", "100.64.0.1"]
            )
            return time.monotonic() - started

        with patch.object(voicing_tuning, "SERVER_SHUTDOWN_TIMEOUT_SEC", 0.2):
            with self.assertLogs(voicing_server.LOGGER, level="WARNING") as logs:
                elapsed = asyncio.run(run_close())

        self.assertLess(elapsed, 1.0)
        self.assertTrue(all(server.closed for server in servers))
        self.assertIn("关闭监听等待", "\n".join(logs.output))

    def test_healthy_servers_close_without_timeout_warning(self):
        servers = [_HealthyServer()]

        async def run_close():
            started = time.monotonic()
            await voicing_server._close_servers_bounded(servers, [])
            return time.monotonic() - started

        elapsed = asyncio.run(run_close())

        self.assertLess(elapsed, 0.2)
        self.assertTrue(servers[0].closed)


class CancelRemainingTasksTests(unittest.TestCase):
    def test_cancel_remaining_tasks_clears_pending_tasks(self):
        loop = asyncio.new_event_loop()
        try:
            async def hang():
                await asyncio.Event().wait()

            task = loop.create_task(hang())
            loop.run_until_complete(asyncio.sleep(0.01))

            voicing_server._cancel_remaining_tasks(loop)

            self.assertTrue(task.done())
            self.assertEqual(
                [pending for pending in asyncio.all_tasks(loop) if not pending.done()],
                [],
            )
        finally:
            loop.close()


class FinalizeShutdownTests(unittest.TestCase):
    def test_process_exits_even_if_non_daemon_thread_is_stuck(self):
        """非 daemon 注入线程卡住时，finalize_shutdown 也必须让进程马上退出。

        用子进程验证真实进程退出（test 进程自身不能被 os._exit 带走）。
        """
        script = (
            "import sys, threading, time\n"
            f"sys.path.insert(0, {str(PC_DIR)!r})\n"
            "import voice_coding\n"
            "stuck = threading.Thread(target=time.sleep, args=(60,), name='stuck-injection')\n"
            "stuck.start()\n"
            "voice_coding.state.ws_thread = stuck\n"
            "voice_coding.finalize_shutdown(join_timeout=0.2)\n"
        )
        started = time.monotonic()
        completed = subprocess.run(
            [sys.executable, "-c", script],
            capture_output=True,
            timeout=3,
        )
        elapsed = time.monotonic() - started

        self.assertEqual(completed.returncode, 0, completed.stderr.decode("utf-8", "replace"))
        self.assertLess(elapsed, 2.0)

    def test_join_timeout_defaults_to_tuning_value(self):
        values, _ = voicing_tuning.load_effective_values({})
        self.assertGreater(values["APP_EXIT_JOIN_TIMEOUT_SEC"], 0)
        self.assertGreater(values["SERVER_SHUTDOWN_TIMEOUT_SEC"], 0)
        # 退出等待必须覆盖「关闭监听」的上限，正常退出路径才不会先被强杀。
        self.assertGreaterEqual(
            values["APP_EXIT_JOIN_TIMEOUT_SEC"],
            values["SERVER_SHUTDOWN_TIMEOUT_SEC"],
        )


if __name__ == "__main__":
    unittest.main()
