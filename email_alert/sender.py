from __future__ import annotations

from email.message import EmailMessage
import smtplib
import ssl

from .config import EmailConfig


class EmailSendError(RuntimeError):
    pass


def send_email_alert(
    config: EmailConfig,
    subject: str,
    body: str,
    *,
    html_body: str | None = None,
    cc: list[str] | None = None,
    bcc: list[str] | None = None,
    reply_to: str | None = None,
) -> None:
    message = EmailMessage()
    message["Subject"] = subject
    message["From"] = config.from_addr
    message["To"] = ", ".join(config.to_addrs)

    cc_list = cc or []
    bcc_list = bcc or []

    if cc_list:
        message["Cc"] = ", ".join(cc_list)
    if reply_to:
        message["Reply-To"] = reply_to

    message.set_content(body)
    if html_body:
        message.add_alternative(html_body, subtype="html")

    recipients = list(config.to_addrs) + list(cc_list) + list(bcc_list)
    if not recipients:
        raise ValueError("At least one recipient must be provided")

    try:
        if config.use_ssl:
            context = ssl.create_default_context()
            with smtplib.SMTP_SSL(
                config.smtp_host,
                config.smtp_port,
                timeout=config.timeout,
                context=context,
            ) as server:
                _login_if_needed(server, config)
                server.send_message(message, from_addr=config.from_addr, to_addrs=recipients)
            return

        with smtplib.SMTP(
            config.smtp_host,
            config.smtp_port,
            timeout=config.timeout,
        ) as server:
            if config.use_tls:
                context = ssl.create_default_context()
                server.starttls(context=context)
            _login_if_needed(server, config)
            server.send_message(message, from_addr=config.from_addr, to_addrs=recipients)
    except (smtplib.SMTPException, OSError) as exc:
        raise EmailSendError(f"Failed to send email: {exc}") from exc


def _login_if_needed(server: smtplib.SMTP, config: EmailConfig) -> None:
    if config.username:
        server.login(config.username, config.password or "")
