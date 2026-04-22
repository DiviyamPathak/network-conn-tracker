# Example API Requests

Set the API endpoint from Terraform output:

```bash
API_ENDPOINT="$(terraform -chdir=infra/environments/dev output -raw api_endpoint)"
```

Register an endpoint:

```bash
curl -sS -X POST "$API_ENDPOINT/register" \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com"}'
```

Fetch latency history:

```bash
curl -sS "$API_ENDPOINT/results?url=https%3A%2F%2Fexample.com&limit=50"
```

Example response:

```json
{
  "url": "https://example.com",
  "sample_size": 3,
  "uptime_percentage": 100.0,
  "order": "newest_first",
  "history": [
    {
      "id": "6f25d2f1-5f8b-4bdb-9d8b-6ebbe03d6d5d",
      "url": "https://example.com",
      "latency_ms": 92,
      "status": "success",
      "status_code": 200,
      "timestamp": "2026-04-23T11:30:00.123456+00:00"
    }
  ]
}
```
