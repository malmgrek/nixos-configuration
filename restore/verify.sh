#!/bin/sh
# Restores the manifest's files from the latest snapshot to a temporary
# directory and compares them with the hand-written manifest. Needs only restic
# and coreutils, nothing from this repository, so the cold restore drill runs
# the same code as the bench.
set -eu

usage() {
  cat <<EOF
usage: $0 REPOSITORY PASSWORD_FILE MANIFEST
       $0 --self-test

Restores the files in MANIFEST from the latest snapshot of REPOSITORY and
exits non-zero unless every one came back with its checksum. Nothing else is
restored, so the drill fits in memory whatever the snapshot's size. MANIFEST
lines are sha256sum output with absolute paths:
  <sha256>  /path/as/backed/up
EOF
}

verify() {
  repo=$1 pw=$2 manifest=$3
  # An empty manifest would verify an empty restore: nothing at all.
  grep -q . "$manifest" || { echo "manifest is empty: $manifest" >&2; return 1; }
  # sha256sum also accepts -b and --tag lines, whose paths the re-rooting below
  # misses: they would be checked against the live filesystem.
  if grep -qvE '^[0-9a-f]{64}  /' "$manifest"; then
    echo "manifest has a line not in '<sha256>  /path' form: $manifest" >&2
    return 1
  fi
  # One --include per path; glob characters escaped so each matches itself.
  set --
  while IFS= read -r line; do
    set -- "$@" --include "$(printf '%s' "${line#*  }" | sed 's/[][*?\\]/\\&/g')"
  done <"$manifest"
  dir=$(mktemp -d)
  # Subshell so the trap removes restored secrets; dash skips EXIT on signals.
  (
    trap 'rm -rf "$dir"' EXIT
    trap 'exit 1' INT TERM HUP
    restic -r "$repo" --password-file "$pw" restore latest --target "$dir" "$@" >/dev/null
    # Absolute manifest paths are re-rooted at the restore directory.
    if sed 's|  /|  ./|' "$manifest" | (cd "$dir" && sha256sum --check --strict --quiet -); then
      echo "OK: restore matches $manifest"
    else
      echo "MISMATCH: restore differs from $manifest" >&2
      exit 1
    fi
  )
}

self_test() {
  t=$(mktemp -d)
  trap 'rm -rf "$t"' EXIT
  mkdir -p "$t/data/sub"
  printf 'alpha\n' >"$t/data/a"
  printf 'beta\n' >"$t/data/sub/b"
  printf 'alpha\n' >"$t/data/sp ace [a]*"
  printf 'self-test\n' >"$t/pw"
  restic -q -r "$t/repo" --password-file "$t/pw" init >/dev/null
  restic -q -r "$t/repo" --password-file "$t/pw" backup "$t/data" >/dev/null

  # Literal checksums, not computed from the fixture: a comparison that read
  # its expectations from what it compares would agree with itself.
  a=b6a98d9ce9a2d9149288fa3df42d377c3e42737afdcdaf714e33c0a100b51060
  b=f2c82decdd7181cf98945929a62598db7e6b477e11f6e0eb0ae97020eff151ad
  printf '%s  %s\n' "$a" "$t/data/a" "$b" "$t/data/sub/b" "$a" "$t/data/sp ace [a]*" >"$t/good"
  printf '%s  %s\n' "$a" "$t/data/a" >"$t/subset"
  printf '%s  %s\n' "$a" "$t/data/a" "$a" "$t/data/sub/b" >"$t/bad-sum"
  printf '%s  %s\n' "$a" "$t/data/a" "$a" "$t/data/c" >"$t/missing"
  : >"$t/empty"
  # $t/pw exists on the live filesystem but was never backed up.
  pw=eff721e659d7f39b6e268c49d20fb2974d85a758f70bad5679f1b1748ae01d2e
  printf '%s *%s\n' "$pw" "$t/pw" >"$t/binary"
  printf 'SHA256 (%s) = %s\n' "$t/pw" "$pw" >"$t/tag"

  fail=0
  for m in good subset; do
    verify "$t/repo" "$t/pw" "$t/$m" >/dev/null 2>&1 \
      || { echo "FAIL: $m manifest rejected"; fail=1; }
  done
  for m in bad-sum missing empty binary tag; do
    if verify "$t/repo" "$t/pw" "$t/$m" >/dev/null 2>&1; then
      echo "FAIL: $m manifest accepted"; fail=1
    fi
  done
  # The subset restore, seen before its directory is removed: only a comes back.
  restic() { command restic "$@" && find "$dir" -type f >"$t/restored"; }
  verify "$t/repo" "$t/pw" "$t/subset" >/dev/null 2>&1
  unset -f restic
  [ "$(wc -l <"$t/restored")" = 1 ] && grep -q '/data/a$' "$t/restored" \
    || { echo "FAIL: subset restore brought back unlisted files"; fail=1; }
  [ "$fail" = 0 ] && echo "self-test passed"
  return "$fail"
}

case "${1:-}" in
  --help|-h) usage ;;
  --self-test) self_test ;;
  *) [ $# -eq 3 ] || { usage >&2; exit 2; }; verify "$1" "$2" "$3" ;;
esac
