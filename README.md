# AI disaster response system (ForestShield workspace)

Monorepo-style workspace for the **ForestShield** capstone: backend Lambdas, frontend, infrastructure, and docs.

## Documentation

Start here: **[forestshield/docs/DOCUMENTATION_INDEX.md](./forestshield/docs/DOCUMENTATION_INDEX.md)**

## Repositories (GitHub)

Primary remotes are usually under **`Project-GreenGuard`**:

| Area | Typical repo |
|------|----------------|
| Backend | `forestshield-backend` |
| Frontend | `forestshield-frontend` |
| AWS/GCP IaC | `forestshield-infrastructure` |
| Firmware | `forestshield-iot-firmware` |

## Backlog

See **[REMAINING_WORK.md](./REMAINING_WORK.md)** for optional / future scope only.

## Production checks

**Full suite** (all dashboard API routes, JSON shape, CORS on GET, optional AWS Lambda/IoT/alarms, frontend build, Terraform validate):

```bash
export FORESTSHIELD_API_BASE="https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod/api"
export AWS_PROFILE=GreenGuard   # optional
./scripts/verify-production.sh
```

**Lightweight poll** (`/sensors` + `/nasa-fires` only):

```bash
export FORESTSHIELD_API_BASE="https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod/api"
./scripts/check-prod-health.sh
```

Optional for the poll script: **`FORESTSHIELD_INTERVAL_SEC`** (default 30), **`FORESTSHIELD_MAX_ATTEMPTS`** (default 0 = loop until success).

Details: **[forestshield/docs/PRODUCTION_VERIFICATION.md](./forestshield/docs/PRODUCTION_VERIFICATION.md)**.

## Pull requests

Each component repo (**`forestshield-backend`**, **`forestshield-frontend`**, **`forestshield-infrastructure`**, **`forestshield-iot-firmware`**) uses its own Git history. Ship changes as **one PR per concern** (e.g. infra monitoring vs. frontend reports), merge to that repo’s **`main`**, then pull the submodule update into this workspace if you track it that way.
