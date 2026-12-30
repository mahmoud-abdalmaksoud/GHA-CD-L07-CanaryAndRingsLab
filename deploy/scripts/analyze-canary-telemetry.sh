#!/usr/bin/env bash
set -euo pipefail

# Usage: ./analyze-canary-telemetry.sh [LOG_FILE] [MAX_5XX_PERCENT] [MIN_SAMPLES]
LOG_FILE="${1:-/var/log/nginx/ticketflow-telemetry.log}"
MAX_5XX_PERCENT="${2:-2.0}"
MIN_SAMPLES="${3:-20}"

echo "[telemetry-gate] Analyzing ${LOG_FILE} (max 5xx=${MAX_5XX_PERCENT}%, min samples=${MIN_SAMPLES})..."

# TODO (Milestone 2 — Student Implementation):
# 1. Inspect recent requests in $LOG_FILE (e.g., last 60 seconds or last N lines).
# 2. Separate metrics for slot == "canary" vs slot == "stable":
#    - Total request count per slot
#    - 5xx error count & error rate (%) per slot
#    - Average or p95 request_time per slot
# 3. Enforce Minimum Sample Size Gate:
#    If canary_total < $MIN_SAMPLES -> FAIL (exit 1) to prevent Zero-Traffic Blindness!
# 4. Enforce 5xx Error Rate Gate:
#    If canary_5xx_rate > $MAX_5XX_PERCENT -> FAIL (exit 1) to trigger Auto-Rollback!
# 5. Print a clean Markdown summary table suitable for $GITHUB_STEP_SUMMARY.

echo "ERROR: analyze-canary-telemetry.sh is not yet implemented (Milestone 2 TODO)." >&2
exit 1
