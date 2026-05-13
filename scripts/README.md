# Scripts

Numbered scripts run in order. Each one prints what to do next.

```
scripts/
├── _lib.sh          shared helpers (do not run directly)
├── 00-setup.sh      create .venv, install deps and SAM CLI
├── 01-smoke.sh      local moto-mocked smoke test
├── 02-deploy.sh     sam build and deploy
├── 03-test.sh       curl the deployed API and verify DynamoDB persistence
├── 04-destroy.sh    sam delete and verify clean state
└── README.md
```

## Happy path

```bash
chmod +x scripts/*.sh

./scripts/00-setup.sh   # one-time per machine
./scripts/01-smoke.sh   # before deploy
./scripts/02-deploy.sh  # asks Y/N once
./scripts/03-test.sh
./scripts/04-destroy.sh # asks Y/N once
```

## Configuration

`scripts/_lib.sh` holds the stack name and region:

```bash
STACK_NAME="workshop-todo-api"
REGION="us-west-2"
```

## Safety

- `set -euo pipefail` in every script
- `02-deploy.sh` and `04-destroy.sh` prompt before touching AWS
- `03-test.sh` is read-only against AWS
- `00-setup.sh` is idempotent

## Troubleshooting

| Failure | Fix |
|---------|-----|
| `venv missing` | Run `./scripts/00-setup.sh` |
| `AWS credentials not configured` | `aws configure` or `aws sso login` |
| `Stack '...' does not exist` running 03-test | Run `02-deploy.sh` first |
| `Resource limit exceeded` | DynamoDB table limit reached. Delete unused tables. |
| `Some resources remained` after destroy | Run `aws cloudformation describe-stack-resources --stack-name workshop-todo-api` to see what's stuck. |
