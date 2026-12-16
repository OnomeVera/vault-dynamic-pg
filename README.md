# vault-dynamic-pg

Vault-issued dynamic PostgreSQL credentials for Nomad jobs, using workload identity (JWT). No static passwords or Vault tokens are stored anywhere.

## Status
- [x] Week 1: Vault JWT auth linked to Nomad, smoke job reads a secret
- [ ] Week 2: Postgres, database secrets engine, least privilege, rotate-root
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
