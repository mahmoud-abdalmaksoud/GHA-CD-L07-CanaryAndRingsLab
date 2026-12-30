# Lesson 07 — Context Summary

- **Lesson:** `L07` — Canary Releases, Progressive Traffic Shifting, Ring-Based Deployments & Continuous Deployment
- **Primary Sources:**
  - *GitHub Actions in Action* (2024): §9.3.7 (pp. 187–188), §9.3.8 (pp. 189–190), §9.2.2 Wait Timers (pp. 176, 190)
  - *Continuous Delivery* (2010): Ch. 10 — Canary Releasing (pp. 263–265), Continuous Deployment (pp. 266–270)
- **What Works in Starter:**
  - `.NET 10` TicketFlow API with `/health/live`, `/health/ready`, `/metrics`, `/api/events`, `/api/version`, and fault-injection env vars (`CANARY_ERROR_RATE_PERCENT`, `SIMULATE_LATENCY_MS`).
  - Lightweight Angular SPA with runtime `/assets/config.json` (Build-Once).
  - `ci-baseline.yml` (builds immutable GHCR images by digest & creates GitHub Release).
  - `deploy-slot.sh` & `synthetic-traffic.sh`.
- **What You Must Implement (TODOs):**
  - `deploy/nginx/canary-template.conf` (Sticky `split_clients`, `X-Ring: internal` Ring-0 override, telemetry log format).
  - `deploy/nginx/render-canary-weight.sh` (Safe rendering for 0/10/30/100%, `nginx -t` rollback trap, reload).
  - `deploy/scripts/analyze-canary-telemetry.sh` (Minimum Sample Size gate + 5xx rate gate + Markdown summary).
  - `.github/workflows/cd-canary-rings.yml` (`prod-ring-0`, `prod-canary-10`, `prod-canary-30`, `prod-ga-100`, `auto-rollback`).
