#!/usr/bin/env bash
# Prints the pinned source of an engine as key=value lines (for $GITHUB_OUTPUT).
# On a release tag (<engine>-<version>) also checks that the tag matches the pin.
# Usage: scripts/source.sh <engine> [<git ref>]
set -euo pipefail
engine=$1
ref=${2:-}
file="engines/$engine/source.json"
[ -f "$file" ] || { echo "unknown engine: $engine" >&2; exit 1; }
repository=$(jq -er .repository "$file")
commit=$(jq -er .commit "$file")
version=$(jq -er .version "$file")
[[ $commit =~ ^[0-9a-f]{40}$ ]] || { echo "$file: commit must be a full hash" >&2; exit 1; }
[[ $version =~ ^[A-Za-z0-9._-]+$ ]] || { echo "$file: bad version" >&2; exit 1; }
if [[ $ref == refs/tags/* ]]; then
  tag=${ref#refs/tags/}
  if [ "$tag" != "$engine-$version" ]; then
    echo "tag $tag does not match $file (expected $engine-$version)" >&2
    exit 1
  fi
fi
echo "repository=$repository"
echo "commit=$commit"
echo "version=$version"
