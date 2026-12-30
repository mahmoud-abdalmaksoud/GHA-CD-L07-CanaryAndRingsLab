# Troubleshooting Hints — Lesson 07

- **Nginx `split_clients` syntax error on `0%`:** Nginx `split_clients` rejects `0%` as a percentage entry. Think about how `render-canary-weight.sh` should handle `0` and `100` cleanly!
- **Canary telemetry log empty:** Verify Nginx has write permission on `/var/log/nginx/ticketflow-telemetry.log` and that `access_log` is attached in the `server` or `location` block.
- **Auto-rollback job skipped:** Inspect how GitHub Actions evaluates `if:` when an upstream job in `needs:` fails or is skipped.
- **GHCR pull denied on VPS:** Ensure your Public Repo's GHCR packages are set to Public visibility (or run `docker login ghcr.io` on the VPS with a read-only token).
