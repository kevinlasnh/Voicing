DEFAULT_SERVER_IP = "192.168.137.1"
WEBSOCKET_PORT = 9527
UDP_BROADCAST_PORT = 9530

UDP_DISCOVERY_TYPE = "voice_coding_server"

TYPE_TEXT = "text"
TYPE_PING = "ping"
TYPE_CONNECTED = "connected"
TYPE_ACK = "ack"
TYPE_PONG = "pong"
TYPE_SYNC_STATE = "sync_state"
TYPE_SYNC_DISABLED = "sync_disabled"
QR_SCAN_PING_SOURCE = "qr_scan"
QR_PAYLOAD_TYPE = "voicing"
QR_PAYLOAD_VERSION = 1
TEXT_SEND_MODE_SUBMIT = "submit"
TEXT_SEND_MODE_SHADOW = "shadow"
TEXT_SEND_MODE_COMMIT = "commit"
INPUT_ERROR_CLIPBOARD = "clipboard_unavailable"

CLIENT_TO_SERVER_TYPES = {
    TYPE_TEXT,
    TYPE_PING,
}

SERVER_TO_CLIENT_TYPES = {
    TYPE_CONNECTED,
    TYPE_ACK,
    TYPE_PONG,
    TYPE_SYNC_STATE,
    TYPE_SYNC_DISABLED,
}


def build_qr_payload(
    *,
    device_id: str,
    ip: str,
    port: int,
    name: str,
    os_name: str,
    ips: list[str] | None = None,
) -> dict:
    payload = {
        "v": QR_PAYLOAD_VERSION,
        "type": QR_PAYLOAD_TYPE,
        "device_id": device_id,
        "ip": ip,
        "port": port,
        "name": name,
        "os": os_name,
    }
    if ips:
        payload["ips"] = ips
    return payload


def build_connected_message(
    sync_enabled: bool,
    computer_name: str,
    device_id: str = "",
    os_name: str = "",
) -> dict:
    return {
        "type": TYPE_CONNECTED,
        "message": "Connected to Voicing server",
        "sync_enabled": sync_enabled,
        "computer_name": computer_name,
        "device_id": device_id,
        "name": computer_name,
        "os": os_name,
    }


def build_ack_message(
    clear_input: bool = True, *, request_id: int | None = None, applied: bool | None = None,
    input_error: str | None = None,
) -> dict:
    """旧客户端仍收到原三字段。新版将注入结果与清框指令分开，尤其是
    shadow 成功和失败都不能立即清框，但只有成功才允许后续自动回车。
    """
    message = {
        "type": TYPE_ACK,
        "message": "Text received and typed" if applied is not False else "Input not applied",
        "clear_input": clear_input,
    }
    if request_id is not None:
        message["request_id"] = request_id
        message["applied"] = clear_input if applied is None else applied
        # 只对确定尚未按键的失败附带原因。旧端、成功与结果不明的回执不变。
        if input_error is not None and applied is False and not clear_input:
            message["input_error"] = input_error
    return message


def build_pong_message(sync_enabled: bool) -> dict:
    return {
        "type": TYPE_PONG,
        "sync_enabled": sync_enabled,
    }


def build_sync_state_message(sync_enabled: bool) -> dict:
    return {
        "type": TYPE_SYNC_STATE,
        "sync_enabled": sync_enabled,
    }


def build_sync_disabled_message(*, request_id: int | None = None) -> dict:
    return {
        **({"request_id": request_id} if request_id is not None else {}),
        "type": TYPE_SYNC_DISABLED,
        "sync_enabled": False,
        "message": "Sync is disabled on PC",
    }


def build_text_message(
    content: str,
    auto_enter: bool = False,
    send_mode: str = TEXT_SEND_MODE_SUBMIT,
    *,
    request_id: int | None = None,
) -> dict:
    return {
        **({"request_id": request_id} if request_id is not None else {}),
        "type": TYPE_TEXT,
        "content": content,
        "auto_enter": auto_enter,
        "send_mode": send_mode,
    }


def build_ping_message() -> dict:
    return {
        "type": TYPE_PING,
    }
