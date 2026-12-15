#!/usr/bin/env bash
# Runs the suite on Marathon Cloud with its CLI (we used marathon-cloud v1.0.72).
#
#   MARATHON_CLOUD_API_KEY=... ./run.sh <output dir>
#
# Marathon Cloud chooses the number of devices itself (10 in our run).
set -euo pipefail
: "${MARATHON_CLOUD_API_KEY:?set MARATHON_CLOUD_API_KEY}"
OUT=${1:?output directory}
APP=${APP:-apk/app.apk}
TESTS=${TESTS:-apk/tests.apk}

marathon-cloud run android \
  -a "$APP" -t "$TESTS" \
  --os-version 14 --system-image google_apis --arch amd64 --device phone \
  --isolated true \
  --no-retries \
  --ignore-test-failures true \
  --no-progress-bars \
  -o "$OUT" --result-file "$OUT/result.json"
