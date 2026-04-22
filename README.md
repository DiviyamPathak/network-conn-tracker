# Network Latency Tracker

Production-style serverless system for registering endpoint URLs, checking their availability every five minutes, storing historical latency samples, and exposing query APIs.

## Architecture

```text
Client -> API Gateway HTTP API -> Lambda -> DynamoDB
EventBridge schedule -> Lambda -> DynamoDB
Lambda logs -> CloudWatch Logs
API access logs -> CloudWatch Logs
```

AWS services used:

- API Gateway HTTP API for `POST /register` and `GET /results`
- AWS Lambda functions: `register_endpoint`, `get_results`, `ping_endpoints`
- DynamoDB tables: `endpoints` and `latency`
- EventBridge scheduled rule for five-minute collection
- CloudWatch log groups for Lambda logs and API access logs
- IAM roles and inline least-privilege policies per Lambda

## Folder Structure

```text
.
├── .github/workflows/terraform.yml
├── examples/api-requests.md
├── infra
│   ├── main.tf
│   ├── outputs.tf
│   ├── variables.tf
│   ├── versions.tf
│   ├── environments
│   │   ├── dev
│   │   └── prod
│   └── modules
│       ├── api_gateway
│       ├── dynamodb
│       ├── lambda
│       └── scheduler
└── src
    ├── get_results
    ├── ping_endpoints
    └── register_endpoint
```

## Data Model

`endpoints`

- Partition key: `url`
- Attributes: `created_at`

`latency`

- Partition key: `id`
- Attributes: `url`, `latency_ms`, `status`, `timestamp`, optional `status_code`, optional `error`
- GSI: `url-timestamp-index` with partition key `url` and sort key `timestamp`

The GSI keeps the required primary key model while making `GET /results?url=...` efficient.

## Deployment

Prerequisites:

- Terraform >= 1.5
- AWS credentials configured locally, or an assumed role in CI
- An AWS region with Lambda, DynamoDB, API Gateway, EventBridge, and CloudWatch Logs enabled

Deploy dev:

```bash
terraform -chdir=infra/environments/dev init
terraform -chdir=infra/environments/dev fmt -recursive
terraform -chdir=infra/environments/dev validate
terraform -chdir=infra/environments/dev plan
terraform -chdir=infra/environments/dev apply
```

Deploy prod:

```bash
terraform -chdir=infra/environments/prod init
terraform -chdir=infra/environments/prod validate
terraform -chdir=infra/environments/prod plan
terraform -chdir=infra/environments/prod apply
```

Get the API endpoint:

```bash
terraform -chdir=infra/environments/dev output -raw api_endpoint
```

## API Usage

Register a URL:

```bash
API_ENDPOINT="$(terraform -chdir=infra/environments/dev output -raw api_endpoint)"

curl -sS -X POST "$API_ENDPOINT/register" \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com"}'
```

Query results:

```bash
curl -sS "$API_ENDPOINT/results?url=https%3A%2F%2Fexample.com&limit=100"
```

The scheduled worker runs every five minutes, so new registrations may not have results immediately.

## Design Decisions

- DynamoDB uses `PAY_PER_REQUEST` billing to stay friendly to Free Tier and low traffic.
- Lambda packages use only the Python standard library plus the AWS-provided SDK, avoiding dependency packaging and layers.
- The ping Lambda checks endpoints concurrently with bounded workers and per-request timeouts.
- IAM is scoped per function: registration can only write endpoints, querying can only query the latency table/index, and the collector can only scan endpoints and write latency records.
- URL validation rejects credentials, localhost, local hostnames, and private/link-local IP literals. The collector also resolves hostnames before requests and rejects non-public resolved addresses.
- API Gateway throttling is configured to protect cost and downstream services.
- Production enables DynamoDB deletion protection by default.

## CI/CD

GitHub Actions workflow: `.github/workflows/terraform.yml`

It runs:

- `terraform fmt -check -recursive`
- `terraform init -backend=false`
- `terraform validate`
- `terraform plan`

The workflow does not auto-apply. Configure an OIDC role ARN in the repository secret `AWS_ROLE_TO_ASSUME` for the plan step.

## Cost Notes

This design avoids NAT Gateway, load balancers, EKS, and always-on compute. Cost-bearing resources are request-based:

- Lambda invocations and duration
- HTTP API requests
- DynamoDB on-demand reads/writes/storage
- CloudWatch log ingestion/storage

Keep the endpoint count and log retention modest to remain within Free Tier assumptions.
