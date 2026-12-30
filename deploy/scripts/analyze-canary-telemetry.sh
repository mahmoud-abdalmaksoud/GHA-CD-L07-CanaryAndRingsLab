#!/usr/bin/env bash
set -euo pipefail

# Usage: ./analyze-canary-telemetry.sh [LOG_FILE] [MAX_5XX_PERCENT] [MIN_SAMPLES] [SINCE_ISO]
LOG_FILE="${1:-/var/log/nginx/ticketflow-telemetry.log}"
MAX_5XX_PERCENT="${2:-2.0}"
MIN_SAMPLES="${3:-20}"
SINCE_ISO="${4:-}"

if [[ ! -f "$LOG_FILE" ]]; then
  echo "ERROR: Telemetry log file not found: '$LOG_FILE'" >&2
  exit 1
fi

# Compare UTC timestamps using the first 19 chars (YYYY-MM-DDTHH:MM:SS) so that
# Nginx's "+00:00" suffix and date's "Z" suffix compare identically (ASCII '+' < 'Z').
SINCE_KEY=""
if [[ -n "$SINCE_ISO" ]]; then
  SINCE_KEY="${SINCE_ISO:0:19}"
fi

# Aggregate metrics per slot: $1=time_iso8601 | $2=status | $3=request_time | $4=upstream_addr | $5=slot | $6=request_uri
read -r STABLE_TOTAL STABLE_5XX STABLE_ERR_RATE STABLE_AVG_MS \
        CANARY_TOTAL CANARY_5XX CANARY_ERR_RATE CANARY_AVG_MS < <(
  awk -F'|' -v since_key="$SINCE_KEY" '
    BEGIN {
      st_tot = 0; st_5xx = 0; st_rt = 0.0;
      cn_tot = 0; cn_5xx = 0; cn_rt = 0.0;
    }
    NF >= 6 {
      ts = substr($1, 1, 19);
      if (since_key != "" && ts < since_key) next;

      code = $2 + 0;
      rt   = $3 + 0.0;
      slot = $5;

      if (slot == "stable") {
        st_tot++;
        st_rt += rt;
        if (code >= 500 && code < 600) st_5xx++;
      } else if (slot == "canary") {
        cn_tot++;
        cn_rt += rt;
        if (code >= 500 && code < 600) cn_5xx++;
      }
    }
    END {
      st_rate = (st_tot > 0) ? (st_5xx * 100.0 / st_tot) : 0.0;
      st_avg  = (st_tot > 0) ? (st_rt * 1000.0 / st_tot) : 0.0;
      cn_rate = (cn_tot > 0) ? (cn_5xx * 100.0 / cn_tot) : 0.0;
      cn_avg  = (cn_tot > 0) ? (cn_rt * 1000.0 / cn_tot) : 0.0;
      printf "%d %d %.2f %.2f %d %d %.2f %.2f\n",
             st_tot, st_5xx, st_rate, st_avg,
             cn_tot, cn_5xx, cn_rate, cn_avg;
    }
  ' "$LOG_FILE"
)

# Evaluate gates
RESULT="PASS"
REASON="Canary telemetry is within SLO thresholds."

if [[ "$CANARY_TOTAL" -lt "$MIN_SAMPLES" ]]; then
  RESULT="FAIL"
  REASON="Insufficient Canary samples (${CANARY_TOTAL} < ${MIN_SAMPLES}) — Zero-Traffic Blindness gate triggered!"
elif awk -v rate="$CANARY_ERR_RATE" -v max="$MAX_5XX_PERCENT" 'BEGIN { exit !(rate > max) }'; then
  RESULT="FAIL"
  REASON="Canary 5xx error rate (${CANARY_ERR_RATE}%) exceeded threshold (${MAX_5XX_PERCENT}%)!"
fi

# Print Markdown summary table (suitable for $GITHUB_STEP_SUMMARY)
cat <<EOF
### Canary Telemetry Gate Summary

- **Window Start (UTC):** \`${SINCE_ISO:-full-log}\`
- **Thresholds:** max \`5xx\` = \`${MAX_5XX_PERCENT}%\`, min Canary samples = \`${MIN_SAMPLES}\`
- **Gate Decision:** **${RESULT}** — ${REASON}

| Slot | Requests | 5xx Errors | 5xx Rate (%) | Avg Latency (ms) |
|---|---:|---:|---:|---:|
| \`stable\` | ${STABLE_TOTAL} | ${STABLE_5XX} | ${STABLE_ERR_RATE}% | ${STABLE_AVG_MS} |
| \`canary\` | ${CANARY_TOTAL} | ${CANARY_5XX} | ${CANARY_ERR_RATE}% | ${CANARY_AVG_MS} |
EOF

if [[ "$RESULT" != "PASS" ]]; then
  echo "ERROR: ${REASON}" >&2
  exit 1
fi
