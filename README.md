# vault-dynamic-pg

Vault-issued dynamic PostgreSQL credentials for Nomad jobs, using workload identity (JWT). No static passwords or Vault tokens are stored anywhere.

## Status
- [x] Week 1: Vault JWT auth linked to Nomad, smoke job reads a secret
- [x] Week 2: Postgres, database engine, least privilege, rotate-root, expiry and revoke demos
- [ ] Week 3: Demo job with renewal, rotation and revocation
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
