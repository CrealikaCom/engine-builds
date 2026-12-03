#!/usr/bin/env bash
# Generates a short track the way Crealika Desktop Music does: ace-lm plans it, ace-synth renders
# it to MP3. Downloads ACE-Step 1.5 Turbo (3.3 GB) and checks it by SHA-256.
# Usage: engines/ace-step/generate.sh <bin dir> [<device, e.g. CPU>]
set -euo pipefail
dir=$1
device=${2:-}
command -v sha256sum >/dev/null || sha256sum() { shasum -a 256 "$@"; }
source=https://huggingface.co/Serveurperso/ACE-Step-1.5-GGUF/resolve/666ac70204440867d8c01ba4b119cc79c95b370a
mkdir -p build/models
while read -r sha name; do
  curl -sSfL --retry 3 -o "build/models/$name" "$source/$name"
  echo "$sha  build/models/$name" | sha256sum -c -
done <<'FILES'
972f23255e46adfe744a0eb9a0039f3c63988f65753b0968d776e8b27168c321 Qwen3-Embedding-0.6B-Q8_0.gguf
bdaf9e292d4470f31c19cafeaca1b74936a114667e3a85e5d33b65247e9908ec acestep-5Hz-lm-0.6B-Q8_0.gguf
0599862ac5d15cd308e1d2e368373aea6c02e25ebd1737ad4a4562a0901b0ef8 vae-BF16.gguf
55b4d8514850f3d0f82536f37e99673aaf48df802b5ae5b153eea32a2e2daa5e acestep-v15-turbo-Q4_K_M.gguf
FILES
lm=acestep-5Hz-lm-0.6B-Q8_0.gguf
dit=acestep-v15-turbo-Q4_K_M.gguf
jq -n --arg lm "$lm" '{caption: "calm jazz piano, warm bass", lyrics: "[Instrumental]", duration: 15, seed: 1,
  lm_model: $lm, use_cot_caption: true}' > build/request.json
"$dir/ace-lm" --models build/models --request build/request.json ${device:+--device "$device"}
jq --arg lm "$lm" --arg dit "$dit" '. + {lm_model: $lm, synth_model: $dit, duration: 15, seed: 1,
  synth_batch_size: 1, output_format: "mp3"}' build/request0.json > build/track.json
"$dir/ace-synth" --models build/models --request build/track.json ${device:+--device "$device"}
size=$(wc -c < build/track0.mp3)
echo "track0.mp3: $size bytes"
# 15 seconds at 128 kbit/s is about 240 kB.
[ "$size" -gt 150000 ]

# Loops are joined in WAV and encoded with mp3-codec.
"$dir/mp3-codec" -i build/track0.mp3 -o build/track.wav
"$dir/mp3-codec" -i build/track.wav -o build/loop.mp3 -b 192
size=$(wc -c < build/loop.mp3)
echo "loop.mp3: $size bytes"
[ "$size" -gt 300000 ]
