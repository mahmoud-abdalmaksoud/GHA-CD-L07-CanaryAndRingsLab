#!/usr/bin/env bash
set -euo pipefail

# Generates diverse synthetic client identities to verify sticky split_clients & Ring 0 routing
TARGET_URL="${1:?Usage: synthetic-traffic.sh <http://PROD_VPS_IP> [COUNT=100] [RING_HEADER=]}"
COUNT="${2:-100}"
RING_HEADER="${3:-}"

echo "[synthetic-traffic] Sending ${COUNT} requests to ${TARGET_URL}/api/events (ring='${RING_HEADER:-none}')..."

STABLE_OK=0
CANARY_OK=0
ERR_5XX=0
OTHER=0

for i in $(seq 1 "$COUNT"); do
  CLIENT_UA="TicketFlowLoadClient/${i}"
  if [[ -n "$RING_HEADER" ]]; then
    RESP=$(curl -sS --max-time 5 -D - -o /dev/null -A "$CLIENT_UA" -H "X-Ring: ${RING_HEADER}" "${TARGET_URL}/api/events" || true)
  else
    RESP=$(curl -sS --max-time 5 -D - -o /dev/null -A "$CLIENT_UA" "${TARGET_URL}/api/events" || true)
  fi

  CODE=$(echo "$RESP" | awk 'NR==1 {print $2}')
  SLOT=$(echo "$RESP" | grep -i '^X-TicketFlow-Slot:' | awk '{print $2}' | tr -d '\r' || echo "unknown")

  if [[ "$CODE" == "200" && "$SLOT" == "stable" ]]; then
    STABLE_OK=$((STABLE_OK + 1))
  elif [[ "$CODE" == "200" && "$SLOT" == "canary" ]]; then
    CANARY_OK=$((CANARY_OK + 1))
  elif [[ "$CODE" =~ ^5 ]]; then
    ERR_5XX=$((ERR_5XX + 1))
  else
    OTHER=$((OTHER + 1))
  fi
done

echo "=== Synthetic Traffic Summary ==="
echo "Total:     ${COUNT}"
echo "Stable OK: ${STABLE_OK}"
echo "Canary OK: ${CANARY_OK}"
echo "5xx Error: ${ERR_5XX}"
echo "Other:     ${OTHER}"
