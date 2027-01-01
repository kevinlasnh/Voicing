"""PC 端可调参数集中定义（超时 / 周期 / 缓存 TTL / 心跳 / 自适应阈值）。

默认配置随已有 assets 一起装入 PyInstaller，源码和发布版使用同一个只读文件。
VOICING_* 环境变量仍是发布后覆盖通道，启动时打印来源；缺项直接指出文件与键。
"""
from __future__ import annotations

import logging
import math
import os
from pathlib import Path
from typing import Any, Mapping

import yaml

ENV_PREFIX = "VOICING_"
LOGGER = logging.getLogger(__name__)

CONFIG_PATH = Path(__file__).resolve().parent / "assets" / "config.yaml"

_BOOL_TRUE = {"1", "true", "yes", "on"}
_BOOL_FALSE = {"0", "false", "no", "off"}


def _coerce(name: str, raw: str, default: Any) -> Any:
    """按默认值类型解析环境变量，非法值抛 ValueError 交给调用方回退。"""
    if isinstance(default, bool):
        lowered = raw.lower()
        if lowered in _BOOL_TRUE:
            return True
        if lowered in _BOOL_FALSE:
            return False
        raise ValueError("不是布尔值")
    if isinstance(default, int):
        value = int(raw)
        if value <= 0:
            raise ValueError("必须为正整数")
        return value
    if isinstance(default, float):
        value = float(raw)
        if not math.isfinite(value) or value < 0:
            raise ValueError("必须是非负有限数")
        if value == 0 and name not in {"AUTO_ENTER_SETTLE_DELAY_SEC", "TEXT_INPUT_RESTORE_DELAY_SEC", "NETWORK_SNAPSHOT_TTL_SEC", "TAILSCALE_PROBE_TTL_SEC"}:
            raise ValueError("周期或超时必须大于零")
        if name == "TRAY_DIM_OPACITY" and value >= 1:
            raise ValueError("暗帧透明度必须介于 0 与 1 之间")
        return value
    return raw


def load_effective_values(
    environ: Mapping[str, str] | None = None,
) -> tuple[dict[str, Any], dict[str, str]]:
    """解析生效参数，返回 ``(values, overrides)``；纯函数，便于单测。"""
    source = os.environ if environ is None else environ
    values: dict[str, Any] = {}
    overrides: dict[str, str] = {}
    for name, default in _DEFAULTS.items():
        env_name = ENV_PREFIX + name
        raw = source.get(env_name)
        if raw is None or not str(raw).strip():
            values[name] = default
            continue
        raw = str(raw).strip()
        try:
            values[name] = _coerce(name, raw, default)
        except (TypeError, ValueError) as exc:
            LOGGER.warning(
                "环境变量 %s=%r 无效（%s），使用默认值 %r",
                env_name,
                raw,
                exc,
                default,
            )
            values[name] = default
            continue
        overrides[name] = raw
    return values, overrides


def _groups() -> list[tuple[str, tuple[str, ...]]]:
    return [
        (
            "文本注入",
            ("AUTO_ENTER_SETTLE_DELAY_SEC", "TEXT_INPUT_RESTORE_DELAY_SEC",
             "X11_CLIPBOARD_TIMEOUT_SEC", "X11_CLIPBOARD_READ_ATTEMPTS"),
        ),
        (
            "网络/自适应",
            (
                "NETWORK_SNAPSHOT_TTL_SEC",
                "NETWORK_SNAPSHOT_POLL_SEC",
                "REBIND_CONFIRMATIONS",
                "TAILSCALE_PROBE_TTL_SEC",
                "TAILSCALE_PROBE_TIMEOUT_SEC",
                "SERVER_RETRY_DELAY_SEC",
            ),
        ),
        (
            "退出/生命周期",
            ("SERVER_SHUTDOWN_TIMEOUT_SEC", "APP_EXIT_JOIN_TIMEOUT_SEC"),
        ),
        (
            "WebSocket",
            (
                "WS_PING_INTERVAL_SEC",
                "WS_PING_TIMEOUT_SEC",
                "WS_CLOSE_TIMEOUT_SEC",
                "WS_MAX_SIZE_BYTES",
            ),
        ),
        (
            "UI",
            (
                "QR_REFRESH_INTERVAL_MS",
                "QR_PREWARM_DELAY_MS",
                "TRAY_ICON_UPDATE_INTERVAL_MS",
                "TRAY_ICON_CACHE_PX",
                "TRAY_STARTUP_GRACE_MS",
                "TRAY_STARTUP_POLL_MS",
                "TRAY_CONNECTION_STABLE_MS",
                "TRAY_DIM_OPACITY",
            ),
        ),
        ("日志", ("LOG_INTERFACE_ENUMERATIONS",)),
    ]


def _load_defaults(path: Path) -> dict[str, Any]:
    """按键的单位确定类型。即使配置写成 2 而非 2.0，秒数覆盖也允许小数。"""
    with path.open(encoding="utf-8") as handle:
        raw = yaml.safe_load(handle)
    defaults = {}
    for _, keys in _groups():
        for key in keys:
            if not isinstance(raw, dict) or key not in raw:
                raise ValueError(f"{path} 缺少必需参数 {key}")
            expected = (False if key == "LOG_INTERFACE_ENUMERATIONS" else
                        0.0 if key.endswith(("_SEC", "_OPACITY")) else 0)
            try:
                defaults[key] = _coerce(key, str(raw[key]), expected)
            except ValueError as exc:
                raise ValueError(f"{path} 参数 {key} 无效：{exc}") from exc
    return defaults


_DEFAULTS = _load_defaults(CONFIG_PATH)
_VALUES, _OVERRIDES = load_effective_values()

# 模块级生效常量：其它模块直接 ``import voicing_tuning as tuning`` 后按名取值。
AUTO_ENTER_SETTLE_DELAY_SEC = _VALUES["AUTO_ENTER_SETTLE_DELAY_SEC"]
TEXT_INPUT_RESTORE_DELAY_SEC = _VALUES["TEXT_INPUT_RESTORE_DELAY_SEC"]
X11_CLIPBOARD_TIMEOUT_SEC = _VALUES["X11_CLIPBOARD_TIMEOUT_SEC"]
X11_CLIPBOARD_READ_ATTEMPTS = _VALUES["X11_CLIPBOARD_READ_ATTEMPTS"]
NETWORK_SNAPSHOT_TTL_SEC = _VALUES["NETWORK_SNAPSHOT_TTL_SEC"]
NETWORK_SNAPSHOT_POLL_SEC = _VALUES["NETWORK_SNAPSHOT_POLL_SEC"]
REBIND_CONFIRMATIONS = _VALUES["REBIND_CONFIRMATIONS"]
TAILSCALE_PROBE_TTL_SEC = _VALUES["TAILSCALE_PROBE_TTL_SEC"]
TAILSCALE_PROBE_TIMEOUT_SEC = _VALUES["TAILSCALE_PROBE_TIMEOUT_SEC"]
SERVER_RETRY_DELAY_SEC = _VALUES["SERVER_RETRY_DELAY_SEC"]
SERVER_SHUTDOWN_TIMEOUT_SEC = _VALUES["SERVER_SHUTDOWN_TIMEOUT_SEC"]
APP_EXIT_JOIN_TIMEOUT_SEC = _VALUES["APP_EXIT_JOIN_TIMEOUT_SEC"]
WS_PING_INTERVAL_SEC = _VALUES["WS_PING_INTERVAL_SEC"]
WS_PING_TIMEOUT_SEC = _VALUES["WS_PING_TIMEOUT_SEC"]
WS_CLOSE_TIMEOUT_SEC = _VALUES["WS_CLOSE_TIMEOUT_SEC"]
WS_MAX_SIZE_BYTES = _VALUES["WS_MAX_SIZE_BYTES"]
QR_REFRESH_INTERVAL_MS = _VALUES["QR_REFRESH_INTERVAL_MS"]
QR_PREWARM_DELAY_MS = _VALUES["QR_PREWARM_DELAY_MS"]
TRAY_STARTUP_GRACE_MS = _VALUES["TRAY_STARTUP_GRACE_MS"]
TRAY_STARTUP_POLL_MS = _VALUES["TRAY_STARTUP_POLL_MS"]
TRAY_ICON_UPDATE_INTERVAL_MS = _VALUES["TRAY_ICON_UPDATE_INTERVAL_MS"]
TRAY_ICON_CACHE_PX = _VALUES["TRAY_ICON_CACHE_PX"]
TRAY_CONNECTION_STABLE_MS = _VALUES["TRAY_CONNECTION_STABLE_MS"]
TRAY_DIM_OPACITY = _VALUES["TRAY_DIM_OPACITY"]
LOG_INTERFACE_ENUMERATIONS = _VALUES["LOG_INTERFACE_ENUMERATIONS"]


def format_effective_tuning() -> list[str]:
    """返回每行一个分组的生效参数文本；覆盖项标记 ``env`` 来源。"""
    lines = []
    for group, names in _groups():
        rendered = []
        for name in names:
            source = "env" if name in _OVERRIDES else "默认"
            rendered.append(f"{name}={_VALUES[name]!r}({source})")
        lines.append(f"{ENV_PREFIX}* 可调参数[{group}]: " + " ".join(rendered))
    if _OVERRIDES:
        lines.append(
            "环境变量覆盖: "
            + ", ".join(f"{ENV_PREFIX}{name}={value}" for name, value in _OVERRIDES.items())
        )
    return lines


def log_effective_tuning(logger: logging.Logger | None = None) -> None:
    """启动时把生效参数写入日志，便于现场确认实际使用的阈值。"""
    target = logger or LOGGER
    target.info("可调参数生效值（可用 VOICING_* 环境变量覆盖）:")
    for line in format_effective_tuning():
        target.info("  %s", line)
