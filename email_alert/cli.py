from __future__ import annotations

import argparse
import dataclasses
from pathlib import Path
import sys

from .config import load_config_from_env
from .sender import EmailSendError, send_email_alert


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Send an email alert via SMTP.")
    parser.add_argument("--subject", required=True, help="Subject line for the email.")

    body_group = parser.add_mutually_exclusive_group(required=True)
    body_group.add_argument("--body", help="Plain text message body.")
    body_group.add_argument("--body-file", help="Path to a plain text body file.")

    parser.add_argument("--html-file", help="Optional path to an HTML body file.")
    parser.add_argument("--to", help="Override EMAIL_TO with a comma-separated list.")
    parser.add_argument("--cc", help="Comma-separated list of CC recipients.")
    parser.add_argument("--bcc", help="Comma-separated list of BCC recipients.")
    parser.add_argument("--reply-to", help="Reply-To address.")

    args = parser.parse_args(argv)

    try:
        config = load_config_from_env()
    except ValueError as exc:
        print(f"Configuration error: {exc}", file=sys.stderr)
        return 2

    try:
        body = args.body or Path(args.body_file).read_text(encoding="utf-8")
    except OSError as exc:
        print(f"Unable to read body file: {exc}", file=sys.stderr)
        return 2

    html_body = None
    if args.html_file:
        try:
            html_body = Path(args.html_file).read_text(encoding="utf-8")
        except OSError as exc:
            print(f"Unable to read HTML file: {exc}", file=sys.stderr)
            return 2

    if args.to:
        to_override = _split_list(args.to)
        if not to_override:
            print("The --to list must include at least one address.", file=sys.stderr)
            return 2
        config = dataclasses.replace(config, to_addrs=to_override)

    try:
        send_email_alert(
            config,
            subject=args.subject,
            body=body,
            html_body=html_body,
            cc=_split_list(args.cc),
            bcc=_split_list(args.bcc),
            reply_to=args.reply_to,
        )
    except (EmailSendError, ValueError) as exc:
        print(str(exc), file=sys.stderr)
        return 1

    return 0


def _split_list(value: str | None) -> list[str]:
    if not value:
        return []
    return [item.strip() for item in value.split(",") if item.strip()]
