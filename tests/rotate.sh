#!/usr/bin/env bash
# Run with DEFAULT_TTL=2m MAX_TTL=6m ./vault/02-database.sh and a fresh demo-app job.
set -euo pipefail
ALLOC="${1:?usage: tests/rotate.sh <alloc-id>}"
sleep "${WAIT:-420}"                      # longer than the 6m max_ttl
users=$(nomad alloc logs "$ALLOC" psql-loop | awk -F'|' '/\|/ {print $2}' | sort -u | wc -l)
restarts=$(nomad alloc status -json "$ALLOC" | jq '.TaskStates["psql-loop"].Restarts')
failed=$(nomad alloc logs "$ALLOC" psql-loop | grep -c FAILED || true)
echo "distinct logins=$users restarts=$restarts failed=$failed"
[ "$users" -ge 3 ] && [ "$restarts" -eq 0 ] && [ "$failed" -le 1 ] \
  && echo "PASS" || { echo "FAIL"; exit 1; }
