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

# 4b. A second good run on the same day replaces the day's list: a name
# the source dropped in between is not handed back.
printf 'a.example\nb.example\nc.example\nd2.example\n' > "$tmp/day1b"
out=$("$db" record phishing phishing.database "$tmp/day1b")
has "$out" '"added": *1' 'second run of the day, one new'
has "$out" '"dropped": *1' 'second run of the day, one gone'
"$db" latest phishing "$tmp/latest"
cmp -s "$tmp/day1b" "$tmp/latest" || fail 'the latest list is the whole day, not the latest run'
out=$("$db" record phishing phishing.database "$tmp/day1")
has "$out" '"dropped": *1' 'third run of the day'
"$db" latest phishing "$tmp/latest"
cmp -s "$tmp/day1" "$tmp/latest" || fail 'the latest list did not go back to the earlier one'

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

# 10. A list rebuilt from the stored names is the list the download gave,
# name for name: the builder does not clean stored names a second time
# (www.www.x.example is kept as www.x.example, never x.example).
{ printf 'www.www.twice.example\nwww.once.example\n'
  for i in $(seq 1 1200); do echo "site-$i.example"; done; } > "$tmp/big"
printf 'example\n' > "$tmp/psl"
: > "$tmp/nohosts"
python3 -I "$here/update_safety_list.py" --hosts phishing "$tmp/big" > "$tmp/big.names"
grep -qx 'www.twice.example' "$tmp/big.names" || fail 'www.www. is cleaned once'
python3 -I "$here/update_safety_list.py" "$tmp/big" "$tmp/nohosts" "$tmp/psl" - "$tmp/a.bin" > /dev/null
python3 -I "$here/update_safety_list.py" --names "$tmp/big.names" "$tmp/nohosts" "$tmp/psl" - "$tmp/b.bin" > /dev/null
python3 -I - "$tmp/a.bin" "$tmp/b.bin" "$tmp/big.names" "$here" <<'PY' || fail 'a list rebuilt from stored names differs from the downloaded one'
import subprocess, sys
a, b = (open(p, 'rb').read().split(b'\n\n', 1) for p in sys.argv[1:3])
# The headers differ only in the minute the list was built.
strip = lambda h: [l for l in h.split(b'\n') if not l.startswith(b'# list-date')]
ok = a[1] == b[1] and strip(a[0]) == strip(b[0]) and len(a[1]) == 8 * 1202
# Cleaning the stored names again is what must not happen: it gives another list.
again = subprocess.run([sys.executable, '-I', sys.argv[4] + '/update_safety_list.py',
                        '--hosts', 'phishing', sys.argv[3]], capture_output=True, text=True).stdout
ok = ok and again != open(sys.argv[3]).read()
sys.exit(0 if ok else 1)
PY

echo 'safety list database test: all checks passed'
