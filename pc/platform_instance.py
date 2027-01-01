from __future__ import annotations

import ctypes
import sys
from pathlib import Path

from PyQt5.QtWidgets import QApplication, QMessageBox

from platform_utils import configure_frozen_xcb, get_data_dir, get_platform, is_wayland_session


MUTEX_NAME = "Voicing_SingleInstance_Mutex"
_windows_mutex_handle = None
_lock_handle = None


def check_single_instance() -> bool:
    global _windows_mutex_handle, _lock_handle

    if get_platform() == "windows":
        kernel32 = ctypes.windll.kernel32
        mutex = kernel32.CreateMutexW(None, False, MUTEX_NAME)
        last_error = kernel32.GetLastError()
        if last_error == 183:
            kernel32.CloseHandle(mutex)
            return False
        _windows_mutex_handle = mutex
        return True

    import fcntl

    data_dir = get_data_dir()
    data_dir.mkdir(parents=True, exist_ok=True)
    lock_path = Path(data_dir) / "voicing.lock"
    lock_handle = lock_path.open("w", encoding="utf-8")
    try:
        fcntl.flock(lock_handle.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        lock_handle.close()
        return False

    _lock_handle = lock_handle
    return True


def get_or_create_application(argv: list[str] | None = None) -> QApplication:
    """托盘和启动提示框共用同一个 Qt 初始化入口，覆盖首个可见窗口的所有路径。"""
    existing = QApplication.instance()
    if existing is not None:
        return existing

    # Qt 会消费自己的命令行参数。传独立列表，保留业务侧的 --dev 及原始 sys.argv。
    args = list(argv or sys.argv[:1] or ["voicing"])
    x11 = get_platform() == "linux" and not is_wayland_session()
    if x11:
        configure_frozen_xcb()
        # XCB 第一次显示顶层窗口才设置 WM_CLASS。显式提供实例名和应用名，
        # 避免 Qt 从延迟读取的 argv 推导名称，导致托盘正常但点「显示 QR 码」
        # 时在 QCoreApplication::arguments() 内崩溃。保留用户明确指定的实例名。
        if "-name" not in args and "--name" not in args:
            args[1:1] = ["-name", "voicing"]
    app = QApplication(args)
    if x11:
        app.setApplicationName("Voicing")
        app.setDesktopFileName("voicing")
    return app


def show_already_running_message() -> None:
    if get_platform() == "windows":
        ctypes.windll.user32.MessageBoxW(
            0,
            "Voicing 已经在运行中！\n\n请查看系统托盘图标。\n\nVoicing is already running!\nPlease check the system tray.",
            "Voicing",
            0x40,
        )
        return

    owns_app = QApplication.instance() is None
    app = get_or_create_application()
    QMessageBox.information(
        None,
        "Voicing",
        "Voicing 已经在运行中！\n\n请查看系统托盘图标。\n\nVoicing is already running!\nPlease check the system tray.",
    )
    if owns_app:
        app.quit()
