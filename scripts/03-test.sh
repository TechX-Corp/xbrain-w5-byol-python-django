#!/usr/bin/env bash
# Exercise the deployed API end-to-end.
source "$(dirname "$0")/_lib.sh"

require_aws

step "Reading stack outputs"
API_URL=$(stack_output ApiUrl)
TABLE=$(stack_output TableName)
[ -n "$API_URL" ] || fail "Stack '$STACK_NAME' not found. Run 02-deploy.sh first."
echo "  API:   $API_URL"
echo "  Table: $TABLE"

step "GET / (HTML UI)"
ui_ctype=$(curl -fsS -o /tmp/todo-ui.html -w "%{content_type}" "$API_URL/")
ui_bytes=$(wc -c < /tmp/todo-ui.html | tr -d ' ')
echo "  Content-Type: $ui_ctype"
echo "  Body size:    ${ui_bytes} bytes"
grep -q "Workshop Todos" /tmp/todo-ui.html || fail "UI template not packaged into Lambda"
grep -q "alpinejs"       /tmp/todo-ui.html || fail "Alpine.js script tag missing"
ok "UI renders"

step "GET /healthz"
curl -fsS "$API_URL/healthz" && echo

step "GET /api/todos/"
curl -fsS "$API_URL/api/todos/" && echo

step "POST /api/todos/"
created=$(curl -fsS -X POST "$API_URL/api/todos/" \
  -H "Content-Type: application/json" \
  -d '{"title":"persisted in DynamoDB","done":false}')
echo "  $created"
todo_id=$(echo "$created" | "$PY" -c 'import json,sys; print(json.load(sys.stdin)["id"])')
echo "  id = $todo_id"

step "Verify item exists in DynamoDB directly"
aws dynamodb get-item \
  --region "$REGION" \
  --table-name "$TABLE" \
  --key "{\"id\":{\"S\":\"$todo_id\"}}" \
  --output json \
  --query 'Item.{id:id.S,title:title.S,done:done.BOOL,created_at:created_at.S}'

step "PATCH /api/todos/<id>/"
curl -fsS -X PATCH "$API_URL/api/todos/$todo_id/" \
  -H "Content-Type: application/json" \
  -d '{"done":true}' && echo

step "GET /api/todos/<id>/"
curl -fsS "$API_URL/api/todos/$todo_id/" && echo

step "Latency: 5 hits to /healthz"
for i in 1 2 3 4 5; do
  t=$( { time curl -fsS -o /dev/null "$API_URL/healthz"; } 2>&1 | grep real | awk '{print $2}')
  echo "  hit $i: $t"
done

step "DELETE /api/todos/<id>/"
status=$(curl -fsS -o /dev/null -w "%{http_code}" -X DELETE "$API_URL/api/todos/$todo_id/")
echo "  status: $status"

ok "Done. Run scripts/04-destroy.sh when finished."
