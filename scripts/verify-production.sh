#!/usr/bin/env bash
# Full application verification against production (or any API base).
# Usage:
#   export FORESTSHIELD_API_BASE="https://xxxx.execute-api.region.amazonaws.com/prod/api"
#   ./scripts/verify-production.sh
# Optional: AWS_PROFILE=GreenGuard for Lambda / IoT / CloudWatch / SQS checks (skipped if aws missing or no profile).

set -euo pipefail

BASE="${FORESTSHIELD_API_BASE:-}"
if [[ -z "$BASE" ]]; then
  echo "ERROR: Set FORESTSHIELD_API_BASE (no trailing slash), e.g. .../prod/api" >&2
  exit 1
fi

echo "=== ForestShield production verification ==="
echo "API base: $BASE"
echo ""

failures=0
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; failures=$((failures + 1)); }

code=$(curl -sS -o /tmp/fs_sensors.json -w "%{http_code}" --max-time 30 "$BASE/sensors" || echo "000")
if [[ "$code" != "200" ]]; then fail "GET /sensors HTTP $code"; else pass "GET /sensors HTTP 200"; fi

python3 << 'PY' || fail "GET /sensors JSON schema"
import json, sys
with open("/tmp/fs_sensors.json") as f:
    d = json.load(f)
assert isinstance(d, list), "sensors must be a list"
required = {"deviceId", "timestamp", "riskScore"}
for i, s in enumerate(d[:5]):
    miss = required - set(s.keys())
    assert not miss, f"sensor {i} missing {miss}"
print("      sensors count:", len(d))
PY

# Pick first device for /sensor/{id}
device=$(python3 -c "import json;d=json.load(open('/tmp/fs_sensors.json')); print(d[0]['deviceId'] if d else '')" 2>/dev/null || true)
if [[ -n "$device" ]]; then
  code=$(curl -sS -o /tmp/fs_one.json -w "%{http_code}" --max-time 30 "$BASE/sensor/${device}" || echo "000")
  if [[ "$code" != "200" ]]; then fail "GET /sensor/{id} HTTP $code"; else pass "GET /sensor/{id} HTTP 200 ($device)"; fi
else
  fail "No sensor id to test /sensor/{id}"
fi

code=$(curl -sS -o /tmp/fs_risk.json -w "%{http_code}" --max-time 30 "$BASE/risk-map" || echo "000")
if [[ "$code" != "200" ]]; then fail "GET /risk-map HTTP $code"; else pass "GET /risk-map HTTP 200"; fi
python3 << 'PY' || fail "GET /risk-map JSON"
import json
d=json.load(open("/tmp/fs_risk.json"))
assert isinstance(d, list)
for p in d[:3]:
    assert "deviceId" in p and "lat" in p and "lng" in p
print("      risk-map points:", len(d))
PY

code=$(curl -sS -o /tmp/fs_nasa.json -w "%{http_code}" --max-time 45 "$BASE/nasa-fires" || echo "000")
if [[ "$code" != "200" ]]; then fail "GET /nasa-fires HTTP $code"; else pass "GET /nasa-fires HTTP 200"; fi
python3 << 'PY' || fail "GET /nasa-fires JSON"
import json
d=json.load(open("/tmp/fs_nasa.json"))
assert "fires" in d and isinstance(d["fires"], list)
for f in d["fires"][:5]:
    assert "latitude" in f and "longitude" in f
print("      nasa fires:", len(d["fires"]), "count field:", d.get("count"))
PY

# Use GET with -D (HEAD often returns 403 on API Gateway without matching method)
h=$(curl -sS -D - -o /dev/null --max-time 15 "$BASE/sensors" | tr -d '\r' | awk 'BEGIN{IGNORECASE=1} /^access-control-allow-origin:/ {print $2}' | head -1)
if [[ -n "$h" ]]; then pass "CORS Access-Control-Allow-Origin on GET /sensors: ${h//$'\n'/}"; else fail "Missing CORS header on GET /sensors"; fi

echo ""
echo "=== AWS resource checks (optional) ==="
if command -v aws >/dev/null 2>&1 && [[ -n "${AWS_PROFILE:-}" || -n "${AWS_ACCESS_KEY_ID:-}" ]]; then
  R="${AWS_REGION:-us-east-1}"
  export AWS_REGION="$R"
  dlq=$(aws lambda get-function-configuration --function-name wildfire-process-sensor-data --query 'DeadLetterConfig.TargetArn' --output text 2>/dev/null || echo "NONE")
  if [[ "$dlq" == *"wildfire-sensor-pipeline-dlq"* ]] || [[ "$dlq" == arn:aws:sqs* ]]; then pass "Lambda process_sensor_data has DLQ"; else fail "Lambda DLQ missing or aws error"; fi
  ea=$(aws iot get-topic-rule --rule-name wildfire_sensor_data_rule --query 'rule.errorAction' --output text 2>/dev/null || echo "")
  if [[ "$ea" != "None" && -n "$ea" ]]; then pass "IoT rule has errorAction"; else fail "IoT rule errorAction missing"; fi
  n=$(aws cloudwatch describe-alarms --alarm-name-prefix wildfire- --query 'length(MetricAlarms)' --output text 2>/dev/null || echo "0")
  if [[ "${n:-0}" -ge 4 ]]; then pass "CloudWatch wildfire-* alarms: $n"; else fail "Expected several wildfire alarms, got $n"; fi
else
  echo "SKIP  AWS CLI checks (set AWS_PROFILE or credentials)"
fi

echo ""
echo "=== Repo sanity (local) ==="
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [[ -d "$ROOT/forestshield-frontend" ]]; then
  (cd "$ROOT/forestshield-frontend" && npm run build --silent) && pass "frontend npm run build" || fail "frontend npm run build"
else
  echo "SKIP  forestshield-frontend not at $ROOT/forestshield-frontend"
fi
if [[ -d "$ROOT/forestshield-infrastructure/aws" ]]; then
  (cd "$ROOT/forestshield-infrastructure/aws" && terraform validate -no-color >/dev/null) && pass "terraform validate (infrastructure/aws)" || fail "terraform validate"
else
  echo "SKIP  forestshield-infrastructure/aws not found"
fi

echo ""
if [[ "$failures" -eq 0 ]]; then
  echo "=== Result: ALL CHECKS PASSED ==="
  exit 0
fi
echo "=== Result: $failures CHECK(S) FAILED ===" >&2
exit 1
