# Prerequisites — Lesson 07

## 1. Local Workstation
- `.NET 10 SDK`, `Node.js` (v20+), `Git`, `Docker Desktop`, `GitHub CLI (gh)`.

## 2. GitHub Repository (Public Disposable Repo)
Create a new **Public** repository on GitHub (so Environment Protection Rules & Wait Timers are free) and create **5 GitHub Environments**:
1. `staging` — no wait timer required.
2. `prod-ring-0` — no wait timer (deploys canary slot at 0% public weight).
3. `prod-canary-10` — no wait timer (shifts 10% sticky traffic).
4. `prod-canary-30` — **Wait Timer: `1` minute** (for lab speed; 30–120 min in real production).
5. `prod-ga-100` — **Wait Timer: `1` minute** (promotes stable slot & clears canary weight).

### Required Secrets & Variables per Environment
- For `staging`: `VPS_HOST`, `VPS_USER`, `VPS_KNOWN_HOSTS`, `APP_PUBLIC_URL` (Variables) + `VPS_SSH_KEY` (Secret).
- For `prod-ring-0`, `prod-canary-10`, `prod-canary-30`, `prod-ga-100`: same names pointing to **Production VPS**!

## 3. VPS Setup
- Ubuntu 22.04/24.04 with Docker, Docker Compose v2, Nginx, `jq`, `curl`, `awk`.
- `deployer` user with passwordless sudo ONLY for `/usr/sbin/nginx -t`, `/usr/bin/systemctl reload nginx`, and writing `/etc/nginx/conf.d/ticketflow-prod.conf` (or copying via validated script).
- Initial `v1.0.0` deployed to `stable` slot on Production VPS (`127.0.0.1:5001` / `5101`).
