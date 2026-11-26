#!/usr/bin/env bash
# Fails when a Linux binary or library needs a newer glibc than the oldest system we support,
# so the builds keep running on older distributions (Ubuntu 22.04, Debian 12).
# Usage: scripts/check-glibc.sh <dir> <max glibc version, e.g. 2.35>
set -euo pipefail
dir=$1
max=$2
status=0
while IFS= read -r -d '' f; do
  file -b "$f" | grep -q '^ELF' || continue
  need=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+(\.[0-9]+)?' | sed 's/GLIBC_//' | sort -V | tail -1 || true)
  [ -n "$need" ] || continue
  if [ "$(printf '%s\n%s\n' "$need" "$max" | sort -V | tail -1)" != "$max" ]; then
    echo "$f needs glibc $need (max $max)" >&2
    status=1
  else
    echo "$(basename "$f"): glibc $need"
  fi
done < <(find "$dir" -maxdepth 1 -type f -print0)
exit $status
