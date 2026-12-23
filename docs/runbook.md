# Runbook: Vault dynamic Postgres credentials for Nomad jobs

Written for an engineer who has never seen the lab.

## 1. Prerequisites and differences from the lab
| Lab | Production |
|---|---|
| Vault dev mode (in-memory, HTTP, root token) | Raft storage, TLS, auto-unseal, audit device, no root token in use |
| Postgres `sslmode=disable` | TLS with `sslmode=verify-full` |
| Postgres on one container | Patroni: point Vault at the primary via HAProxy or VIP, never one node |
| Vault reaches Nomad JWKS on localhost | Firewall rule: Vault to Nomad `/.well-known/jwks.json` |
| Nomad 1.7+ | Nomad servers 1.7 or later, Vault 1.16 or later |

## 2. Apply order (verify each step before the next)
1. **Vault JWT auth and policy:** `./vault/01-jwt-auth.sh`
   Verify: `vault read auth/jwt-nomad/role/demo-app` shows `bound_audiences [vault.io]` and both `bound_claims`.
2. **Postgres roles:** run `lab/postgres/init.sql` on the primary (roles replicate by WAL).
   Verify: `select rolname from pg_roles where rolname in ('app_ro','app_rw','vault_admin','app_migrator')` returns 4 rows.
3. **Database engine and roles:** `./vault/02-database.sh` (runs `rotate-root` once).
   Verify: `vault read database/creds/demo-ro` returns a `v-` user; a write with it fails with `permission denied`.
4. **Nomad config:** `vault` block with `jwt_auth_backend_path = "jwt-nomad"` and `default_identity { aud = ["vault.io"] }`.
   Verify: `curl -s <nomad>/.well-known/jwks.json | jq '.keys[0].alg'`.
5. **Service job:** `nomad job run nomad/jobs/demo-app.nomad.hcl`.
   Verify: logs show `timestamp|v-...` lines; `Restarts` stays 0 across a rotation.

## 3. Choosing change_mode
| Mode | Use when | Cost |
|---|---|---|
| `noop` | App re-reads the credentials file per connection | None |
| `signal` (SIGHUP) | App reloads on a signal | None; verify the app handles it |
| `restart` | App reads credentials only at startup | Restart per rotation; set `max_parallel = 1` in `update` |

## 4. Rollback and break-glass
- **Revert a job:** `nomad job revert <job> <version>` or restore the static password in the job spec. Until the static password is removed (migration phase 5), rollback is just reverting the job spec.
- **Disable a service's access:** `vault policy delete <policy>`, then `vault lease revoke -prefix database/creds/<role>`. Order matters (see section 6).
- **Admin access after rotate-root:** nobody can read the `vault_admin` password. Use the `postgres` superuser (password stored outside Vault) to fix grants. Never run `rotate-root` twice on one config.

## 5. Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| Task fails at template render, `invalid audience (aud) claim` | `bound_audiences` or `bound_claims` do not match | Align the JWT role with Nomad's `aud` and the job ID |
| `permission denied` on `database/creds/...` | Policy path or role name mismatch | Compare policy paths to role names |
| Revoke fails, SQLSTATE 42501 `permission denied to terminate process`; login still usable | `vault_admin` lacks `pg_signal_backend` | `GRANT pg_signal_backend TO vault_admin`, retry revoke |
| Revoke fails, SQLSTATE 2BP01 `cannot be dropped because some objects depend on it` | Login owns objects | `REASSIGN OWNED` and `DROP OWNED` in `revoke.sql` (in place) |
| Revoke fails, SQLSTATE 42501 `permission denied to reassign objects` (Postgres 16+) | `vault_admin` lacks INHERIT/SET on new logins | `ALTER ROLE vault_admin SET createrole_self_grant = 'set, inherit'`, then `vault write -f database/reset/<db>` |
| App gets 28P01 after rotation | App not re-reading the file | Fix the pool credential hook; check template destination |
| Task stuck, image pull timeout | DNS or network on the host | Fix resolver; pre-pull images |

A failed revoke rolls back the whole revocation, so the login stays usable. **Detect:** `vault lease revoke -sync <id>` prints the error, the lease still shows a TTL, and a `v-` role remains in `pg_roles`. **Alert** on `v-%` roles whose `rolvaliduntil` has passed; a healthy system has none.

## 6. Revocation behaviour (observed)
- **Lease-only revoke** (`vault lease revoke <id>`): the login dies at once, but the service is still entitled to credentials, so the template engine fetches a new one at its next renewal attempt. Observed recovery: about 1.5 to 2 minutes with a 2-minute TTL. It is not an instant cut-off.
- **Full cut-off:** delete the policy first so no replacement can be issued, then `vault lease revoke -prefix database/creds/<role>`. Observed: failures continued for 4+ minutes with zero `v-` roles.
- **Restore:** re-apply the policy (`./vault/01-jwt-auth.sh`). The running task recovered in about 2 minutes with no restart.
- **Overbroad revoke:** `-prefix` kills every login for that role. Run it only with the owner's approval; expect all allocations of that service to fail until restored.

## 7. Known risks
Vault outage (existing leases work until they end; renewals fail; new allocations cannot start), Patroni failover (revocation can stall; alert on pending revocations), replica lag (a new login may not exist on a replica yet; retry once), PgBouncer (per-allocation users need auth setup; test in staging first).
