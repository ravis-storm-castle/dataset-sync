# shellcheck shell=bash
if [[ -n "${DATA_SYNC_RSYNC_ARGS_SH:-}" ]]; then return 0; fi
DATA_SYNC_RSYNC_ARGS_SH=1

RSYNC_ARGS=()

build_rsync_args() {
  local dry_run=$1 delete=$2
  RSYNC_ARGS=(-a --human-readable --partial)
  if [[ "$dry_run" == "1" ]]; then
    RSYNC_ARGS+=(--dry-run --itemize-changes)
  fi
  if [[ "$delete" == "1" ]]; then
    RSYNC_ARGS+=(--delete)
  fi
}

add_exclude() {
  local pattern=$1
  RSYNC_ARGS+=(--exclude "$pattern")
}
