# dataset-sync

Checksum-verified dataset sync over rsync. The wrapper copies a source tree to a destination and optionally audits every file against a sha256 manifest.

## Quick start

```sh
git clone https://github.com/ravis-storm-castle/dataset-sync.git
cd dataset-sync
bin/data-sync --source ./datasets/raw --dest /mnt/archive/raw --manifest ./datasets/raw.sha256
```

Sample output:

```text
source: ./datasets/raw
dest:   /mnt/archive/raw
sending incremental file list
raw/
raw/part-0001.parquet
...
checksum verification passed
```

## How it works

`bin/data-sync` validates the source and destination, builds an rsync argument list, and runs the transfer. If `--manifest` is present, the destination is checked with `sha256sum` after the copy. Any missing file or digest mismatch exits with status 3.

The manifest is a standard sha256 file: `<64 hex chars>  <relative path>`. Comments beginning with `#` and blank lines are ignored.

## Options

| Flag | Purpose |
| --- | --- |
| `--source DIR` | Dataset root to copy from. |
| `--dest DIR` | Dataset root to write into. |
| `--manifest FILE` | sha256 manifest used for post-sync verification. |
| `--dry-run` | Print the rsync plan without writing files. |
| `--delete` | Remove destination entries absent from source. |
| `--exclude PATTERN` | Pass an exclude pattern to rsync. Repeatable. |
| `--no-verify` | Skip post-sync checksum verification. |

Exit codes: `0` success, `2` usage or validation error, `3` checksum failure.

## Project layout

```text
bin/data-sync       command entry point
lib/checksum.sh     manifest parser and verifier
lib/rsync_args.sh   rsync option builder
tests/run.sh        shell test harness
docs/               manifest notes
```

## Development

Run the test harness with:

```sh
tests/run.sh
```

The scripts are plain bash and use only rsync, sha256sum, and coreutils. No package install step is needed.

## Limitations

The tool does not create manifests. Generate one with `find` and `sha256sum` before syncing. It also does not retry failed transfers; wrap it in your own scheduler when running over unreliable links.
