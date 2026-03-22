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

## Production smoke check

Point **`FORESTSHIELD_API_BASE`** at your API Gateway URL (stage path ending in **`/api`**, no trailing slash), then run:

```bash
./scripts/check-prod-health.sh
```

Optional: **`FORESTSHIELD_INTERVAL_SEC`** (default 30), **`FORESTSHIELD_MAX_ATTEMPTS`** (default 0 = loop until success).

## Pull requests

Each component repo (**`forestshield-backend`**, **`forestshield-frontend`**, **`forestshield-infrastructure`**, **`forestshield-iot-firmware`**) uses its own Git history. Ship changes as **one PR per concern** (e.g. infra monitoring vs. frontend reports), merge to that repo’s **`main`**, then pull the submodule update into this workspace if you track it that way.
