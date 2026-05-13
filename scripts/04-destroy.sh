#!/usr/bin/env bash
# Tear down the stack and verify nothing leaks.
source "$(dirname "$0")/_lib.sh"

require_sam
require_aws

step "Verifying AWS identity"
caller=$(aws sts get-caller-identity --query Arn --output text)
account=$(aws sts get-caller-identity --query Account --output text)
echo "  Account: $account"
echo "  Identity: $caller"

if ! aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" >/dev/null 2>&1; then
  warn "Stack '$STACK_NAME' does not exist. Nothing to destroy."
  exit 0
fi

read -rp "Destroy stack '$STACK_NAME' on account $account? [y/N] " yn
case "$yn" in
  [Yy]*) ;;
  *) fail "Aborted by user." ;;
esac

step "Running sam delete"
"$SAM" delete --stack-name "$STACK_NAME" --region "$REGION" --no-prompts

step "Verifying clean state"
checks_passed=true

if aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" >/dev/null 2>&1; then
  warn "Stack still present"
  checks_passed=false
else
  ok "Stack deleted"
fi

if aws lambda get-function --function-name workshop-todo-api --region "$REGION" >/dev/null 2>&1; then
  warn "Lambda function still present"
  checks_passed=false
else
  ok "Lambda function deleted"
fi

if aws dynamodb describe-table --table-name workshop-todos --region "$REGION" >/dev/null 2>&1; then
  warn "DynamoDB table still present"
  checks_passed=false
else
  ok "DynamoDB table deleted"
fi

if aws logs describe-log-groups --log-group-name-prefix /aws/lambda/workshop-todo-api \
     --region "$REGION" --query 'logGroups[0].logGroupName' --output text 2>/dev/null | grep -q workshop-todo-api; then
  warn "Log group still present"
  checks_passed=false
else
  ok "Log group deleted"
fi

if $checks_passed; then
  echo
  ok "Teardown verified clean."
  echo "  Note: the SAM-managed S3 bucket 'aws-sam-cli-managed-default-*' is shared infra and stays."
else
  fail "Some resources remained. Inspect manually."
fi
