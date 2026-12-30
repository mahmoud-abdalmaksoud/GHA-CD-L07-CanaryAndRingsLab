#!/usr/bin/env bash
set -euo pipefail

# Usage: ./render-canary-weight.sh <WEIGHT: 0|10|30|100>
WEIGHT="${1:-}"
TEMPLATE_PATH="${TEMPLATE_PATH:-/opt/ticketflow/current/deploy/nginx/canary-template.conf}"
NGINX_TARGET="${NGINX_TARGET:-/etc/nginx/conf.d/ticketflow-prod.conf}"

if [[ ! "$WEIGHT" =~ ^(0|10|30|100)$ ]]; then
  echo "ERROR: Weight must be one of: 0, 10, 30, 100 (got '$WEIGHT')" >&2
  exit 1
fi

echo "[render-canary-weight] Target canary weight: ${WEIGHT}%"

# TODO (Milestone 1 — Student Implementation):
# 1. Render $TEMPLATE_PATH replacing __CANARY_WEIGHT__ safely into a temp file.
#    Note: Nginx split_clients does NOT accept "0%" — handle 0% and 100% safely!
# 2. Backup current $NGINX_TARGET before overwriting.
# 3. Validate with: sudo nginx -t
#    If validation fails, restore the backup immediately and exit 1!
# 4. Reload gracefully with: sudo systemctl reload nginx
# 5. Append an audit entry to /opt/ticketflow/logs/deployments.log

echo "ERROR: render-canary-weight.sh is not yet implemented (Milestone 1 TODO)." >&2
exit 1
