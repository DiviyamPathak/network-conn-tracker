import ipaddress
import json
import os
from decimal import Decimal
from urllib.parse import urlparse, urlunparse

import boto3
from boto3.dynamodb.conditions import Key


LATENCY_TABLE_NAME = os.environ["LATENCY_TABLE_NAME"]
LATENCY_URL_INDEX_NAME = os.environ["LATENCY_URL_INDEX_NAME"]
DEFAULT_QUERY_LIMIT = int(os.environ.get("DEFAULT_QUERY_LIMIT", "100"))
MAX_QUERY_LIMIT = int(os.environ.get("MAX_QUERY_LIMIT", "1000"))
ALLOWED_SCHEMES = {"http", "https"}

dynamodb = boto3.resource("dynamodb")
latency_table = dynamodb.Table(LATENCY_TABLE_NAME)


class BadRequest(ValueError):
    pass


def handler(event, context):
    try:
        query = event.get("queryStringParameters") or {}
        url = normalize_url(query.get("url"))
        limit = parse_limit(query.get("limit"))
    except BadRequest as exc:
        return json_response(400, {"error": str(exc)})

    items = query_latency_history(url, limit)
    successes = sum(1 for item in items if item.get("status") == "success")
    uptime_percentage = round((successes / len(items)) * 100, 2) if items else None

    return json_response(
        200,
        {
            "url": url,
            "sample_size": len(items),
            "uptime_percentage": uptime_percentage,
            "order": "newest_first",
            "history": [to_jsonable(item) for item in items],
        },
    )


def query_latency_history(url, limit):
    items = []
    request = {
        "IndexName": LATENCY_URL_INDEX_NAME,
        "KeyConditionExpression": Key("url").eq(url),
        "ScanIndexForward": False,
    }

    while len(items) < limit:
        request["Limit"] = limit - len(items)
        response = latency_table.query(**request)
        items.extend(response.get("Items", []))

        last_evaluated_key = response.get("LastEvaluatedKey")
        if not last_evaluated_key:
            break

        request["ExclusiveStartKey"] = last_evaluated_key

    return items


def parse_limit(value):
    if value in (None, ""):
        return DEFAULT_QUERY_LIMIT

    try:
        limit = int(value)
    except (TypeError, ValueError) as exc:
        raise BadRequest("limit must be an integer") from exc

    if limit < 1:
        raise BadRequest("limit must be greater than zero")

    return min(limit, MAX_QUERY_LIMIT)


def normalize_url(value):
    if not isinstance(value, str):
        raise BadRequest("url query parameter is required")

    raw_url = value.strip()
    if not raw_url:
        raise BadRequest("url query parameter is required")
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


def to_jsonable(value):
    if isinstance(value, list):
        return [to_jsonable(item) for item in value]
    if isinstance(value, dict):
        return {key: to_jsonable(item) for key, item in value.items()}
    if isinstance(value, Decimal):
        if value % 1 == 0:
            return int(value)
        return float(value)
    return value


def json_response(status_code, body):
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json",
        },
        "body": json.dumps(body, separators=(",", ":")),
    }
