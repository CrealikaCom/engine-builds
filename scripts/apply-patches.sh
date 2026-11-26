#!/usr/bin/env bash
# Applies engines/<engine>/patches/*.patch, in name order, to the engine source.
# Usage: scripts/apply-patches.sh <engine> <source dir>
set -euo pipefail
engine=$1
src=$2
shopt -s nullglob
for p in "engines/$engine/patches/"*.patch; do
  echo "applying $p"
  git -C "$src" apply --whitespace=nowarn "$(pwd)/$p"
done
