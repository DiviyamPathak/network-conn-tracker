import ipaddress
import json
import os
import socket
import time
import uuid
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timezone
from urllib.error import HTTPError, URLError
from urllib.parse import urlparse
from urllib.request import Request, urlopen

import boto3


ENDPOINTS_TABLE_NAME = os.environ["ENDPOINTS_TABLE_NAME"]
LATENCY_TABLE_NAME = os.environ["LATENCY_TABLE_NAME"]
REQUEST_TIMEOUT_SECONDS = float(os.environ.get("REQUEST_TIMEOUT_SECONDS", "5"))
MAX_WORKERS = max(1, int(os.environ.get("MAX_WORKERS", "10")))
USER_AGENT = os.environ.get("USER_AGENT", "network-latency-tracker/1.0")

dynamodb = boto3.resource("dynamodb")
endpoints_table = dynamodb.Table(ENDPOINTS_TABLE_NAME)
latency_table = dynamodb.Table(LATENCY_TABLE_NAME)


class UnsafeEndpoint(ValueError):
    pass


def handler(event, context):
    endpoints = list_registered_endpoints()
    if not endpoints:
        summary = {"checked": 0, "success": 0, "failure": 0}
        print(json.dumps(summary))
        return summary

    records = collect_latency_records(endpoints)
    for record in records:
        latency_table.put_item(Item=record)

    success_count = sum(1 for record in records if record["status"] == "success")
    summary = {
        "checked": len(records),
        "success": success_count,
        "failure": len(records) - success_count,
    }
    print(json.dumps(summary))
    return summary


def list_registered_endpoints():
    endpoints = []
    request = {
        "ProjectionExpression": "#url",
        "ExpressionAttributeNames": {"#url": "url"},
    }

    while True:
        response = endpoints_table.scan(**request)
        endpoints.extend(item["url"] for item in response.get("Items", []))

        last_evaluated_key = response.get("LastEvaluatedKey")
        if not last_evaluated_key:
            break

        request["ExclusiveStartKey"] = last_evaluated_key

    return endpoints


def collect_latency_records(endpoints):
    worker_count = min(MAX_WORKERS, len(endpoints))
    records = []

    with ThreadPoolExecutor(max_workers=worker_count) as executor:
        futures = {
            executor.submit(measure_endpoint, endpoint): endpoint
            for endpoint in endpoints
        }

        for future in as_completed(futures):
            endpoint = futures[future]
            try:
                records.append(future.result())
            except Exception as exc:
                records.append(failure_record(endpoint, exc))

    return records


def measure_endpoint(url):
    timestamp = datetime.now(timezone.utc).isoformat()
    started = time.perf_counter()
    status_code = None
    error = None

    try:
        ensure_publicly_resolvable(url)
        status_code = send_request(url, "HEAD")
        if status_code in {405, 501}:
            status_code = send_request(url, "GET")
        is_success = 200 <= status_code < 400
    except Exception as exc:
        is_success = False
        error = format_error(exc)

    latency_ms = int(round((time.perf_counter() - started) * 1000))
    record = {
        "id": str(uuid.uuid4()),
        "url": url,
        "latency_ms": latency_ms,
        "status": "success" if is_success else "failure",
        "timestamp": timestamp,
    }

    if status_code is not None:
        record["status_code"] = status_code
    if error:
        record["error"] = error

    return record


def send_request(url, method):
    request = Request(
        url,
        method=method,
        headers={
            "User-Agent": USER_AGENT,
            "Accept": "*/*",
        },
    )

    try:
        with urlopen(request, timeout=REQUEST_TIMEOUT_SECONDS) as response:
            return response.getcode()
    except HTTPError as exc:
        return exc.code
    except (TimeoutError, URLError, OSError) as exc:
        raise exc


def ensure_publicly_resolvable(url):
    parsed = urlparse(url)
    host = parsed.hostname
    if not host:
        raise UnsafeEndpoint("endpoint does not include a hostname")

    normalized_host = host.rstrip(".").lower()
    if (
        normalized_host in {"localhost", ""}
        or normalized_host.endswith(".localhost")
        or normalized_host.endswith(".local")
    ):
        raise UnsafeEndpoint("local hostnames are not allowed")

    try:
        address_infos = socket.getaddrinfo(
            normalized_host,
            parsed.port,
            type=socket.SOCK_STREAM,
        )
    except socket.gaierror as exc:
        raise UnsafeEndpoint(f"DNS resolution failed for {normalized_host}") from exc

    addresses = {info[4][0].split("%", 1)[0] for info in address_infos}
    if not addresses:
        raise UnsafeEndpoint(f"DNS resolution returned no addresses for {normalized_host}")

    for address in addresses:
        ip_address = ipaddress.ip_address(address)
        if not ip_address.is_global:
            raise UnsafeEndpoint(f"resolved address {ip_address} is not public")


def failure_record(url, exc):
    return {
        "id": str(uuid.uuid4()),
        "url": url,
        "latency_ms": 0,
        "status": "failure",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "error": format_error(exc),
    }


def format_error(exc):
    return f"{exc.__class__.__name__}: {exc}"[:500]
