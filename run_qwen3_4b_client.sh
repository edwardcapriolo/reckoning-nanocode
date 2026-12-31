#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
JAR=$(sh "$SCRIPT_DIR/resolve_nanocode_jar.sh")

cd "$SCRIPT_DIR"
exec java -jar "$JAR" \
  --config config-qwen3-4b-jq4.json \
  "$@"
