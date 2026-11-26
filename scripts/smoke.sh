#!/usr/bin/env bash
# Starts a freshly built server with an API key and checks that it answers, that it refuses
# requests without the key and requests from web pages (an Origin header), and that it works
# with the key.
# Usage: scripts/smoke.sh sd <bin dir>
#        scripts/smoke.sh whisper <bin dir> <model file> <audio file>
set -euo pipefail
engine=$1
dir=$2
port=18080
url="http://127.0.0.1:$port"
key="smoke-$RANDOM$RANDOM$RANDOM"
log=$(mktemp)

exe() {
  if [ -f "$dir/$1.exe" ]; then echo "$dir/$1.exe"; else echo "$dir/$1"; fi
}

case $engine in
  sd)
    models=$(mktemp -d)
    "$(exe sd-server)" --listen-ip 127.0.0.1 --listen-port $port --api-key "$key" --model-dir "$models" >"$log" 2>&1 &
    ready=/
    api=/v1/models
    ;;
  whisper)
    "$(exe whisper-server)" --host 127.0.0.1 --port $port --api-key "$key" -m "$3" >"$log" 2>&1 &
    ready=/health
    api=/inference
    ;;
  *) echo "unknown engine: $engine" >&2; exit 1 ;;
esac
pid=$!
trap 'kill $pid 2>/dev/null || true; echo "--- server log"; tail -n 40 "$log"' EXIT

for _ in $(seq 1 120); do
  if [ "$(curl -s -o /dev/null -w '%{http_code}' "$url$ready" || true)" = 200 ]; then break; fi
  if ! kill -0 $pid 2>/dev/null; then echo "server exited" >&2; exit 1; fi
  sleep 0.5
done

expect() {
  local want=$1 what=$2
  shift 2
  local got
  got=$(curl -s -o /dev/null -w '%{http_code}' "$@" || true)
  if [ "$got" != "$want" ]; then
    echo "FAIL $what: expected $want, got $got" >&2
    exit 1
  fi
  echo "ok   $what: $got"
}

expect 200 "ready ($ready)" "$url$ready"
if [ "$engine" = sd ]; then
  expect 401 "no key" "$url$api"
  expect 401 "wrong key" -H "Authorization: Bearer wrong" "$url$api"
  expect 403 "web page origin" -H "Origin: https://example.com" -H "Authorization: Bearer $key" "$url$api"
  expect 200 "with key" -H "Authorization: Bearer $key" "$url$api"
else
  audio=$4
  expect 401 "no key" -F "file=@$audio" "$url$api"
  expect 401 "wrong key" -H "Authorization: Bearer wrong" -F "file=@$audio" "$url$api"
  expect 401 "load without key" -F "model=$3" "$url/load"
  expect 403 "web page origin" -H "Origin: https://example.com" -H "Authorization: Bearer $key" -F "file=@$audio" "$url$api"
  expect 200 "with X-Api-Key" -H "X-Api-Key: $key" -F "file=@$audio" -F response_format=json "$url$api"
  text=$(curl -s -H "Authorization: Bearer $key" -F "file=@$audio" -F response_format=json "$url$api")
  echo "     transcript: $text"
  echo "$text" | grep -qi "country" || { echo "FAIL transcript" >&2; exit 1; }
fi
echo "smoke test passed"
