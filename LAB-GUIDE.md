# Lab Guide — Lesson 07

## Baseline Verification
1. Build API locally: `dotnet build src/TicketFlow.Api/TicketFlow.Api.csproj`.
2. Push this starter to your new Public GitHub repo.
3. Configure the 5 GitHub Environments (`staging`, `prod-ring-0`, `prod-canary-10`, `prod-canary-30`, `prod-ga-100`).
4. Trigger `ci-baseline.yml` with tag `v1.0.0` to produce your first immutable release & GHCR digests.
5. Deploy `v1.0.0` to Staging VPS and verify `stable` slot on Production VPS is serving `v1.0.0`.

## Milestones
- **Milestone 1:** Complete `deploy/nginx/canary-template.conf` and `deploy/nginx/render-canary-weight.sh`, then verify sticky 10% routing and `X-Ring: internal` Ring-0 override using `synthetic-traffic.sh`.
- **Milestone 2:** Complete `deploy/scripts/analyze-canary-telemetry.sh` and `.github/workflows/cd-canary-rings.yml`, then execute:
  - **EXP-L07-01:** Healthy rollout `v3.0.0` (`Ring 0 -> 10% -> 30% -> 100% GA`) vs. Broken Canary `v3.1.0` (`CANARY_ERROR_RATE_PERCENT=25`) proving automatic abort & rollback to 0%!
  - **EXP-L07-02:** Sticky `split_clients` vs. Per-Request Round-Robin for Angular hashed JS assets.
