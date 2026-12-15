#!/usr/bin/env bash
# Applies the Landora migrations to a scratch PostgreSQL database with a
# Supabase stub, then runs the row-level security checks.
#
# Usage:
#   PGHOST=localhost PGPORT=5432 PGUSER=postgres ./supabase/tests/run.sh
#
# Needs psql and a PostgreSQL 15+ server where PGUSER can create databases
# and roles. It creates (and drops first) the database "landora_rls_test".
# Never point it at a real Supabase project.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
db="${LANDORA_TEST_DB:-landora_rls_test}"

psql -v ON_ERROR_STOP=1 -q -d postgres -c "drop database if exists $db" -c "create database $db"

run() { psql -v ON_ERROR_STOP=1 -q -d "$db" -f "$1"; }

run "$here/00_supabase_stub.sql"
for f in "$here"/../migrations/*.sql; do
  echo "migrate: $(basename "$f")"
  run "$f"
done
echo "checks: rls_checks.sql"
run "$here/rls_checks.sql"
echo "All RLS checks passed."
