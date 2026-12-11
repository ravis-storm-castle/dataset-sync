# shellcheck shell=bash
if [[ -n "${DATA_SYNC_CHECKSUM_SH:-}" ]]; then return 0; fi
DATA_SYNC_CHECKSUM_SH=1

manifest_error() {
  printf 'manifest: %s\n' "$*" >&2
}

safe_relative_path() {
  local path=$1
  [[ -n "$path" ]] || return 1
  [[ "$path" != /* ]] || return 1
  [[ "$path" != *"//"* ]] || return 1
  case "/$path/" in
    *"/../"*|*"/./"*) return 1 ;;
  esac
  return 0
}

verify_manifest() {
  local root=$1 manifest=$2
  local line line_no=0 failures=0 hash rel actual
  [[ -f "$manifest" ]] || { manifest_error "file not found: $manifest"; return 2; }
  while IFS= read -r line || [[ -n "$line" ]]; do
    line_no=$((line_no + 1))
    line=${line%$'\r'}
    if [[ -z "$line" || "$line" == \#* ]]; then
      continue
    fi
    if [[ ! "$line" =~ ^([0-9a-fA-F]{64})[[:space:]]+\*?(.+)$ ]]; then
      manifest_error "line $line_no: expected sha256 and path"
      failures=$((failures + 1))
      continue
    fi
    hash=${BASH_REMATCH[1],,}
    rel=${BASH_REMATCH[2]}
    if ! safe_relative_path "$rel"; then
      manifest_error "line $line_no: unsafe path: $rel"
      failures=$((failures + 1))
      continue
    fi
    if [[ ! -f "$root/$rel" ]]; then
      manifest_error "line $line_no: missing file: $rel"
      failures=$((failures + 1))
      continue
    fi
    actual=$(sha256sum -- "$root/$rel")
    actual=${actual%% *}
    actual=${actual,,}
    if [[ "$actual" != "$hash" ]]; then
      manifest_error "line $line_no: checksum mismatch: $rel"
      failures=$((failures + 1))
    fi
  done < "$manifest"
  if (( failures == 1 )); then
    manifest_error "1 entry failed"
  elif (( failures > 1 )); then
    manifest_error "$failures entries failed"
  fi
  if (( failures > 0 )); then
    return 1
  fi
  return 0
}
