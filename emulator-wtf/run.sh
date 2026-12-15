#!/usr/bin/env bash
# Runs the suite on emulator.wtf with ew-cli.
#
#   EW_API_TOKEN=... ./run.sh <output dir> [shard target runtime]
#
#   ./run.sh out/ew-2m-1 2m    # 2-minute shard target, as in results/runs.csv (3 emulators were used)
#   ./run.sh out/ew-def-1      # default settings (1 emulator)
#
# Prerequisites: ew-cli installed as described in the emulator.wtf documentation,
# and an API token in EW_API_TOKEN. Video recording was left at ew-cli's default.
set -euo pipefail
: "${EW_API_TOKEN:?set EW_API_TOKEN}"
OUT=${1:?output directory}
TARGET=${2:-}
APP=${APP:-apk/app.apk}
TESTS=${TESTS:-apk/tests.apk}

args=(
  --app "$APP" --test "$TESTS"
  --device model=Pixel2,version=34
  --use-orchestrator --clear-package-data
  --no-test-cache
  --timeout 40m
  --outputs-dir "$OUT" --outputs summary,merged_results_xml,results_xml
)
if [ -n "$TARGET" ]; then
  args+=(--shard-target-runtime "$TARGET")
fi

ew-cli "${args[@]}"
