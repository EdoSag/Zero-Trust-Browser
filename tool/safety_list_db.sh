#!/usr/bin/env bash
# The safety list's backup in our own database (B-1).
#
# Every site name the list is built from is kept in the suite's database
# with the days the source listed it, so a source that disappears no longer
# takes the record with it. The tables and functions come from
# Zero-Trust-Core (supabase/migrations/20261231120000_safety_list_backup.sql).
# Only site names go there: nothing about who visits what.
#
# Needs psql and SAFETY_DB_URL, a connection string for the role
# zt_safety_writer, which may call the backup's functions and nothing else.
#
#   safety_list_db.sh record KIND SOURCE NAMES [force]
#       Records today's list (one cleaned name a line). Prints the answer:
#       {"ok": true, "day", "listed", "added", "dropped"}, or {"ok": false,
#       ...} when the list is empty or less than half as long as the
#       previous good one; "force" takes a shorter list anyway.
#   safety_list_db.sh failed KIND SOURCE NOTE
#       Logs a run whose source did not answer.
#   safety_list_db.sh latest KIND OUT
#       Writes the names of the latest good run to OUT.
#   safety_list_db.sh seed KIND SOURCE NAMES
#       Loads a source's archive once (names it listed in the past).
#       Prints how many were new.
#
# KIND is phishing or malware.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
: "${SAFETY_DB_URL:?Set SAFETY_DB_URL to the zt_safety_writer connection string}"
export PGCONNECT_TIMEOUT=${PGCONNECT_TIMEOUT:-20}

db() {
  psql "$SAFETY_DB_URL" -X -q -A -t -v ON_ERROR_STOP=1 "$@"
}

usage() {
  sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//' >&2
  exit 2
}

case "${1:-}" in
  record)
    [ $# -eq 4 ] || [ $# -eq 5 ] || usage
    force=false
    if [ "${5:-}" = force ]; then force=true; elif [ -n "${5:-}" ]; then usage; fi
    db -v seed=false -v kind="$2" -v source="$3" -v force="$force" \
      -f "$here/safety_list_db.sql" < "$4"
    ;;
  seed)
    [ $# -eq 4 ] || usage
    db -v seed=true -v kind="$2" -v source="$3" -v force=false \
      -f "$here/safety_list_db.sql" < "$4"
    ;;
  failed)
    [ $# -eq 4 ] || usage
    db -v kind="$2" -v source="$3" -v note="$4" <<'SQL'
select public.zt_safety_source_failed(:'kind', :'source', :'note');
SQL
    ;;
  latest)
    [ $# -eq 3 ] || usage
    db -v kind="$2" > "$3" <<'SQL'
select h from public.zt_safety_latest(:'kind') as h order by 1;
SQL
    ;;
  *)
    usage
    ;;
esac
