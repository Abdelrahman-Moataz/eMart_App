#!/usr/bin/env bash
# Run the migrations and the policy tests against a throwaway local Postgres.
#
# This is how the schema and the rules are proved before anything touches the
# real Supabase project: a scratch cluster, the shim that stands in for
# auth/storage, the migrations, then rls_test.sql.
#
#   ./supabase/tests/run-local.sh
#
# Requires initdb/pg_ctl/psql on PATH (Postgres 14 or newer). Nothing outside
# /tmp is written, and the cluster is removed at the end.

set -euo pipefail

# Needs a Postgres server binary (initdb, pg_ctl). On a machine without one,
# the same suite runs through a bundled Postgres:
#   pip install pgserver
#   python3 -c "import pgserver; ..."   # start, then psql -f this suite
# That is how it was run while designing these migrations (Postgres 16).

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
PGDATA="$(mktemp -d /tmp/ordbek-pg.XXXXXX)"
SOCK="$PGDATA/sock"
PORT=55432

cleanup() {
  pg_ctl -D "$PGDATA" -m immediate stop >/dev/null 2>&1 || true
  rm -rf "$PGDATA"
}
trap cleanup EXIT

initdb -D "$PGDATA" -A trust -U postgres >/dev/null
mkdir -p "$SOCK"
pg_ctl -D "$PGDATA" -o "-k $SOCK -p $PORT -c listen_addresses=''" -l "$PGDATA/log" start >/dev/null
until pg_isready -h "$SOCK" -p $PORT >/dev/null 2>&1; do sleep 0.2; done

PSQL=(psql -h "$SOCK" -p $PORT -U postgres -v ON_ERROR_STOP=1 -q)

"${PSQL[@]}" -d postgres -c "create database ordbek" >/dev/null

echo "-- shim (auth + storage stand-ins)"
"${PSQL[@]}" -d ordbek -f "$HERE/00_local_shim.sql"

echo "-- migrations"
for f in "$ROOT"/supabase/migrations/*.sql; do
  echo "   $(basename "$f")"
  # security_invoker on views arrived in Postgres 15; the local cluster may be
  # 14. Supabase runs 15+, so the clause stays in the file and is stripped only
  # for this run.
  sed 's/with (security_invoker = true) //' "$f" | "${PSQL[@]}" -d ordbek
done

echo "-- policy tests"
"${PSQL[@]}" -d ordbek -f "$HERE/rls_test.sql"
