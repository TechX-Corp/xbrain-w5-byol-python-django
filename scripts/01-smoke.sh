#!/usr/bin/env bash
# Local smoke test against moto-mocked DynamoDB. No AWS calls.
source "$(dirname "$0")/_lib.sh"

require_venv

step "Running smoke test (moto-mocked DynamoDB)"
cd "$DEMO_DIR"
"$PY" test_lambda_handler.py
ok "Smoke test passed. Next: scripts/02-deploy.sh"
