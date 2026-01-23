# Email Alert System (Python)

A small, dependency-free email alert utility that sends messages via SMTP.

## Features

- Send plain text alerts and optional HTML alternatives
- Configured via environment variables
- Simple CLI and Python API

## Requirements

- Python 3.9+

## Quick start

1. Copy the example environment file:

   ```bash
   cp .env.example .env
   ```

2. Update the values in `.env`.
3. Export your environment variables (example for bash):

   ```bash
   set -a
   source .env
   set +a
   ```

4. Send an alert:

   ```bash
   python -m email_alert --subject "Disk space low" \
     --body "Only 5% disk space remains on server-01."
   ```

## Environment variables

| Name | Description | Required |
| --- | --- | --- |
| `SMTP_HOST` | SMTP hostname | Yes |
| `SMTP_PORT` | SMTP port (default 587 or 465 for SSL) | No |
| `SMTP_USERNAME` | SMTP user | No |
| `SMTP_PASSWORD` | SMTP password | No |
| `SMTP_USE_TLS` | `true`/`false` to enable STARTTLS | No |
| `SMTP_USE_SSL` | `true`/`false` to use SSL directly | No |
| `SMTP_TIMEOUT` | SMTP timeout in seconds (default 10) | No |
| `EMAIL_FROM` | From address | Yes (or defaults to username) |
| `EMAIL_TO` | Comma-separated list of recipients | Yes |

## CLI usage

```bash
python -m email_alert --subject "Alert" --body "Something happened"
```

You can also send an HTML alternative:

```bash
python -m email_alert \
  --subject "Alert" \
  --body "Plain text message" \
  --html-file ./alert.html
```

## Python usage

```python
from email_alert import load_config_from_env, send_email_alert

config = load_config_from_env()
send_email_alert(
    config,
    subject="Service down",
    body="The API is returning 500 responses.",
)
```

## Salesforce (Apex) usage

The `salesforce/apex/EmailAlertService.cls` class provides a basic Apex API and
an invocable method for Flow.

### Apex usage

```apex
EmailAlertService.SendRequest request = new EmailAlertService.SendRequest();
request.toAddresses = new List<String>{ 'ops@example.com' };
request.subject = 'Order processing failed';
request.plainBody = 'Order 001234 failed in the integration.';

EmailAlertService.SendResult result = EmailAlertService.sendAlert(request);
System.debug('Email success? ' + result.success);
```

### Flow usage

Use the **Send Email Alert** invocable action and provide:

- `subject`
- `body`
- `toAddresses` (comma-separated string)

Optional inputs include `htmlBody`, `ccAddresses`, `bccAddresses`,
`orgWideEmailAddressId`, `useSignature`, `saveAsActivity`, and `replyTo`.

## Security notes

- Store secrets in a secure secrets manager when possible.
- Avoid committing real credentials to version control.
