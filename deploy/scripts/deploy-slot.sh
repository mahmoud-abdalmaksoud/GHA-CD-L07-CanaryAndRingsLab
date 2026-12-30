#!/usr/bin/env bash
set -euo pipefail

# Baseline helper: deploys a specific slot (staging | stable | canary) and polls /health/ready
SLOT="${1:?Usage: deploy-slot.sh <staging|stable|canary> <version> <commit_sha> <api_image_ref> <web_image_ref>}"
APP_VERSION="${2:?Missing APP_VERSION}"
GIT_COMMIT_SHA="${3:?Missing GIT_COMMIT_SHA}"
API_IMAGE_REF="${4:?Missing API_IMAGE_REF}"
WEB_IMAGE_REF="${5:?Missing WEB_IMAGE_REF}"

case "$SLOT" in
  staging)
    API_PORT=5000; WEB_PORT=5100; APP_ENVIRONMENT="staging" ;;
  stable)
    API_PORT=5001; WEB_PORT=5101; APP_ENVIRONMENT="production" ;;
  canary)
    API_PORT=5002; WEB_PORT=5102; APP_ENVIRONMENT="production" ;;
  *)
    echo "ERROR: Unknown slot '$SLOT'" >&2; exit 1 ;;
esac

export APP_VERSION GIT_COMMIT_SHA API_IMAGE_REF WEB_IMAGE_REF
export DEPLOYMENT_SLOT="$SLOT"
export APP_ENVIRONMENT API_PORT WEB_PORT
export CANARY_ERROR_RATE_PERCENT="${CANARY_ERROR_RATE_PERCENT:-0}"
export SIMULATE_LATENCY_MS="${SIMULATE_LATENCY_MS:-0}"

echo "[deploy-slot] Pulling immutable images for slot='$SLOT' (${APP_VERSION})..."
docker compose -p "ticketflow-${SLOT}" -f deploy/docker-compose.slot.yml pull

echo "[deploy-slot] Starting slot='${SLOT}' on 127.0.0.1:${API_PORT} (API) / 127.0.0.1:${WEB_PORT} (Web)..."
docker compose -p "ticketflow-${SLOT}" -f deploy/docker-compose.slot.yml up -d --remove-orphans

echo "[deploy-slot] Polling /health/ready with bounded timeout (max 60s)..."
for i in $(seq 1 30); do
  STATUS=$(curl -fsS --max-time 3 "http://127.0.0.1:${API_PORT}/health/ready" | jq -r '.status' 2>/dev/null || echo "Unhealthy")
  if [[ "$STATUS" == "Healthy" ]]; then
    echo "[deploy-slot] Slot '${SLOT}' is Healthy on attempt ${i}."
    break
  fi
  if [[ "$i" -eq 30 ]]; then
    echo "ERROR: Slot '${SLOT}' failed readiness check after 30 attempts!" >&2
    docker compose -p "ticketflow-${SLOT}" -f deploy/docker-compose.slot.yml logs --tail=40
    exit 1
  fi
  sleep 2
done

mkdir -p /opt/ticketflow/logs
echo "$(date -u +"%Y-%m-%dT%H:%M:%SZ") | slot=${SLOT} | version=${APP_VERSION} | sha=${GIT_COMMIT_SHA} | api=${API_IMAGE_REF}" >> /opt/ticketflow/logs/deployments.log
