import base64
import ipaddress
import json
import os
from datetime import datetime, timezone
from urllib.parse import urlparse, urlunparse

import boto3
from botocore.exceptions import ClientError


ENDPOINTS_TABLE_NAME = os.environ["ENDPOINTS_TABLE_NAME"]
ALLOWED_SCHEMES = {
    scheme.strip().lower()
    for scheme in os.environ.get("ALLOWED_SCHEMES", "http,https").split(",")
    if scheme.strip()
}

dynamodb = boto3.resource("dynamodb")
endpoints_table = dynamodb.Table(ENDPOINTS_TABLE_NAME)


class BadRequest(ValueError):
    pass


def handler(event, context):
    try:
        payload = parse_json_body(event)
        url = normalize_url(payload.get("url"))
    except BadRequest as exc:
        return json_response(400, {"error": str(exc)})

    created_at = datetime.now(timezone.utc).isoformat()

    try:
        endpoints_table.put_item(
            Item={
                "url": url,
                "created_at": created_at,
            },
            ConditionExpression="attribute_not_exists(#url)",
            ExpressionAttributeNames={"#url": "url"},
        )
    except ClientError as exc:
        if exc.response["Error"]["Code"] == "ConditionalCheckFailedException":
            return json_response(
                200,
                {
                    "message": "endpoint already registered",
                    "url": url,
                    "created": False,
                },
            )
        raise

    return json_response(
        201,
        {
            "message": "endpoint registered",
            "url": url,
            "created_at": created_at,
            "created": True,
        },
    )


def parse_json_body(event):
    body = event.get("body")
    if body is None:
        raise BadRequest("request body is required")

    if event.get("isBase64Encoded"):
        body = base64.b64decode(body).decode("utf-8")

    try:
        payload = json.loads(body)
    except json.JSONDecodeError as exc:
        raise BadRequest("request body must be valid JSON") from exc

    if not isinstance(payload, dict):
        raise BadRequest("request body must be a JSON object")

    return payload


def normalize_url(value):
    if not isinstance(value, str):
        raise BadRequest("url must be a string")

    raw_url = value.strip()
    if not raw_url:
        raise BadRequest("url is required")
    if len(raw_url) > 2048:
        raise BadRequest("url must be 2048 characters or fewer")

    parsed = urlparse(raw_url)
    scheme = parsed.scheme.lower()
    if scheme not in ALLOWED_SCHEMES:
        raise BadRequest("url scheme must be http or https")
    if not parsed.netloc or not parsed.hostname:
        raise BadRequest("url must include a hostname")
    if parsed.username or parsed.password:
        raise BadRequest("url must not include credentials")

    try:
        parsed.port
    except ValueError as exc:
        raise BadRequest("url port is invalid") from exc

    host = parsed.hostname.rstrip(".").lower()
    if host in {"localhost", ""} or host.endswith(".localhost") or host.endswith(".local"):
        raise BadRequest("localhost and local network URLs are not allowed")

    try:
        ip_address = ipaddress.ip_address(host)
    except ValueError:
        pass
    else:
        if not ip_address.is_global:
            raise BadRequest("private, loopback, and link-local addresses are not allowed")

    normalized = parsed._replace(
        scheme=scheme,
        netloc=parsed.netloc.lower(),
        fragment="",
    )
    return urlunparse(normalized)


def json_response(status_code, body):
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json",
        },
        "body": json.dumps(body, separators=(",", ":")),
    }
