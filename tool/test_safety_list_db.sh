#!/usr/bin/env bash
# Tries tool/safety_list_db.sh against a THROWAWAY database: one with
# Zero-Trust-Core's safety list migration applied and nothing recorded yet,
# reached as zt_safety_writer through SAFETY_DB_URL. Never point it at the
# real database: it records made-up names, and the role cannot remove them.
#
# CI runs it in .github/workflows/safety-list-db-test.yml.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
db="$here/safety_list_db.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
# has TEXT PATTERN WHAT
has() { printf '%s' "$1" | grep -Eq "$2" || fail "$3: $1"; }

# 1. A source file is cleaned the same way the list builder reads it.
printf '# comment\nA.Example\nwww.b.example\nc.example # trailing\nnot a host\nd.example\n\n' > "$tmp/raw"
python3 -I "$here/update_safety_list.py" --hosts phishing "$tmp/raw" > "$tmp/day1"
[ "$(tr '\n' ' ' < "$tmp/day1")" = 'a.example b.example c.example d.example ' ] \
  || fail "cleaned names: $(tr '\n' ' ' < "$tmp/day1")"
printf '127.0.0.1 m1.example\n0.0.0.0\tM2.example\nlocalhost\n' > "$tmp/rawhosts"
python3 -I "$here/update_safety_list.py" --hosts malware "$tmp/rawhosts" > "$tmp/mal1"
[ "$(tr '\n' ' ' < "$tmp/mal1")" = 'm1.example m2.example ' ] \
  || fail "cleaned hosts file: $(tr '\n' ' ' < "$tmp/mal1")"

# 2. Nothing recorded yet: nothing to fall back to.
"$db" latest phishing "$tmp/latest"
[ ! -s "$tmp/latest" ] || fail 'a new database already has a list'

# 3. A day's list goes in and comes back.
out=$("$db" record phishing phishing.database "$tmp/day1")
has "$out" '"ok": *true' 'first list'
has "$out" '"listed": *4' 'first list counted'
has "$out" '"added": *4' 'first list all new'
"$db" latest phishing "$tmp/latest"
cmp -s "$tmp/day1" "$tmp/latest" || fail 'the latest list is not the recorded one'

# 4. The same names again: nothing new.
out=$("$db" record phishing phishing.database "$tmp/day1")
has "$out" '"added": *0' 'same list again'

# 5. A list less than half as long is refused; the good one stays.
printf 'z.example\n' > "$tmp/short"
out=$("$db" record phishing phishing.database "$tmp/short")
has "$out" '"ok": *false' 'short list refused'
"$db" latest phishing "$tmp/latest"
cmp -s "$tmp/day1" "$tmp/latest" || fail 'a refused list changed the latest one'

# 6. An empty download is refused too, and a failed source is logged.
: > "$tmp/empty"
out=$("$db" record phishing phishing.database "$tmp/empty")
has "$out" '"ok": *false' 'empty list refused'
"$db" failed phishing phishing.database 'download failed (test)' > /dev/null

# 7. Malware names are kept apart, and "force" takes a shorter list.
out=$("$db" record malware urlhaus "$tmp/mal1" force)
has "$out" '"ok": *true' 'malware list'
printf 'm1.example\n' > "$tmp/mal2"
printf 'm1.example\nm3.example\nm4.example\nm5.example\nm6.example\n' > "$tmp/mal3"
out=$("$db" record malware urlhaus "$tmp/mal3" force)
has "$out" '"listed": *5' 'longer malware list'
out=$("$db" record malware urlhaus "$tmp/mal2" force)
has "$out" '"ok": *true' 'short list forced'
"$db" latest phishing "$tmp/latest"
cmp -s "$tmp/day1" "$tmp/latest" || fail 'malware names leaked into the phishing list'

# 8. The archive: names of the past, never part of a day's list.
printf 'old.example\nolder.example\na.example\n' > "$tmp/archive"
out=$("$db" seed phishing phishing.database "$tmp/archive")
[ "$out" = 2 ] || fail "archive names new: $out"
"$db" latest phishing "$tmp/latest"
cmp -s "$tmp/day1" "$tmp/latest" || fail 'archive names joined the latest list'

# 9. The role gets no further than the functions.
if psql "$SAFETY_DB_URL" -X -q -A -t -c 'select count(*) from public.zt_safety_hosts' \
    > /dev/null 2>&1; then
  fail 'zt_safety_writer can read the table directly'
fi
if SAFETY_DB_URL="$SAFETY_DB_URL" "$db" record spam phishing.database "$tmp/day1" \
    > /dev/null 2>&1; then
  fail 'an unknown kind was accepted'
fi

echo 'safety list database test: all checks passed'
