#!/usr/bin/env bash
# Build and deploy via SAM.
source "$(dirname "$0")/_lib.sh"

require_venv
require_sam
require_aws

step "Verifying AWS identity"
caller=$(aws sts get-caller-identity --query Arn --output text)
account=$(aws sts get-caller-identity --query Account --output text)
echo "  Account: $account"
echo "  Identity: $caller"
echo "  Region:  $REGION"
read -rp "Deploy stack '$STACK_NAME' to this account? [y/N] " yn
case "$yn" in
  [Yy]*) ;;
  *) fail "Aborted by user." ;;
esac

step "Building SAM artifact"
cd "$DEMO_DIR"
"$SAM" build

step "Deploying"
"$SAM" deploy \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --capabilities CAPABILITY_IAM \
  --no-confirm-changeset \
  --no-fail-on-empty-changeset \
  --resolve-s3

step "Fetching outputs"
API_URL=$(stack_output ApiUrl)
TABLE=$(stack_output TableName)
[ -n "$API_URL" ] || fail "Could not read ApiUrl from stack outputs"

ok "Deploy succeeded"
echo "  API_URL: $API_URL"
echo "  TABLE:   $TABLE"
echo
echo "  Export for next steps:"
echo "    export API_URL=$API_URL"
echo
ok "Next: scripts/03-test.sh"
