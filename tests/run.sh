#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../lib/checksum.sh
. "$ROOT_DIR/lib/checksum.sh"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT
pass=0
fail=0

report_pass() {
  pass=$((pass + 1))
  printf 'ok - %s\n' "$1"
}

report_fail() {
  fail=$((fail + 1))
  printf 'not ok - %s\n' "$1"
}

expect_ok() {
  local name=$1
  shift
  if "$@"; then
    report_pass "$name"
  else
    report_fail "$name"
  fi
}

expect_fail() {
  local name=$1
  shift
  if "$@"; then
    report_fail "$name"
  else
    report_pass "$name"
  fi
}

mkdir -p "$tmp_dir/dest" "$tmp_dir/src"
printf 'alpha\n' > "$tmp_dir/src/a.txt"
hash=$(sha256sum -- "$tmp_dir/src/a.txt")
hash=${hash%% *}
cp "$tmp_dir/src/a.txt" "$tmp_dir/dest/a.txt"
printf '%s  a.txt\n' "$hash" > "$tmp_dir/good.sha256"

expect_ok "matching checksum" verify_manifest "$tmp_dir/dest" "$tmp_dir/good.sha256"
printf 'changed\n' > "$tmp_dir/dest/a.txt"
expect_fail "mismatched checksum" verify_manifest "$tmp_dir/dest" "$tmp_dir/good.sha256"

printf 'alpha\n' > "$tmp_dir/dest/a.txt"
printf '%s  ../escape.txt\n' "$hash" > "$tmp_dir/traversal.sha256"
expect_fail "rejects path traversal" verify_manifest "$tmp_dir/dest" "$tmp_dir/traversal.sha256"

printf '%s  /etc/passwd\n' "$hash" > "$tmp_dir/absolute.sha256"
expect_fail "rejects absolute path" verify_manifest "$tmp_dir/dest" "$tmp_dir/absolute.sha256"

printf '# comment\n\n%s  a.txt\n' "$hash" > "$tmp_dir/comments.sha256"
expect_ok "ignores comments and blank lines" verify_manifest "$tmp_dir/dest" "$tmp_dir/comments.sha256"

if command -v rsync >/dev/null 2>&1; then
  mkdir -p "$tmp_dir/sync-src" "$tmp_dir/sync-dest"
  printf 'one\n' > "$tmp_dir/sync-src/one.txt"
  "$ROOT_DIR/bin/data-sync" --source "$tmp_dir/sync-src" --dest "$tmp_dir/sync-dest" --dry-run >/dev/null
  if [[ -f "$tmp_dir/sync-dest/one.txt" ]]; then
    report_fail "dry run does not copy"
  else
    report_pass "dry run does not copy"
  fi
  sync_hash=$(sha256sum -- "$tmp_dir/sync-src/one.txt")
  sync_hash=${sync_hash%% *}
  printf '%s  one.txt\n' "$sync_hash" > "$tmp_dir/sync.sha256"
  "$ROOT_DIR/bin/data-sync" --source "$tmp_dir/sync-src" --dest "$tmp_dir/sync-dest" --manifest "$tmp_dir/sync.sha256" >/dev/null
  expect_ok "full sync verifies" test -f "$tmp_dir/sync-dest/one.txt"
else
  printf 'skip - rsync integration test\n'
fi

if (( fail > 0 )); then
  printf '%d passed, %d failed\n' "$pass" "$fail"
  exit 1
fi
printf 'all %d checks passed\n' "$pass"
