#!/usr/bin/env bash
# Makes music the way Crealika Desktop Music does with ACE Music V1 Flash: two seconds from a style, then two
# seconds with lyrics. Downloads the Q4_0 model (4.9 GB) and checks it by SHA-256; Music uses the Q8_0 one, which
# needs 12.5 GB of memory on the CPU, too much for the runners.
# Usage: engines/ace-music/generate.sh <bin dir> [<backend, default cpu>]
set -euo pipefail
dir=$1
backend=${2:-cpu}
cli="$dir/audiocpp_cli"
[ ! -f "$cli.exe" ] || cli="$cli.exe"
model=build/models/ace-music-v1-flash-q4_0.gguf
mkdir -p build/models
curl -sSfL --retry 3 -o "$model" \
  https://huggingface.co/audio-cpp/ACE-Music-V1-Flash-GGUF/resolve/64e7b49ec800af688b0c7d7670d9274eb51fd8ec/ace-music-v1-flash-q4_0.gguf
echo "6c29a9a25f1f4f4d303f36437f0a7055d4ecffcedb7d6a8885d61370fb66b9b3  $model" | sha256sum -c -
run() {
  "$cli" --model "$model" --family ace_music --task gen --backend "$backend" --threads 4 \
    --text "warm acoustic guitar and a relaxed drum groove" --seed 1 --out-format pcm16 \
    --request-option duration_sec=2 "$@"
}
# A 16-bit stereo WAV at 48 kHz: 192 kB a second, after a 44-byte header.
check() {
  local size
  size=$(wc -c < "$1")
  echo "$1: $size bytes"
  [ "$size" -gt 380000 ]
}
run --out build/music.wav
check build/music.wav
run --request-option lyrics=$'[Verse]\nMorning light' --out build/song.wav
check build/song.wav
