#!/usr/bin/env bash
# Makes music the way Crealika Desktop Music does with Magenta RealTime 3: two seconds from a style, then a bass
# part for them. Downloads the Q8_0 model (3.6 GB) and checks it by SHA-256.
# Usage: engines/magenta/generate.sh <bin dir> [<backend, default cpu>]
set -euo pipefail
dir=$1
backend=${2:-cpu}
[ "$(uname)" != Darwin ] || sha256sum() { shasum -a 256 "$@"; }
cli="$dir/audiocpp_cli"
[ ! -f "$cli.exe" ] || cli="$cli.exe"
model=build/models/magenta-rt3-base-q8_0.gguf
mkdir -p build/models
curl -sSfL --retry 3 -o "$model" \
  https://huggingface.co/audio-cpp/Magenta-RealTime-3-GGUF/resolve/fb49737d6362de908cd4528406252ca534791cd1/magenta-rt3-base-q8_0.gguf
echo "a2446c79d8dac9d6558a8decefbc7f442008caf31c05ee1a744de0980ae5a429  $model" | sha256sum -c -
run() {
  "$cli" --model "$model" --family magenta_realtime_3 --task gen --backend "$backend" --threads 4 \
    --text "warm acoustic guitar and a relaxed drum groove" --seed 1 --out-format pcm16 "$@"
}
# A 16-bit stereo WAV at 48 kHz: 192 kB a second, after a 44-byte header.
check() {
  local size
  size=$(wc -c < "$1")
  echo "$1: $size bytes"
  [ "$size" -gt "$2" ]
}
run --request-option duration_sec=2 --out build/music.wav
check build/music.wav 380000
# The encoder drops its first 40 ms frame, so the part is a little shorter than its track.
run --audio build/music.wav --request-option target_role=bass --out build/bass.wav
check build/bass.wav 370000
