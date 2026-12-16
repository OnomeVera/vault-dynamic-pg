#!/usr/bin/env bash
set -euo pipefail
vault auth enable -path=jwt-nomad jwt || true
vault write auth/jwt-nomad/config \
  jwks_url="http://127.0.0.1:4646/.well-known/jwks.json" \
  jwt_supported_algs="RS256,EdDSA" default_role="demo-app"
vault policy write demo-app vault/policies/demo-app.hcl
vault write auth/jwt-nomad/role/demo-app - <<'JSON'
{
  "role_type": "jwt",
  "bound_audiences": ["vault.io"],
  "bound_claims": { "nomad_namespace": "default", "nomad_job_id": "demo-app" },
  "user_claim": "/nomad_job_id",
  "user_claim_json_pointer": true,
  "claim_mappings": { "nomad_namespace": "nomad_namespace", "nomad_job_id": "nomad_job_id", "nomad_task": "nomad_task" },
  "token_type": "service",
  "token_policies": ["demo-app"],
  "token_period": "30m",
  "token_explicit_max_ttl": 0
}
JSON
