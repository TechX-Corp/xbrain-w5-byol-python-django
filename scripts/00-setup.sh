#!/usr/bin/env bash
# Create venv, install dependencies, install SAM CLI. Idempotent.
source "$(dirname "$0")/_lib.sh"

step "Checking prerequisites"
command -v python3 >/dev/null 2>&1 || fail "python3 not found"
command -v aws    >/dev/null 2>&1 || warn "aws CLI not installed (needed for deploy/destroy)"
command -v docker >/dev/null 2>&1 || warn "docker not installed (needed for sam local invoke)"

step "Creating venv at $VENV_DIR"
if [ ! -x "$PY" ]; then
  python3 -m venv "$VENV_DIR"
  ok "venv created"
else
  ok "venv exists, reusing"
fi

step "Upgrading pip"
"$PIP" install --quiet --upgrade pip
ok "pip current"

step "Installing dev dependencies (runtime + moto + sam-cli)"
"$PIP" install --quiet -r "$DEMO_DIR/requirements-dev.txt"
"$PIP" install --quiet --upgrade aws-sam-cli
ok "deps installed"

step "Summary"
echo "  python:  $($PY --version)"
echo "  sam:     $($SAM --version)"
echo "  region:  $REGION"
echo "  stack:   $STACK_NAME"
echo
ok "Setup complete. Next: scripts/01-smoke.sh"
