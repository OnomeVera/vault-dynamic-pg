# Week 2 recap: Postgres, database engine, least privilege

## Flow
1. Generate Postgres passwords outside the repo (`~/.lab-secrets/`).
2. Start Postgres and load `lab/postgres/init.sql`. The `vault_admin` password is passed at run time as the psql variable `:'vpw'`.
3. Enable Vault's `database` engine and connect it as `vault_admin`.
4. Run `vault write -f database/rotate-root/appdb`. Only Vault knows the admin password afterwards. The old one is rejected (`docs/demos/week2-rotate-root.txt`).
5. Create the Vault roles `demo-ro` and `demo-rw` (1h default, 24h max) from `vault/sql/*.sql`.
6. Prove least privilege and short leases, then break and fix revocation.

## Design choices
- Permissions live in two NOLOGIN group roles (`app_ro`, `app_rw`). A dynamic login only joins a group, so it can never have more than the group allows.
- Schema `hr` has no grants, so no dynamic login can reach it.
- `revoke.sql` locks the role, kills its sessions, then drops it, because Postgres keeps open connections alive after a role changes or expires.
- Break-glass admin: the `postgres` superuser, whose password lives outside Vault.
- TTLs: 1h limits how long a leaked password works. 24h forces a new login daily. Demos use `DEFAULT_TTL=2m MAX_TTL=6m ./vault/02-database.sh`.

## Evidence
| Demo | File |
|---|---|
| Least privilege | `docs/demos/week2-least-privilege.txt` |
| rotate-root | `docs/demos/week2-rotate-root.txt` |
| Expiry and session kill | `docs/demos/week2-expiry.txt` |
| Revoke break (no `pg_signal_backend`) | `docs/demos/week2-revoke-break.txt` |

## Mistakes worth remembering
- Test logins from the VM, not `docker exec pg psql -h 127.0.0.1`: localhost is trusted inside the container.
- Never run `rotate-root` twice on the same config.
- A half-failed `init.sql` leaves a half-built database. Reset with `docker rm -f pg`.
