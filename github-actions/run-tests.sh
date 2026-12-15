#!/usr/bin/env bash
# Installs the APKs and runs one shard of the suite with the AndroidX Test Orchestrator.
#
#   run-tests.sh <shard index> <number of shards>
#
# Expects apk/app.apk and apk/tests.apk in the repository (see the README for how to build them).
# Timestamps and raw instrumentation output are written to ./sortie/ ("output"),
# which the workflow uploads as an artifact.
set -euo pipefail
MAVEN=https://dl.google.com/android/maven2/androidx/test
PKG=de.dennisguse.opentracks.debug
RUNNER=$PKG.test/de.dennisguse.opentracks.TestRunner
mkdir -p sortie
echo "script_start=$(date +%s%3N)" >> sortie/temps.txt
curl -fsSLo orchestrator.apk $MAVEN/orchestrator/1.6.1/orchestrator-1.6.1.apk
curl -fsSLo services.apk $MAVEN/services/test-services/1.6.0/test-services-1.6.0.apk
adb install -r -t -g apk/app.apk
adb install -r -t -g apk/tests.apk
adb install -r --force-queryable orchestrator.apk
adb install -r --force-queryable services.apk
adb logcat -c || true
adb logcat -v epoch TestRunner:I '*:S' > sortie/logcat.txt &
echo "tests_start=$(date +%s%3N)" >> sortie/temps.txt
# Orchestrator, app data cleared before every test, no retries.
adb shell "CLASSPATH=\$(pm path androidx.test.services) app_process / androidx.test.services.shellexecutor.ShellMain \
  am instrument -r -w -e targetInstrumentation $RUNNER -e clearPackageData true \
  -e numShards $2 -e shardIndex $1 androidx.test.orchestrator/.AndroidTestOrchestrator" < /dev/null \
  | python3 -u -c 'import sys,time
for l in sys.stdin: print(f"{time.time():.3f} {l}", end="")' > sortie/instrument.txt
echo "tests_end=$(date +%s%3N)" >> sortie/temps.txt
# Record which runner hardware this job landed on.
nproc > sortie/machine.txt; free -m >> sortie/machine.txt; lscpu >> sortie/machine.txt
grep -E 'hw.cpu|hw.ram|hw.lcd|hw.device' ~/.android/avd/*.avd/config.ini >> sortie/machine.txt || true
# Succeeds when the suite ran to the end, even if some tests failed.
# Verdicts are read from sortie/instrument.txt.
grep -q "INSTRUMENTATION_CODE: -1" sortie/instrument.txt
