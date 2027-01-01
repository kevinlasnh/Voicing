import sys
import unittest
from pathlib import Path
from unittest.mock import MagicMock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import platform_keyboard


class PlatformKeyboardTests(unittest.TestCase):
    # 2026-09-25：原 setUp 每次重置 AT-SPI terminal 焦点缓存；终端探测删除后已无缓存可重置。

    def test_get_paste_hotkey_macos_uses_command(self):
        with patch("platform_keyboard.get_platform", return_value="darwin"):
            self.assertEqual(platform_keyboard.get_paste_hotkey(), ("command", "v"))

    def test_get_paste_hotkey_non_macos_uses_ctrl(self):
        with patch("platform_keyboard.get_platform", return_value="linux"):
            self.assertEqual(platform_keyboard.get_paste_hotkey(), ("ctrl", "v"))

    def test_paste_from_clipboard_uses_pyautogui_hotkey(self):
        backend = MagicMock()
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._is_linux_wayland", return_value=False):
                with patch("platform_keyboard._get_pyautogui", return_value=backend):
                    with patch("platform_keyboard.get_paste_hotkey", return_value=("ctrl", "v")):
                        platform_keyboard.paste_from_clipboard()
        backend.hotkey.assert_called_once_with("ctrl", "v", interval=0.02)

    def test_paste_from_clipboard_wayland_uses_portal(self):
        backend = MagicMock()
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._is_linux_wayland", return_value=True):
                with patch("platform_keyboard._get_remote_desktop_portal_backend", return_value=backend):
                    platform_keyboard.paste_from_clipboard()
        backend.paste_from_clipboard.assert_called_once()

    def test_press_enter_wayland_uses_portal(self):
        backend = MagicMock()
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._is_linux_wayland", return_value=True):
                with patch("platform_keyboard._get_remote_desktop_portal_backend", return_value=backend):
                    platform_keyboard.press_enter()
        backend.press_enter.assert_called_once()

    def test_type_text_at_cursor_restores_clipboard_and_auto_enters(self):
        clipboard = MagicMock()
        clipboard.paste.side_effect = ["old", "hello", "hello"]
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._get_clipboard_backend", return_value=clipboard):
                with patch("platform_keyboard.paste_from_clipboard") as mock_paste:
                    with patch("platform_keyboard.press_enter") as mock_enter:
                        with patch("platform_keyboard.threading.Event") as event_factory:
                            event_factory.return_value.wait = MagicMock()
                            platform_keyboard.type_text_at_cursor(
                                "hello",
                                auto_enter=True,
                                enter_delay_sec=0.3,
                                restore_delay_sec=0.4,
                            )

        self.assertEqual(clipboard.paste.call_count, 3)
        self.assertEqual(clipboard.copy.call_args_list[0].args, ("hello",))
        self.assertEqual(clipboard.copy.call_args_list[1].args, ("old",))
        mock_paste.assert_called_once()
        mock_enter.assert_called_once()
        self.assertEqual(event_factory.return_value.wait.call_args_list[0].args, (0.3,))
        self.assertEqual(event_factory.return_value.wait.call_args_list[1].args, (0.4,))

    def test_type_text_at_cursor_without_auto_enter(self):
        clipboard = MagicMock()
        clipboard.paste.side_effect = ["old", "hello", "hello"]
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._get_clipboard_backend", return_value=clipboard):
                with patch("platform_keyboard.paste_from_clipboard"):
                    with patch("platform_keyboard.press_enter") as mock_enter:
                        with patch("platform_keyboard.threading.Event") as event_factory:
                            event_factory.return_value.wait = MagicMock()
                            platform_keyboard.type_text_at_cursor("hello", auto_enter=False)

        mock_enter.assert_not_called()
        event_factory.return_value.wait.assert_called_once_with(0.1)

    def test_type_text_at_cursor_restores_clipboard_when_paste_fails(self):
        clipboard = MagicMock()
        clipboard.paste.side_effect = ["old", "hello", "hello"]
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._get_clipboard_backend", return_value=clipboard):
                with patch("platform_keyboard.paste_from_clipboard", side_effect=RuntimeError("boom")):
                    with patch("platform_keyboard.threading.Event") as event_factory:
                        event_factory.return_value.wait = MagicMock()
                        with self.assertRaises(RuntimeError):
                            platform_keyboard.type_text_at_cursor("hello")

        self.assertEqual(clipboard.copy.call_args_list[0].args, ("hello",))
        self.assertEqual(clipboard.copy.call_args_list[1].args, ("old",))
        event_factory.return_value.wait.assert_called_once_with(0.1)

    def test_copy_during_paste_keeps_new_clipboard(self):
        clipboard = MagicMock()
        clipboard.paste.side_effect = ["old", "hello", "用户刚复制的文字"]
        with (
            patch("platform_keyboard.ensure_runtime_supported"),
            patch("platform_keyboard._get_clipboard_backend", return_value=clipboard),
            patch("platform_keyboard.paste_from_clipboard") as paste,
        ):
            platform_keyboard.type_text_at_cursor("hello", restore_delay_sec=0)
        clipboard.copy.assert_called_once_with("hello")
        paste.assert_called_once()

    def test_clipboard_read_or_copy_failure_never_pastes_old_text(self):
        for reads in ([OSError("clipboard unavailable")], ["old", "old", "old"]):
            clipboard = MagicMock()
            clipboard.paste.side_effect = reads
            with (
                patch("platform_keyboard.ensure_runtime_supported"),
                patch("platform_keyboard._get_clipboard_backend", return_value=clipboard),
                patch("platform_keyboard.paste_from_clipboard") as paste,
                patch("platform_keyboard.press_enter") as enter,
                self.assertRaises((OSError, RuntimeError)),
            ):
                platform_keyboard.type_text_at_cursor("hello", True, 0, 0)
            paste.assert_not_called()
            enter.assert_not_called()
            if len(reads) == 1:
                clipboard.copy.assert_not_called()

    def test_pause_after_paste_suppresses_enter_and_restores_clipboard(self):
        clipboard = MagicMock()
        clipboard.paste.side_effect = ["old", "hello", "hello"]
        allowed = MagicMock(side_effect=[True, True, True, False])
        with (
            patch("platform_keyboard.ensure_runtime_supported"),
            patch("platform_keyboard._get_clipboard_backend", return_value=clipboard),
            patch("platform_keyboard.paste_from_clipboard") as paste,
            patch("platform_keyboard.press_enter") as enter,
            self.assertRaises(InterruptedError),
        ):
            platform_keyboard.type_text_at_cursor("hello", True, 0, 0, may_continue=allowed)
        paste.assert_called_once()
        enter.assert_not_called()
        self.assertEqual(clipboard.copy.call_args_list[-1].args, ("old",))

    def test_remote_desktop_portal_availability_checks_keyboard_bit(self):
        backend = platform_keyboard.RemoteDesktopPortalKeyboardBackend()
        with patch.object(backend, "_available_device_types", return_value=7):
            self.assertTrue(backend.is_available())

    def test_remote_desktop_portal_availability_rejects_missing_keyboard_bit(self):
        backend = platform_keyboard.RemoteDesktopPortalKeyboardBackend()
        with patch.object(backend, "_available_device_types", return_value=2):
            self.assertFalse(backend.is_available())

    def test_remote_desktop_portal_paste_sequence(self):
        backend = platform_keyboard.RemoteDesktopPortalKeyboardBackend()
        with patch.object(backend, "_ensure_started") as mock_started:
            with patch.object(backend, "_send_key_sequence") as mock_send:
                backend.paste_from_clipboard()
        mock_started.assert_called_once()
        mock_send.assert_called_once_with(
            (
                (platform_keyboard.KEYSYM_CTRL_L, platform_keyboard.KEY_STATE_PRESSED),
                (platform_keyboard.KEYSYM_V, platform_keyboard.KEY_STATE_PRESSED),
                (platform_keyboard.KEYSYM_V, platform_keyboard.KEY_STATE_RELEASED),
                (platform_keyboard.KEYSYM_CTRL_L, platform_keyboard.KEY_STATE_RELEASED),
            )
        )

    def test_wayland_paste_never_probes_focus_or_spawns_subprocess(self):
        """回归保护：Wayland 粘贴必须保持纯 Ctrl+V 路径。

        2026-09-25 之前该路径会 fork 系统 Python 去采集辅助功能树（每次最多 500ms），
        并据此在 Ctrl+V / Ctrl+Shift+V 之间切换；现在不允许再出现任何探测子进程。
        """
        backend = platform_keyboard.RemoteDesktopPortalKeyboardBackend()
        with patch.object(backend, "_ensure_started"):
            with patch.object(backend, "_send_key_sequence") as mock_send:
                with patch("platform_keyboard.subprocess.run") as mock_run:
                    with patch("platform_keyboard.subprocess.check_output") as mock_check:
                        backend.paste_from_clipboard()
        mock_send.assert_called_once_with(platform_keyboard._ctrl_v_sequence())
        mock_run.assert_not_called()
        mock_check.assert_not_called()

    def test_paste_mode_api_is_fully_removed(self):
        """粘贴模式概念已从 platform_keyboard 移除，防止文档或托盘菜单再次引用已删除行为。"""
        for name in (
            "PasteMode",
            "get_paste_mode",
            "set_paste_mode",
            "get_paste_mode_label",
            "is_current_focus_terminal",
            "_resolve_wayland_paste_sequence",
        ):
            self.assertFalse(hasattr(platform_keyboard, name), f"{name} 应已被删除")

    def test_remote_desktop_portal_enter_sequence(self):
        backend = platform_keyboard.RemoteDesktopPortalKeyboardBackend()
        with patch.object(backend, "_ensure_started") as mock_started:
            with patch.object(backend, "_send_key_sequence") as mock_send:
                backend.press_enter()
        mock_started.assert_called_once()
        mock_send.assert_called_once_with(
            (
                (platform_keyboard.KEYSYM_RETURN, platform_keyboard.KEY_STATE_PRESSED),
                (platform_keyboard.KEYSYM_RETURN, platform_keyboard.KEY_STATE_RELEASED),
            )
        )

    def test_remote_desktop_portal_ensure_started_runs_portal_flow(self):
        backend = platform_keyboard.RemoteDesktopPortalKeyboardBackend()
        with patch.object(backend, "is_available", return_value=True):
            with patch.object(
                backend,
                "_call_request",
                side_effect=[
                    {"session_handle": "/org/freedesktop/portal/desktop/session/test"},
                    {},
                    {},
                ],
            ) as mock_call:
                with patch.object(backend, "_dbus_object_path", side_effect=lambda value: f"path:{value}"):
                    backend._ensure_started()

        self.assertEqual(backend._session_handle, "/org/freedesktop/portal/desktop/session/test")
        self.assertEqual(mock_call.call_args_list[0].args[0], "CreateSession")
        self.assertEqual(mock_call.call_args_list[1].args[0], "SelectDevices")
        self.assertEqual(mock_call.call_args_list[2].args[0], "Start")
        # 'types' 必须是 uint 变体（QVariant 包裹的 QDBusArgument），否则
        # portal 会以 "Expected type 'u' ... got 'i'" 拒绝 SelectDevices。
        select_options = mock_call.call_args_list[1].args[2]
        self.assertIn("types", select_options)
        from PyQt5.QtCore import QVariant
        self.assertIsInstance(select_options["types"], QVariant)

    def test_remote_desktop_portal_ensure_started_requires_keyboard_capability(self):
        backend = platform_keyboard.RemoteDesktopPortalKeyboardBackend()
        with patch.object(backend, "is_available", return_value=False):
            with self.assertRaises(RuntimeError):
                backend._ensure_started()

    def test_remote_desktop_portal_send_key_sequence_uses_notify_keysym(self):
        backend = platform_keyboard.RemoteDesktopPortalKeyboardBackend()
        backend._session_handle = "/session"
        reply = MagicMock()
        reply.errorMessage.return_value = ""
        iface = MagicMock()
        iface.call.return_value = reply

        with patch.object(backend, "_remote_desktop_interface", return_value=iface):
            with patch.object(backend, "_dbus_object_path", side_effect=lambda value: f"path:{value}"):
                backend._send_key_sequence(((1, platform_keyboard.KEY_STATE_PRESSED),))

        self.assertEqual(iface.call.call_count, 1)
        call_args = iface.call.call_args.args
        self.assertEqual(call_args[0], "NotifyKeyboardKeysym")
        self.assertEqual(call_args[1], "path:/session")
        self.assertEqual(call_args[2], {})
        # keysym 保持普通 int（本机 portal 内省期望 'i'）；state 必须是 uint
        # QDBusArgument，否则会被以 "got 'i'" 拒绝。
        self.assertEqual(call_args[3], 1)
        from PyQt5.QtDBus import QDBusArgument
        self.assertIsInstance(call_args[4], QDBusArgument)

    def test_remote_desktop_portal_send_key_sequence_resets_session_on_error(self):
        backend = platform_keyboard.RemoteDesktopPortalKeyboardBackend()
        backend._session_handle = "/session"
        reply = MagicMock()
        reply.errorMessage.return_value = "boom"
        iface = MagicMock()
        iface.call.return_value = reply

        with patch.object(backend, "_remote_desktop_interface", return_value=iface):
            with patch.object(backend, "_dbus_object_path", side_effect=lambda value: value):
                with self.assertRaises(RuntimeError):
                    backend._send_key_sequence(((1, platform_keyboard.KEY_STATE_PRESSED),))

        self.assertIsNone(backend._session_handle)

    def test_wl_clipboard_backend_uses_wl_tools(self):
        backend = platform_keyboard._WlClipboardBackend()
        with patch("platform_keyboard.system_subprocess_env", return_value={"PATH": "/usr/bin"}):
            with patch("platform_keyboard.subprocess.check_output", return_value="old") as mock_paste:
                self.assertEqual(backend.paste(), "old")
        mock_paste.assert_called_once_with(
            ["wl-paste", "--no-newline"],
            env={"PATH": "/usr/bin"},
            text=True,
        )

        with patch("platform_keyboard.system_subprocess_env", return_value={"PATH": "/usr/bin"}):
            with patch("platform_keyboard.subprocess.run") as mock_run:
                backend.copy("new")
        mock_run.assert_called_once_with(
            ["wl-copy"],
            input="new",
            env={"PATH": "/usr/bin"},
            text=True,
            check=True,
        )

    def test_type_text_at_cursor_copies_wayland_text_to_primary_selection(self):
        clipboard = MagicMock()
        clipboard.paste.side_effect = ["old", "hello", "hello"]
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._get_clipboard_backend", return_value=clipboard):
                with patch("platform_keyboard.paste_from_clipboard"):
                    with patch("platform_keyboard._is_linux_wayland", return_value=True):
                        with patch("platform_keyboard.shutil.which", return_value="/usr/bin/wl-copy"):
                            with patch("platform_keyboard._paste_primary_selection_if_supported", return_value=None):
                                with patch("platform_keyboard.system_subprocess_env", return_value={"PATH": "/usr/bin"}):
                                    with patch("platform_keyboard.subprocess.run") as mock_run:
                                        platform_keyboard.type_text_at_cursor("hello")

        mock_run.assert_called_once_with(
            ["wl-copy", "--primary"],
            input="hello",
            env={"PATH": "/usr/bin"},
            text=True,
            check=True,
        )

    def test_type_text_at_cursor_restores_primary_selection_when_available(self):
        clipboard = MagicMock()
        clipboard.paste.side_effect = ["old", "hello", "hello"]
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._get_clipboard_backend", return_value=clipboard):
                with patch("platform_keyboard.paste_from_clipboard"):
                    with patch("platform_keyboard._is_linux_wayland", return_value=True):
                        with patch("platform_keyboard.shutil.which", return_value="/usr/bin/wl-copy"):
                            with patch("platform_keyboard._paste_primary_selection_if_supported", side_effect=["old-primary", "hello"]):
                                with patch("platform_keyboard.system_subprocess_env", return_value={"PATH": "/usr/bin"}):
                                    with patch("platform_keyboard.subprocess.run") as mock_run:
                                        platform_keyboard.type_text_at_cursor("hello")

        self.assertEqual(mock_run.call_count, 2)
        self.assertEqual(mock_run.call_args_list[0].kwargs["input"], "hello")
        self.assertEqual(mock_run.call_args_list[0].kwargs["env"], {"PATH": "/usr/bin"})
        self.assertEqual(mock_run.call_args_list[1].kwargs["input"], "old-primary")
        self.assertEqual(mock_run.call_args_list[1].kwargs["env"], {"PATH": "/usr/bin"})

    def test_get_clipboard_backend_prefers_wl_tools_on_wayland(self):
        with patch("platform_keyboard._is_linux_wayland", return_value=True):
            with patch("platform_keyboard.shutil.which", side_effect=lambda command: f"/usr/bin/{command}"):
                self.assertIsInstance(platform_keyboard._get_clipboard_backend(), platform_keyboard._WlClipboardBackend)

    def test_get_clipboard_backend_falls_back_to_pyperclip(self):
        with patch("platform_keyboard._is_linux_wayland", return_value=True):
            with patch("platform_keyboard.shutil.which", return_value=None):
                self.assertIsInstance(
                    platform_keyboard._get_clipboard_backend(),
                    platform_keyboard._PyperclipClipboardBackend,
                )

    def test_x11_png_is_restored_without_converting_it_to_text(self):
        # xclip 可能把截图原样返回给 pyperclip 的文本请求，错误对象仍含原字节。
        png = (Path(__file__).resolve().parents[1] / "assets" / "icon_1024.png").read_bytes()
        error = UnicodeDecodeError("utf-8", png, 0, 1, "invalid start byte")
        with (
            patch("platform_keyboard.get_platform", return_value="linux"),
            patch("platform_keyboard.is_wayland_session", return_value=False),
            patch("platform_keyboard.shutil.which", return_value="/usr/bin/xclip"),
            patch("pyperclip.paste", side_effect=[error, "新文字", "新文字"]),
            patch("pyperclip.copy") as copy,
            patch("platform_keyboard.subprocess.run") as run,
            patch("platform_keyboard.paste_from_clipboard") as paste,
        ):
            platform_keyboard.type_text_at_cursor("新文字", restore_delay_sec=0)
        copy.assert_called_once_with("新文字")
        paste.assert_called_once_with()
        run.assert_called_once()
        self.assertEqual(run.call_args.args[0][-2:], ["image/png", "-in"])
        self.assertEqual(run.call_args.kwargs["input"], png)
        self.assertIs(run.call_args.kwargs["stdout"], platform_keyboard.subprocess.DEVNULL)

    def test_x11_image_only_selection_is_distinct_from_empty_text(self):
        backend = platform_keyboard._X11ClipboardBackend()
        png = backend._PNG + b"sample"
        with (
            patch("pyperclip.paste", return_value=""),
            patch.object(backend, "_xclip", side_effect=[b"TARGETS\nimage/png\n", png, b""]),
        ):
            self.assertEqual(backend.paste(), png)
            self.assertEqual(backend.paste(), "")

    def test_x11_unrecognized_binary_or_changed_owner_aborts_before_overwrite(self):
        backend = platform_keyboard._X11ClipboardBackend()
        error = UnicodeDecodeError("utf-8", b"\xff", 0, 1, "invalid start byte")
        with (
            patch("platform_keyboard.ensure_runtime_supported"),
            patch("platform_keyboard._get_clipboard_backend", return_value=backend),
            patch("pyperclip.paste", side_effect=[error, ""]),
            patch.object(backend, "_xclip", side_effect=[b"image/png\n", b"text"]),
            patch.object(backend, "copy") as copy,
            patch("platform_keyboard.paste_from_clipboard") as paste,
        ):
            for expected in (UnicodeDecodeError, RuntimeError):
                with self.assertRaises(expected):
                    platform_keyboard.type_text_at_cursor("新文字", restore_delay_sec=0)
        copy.assert_not_called()
        paste.assert_not_called()

    def test_x11_new_screenshot_taken_during_paste_wins(self):
        # 末次读取出现新的截图时，不能把之前的文字重新写回用户剪贴板。
        backend = platform_keyboard._X11ClipboardBackend()
        error = UnicodeDecodeError("utf-8", backend._PNG, 0, 1, "invalid start byte")
        with (
            patch("platform_keyboard.ensure_runtime_supported"),
            patch("platform_keyboard._get_clipboard_backend", return_value=backend),
            patch("pyperclip.paste", side_effect=["旧文字", "新文字", error]),
            patch.object(backend, "copy") as copy,
            patch("platform_keyboard.paste_from_clipboard"),
        ):
            platform_keyboard.type_text_at_cursor("新文字", restore_delay_sec=0)
        copy.assert_called_once_with("新文字")

    def test_press_enter_windows_prefers_sendinput(self):
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._is_linux_wayland", return_value=False):
                with patch("platform_keyboard.get_platform", return_value="windows"):
                    with patch("platform_keyboard._press_enter_windows") as mock_windows:
                        platform_keyboard.press_enter()
        mock_windows.assert_called_once()

    def test_press_enter_windows_falls_back_to_pyautogui(self):
        backend = MagicMock()
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._is_linux_wayland", return_value=False):
                with patch("platform_keyboard.get_platform", return_value="windows"):
                    with patch("platform_keyboard._press_enter_windows", side_effect=RuntimeError("boom")):
                        with patch("platform_keyboard._get_pyautogui", return_value=backend):
                            platform_keyboard.press_enter()
        backend.press.assert_called_once_with("enter")

    def test_press_enter_non_windows_uses_pyautogui(self):
        backend = MagicMock()
        with patch("platform_keyboard.ensure_runtime_supported"):
            with patch("platform_keyboard._is_linux_wayland", return_value=False):
                with patch("platform_keyboard.get_platform", return_value="linux"):
                    with patch("platform_keyboard._get_pyautogui", return_value=backend):
                        platform_keyboard.press_enter()
        backend.press.assert_called_once_with("enter")


if __name__ == "__main__":
    unittest.main()
