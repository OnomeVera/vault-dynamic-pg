#!/usr/bin/env bash
set -euo pipefail
DEFAULT_TTL="${DEFAULT_TTL:-1h}"
MAX_TTL="${MAX_TTL:-24h}"
SECRETS_DIR="${SECRETS_DIR:-$HOME/.lab-secrets}"

vault secrets enable database 2>/dev/null || true

if vault read database/config/appdb >/dev/null 2>&1; then
  echo "appdb already configured: skipping config and rotate-root"
else
  vault write database/config/appdb \
    plugin_name=postgresql-database-plugin \
    connection_url="postgresql://{{username}}:{{password}}@127.0.0.1:5432/appdb?sslmode=disable" \
    allowed_roles="demo-ro,demo-rw" \
    username="vault_admin" \
    password="$(cat "$SECRETS_DIR/vault_admin")"
  vault write -f database/rotate-root/appdb
fi

for r in ro rw; do
  vault write "database/roles/demo-$r" db_name=appdb \
    default_ttl="$DEFAULT_TTL" max_ttl="$MAX_TTL" \
    creation_statements=@vault/sql/create-$r.sql \
    revocation_statements=@vault/sql/revoke.sql
done
