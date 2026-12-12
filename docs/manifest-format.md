# Manifest format

`bin/data-sync` uses a sha256 manifest for the post-copy audit. The format matches the output of `sha256sum`:

```text
9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08  part-0001.parquet
```

Each non-comment line has three parts:

1. A 64 character hexadecimal digest.
2. One or more spaces.
3. A path relative to the destination root. An optional `*` binary marker is accepted before the path.

Blank lines and lines starting with `#` are ignored. Absolute paths and paths containing `..` segments are rejected so a manifest cannot escape the destination directory.

## Generating a manifest

From the source directory:

```sh
find . -type f -print0 | sort -z | xargs -0 sha256sum > ../dataset.sha256
```

Review the manifest before using it with `--delete`. The verifier checks only files listed in the manifest; it does not prove that unlisted files are correct.

## Failure handling

The verifier reports every bad entry it finds, then exits with status 3. Missing files and digest mismatches are both treated as failures. Use `--dry-run` first when the destination has data you cannot rebuild.
