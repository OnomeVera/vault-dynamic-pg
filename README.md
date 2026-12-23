# vault-dynamic-pg

Vault-issued dynamic PostgreSQL credentials for Nomad jobs, using workload identity (JWT). No static passwords or Vault tokens are stored anywhere.

## Status
- [x] Week 1: Vault JWT auth linked to Nomad, smoke job reads a secret
- [x] Week 2: Postgres, database engine, least privilege, rotate-root, expiry and revoke demos
- [x] Week 3: Demo job with template, rotation without restart, revoke demos
- [ ] Week 4: Migration plan and runbook

## Security rules for this repo
- No tokens, passwords or real `.env` files in git. Secrets live in `~/.lab-secrets/` outside the repo.
- gitleaks runs on every push and pull request (`.github/workflows/gitleaks.yml`).
- Use `VAULT_TOKEN=<dev-root-token>` in docs, never a literal value.

## Week 1 demos
- Working run: `docs/demos/week1-passed.txt`
- Wrong audience (break): `docs/demos/week1-break.txt` shows `invalid audience (aud) claim`
- Scanner catches a planted token: `docs/demos/gitleaks-catch.txt` (token redacted)

## Re-run
    ./vault/01-jwt-auth.sh

## Week 2 demos
- Least privilege: `docs/demos/week2-least-privilege.txt` (read-only login cannot write, nobody can read `hr`)
- rotate-root: `docs/demos/week2-rotate-root.txt` (old admin password rejected)
- Expiry: `docs/demos/week2-expiry.txt` (login expires, Vault drops it, open session killed)
- Revoke break: `docs/demos/week2-revoke-break.txt` (missing `pg_signal_backend` leaves revoke failing and session alive)

## Why 1h and 24h
`default_ttl=1h` limits how long a leaked password works. `max_ttl=24h` forces a brand-new login at least daily. Demos use 2m/6m via `DEFAULT_TTL=2m MAX_TTL=6m ./vault/02-database.sh`.

## Week 3 demos
- Rotation with zero restarts: `docs/demos/week3-rotation.txt` (8 logins, 0 restarts; 6 FAILED during one VM pause, self-recovered)
- Acceptance test: `tests/rotate.sh`, result in `docs/demos/week3-rotate-test.txt` (3 logins, 0 restarts, 0 failed, PASS)
- Revoke behaviour: `docs/demos/week3-revoke.txt` (revoked lease is replaced automatically after ~2 min)

## Why change_mode = "noop"
The app re-reads `secrets/db.env` on every pass, so Nomad only rewrites the file. `signal` suits apps that reload on SIGHUP. `restart` is the fallback for apps that read credentials only at startup.

## Week 3 additions
- signal vs restart: `docs/demos/week3-signal.txt` (0 restarts, SIGHUP reload) vs `docs/demos/week3-restart.txt` (task restarted at each rotation)
- Revoke cutting access: `docs/demos/week3-stageB.txt` (policy deleted first, no replacement login, restored policy recovers without restart)
- Owned objects on revoke: `docs/demos/week2-owned-objects-break.txt`
