#!/usr/bin/env bash
# Poll ForestShield prod API until endpoints return HTTP 200 or max attempts.
# Usage:
#   export FORESTSHIELD_API_BASE="https://xxxx.execute-api.us-east-1.amazonaws.com/prod/api"
#   ./scripts/check-prod-health.sh
#
# Optional: FORESTSHIELD_INTERVAL_SEC (default 30), FORESTSHIELD_MAX_ATTEMPTS (default 0 = infinite)

set -euo pipefail

BASE="${FORESTSHIELD_API_BASE:-}"
if [[ -z "$BASE" ]]; then
  echo "Set FORESTSHIELD_API_BASE to your API Gateway stage URL ending in /api (no trailing slash)." >&2
  exit 1
fi

INTERVAL="${FORESTSHIELD_INTERVAL_SEC:-30}"
MAX="${FORESTSHIELD_MAX_ATTEMPTS:-0}"
attempt=0

check_one() {
  local path="$1"
  local url="${BASE}${path}"
  local code
  code=$(curl -sS -o /dev/null -w "%{http_code}" --max-time 25 "$url" || echo "000")
  echo "$(date -u +"%Y-%m-%dT%H:%M:%SZ")  ${path}  HTTP ${code}"
  [[ "$code" == "200" ]]
}

while true; do
  attempt=$((attempt + 1))
  ok=true
  check_one "/sensors" || ok=false
  check_one "/nasa-fires" || ok=false
  if $ok; then
    echo "OK — sensors and nasa-fires reachable."
    exit 0
  fi
  if [[ "$MAX" != "0" && "$attempt" -ge "$MAX" ]]; then
    echo "Giving up after ${MAX} attempt(s)." >&2
    exit 1
  fi
  sleep "$INTERVAL"
done
