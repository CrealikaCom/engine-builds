#!/usr/bin/env bash
# Generates a short song the way Crealika Desktop Music does: one yue-synth run from a request to
# an MP3. Downloads YuE2 (4.3 GB) and checks it by SHA-256.
# Usage: engines/yue2/generate.sh <bin dir> [<device, e.g. CPU>]
set -euo pipefail
dir=$1
device=${2:-}
[ "$(uname)" != Darwin ] || sha256sum() { shasum -a 256 "$@"; }
source=https://huggingface.co/Serveurperso/YuE2-GGUF/resolve/e630f2b8f6aedf8254c3186438633c1b5eeaf80a
mkdir -p build/models
while read -r sha name; do
  curl -sSfL --retry 3 -o "build/models/$name" "$source/$name"
  echo "$sha  build/models/$name" | sha256sum -c -
done <<'FILES'
41121ce97786d7795a325bcf123ca196956c03bb252c9e75384cfc1f2fc19e6b YuE2-3B-Q8_0.gguf
93e49dfb1970e89ad64cacb17cf13b5d05f6bb30ef7ed3adae3050bcb728638a YuE2-Vae-F32.gguf
FILES
# Few steps and no written score: the runner has no GPU.
jq -n '{style: "pop, female vocal, piano", lyrics: "[verse]\nMorning light is on the water\nAll the boats are coming home",
  cot: "off", duration: 10, lm_seed: 1, seed: 1, steps: 4, output_format: "mp3", mp3_bitrate: 192}' > build/request.json
"$dir/yue-synth" --model build/models/YuE2-3B-Q8_0.gguf --vae build/models/YuE2-Vae-F32.gguf \
  --request build/request.json --out build/song.mp3 --max-seq 4096 ${device:+--device "$device"}
size=$(wc -c < build/song.mp3)
echo "song.mp3: $size bytes"
# 10 seconds at 192 kbit/s is 240 kB; the song may end earlier.
[ "$size" -gt 100000 ]
