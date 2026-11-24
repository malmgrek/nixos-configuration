#!/bin/sh
# Prints each target's age since its last successful copy, read from the
# outcome stamps the backup units write: needs no root, repository or media.
# usage: backup-age.sh [--state-dir DIR] TARGET...
set -eu
dir=/var/lib/backups
if [ "${1:-}" = --state-dir ]; then dir=$2; shift 2; fi
now=$(date +%s)
out=
for t in "$@"; do
  ok=$(stat -c %Y "$dir/$t.ok" 2>/dev/null || echo 0)
  failed=$(stat -c %Y "$dir/$t.failed" 2>/dev/null || echo 0)
  last="$(( (now - ok) / 86400 ))d"
  if [ "$failed" -gt "$ok" ]; then
    if [ "$ok" -eq 0 ]; then s="$t failed"; else s="$t failed (last $last)"; fi
  elif [ "$ok" -eq 0 ]; then s="$t never"
  else s="$t $last"
  fi
  out="${out:+$out, }$s"
done
echo "backup: $out"
