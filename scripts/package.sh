#!/usr/bin/env bash
# Packs a build into dist/<engine>-<version>-<target>.tar.gz (Linux, macOS) or .zip (Windows): one top
# folder with the server, its libraries, the engine's license files and BUILD.txt.
# Usage: scripts/package.sh <engine> <version> <target> <stage dir>
# The stage dir already holds the files to ship; BUILD.txt is added here.
set -euo pipefail
engine=$1
version=$2
target=$3
stage=$4
name="$engine-$version-$target"
repository=$(jq -er .repository "engines/$engine/source.json")
commit=$(jq -er .commit "engines/$engine/source.json")
{
  echo "$(jq -er .name "engines/$engine/source.json") $version for $target"
  echo "Source: https://github.com/$repository/tree/$commit"
  echo "Built by: ${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY:-local}/actions/runs/${GITHUB_RUN_ID:-0}"
  echo "Build recipe: ${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY:-local}/tree/${GITHUB_SHA:-local}"
  shopt -s nullglob
  patches=("engines/$engine/patches/"*.patch)
  if [ ${#patches[@]} -gt 0 ]; then
    echo "Patches:"
    for p in "${patches[@]}"; do echo "  $(basename "$p"): $(head -1 "$p")"; done
  else
    echo "Patches: none"
  fi
} > "$stage/BUILD.txt"
mkdir -p dist
rm -rf "dist/$name"
cp -a "$stage" "dist/$name"
if [[ $target == win-* ]]; then
  (cd dist && 7z a -tzip -bso0 "$name.zip" "$name")
  echo "dist/$name.zip"
else
  # Without this, tar on macOS adds ._ files for extended attributes.
  COPYFILE_DISABLE=1 tar -C dist -czf "dist/$name.tar.gz" "$name"
  echo "dist/$name.tar.gz"
fi
rm -rf "dist/$name"
