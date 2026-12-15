#!/usr/bin/env bash
# Runs the suite on Firebase Test Lab virtual devices.
#
#   PROJECT=my-gcp-project BUCKET=my-results-bucket ./run.sh <run name> [shards]
#
#   ./run.sh e1-1        # 1 virtual device, no sharding   (series E1 in results/runs.csv)
#   ./run.sh e2-1 8      # 8 uniform shards on 8 devices   (series E2)
#
# Prerequisites: gcloud (we used 507.0.0) logged in, a Google Cloud project with
# billing and the Cloud Testing and Cloud Tool Results APIs enabled, and a Cloud Storage bucket for results:
#   gcloud storage buckets create "gs://$BUCKET" --project "$PROJECT"
# The beta command is needed for --num-uniform-shards.
set -euo pipefail
: "${PROJECT:?set PROJECT to your Google Cloud project id}"
: "${BUCKET:?set BUCKET to a Cloud Storage bucket name for results}"
NAME=${1:?run name, e.g. e2-1}
SHARDS=${2:-1}
APP=${APP:-apk/app.apk}
TESTS=${TESTS:-apk/tests.apk}

args=(
  --project "$PROJECT"
  --type instrumentation
  --app "$APP" --test "$TESTS"
  # The Pixel 2 virtual device is no longer offered; MediumPhone.arm is an ARM image.
  --device model=MediumPhone.arm,version=34,locale=en,orientation=portrait
  --use-orchestrator
  --environment-variables clearPackageData=true
  --num-flaky-test-attempts 0
  --no-record-video --no-performance-metrics --no-auto-google-login
  --timeout 60m
  --results-bucket "$BUCKET" --results-dir "$NAME"
)
if [ "$SHARDS" -gt 1 ]; then
  args+=(--num-uniform-shards "$SHARDS")
fi

gcloud beta firebase test android run "${args[@]}"
# JUnit XML results: gcloud storage cp -r "gs://$BUCKET/$NAME/*" "out/$NAME/"
