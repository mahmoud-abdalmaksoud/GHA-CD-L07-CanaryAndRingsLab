#!/usr/bin/env bash
set -euo pipefail

# Usage: ./render-canary-weight.sh <WEIGHT: 0|10|30|100>
WEIGHT="${1:-}"
TEMPLATE_PATH="${TEMPLATE_PATH:-/opt/ticketflow/current/deploy/nginx/canary-template.conf}"
NGINX_TARGET="${NGINX_TARGET:-/etc/nginx/conf.d/ticketflow-prod.conf}"
DEPLOY_LOG="${DEPLOY_LOG:-/opt/ticketflow/logs/deployments.log}"

if [[ ! "$WEIGHT" =~ ^(0|10|30|100)$ ]]; then
  echo "ERROR: Weight must be one of: 0, 10, 30, 100 (got '$WEIGHT')" >&2
  exit 1
fi

if [[ ! -f "$TEMPLATE_PATH" ]]; then
  echo "ERROR: Template not found at '$TEMPLATE_PATH'" >&2
  exit 1
fi

echo "[render-canary-weight] Target canary weight: ${WEIGHT}%"

TMP_RENDERED=$(mktemp /tmp/ticketflow-nginx-render.XXXXXX)
TMP_SPLIT=$(mktemp /tmp/ticketflow-split-block.XXXXXX)
BACKUP_FILE=$(mktemp /tmp/ticketflow-nginx-backup.XXXXXX)

cleanup() {
  rm -f "$TMP_RENDERED" "$TMP_SPLIT" "$BACKUP_FILE"
}
trap cleanup EXIT

# Generate valid Nginx routing block (Nginx split_clients rejects 0% and 100% + *)
case "$WEIGHT" in
  0)
    cat <<'EOF' > "$TMP_SPLIT"
map "" $canary_bucket {
    default stable;
}
EOF
    ;;
  100)
    cat <<'EOF' > "$TMP_SPLIT"
map "" $canary_bucket {
    default canary;
}
EOF
    ;;
  10|30)
    cat <<EOF > "$TMP_SPLIT"
split_clients "\${remote_addr}\${http_user_agent}" \$canary_bucket {
    ${WEIGHT}% canary;
    *          stable;
}
EOF
    ;;
esac

# Replace __SPLIT_CLIENTS_BLOCK__ safely without shell/sed escaping issues
awk -v split_file="$TMP_SPLIT" '
  /__SPLIT_CLIENTS_BLOCK__/ {
    while ((getline line < split_file) > 0) print line
    close(split_file)
    next
  }
  { print }
' "$TEMPLATE_PATH" > "$TMP_RENDERED"

# Backup current Nginx config before overwriting
HAS_BACKUP=0
if [[ -f "$NGINX_TARGET" ]]; then
  cp "$NGINX_TARGET" "$BACKUP_FILE"
  HAS_BACKUP=1
fi

cp "$TMP_RENDERED" "$NGINX_TARGET"

# Validate Nginx configuration; auto-restore backup immediately on failure
if ! sudo /usr/sbin/nginx -t; then
  echo "ERROR: nginx -t failed! Restoring previous configuration..." >&2
  if [[ "$HAS_BACKUP" -eq 1 ]]; then
    cp "$BACKUP_FILE" "$NGINX_TARGET"
    sudo /usr/sbin/nginx -t || true
  fi
  exit 1
fi

# Graceful reload (zero dropped connections)
sudo /usr/bin/systemctl reload nginx
echo "[render-canary-weight] Nginx validated and reloaded cleanly at canary weight ${WEIGHT}%."

# Append audit entry
mkdir -p "$(dirname "$DEPLOY_LOG")"
echo "$(date -u +"%Y-%m-%dT%H:%M:%SZ") | action=render-canary-weight | weight=${WEIGHT}% | target=${NGINX_TARGET}" >> "$DEPLOY_LOG"
