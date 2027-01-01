from __future__ import annotations

import ctypes
import logging
import shutil
import subprocess
import threading
import time
import uuid
from contextlib import closing
from dataclasses import dataclass
from typing import Any, Callable

import voicing_tuning as tuning
from platform_utils import ensure_runtime_supported, get_platform, is_wayland_session, system_subprocess_env


_PYAUTOGUI = None
_PORTAL_BACKEND = None

KEY_STATE_RELEASED = 0
KEY_STATE_PRESSED = 1

KEYSYM_RETURN = 0xFF0D
KEYSYM_CTRL_L = 0xFFE3
KEYSYM_V = 0x0076

REMOTE_DESKTOP_DEVICE_KEYBOARD = 1
PORTAL_REQUEST_TIMEOUT_MS = 60000

# 2026-09-25 起 Wayland 输入统一走 Ctrl+V。
# 历史背景：v2.9.5 ~ v2.9.9 曾用 AT-SPI 采样投票判断当前焦点是终端还是普通窗口，再决定发
# Ctrl+V（普通窗口）还是 Ctrl+Shift+V（终端）。该判定在 GNOME Wayland 冷启动、GNOME Shell
# 抢占焦点、辅助功能总线未就绪等场景下会误判，而且每次粘贴最多要等 500ms 采样窗口。
# 用户确认不再使用终端内的 agent，终端粘贴场景整体移除，因此这里彻底删掉了 AT-SPI 焦点探测、
# terminal 名称名单、terminal 焦点缓存和粘贴模式枚举，避免死代码继续误导后续维护。
# 万一将来要恢复终端粘贴，请从 git 历史取回 v2.9.9 的 pc/platform_keyboard.py。


def _dbus_uint(value: int):
    """Build a D-Bus ``u`` (uint32) argument.

    PyQt5 marshals a plain Python ``int`` as signed int32 ('i'). Several XDG
    RemoteDesktop portal fields (e.g. ``SelectDevices`` ``types`` and the
    ``state`` arg of ``NotifyKeyboardKeysym``) require unsigned 'u', so we
    build a typed ``QDBusArgument`` to force the right signature. This is used
    for top-level call arguments; for values inside an ``a{sv}`` map wrap the
    result via :func:`_dbus_uint_variant`.
    """
    from PyQt5.QtCore import QMetaType
    from PyQt5.QtDBus import QDBusArgument

    arg = QDBusArgument()
    arg.add(value, QMetaType.UInt)
    return arg


def _dbus_uint_variant(value: int):
    """uint32 wrapped as a variant, for use as a value in an ``a{sv}`` map."""
    from PyQt5.QtCore import QVariant

    return QVariant(_dbus_uint(value))


def _get_pyautogui():
    global _PYAUTOGUI
    if _PYAUTOGUI is None:
        import pyautogui

        pyautogui.FAILSAFE = False
        pyautogui.PAUSE = 0.01
        _PYAUTOGUI = pyautogui
    return _PYAUTOGUI


def _is_linux_wayland() -> bool:
    return get_platform() == "linux" and is_wayland_session()


def get_paste_hotkey() -> tuple[str, str]:
    return ("command", "v") if get_platform() == "darwin" else ("ctrl", "v")


def press_enter() -> None:
    ensure_runtime_supported()
    if _is_linux_wayland():
        _get_remote_desktop_portal_backend().press_enter()
        return

    if get_platform() == "windows":
        try:
            _press_enter_windows()
            return
        except Exception:
            pass

    _get_pyautogui().press("enter")


def paste_from_clipboard() -> None:
    ensure_runtime_supported()
    if _is_linux_wayland():
        _get_remote_desktop_portal_backend().paste_from_clipboard()
        return

    _get_pyautogui().hotkey(*get_paste_hotkey(), interval=0.02)


def _paste_primary_selection_if_supported() -> str | None:
    if not _is_linux_wayland() or not shutil.which("wl-paste"):
        return None
    try:
        return subprocess.check_output(
            ["wl-paste", "--primary", "--no-newline"],
            env=system_subprocess_env(),
            text=True,
            stderr=subprocess.DEVNULL,
        )
    except Exception:
        return None


def _copy_to_primary_selection_if_supported(text: str) -> bool:
    if not _is_linux_wayland() or not shutil.which("wl-copy"):
        return False
    try:
        subprocess.run(
            ["wl-copy", "--primary"],
            input=text,
            env=system_subprocess_env(),
            text=True,
            check=True,
        )
        return True
    except Exception:
        return False


def type_text_at_cursor(
    text: str,
    auto_enter: bool = False,
    enter_delay_sec: float = 0.2,
    restore_delay_sec: float = 0.1,
    may_continue: Callable[[], bool] | None = None,
) -> None:
    """仅在仍持有本次粘贴内容时恢复旧文本或 X11 截图，保留用户中途的复制操作。"""
    ensure_runtime_supported()
    clipboard = _get_clipboard_backend()
    if isinstance(clipboard, _X11ClipboardBackend):
        # 同一次输入复用一个到 X 服务器的连接。不同请求之间不保留窗口、
        # 所有权或草稿信息，失败时也会释放连接。
        with closing(clipboard.open_display()):
            _apply_text(clipboard, text, auto_enter, enter_delay_sec, restore_delay_sec, may_continue)
    else:
        _apply_text(clipboard, text, auto_enter, enter_delay_sec, restore_delay_sec, may_continue)


def _apply_text(clipboard, text, auto_enter, enter_delay_sec, restore_delay_sec, may_continue):

    def check_active() -> None:
        # 剪贴板读取、热键模拟和等待均可能跨越一次暂停/恢复。逐步核验
        # 本次输入的许可，防止已经排队的按键在关掉同步后继续执行。
        if may_continue is not None and not may_continue():
            raise InterruptedError("同步已暂停或连接代次已变化")
        if isinstance(clipboard, _X11ClipboardBackend):
            clipboard.check_focus()

    check_active()
    old_clipboard = clipboard.paste()
    old_primary = _paste_primary_selection_if_supported()

    copied = False
    copied_primary = False
    try:
        check_active()
        clipboard.copy(text)
        copied = True
        copied_primary = _copy_to_primary_selection_if_supported(text)
        # 某些系统剪贴板后端写入失败时不抛异常，不能误把用户原内容粘贴出去。
        if clipboard.paste() != text:
            raise RuntimeError("剪贴板写入校验未通过")
        check_active()
        paste_from_clipboard()

        if auto_enter:
            threading.Event().wait(enter_delay_sec)
            check_active()
            press_enter()
    finally:
        if copied:
            threading.Event().wait(restore_delay_sec)
            try:
                # 即使用户刚好复制了相同的文字，只要 X11 所有者已变化，也不能
                # 恢复旧内容。读取新剪贴板前先判断，避免再等一个失联窗口。
                can_restore = not isinstance(clipboard, _X11ClipboardBackend) or clipboard.still_owner()
                if can_restore and clipboard.paste() == text and old_clipboard != text:
                    clipboard.copy(old_clipboard)
            except Exception as exc:
                # 恢复失败不能覆盖用户刚复制的内容，也不能把已执行的粘贴当作
                # 可重试的失败。只记异常类型，剪贴板字节和语音正文都不落日志。
                logging.warning("剪贴板恢复未完成，已停止写入: %s", type(exc).__name__)
        if (copied_primary and old_primary is not None
                and _paste_primary_selection_if_supported() == text):
            _copy_to_primary_selection_if_supported(old_primary)


class _PyperclipClipboardBackend:
    def paste(self) -> str:
        import pyperclip

        return pyperclip.paste()

    def copy(self, text: str) -> None:
        import pyperclip

        pyperclip.copy(text)


class ClipboardUnavailable(TimeoutError):
    """仅表示粘贴前剪贴板无响应。按键后的恢复错误不能作为重发依据。"""

    def __init__(self, message: str, target: str | None = None):
        super().__init__(message)
        self.target = target


class _X11ClipboardBackend:
    """X11 文本和截图共用有时限的读写，避免一个无响应的选择区占住输入线程。"""

    _PNG = b"\x89PNG\r\n\x1a\n"
    _text_formats = ("UTF8_STRING", "text/plain;charset=utf-8", "text/plain", "STRING", "TEXT")

    @staticmethod
    def _xclip(target: str, *, timeout: float, data: bytes | None = None) -> bytes:
        # 写入时 xclip 会派生持有选择区的子进程。不能让它保留管道写端，
        # 否则父进程会一直等待下一次复制。图片始终只在内存和管道中传递。
        reading = data is None
        return subprocess.run(
            ["xclip", "-selection", "clipboard", "-target", target, "-out" if reading else "-in"],
            input=data, stdout=subprocess.PIPE if reading else subprocess.DEVNULL,
            stderr=subprocess.DEVNULL, env=system_subprocess_env(),
            timeout=timeout, check=True,
        ).stdout or b""

    @staticmethod
    def _display():
        # Windows 无需安装或导入 Xlib。只向 X 服务器查询窗口编号，
        # 不在这里向剪贴板所有者发起可能无限等待的内容请求。
        from Xlib.display import Display

        return Display()

    def open_display(self):
        self.display = self._display()
        self.selection = self.display.intern_atom("CLIPBOARD")
        self.focus = self.display.get_input_focus().focus
        self.owner = None
        return self.display

    def check_focus(self) -> None:
        if self.display.get_input_focus().focus != self.focus:
            raise InterruptedError("剪贴板操作期间输入焦点已切换，已取消后续按键")

    def still_owner(self) -> bool:
        return self.owner is not None and self.owner == self.display.get_selection_owner(self.selection)

    def paste(self) -> str | bytes:
        # 仅确实没有所有者时才按空剪贴板处理，xclip 失败不能当成空文本。
        self.owner = self.display.get_selection_owner(self.selection)
        if not self.owner:
            return ""
        value = self._read_with_retry()
        if not self.still_owner():
            raise RuntimeError("读取期间剪贴板所有者变化，已保留当前剪贴板")
        return value

    def _read_with_retry(self) -> str | bytes:
        # 一次快照内的格式查询、内容读取和重试共用预算。超时由 subprocess.run
        # 终止并回收那次读取进程。只重开只读请求，不重复写入或模拟按键。
        attempts = tuning.X11_CLIPBOARD_READ_ATTEMPTS
        deadline = time.monotonic() + tuning.X11_CLIPBOARD_TIMEOUT_SEC
        skip = None
        for remaining in range(attempts, 1, -1):
            now = time.monotonic()
            try:
                return self._read_selection(now + (deadline - now) / remaining, skip)
            except ClipboardUnavailable as exc:
                if time.monotonic() >= deadline:
                    raise
                # 部分所有者只响应一种文本表示。优先改读它声明的其他文本
                # 格式。仅在格式查询本身超时时，直接尝试标准 UTF-8 请求。
                skip = exc.target
                logging.warning("X11 剪贴板读取超时: 格式=%s 剩余次数=%d", skip, remaining - 1)
        return self._read_selection(deadline, skip)

    def _read_selection(self, deadline: float, skip: str | None) -> str | bytes:
        def read(target: str) -> bytes:
            try:
                return self._xclip(target, timeout=max(0, deadline - time.monotonic()))
            except subprocess.TimeoutExpired as exc:
                raise ClipboardUnavailable(f"读取 {target} 超时", target) from exc

        if skip == "TARGETS":
            raw = read("UTF8_STRING")
            # 无格式信息时无法判断空响应是空文本还是未识别的二进制数据。
            if not raw:
                raise ClipboardUnavailable("无法确认剪贴板格式")
            return raw if raw.startswith(self._PNG) else raw.decode("utf-8")
        targets = read("TARGETS").splitlines()
        # 截图来源不一定响应文本请求。先看支持的格式，避免对仅有
        # image/png 的窗口发出会一直等不到答复的 UTF8_STRING 请求。
        formats = [target for target in self._text_formats if target.encode() in targets]
        if formats:
            target = next((fmt for fmt in formats if fmt != skip), formats[0])
            raw = read(target)
            if raw.startswith(self._PNG):
                return raw
            if raw or b"image/png" not in targets:
                return raw.decode("utf-8")
        if b"image/png" in targets:
            image = read("image/png")
            if image.startswith(self._PNG):
                return image
        raise RuntimeError("剪贴板格式不支持或已变化，已保留当前剪贴板")

    def copy(self, text: str | bytes) -> None:
        # pyperclip 的 xclip 文本路径会无限等待，写入失败也不检查退出码。
        target, data = ("image/png", text) if isinstance(text, bytes) else ("UTF8_STRING", text.encode())
        try:
            self._xclip(target, timeout=tuning.X11_CLIPBOARD_TIMEOUT_SEC, data=data)
        except subprocess.TimeoutExpired as exc:
            raise ClipboardUnavailable("写入超时") from exc


class _WlClipboardBackend:
    def paste(self) -> str:
        return subprocess.check_output(
            ["wl-paste", "--no-newline"],
            env=system_subprocess_env(),
            text=True,
        )

    def copy(self, text: str) -> None:
        subprocess.run(
            ["wl-copy"],
            input=text,
            env=system_subprocess_env(),
            text=True,
            check=True,
        )


def _get_clipboard_backend():
    if _is_linux_wayland() and shutil.which("wl-copy") and shutil.which("wl-paste"):
        return _WlClipboardBackend()
    if get_platform() == "linux" and not _is_linux_wayland():
        if not shutil.which("xclip"):
            # 独立版缺少依赖时不能退回无超时的系统剪贴板调用。
            raise RuntimeError("Linux X11 输入需要安装 xclip")
        return _X11ClipboardBackend()
    return _PyperclipClipboardBackend()


def _get_remote_desktop_portal_backend():
    global _PORTAL_BACKEND
    if _PORTAL_BACKEND is None:
        _PORTAL_BACKEND = RemoteDesktopPortalKeyboardBackend()
    return _PORTAL_BACKEND


@dataclass
class _PortalRequestResult:
    response_code: int | None = None
    results: dict[str, Any] | None = None
    timed_out: bool = False


class RemoteDesktopPortalKeyboardBackend:
    """Keyboard backend for GNOME Wayland through XDG RemoteDesktop portal."""

    def __init__(self, request_timeout_ms: int = PORTAL_REQUEST_TIMEOUT_MS):
        self._session_handle: str | None = None
        self._request_timeout_ms = request_timeout_ms
        self._lock = threading.RLock()

    def is_available(self) -> bool:
        try:
            return self._available_device_types() & REMOTE_DESKTOP_DEVICE_KEYBOARD != 0
        except Exception:
            return False

    def paste_from_clipboard(self) -> None:
        # Wayland 下固定发送 Ctrl+V：不再做焦点探测，普通窗口与终端共用同一快捷键。
        self._ensure_started()
        self._send_key_sequence(_ctrl_v_sequence())

    def press_enter(self) -> None:
        self._ensure_started()
        self._send_key_sequence(
            (
                (KEYSYM_RETURN, KEY_STATE_PRESSED),
                (KEYSYM_RETURN, KEY_STATE_RELEASED),
            )
        )

    def _ensure_started(self) -> None:
        with self._lock:
            if self._session_handle:
                return

            if not self.is_available():
                raise RuntimeError(
                    "当前 Wayland 会话没有可用的 RemoteDesktop portal 键盘能力。"
                    "请确认 xdg-desktop-portal 与 GNOME portal 正在运行。"
                )

            session_token = "voicing" + uuid.uuid4().hex
            create_results = self._call_request(
                "CreateSession",
                {
                    "session_handle_token": session_token,
                },
            )
            session_handle = create_results.get("session_handle")
            if not session_handle:
                raise RuntimeError("RemoteDesktop portal 未返回 session handle。")
            self._session_handle = str(session_handle)

            try:
                self._call_request(
                    "SelectDevices",
                    self._dbus_object_path(self._session_handle),
                    {
                        "types": _dbus_uint_variant(REMOTE_DESKTOP_DEVICE_KEYBOARD),
                    },
                )
                self._call_request(
                    "Start",
                    self._dbus_object_path(self._session_handle),
                    "",
                    {},
                )
            except Exception:
                self._session_handle = None
                raise

    def _send_key_sequence(self, sequence: tuple[tuple[int, int], ...]) -> None:
        session_handle = self._session_handle
        if not session_handle:
            raise RuntimeError("RemoteDesktop portal session 尚未启动。")

        iface = self._remote_desktop_interface()
        for keysym, state in sequence:
            reply = iface.call(
                "NotifyKeyboardKeysym",
                self._dbus_object_path(session_handle),
                {},
                int(keysym),
                _dbus_uint(int(state)),
            )
            if reply.errorMessage():
                self._session_handle = None
                raise RuntimeError(f"RemoteDesktop portal 键盘事件失败: {reply.errorMessage()}")

    def _call_request(self, method_name: str, *args):
        app, event_loop, timer, qobject, pyqt_slot, qdbus_connection, qdbus_interface = self._qt_imports()
        _ = app

        bus = qdbus_connection.sessionBus()
        if not bus.isConnected():
            raise RuntimeError("无法连接到 D-Bus session bus。")

        handle_token = "voicing" + uuid.uuid4().hex
        request_path = self._request_path(bus, handle_token)
        result = _PortalRequestResult()

        class RequestReceiver(qobject):
            @pyqt_slot("uint", "QVariantMap")
            def response(self, response_code, results):
                result.response_code = int(response_code)
                result.results = dict(results)
                loop.quit()

        receiver = RequestReceiver()
        connected = bus.connect(
            "",
            request_path,
            "org.freedesktop.portal.Request",
            "Response",
            receiver.response,
        )
        if not connected:
            raise RuntimeError("无法监听 RemoteDesktop portal 请求响应。")

        loop = event_loop()
        timeout = timer()
        timeout.setSingleShot(True)

        def on_timeout():
            result.timed_out = True
            loop.quit()

        timeout.timeout.connect(on_timeout)
        timeout.start(self._request_timeout_ms)

        call_args = list(args)
        options = dict(call_args[-1]) if call_args and isinstance(call_args[-1], dict) else {}
        options["handle_token"] = handle_token
        if call_args and isinstance(call_args[-1], dict):
            call_args[-1] = options
        else:
            call_args.append(options)

        iface = self._remote_desktop_interface()
        reply = iface.call(method_name, *call_args)
        if reply.errorMessage():
            timeout.stop()
            bus.disconnect(
                "",
                request_path,
                "org.freedesktop.portal.Request",
                "Response",
                receiver.response,
            )
            raise RuntimeError(f"RemoteDesktop portal {method_name} 调用失败: {reply.errorMessage()}")

        loop.exec()
        timeout.stop()
        bus.disconnect(
            "",
            request_path,
            "org.freedesktop.portal.Request",
            "Response",
            receiver.response,
        )

        if result.timed_out:
            raise RuntimeError(f"RemoteDesktop portal {method_name} 请求超时。")
        if result.response_code != 0:
            raise RuntimeError(f"RemoteDesktop portal {method_name} 请求被拒绝或取消。")
        return result.results or {}

    def _available_device_types(self) -> int:
        _app, _event_loop, _timer, _qobject, _pyqt_slot, qdbus_connection, qdbus_interface = self._qt_imports()
        bus = qdbus_connection.sessionBus()
        if not bus.isConnected():
            return 0
        iface = qdbus_interface(
            "org.freedesktop.portal.Desktop",
            "/org/freedesktop/portal/desktop",
            "org.freedesktop.DBus.Properties",
            bus,
        )
        reply = iface.call("Get", "org.freedesktop.portal.RemoteDesktop", "AvailableDeviceTypes")
        if reply.errorMessage() or not reply.arguments():
            return 0
        return int(reply.arguments()[0])

    def _remote_desktop_interface(self):
        _app, _event_loop, _timer, _qobject, _pyqt_slot, qdbus_connection, qdbus_interface = self._qt_imports()
        return qdbus_interface(
            "org.freedesktop.portal.Desktop",
            "/org/freedesktop/portal/desktop",
            "org.freedesktop.portal.RemoteDesktop",
            qdbus_connection.sessionBus(),
        )

    def _dbus_object_path(self, path: str):
        from PyQt5.QtDBus import QDBusObjectPath

        return QDBusObjectPath(path)

    def _request_path(self, bus, handle_token: str) -> str:
        unique_name = bus.baseService().replace(":", "").replace(".", "_")
        return f"/org/freedesktop/portal/desktop/request/{unique_name}/{handle_token}"

    def _qt_imports(self):
        from PyQt5.QtCore import QCoreApplication, QEventLoop, QObject, QTimer, pyqtSlot
        from PyQt5.QtDBus import QDBusConnection, QDBusInterface

        app = QCoreApplication.instance()
        if app is None:
            app = QCoreApplication([])
        return app, QEventLoop, QTimer, QObject, pyqtSlot, QDBusConnection, QDBusInterface


def _ctrl_v_sequence() -> tuple[tuple[int, int], ...]:
    """Wayland portal 唯一使用的粘贴序列：Ctrl+V。

    2026-09-25 起不再按焦点在 Ctrl+V / Ctrl+Shift+V 之间切换，
    原因见文件顶部 KEYSYM 常量区的改动说明。
    """
    return (
        (KEYSYM_CTRL_L, KEY_STATE_PRESSED),
        (KEYSYM_V, KEY_STATE_PRESSED),
        (KEYSYM_V, KEY_STATE_RELEASED),
        (KEYSYM_CTRL_L, KEY_STATE_RELEASED),
    )


def _press_enter_windows() -> None:
    input_keyboard = 1
    keyeventf_keyup = 0x0002
    vk_return = 0x0D
    ulong_ptr = ctypes.c_ulonglong if ctypes.sizeof(ctypes.c_void_p) == 8 else ctypes.c_ulong

    class KEYBDINPUT(ctypes.Structure):
        _fields_ = [
            ("wVk", ctypes.c_ushort),
            ("wScan", ctypes.c_ushort),
            ("dwFlags", ctypes.c_ulong),
            ("time", ctypes.c_ulong),
            ("dwExtraInfo", ulong_ptr),
        ]

    class _INPUTUNION(ctypes.Union):
        _fields_ = [("ki", KEYBDINPUT)]

    class INPUT(ctypes.Structure):
        _anonymous_ = ("data",)
        _fields_ = [
            ("type", ctypes.c_ulong),
            ("data", _INPUTUNION),
        ]

    def build_keyboard_input(vk_code: int, flags: int = 0) -> "INPUT":
        return INPUT(
            type=input_keyboard,
            ki=KEYBDINPUT(
                wVk=vk_code,
                wScan=0,
                dwFlags=flags,
                time=0,
                dwExtraInfo=0,
            ),
        )

    inputs = (
        build_keyboard_input(vk_return),
        build_keyboard_input(vk_return, keyeventf_keyup),
    )
    sent = ctypes.windll.user32.SendInput(
        len(inputs),
        (INPUT * len(inputs))(*inputs),
        ctypes.sizeof(INPUT),
    )
    if sent != len(inputs):
        raise ctypes.WinError(ctypes.get_last_error())
