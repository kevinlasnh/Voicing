"""用真实 Qt 定时器和 QAction 验证状态转换，不依赖桌面托盘宿主或实际休眠。"""
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import MagicMock, patch

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from PyQt5.QtWidgets import QApplication, QSystemTrayIcon

import platform_autostart
import platform_utils
import tray_ui
import voicing_tuning as tuning
import voice_coding
from voicing_state import AppState


class TrayTransitionTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.app = QApplication.instance() or QApplication([])

    def setUp(self):
        self.state = AppState()
        self.broadcast = MagicMock()
        for mock in (
            patch("tray_ui.state", self.state),
            patch("tray_ui.get_platform", return_value="linux"),
            patch("tray_ui.is_startup_enabled", return_value=True),
            patch("tray_ui.on_sync_state_changed", self.broadcast),
        ):
            mock.start()
            self.addCleanup(mock.stop)
        self.tray = self.state.tray_icon = tray_ui.ModernTrayIcon()
        self.addCleanup(self.tray.deleteLater)
        self.addCleanup(self.tray.stop)

    def test_waiting_probe_connected_and_disconnect(self):
        tray = self.tray
        self.assertTrue(tray._blink_timer.isActive())
        self.assertEqual(tray._blink_timer.interval(), tuning.TRAY_ICON_UPDATE_INTERVAL_MS)
        self.assertIn("等待手机", tray.toolTip())
        normal = tray.icon().cacheKey()
        tray._advance_blink()
        self.assertEqual(tray._current_icon_key, "dim")
        self.assertNotEqual(normal, tray.icon().cacheKey())
        self.assertFalse(tray.icon().isNull())
        with patch.object(tray, "setIcon") as set_icon:
            tray.refresh_status()
            tray.refresh_status()
            set_icon.assert_not_called()
        phone = object()
        self.state.set_client_online(phone, True)
        tray.connections_changed()
        self.assertTrue(tray._connection_timer.isActive())
        tray._advance_blink()
        self.assertEqual(tray._current_icon_key, "dim")
        self.state.set_client_online(phone, False)
        tray.connections_changed()
        tray._connection_timer.timeout.emit()
        self.assertEqual(tray._current_icon_key, "dim", "探测不重置亮暗相位")
        self.state.set_client_online(phone, True)
        tray.connections_changed()
        tray._connection_timer.timeout.emit()
        self.assertFalse(tray._blink_timer.isActive())
        self.assertIn("已连接", tray.toolTip())
        self.assertEqual(normal, tray.icon().cacheKey())
        self.state.set_client_online(phone, False)
        tray.connections_changed()
        tray._connection_timer.timeout.emit()
        self.assertTrue(tray._blink_timer.isActive())
        self.assertEqual(tray._current_icon_key, "normal")

    def test_toggle_while_debouncing_and_stop(self):
        tray = self.tray
        generation = self.state.input_generation()
        tray.connections_changed()
        tray.native_sync_action.trigger()
        self.assertFalse(self.state.sync_enabled)
        self.assertFalse(tray._blink_timer.isActive())
        self.assertFalse(tray._connection_timer.isActive())
        self.assertEqual(tray._current_icon_key, "paused")
        self.assertIsNone(self.state.input_generation())
        self.broadcast.assert_called_once()
        tray.native_sync_action.trigger()
        self.assertTrue(self.state.sync_enabled)
        self.assertNotEqual(generation, self.state.input_generation())
        self.assertEqual(tray._current_icon_key, "normal")
        self.assertEqual(self.broadcast.call_count, 2)
        tray.stop()
        tray.connections_changed()
        tray._advance_blink()
        self.assertFalse(any(timer.isActive() for timer in (
            tray._connection_timer, tray._prewarm_timer, tray._blink_timer)))
        self.assertEqual(tray._current_icon_key, "normal")

    def test_menu_does_not_open_twice_or_blink_under_cursor(self):
        tray = self.tray
        with (
            patch.object(tray.native_menu, "popup") as popup,
            patch.object(tray.native_menu, "isVisible", side_effect=[False, True, True]),
        ):
            tray.on_tray_activated(QSystemTrayIcon.Trigger)
            tray.on_tray_activated(QSystemTrayIcon.DoubleClick)
            tray.on_tray_activated(QSystemTrayIcon.Context)
            tray._advance_blink()
        popup.assert_called_once()
        self.assertEqual(tray._current_icon_key, "normal")

    def test_startup_action_rolls_back_when_desktop_file_write_fails(self):
        tray = self.tray
        with (
            patch("tray_ui.set_startup_enabled", return_value=False) as save,
            patch.object(tray, "showMessage") as warning,
            self.assertLogs(level="WARNING"),
        ):
            tray.native_startup_action.trigger()
        save.assert_called_once_with(False)
        self.assertTrue(tray.native_startup_action.isChecked())
        warning.assert_called_once()
        self.assertIsNone(tray.menu_widget)

    def test_autostart_waits_only_until_host_registers(self):
        with (
            patch("voice_coding.get_platform", return_value="linux"),
            patch.object(tuning, "TRAY_STARTUP_GRACE_MS", 80),
            patch.object(tuning, "TRAY_STARTUP_POLL_MS", 1),
            patch.object(QSystemTrayIcon, "isSystemTrayAvailable", side_effect=[False, True, True]),
        ):
            self.assertTrue(voice_coding.wait_for_tray_host())

    def test_no_tray_host_means_no_background_server(self):
        with (
            patch("voice_coding.wait_for_tray_host", return_value=False),
            patch("voice_coding.threading.Thread") as worker,
            self.assertRaises(RuntimeError),
        ):
            voice_coding.run_tray()
        worker.assert_not_called()

    def test_wayland_entry_is_blocked_even_when_portal_is_available(self):
        with (
            patch("platform_utils.is_wayland_session", return_value=True),
            patch("platform_utils.has_remote_desktop_keyboard_portal", return_value=True),
            self.assertRaisesRegex(RuntimeError, "Xorg"),
        ):
            platform_utils.ensure_desktop_session()

    def test_linux_startup_respects_xdg_and_hidden_flag(self):
        with (
            tempfile.TemporaryDirectory() as root,
            patch.dict(os.environ, {"XDG_CONFIG_HOME": root}),
            patch("platform_autostart.get_platform", return_value="linux"),
        ):
            self.assertTrue(platform_autostart.set_startup_enabled(True))
            path = Path(root) / "autostart" / "voicing.desktop"
            content = path.read_text(encoding="utf-8")
            self.assertTrue(platform_autostart.is_startup_enabled())
            path.write_text(content + "Hidden=true\n", encoding="utf-8")
            self.assertFalse(platform_autostart.is_startup_enabled())
            path.write_text(content.replace("enabled=true", "enabled=false"), encoding="utf-8")
            self.assertFalse(platform_autostart.is_startup_enabled())
            self.assertTrue(platform_autostart.set_startup_enabled(False))
            self.assertFalse(path.exists())
