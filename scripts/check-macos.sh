#!/usr/bin/env bash
# Fails when a macOS program is not built for Apple Silicon, needs a newer macOS than the oldest one
# we support, or loads a library that does not ship with macOS (Homebrew ones are only on the runner).
# Usage: scripts/check-macos.sh <dir> <max macOS version, e.g. 13.3>
set -euo pipefail
dir=$1
max=$2
status=0
checked=0
for f in "$dir"/*; do
  file -b "$f" | grep -q '^Mach-O' || continue
  checked=$((checked + 1))
  name=$(basename "$f")
  arch=$(lipo -archs "$f")
  need=$(vtool -show-build "$f" | awk '$1 == "minos" { print $2; exit }')
  foreign=$(otool -L "$f" | tail -n +2 | awk '{ print $1 }' | grep -vE '^(/usr/lib/|/System/Library/)' || true)
  echo "$name: $arch, macOS $need"
  [ "$arch" = arm64 ] || { echo "$name: expected arm64" >&2; status=1; }
  if [ -z "$need" ] || [ "$(printf '%s\n%s\n' "$need" "$max" | sort -V | tail -1)" != "$max" ]; then
    echo "$name needs macOS ${need:-unknown} (max $max)" >&2
    status=1
  fi
  [ -z "$foreign" ] || { echo "$name loads libraries outside macOS: $foreign" >&2; status=1; }
  codesign --verify "$f" || status=1
done
[ "$checked" -gt 0 ] || { echo "no programs in $dir" >&2; exit 1; }
exit $status
