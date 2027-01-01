"""在私有 Xvfb + D-Bus 会话内操作发布二进制，覆盖离屏单测无法触发的 XCB 建窗路径。"""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib


WATCHER = "org.kde.StatusNotifierWatcher"


class TrayHost(dbus.service.Object):
    """代替 GNOME 扩展注册 SNI。菜单、信号、窗口和退出全部由待发布程序自己实现。"""

    service = None

    # Qt 会先内省属性。只提供 RegisterStatusNotifierItem 会被当作不支持托盘。
    @dbus.service.method("org.freedesktop.DBus.Introspectable", out_signature="s")
    def Introspect(self):
        return (
            '<node><interface name="org.kde.StatusNotifierWatcher">'
            '<property name="IsStatusNotifierHostRegistered" type="b" access="read"/>'
            '<method name="RegisterStatusNotifierItem"><arg direction="in" type="s"/></method>'
            '</interface></node>'
        )

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="ss", out_signature="v")
    def Get(self, interface, name):
        return dbus.Boolean(interface == WATCHER and name == "IsStatusNotifierHostRegistered")

    @dbus.service.method(WATCHER, in_signature="s")
    def RegisterStatusNotifierItem(self, service):
        self.service = str(service)


def check(binary: Path, home: Path):
    DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus()
    name = dbus.service.BusName(WATCHER, bus, do_not_queue=True)
    host = TrayHost(name, "/StatusNotifierWatcher")
    env = dict(os.environ, HOME=str(home), XDG_CONFIG_HOME=str(home / "config"),
               XDG_SESSION_TYPE="x11", XDG_CURRENT_DESKTOP="ubuntu:GNOME", QT_QPA_PLATFORM="xcb")
    # 不能靠外部变量替程序修好 WM_CLASS。尤其要覆盖从 GNOME 启动、没有参数的场景。
    for key in ("WAYLAND_DISPLAY", "RESOURCE_NAME", "QT_XCB_GL_INTEGRATION"):
        env.pop(key, None)
    process = subprocess.Popen([str(binary)], env=env)
    loop = GLib.MainLoop()
    process_id = None
    phase = "register"
    error = None

    def step():
        nonlocal phase, process_id, error
        try:
            if process.poll() is not None:
                if phase != "quit" or process.returncode:
                    raise RuntimeError(f"Voicing 在 {phase} 阶段退出，返回码 {process.returncode}")
                loop.quit()
                return False
            if not host.service or phase == "quit":
                return True
            menu = dbus.Interface(bus.get_object(host.service, "/MenuBar"), "com.canonical.dbusmenu")
            if process_id is None:
                # PyInstaller onefile 有父子进程，真正持有窗口的是注册 SNI 的子进程。
                daemon = bus.get_object("org.freedesktop.DBus", "/org/freedesktop/DBus")
                process_id = str(daemon.GetConnectionUnixProcessID(
                    host.service, dbus_interface="org.freedesktop.DBus",
                ))
                if not Path("/proc", process_id, "exe").samefile(binary):
                    raise RuntimeError("托盘不属于被测成品")

            def click(label):
                items = menu.GetLayout(0, -1, [])[1][2]
                action = next(i for i, props, _ in items if props["label"] == label)
                menu.Event(action, "clicked", dbus.Int32(0, variant_level=1), dbus.UInt32(0))

            if phase == "register":
                click("显示 QR 码")
                phase = "open"
                return True
            result = subprocess.run(
                ["xdotool", "search", "--onlyvisible", "--all", "--pid", process_id, "--class", "^Voicing$"],
                capture_output=True, text=True,
            )
            if result.returncode not in (0, 1):
                raise RuntimeError(result.stderr)
            windows = result.stdout.splitlines()
            if phase in ("open", "reopen") and windows:
                window, = windows
                print(f"{phase}: visible QR window for Voicing", flush=True)
                subprocess.run(["xdotool", "windowfocus", window, "key", "Escape"], check=True)
                phase = "closed" if phase == "open" else "finished"
            elif phase == "closed" and not windows:
                click("显示 QR 码")
                phase = "reopen"
            elif phase == "finished" and not windows:
                click("退出应用")
                phase = "quit"
            return True
        except Exception as exc:
            # GLib 默认只打印回调异常，必须回传主线程让 CI 以非零状态中止发布。
            error = exc
            loop.quit()
            return False

    try:
        # 实际桌面事件驱动，轮询只用于观察跨进程的窗口映射。CI 在外层限制总时间。
        GLib.timeout_add(50, step)
        loop.run()
        if error:
            raise error
    finally:
        if process.poll() is None:
            process.terminate()
            process.wait()
    print("Packaged X11 tray: open, dismiss, reopen and exit passed")


if __name__ == "__main__":
    # 禁止占用用户自己的桌面托盘。xvfb-run 会创建独立的 Xauthority。
    if "xvfb-run" not in os.environ.get("XAUTHORITY", "") or not os.environ.get("DBUS_SESSION_BUS_ADDRESS"):
        raise SystemExit("请在 xvfb-run -a dbus-run-session 下运行")
    with tempfile.TemporaryDirectory(prefix="voicing-qr-test-") as folder:
        check(Path(sys.argv[1]).resolve(strict=True), Path(folder))
