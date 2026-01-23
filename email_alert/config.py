from __future__ import annotations

from dataclasses import dataclass
import os


_TRUE_VALUES = {"1", "true", "yes", "y", "on"}
_FALSE_VALUES = {"0", "false", "no", "n", "off"}


@dataclass(frozen=True)
class EmailConfig:
    smtp_host: str
    smtp_port: int
    username: str | None
    password: str | None
    from_addr: str
    to_addrs: list[str]
    use_tls: bool
    use_ssl: bool
    timeout: float


def _parse_bool(value: str | None, default: bool) -> bool:
    if value is None:
        return default
    normalized = value.strip().lower()
    if normalized in _TRUE_VALUES:
        return True
    if normalized in _FALSE_VALUES:
        return False
    raise ValueError(f"Invalid boolean value: {value!r}")


def _parse_int(value: str | None, default: int) -> int:
    if value is None or value == "":
        return default
    try:
        return int(value)
    except ValueError as exc:
        raise ValueError(f"Invalid integer value: {value!r}") from exc


def _parse_float(value: str | None, default: float) -> float:
    if value is None or value == "":
        return default
    try:
        return float(value)
    except ValueError as exc:
        raise ValueError(f"Invalid float value: {value!r}") from exc


def _parse_list(value: str | None) -> list[str]:
    if not value:
        return []
    return [item.strip() for item in value.split(",") if item.strip()]


def _default_port(use_tls: bool, use_ssl: bool) -> int:
    if use_ssl:
        return 465
    if use_tls:
        return 587
    return 25


def load_config_from_env(env: dict[str, str] | None = None) -> EmailConfig:
    env = env or os.environ

    use_ssl = _parse_bool(env.get("SMTP_USE_SSL"), default=False)
    use_tls = _parse_bool(env.get("SMTP_USE_TLS"), default=True)

    if use_ssl and use_tls:
        raise ValueError("Only one of SMTP_USE_SSL or SMTP_USE_TLS can be true")

    smtp_host = env.get("SMTP_HOST")
    if not smtp_host:
        raise ValueError("SMTP_HOST is required")

    smtp_port = _parse_int(env.get("SMTP_PORT"), _default_port(use_tls, use_ssl))

    username = env.get("SMTP_USERNAME")
    password = env.get("SMTP_PASSWORD")

    if username and not password:
        raise ValueError("SMTP_PASSWORD is required when SMTP_USERNAME is set")
    if password and not username:
        raise ValueError("SMTP_USERNAME is required when SMTP_PASSWORD is set")

    from_addr = env.get("EMAIL_FROM") or username
    if not from_addr:
        raise ValueError("EMAIL_FROM is required when SMTP_USERNAME is not set")

    to_addrs = _parse_list(env.get("EMAIL_TO"))
    if not to_addrs:
        raise ValueError("EMAIL_TO must include at least one recipient")

    timeout = _parse_float(env.get("SMTP_TIMEOUT"), default=10.0)

    return EmailConfig(
        smtp_host=smtp_host,
        smtp_port=smtp_port,
        username=username,
        password=password,
        from_addr=from_addr,
        to_addrs=to_addrs,
        use_tls=use_tls,
        use_ssl=use_ssl,
        timeout=timeout,
    )
