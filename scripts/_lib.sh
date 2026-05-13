#!/usr/bin/env bash
# Shared helpers. Source from each script.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEMO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
VENV_DIR="$DEMO_DIR/.venv"
PY="$VENV_DIR/bin/python"
PIP="$VENV_DIR/bin/pip"
SAM="$VENV_DIR/bin/sam"
STACK_NAME="workshop-todo-api"
REGION="us-west-2"
export AWS_DEFAULT_REGION="$REGION"

if [ -t 1 ]; then
  C_OK=$'\033[0;32m'
  C_WARN=$'\033[0;33m'
  C_ERR=$'\033[0;31m'
  C_DIM=$'\033[0;90m'
  C_RST=$'\033[0m'
else
  C_OK=""; C_WARN=""; C_ERR=""; C_DIM=""; C_RST=""
fi

step()  { printf "\n${C_DIM}==>${C_RST} %s\n" "$1"; }
ok()    { printf "${C_OK}OK${C_RST}    %s\n" "$1"; }
warn()  { printf "${C_WARN}WARN${C_RST}  %s\n" "$1"; }
fail()  { printf "${C_ERR}FAIL${C_RST}  %s\n" "$1" >&2; exit 1; }

require_venv() {
  if [ ! -x "$PY" ]; then
    fail "venv missing at $VENV_DIR. Run scripts/00-setup.sh first."
  fi
}

require_sam() {
  if [ ! -x "$SAM" ]; then
    fail "sam not in venv. Run scripts/00-setup.sh first."
  fi
}

require_aws() {
  command -v aws >/dev/null 2>&1 || fail "aws CLI not installed"
  if ! aws sts get-caller-identity >/dev/null 2>&1; then
    fail "AWS credentials not configured (try: aws configure)"
  fi
}

stack_output() {
  aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text 2>/dev/null
}
