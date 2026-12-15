# Method

All runs took place on December 11 and 12, 2026. Every row of [`results/runs.csv`](results/runs.csv) is one run.

## The app and the suite

- **App:** [OpenTracks](https://github.com/OpenTracksApp/OpenTracks) v4.22.0, commit `3c23a9f5400c7b5b914a221469d76cc019a18296`.
- **Suite:** its 259 instrumentation tests, compiled once. The same two APK files were sent to every service.
- **Heavy suite:** for two services we also ran a suite ten times larger (2,590 tests: the same 259 tests, ten times each). Those rows have `suite_tests = 2590`.

### Building the APKs

With JDK 21 and the Android SDK installed:

```bash
git clone https://github.com/OpenTracksApp/OpenTracks.git
cd OpenTracks
git checkout 3c23a9f5400c7b5b914a221469d76cc019a18296
./gradlew assembleIrreproducibleDebug assembleIrreproducibleDebugAndroidTest
mkdir -p ../apk
cp build/outputs/apk/irreproducible/debug/*.apk ../apk/app.apk
cp build/outputs/apk/androidTest/irreproducible/debug/*.apk ../apk/tests.apk
```

The scripts in this repository expect `apk/app.apk` and `apk/tests.apk`.

## Common settings

- Android 14 (API 34).
- AndroidX Test Orchestrator, with app data cleared before every test.
- No retries of failed tests and no result caching.
- A Pixel 2 device profile wherever the service offers one (see the Test Lab exception below).

## Per service

| Service | Device | Parallelism | Settings |
| --- | --- | --- | --- |
| Phones in the Shell | emulator, Android 14 | 8 emulators (259 tests); chosen by the service (2,590 tests) | common settings above; not reproducible until the service opens |
| Firebase Test Lab | `MediumPhone.arm`, Android 14 | 1 device, or 8 uniform shards | gcloud 507.0.0, `beta` command for sharding; video and performance metrics off. See [`firebase-test-lab/run.sh`](firebase-test-lab/run.sh) |
| emulator.wtf | `Pixel2`, Android 14 | 1 emulator (defaults), 3 emulators (2-minute shard target, 259 tests), 26 emulators (same target, 2,590 tests) | `--use-orchestrator --clear-package-data --no-test-cache`. See [`emulator-wtf/run.sh`](emulator-wtf/run.sh) |
| Marathon Cloud | phone, Android 14, `google_apis`, x86_64 | 10 devices, chosen by the service | `--isolated true --no-retries`, CLI v1.0.72. See [`marathon-cloud/run.sh`](marathon-cloud/run.sh) |
| GitHub Actions | `ubuntu-latest` (Ubuntu 26.04, 2 cores, 8 GB, private repository), emulator 37.3.10, profile `pixel_2`, `google_apis` x86_64 | 1 job, or 8 jobs with 8 fixed shards | `reactivecircus/android-emulator-runner@v2` (commit a421e43), orchestrator 1.6.1, test-services 1.6.0. See [`github-actions/`](github-actions/) |

## What each column means

| Column | Meaning |
| --- | --- |
| `total_duration_s` | From requesting the run to the moment all results were available. See "Where the clock starts and stops" below. |
| `time_to_first_test_s` | From the request to the start of the first real test (median across devices for Test Lab and GitHub Actions). |
| `billable_minutes` | Billable time as each service counts it, in minutes. For Phones in the Shell, the test time that would be billed. |
| `public_rate` | Public list price used for the cost. |
| `cost_usd` | `billable_minutes` at the public rate. |
| `cost_usd_from_2027_04_30` | Firebase Test Lab only: the same runs at the rate Google announced for its replacement from April 30, 2027. |
| `passed` | Tests that passed. |
| `matches_reference` | Tests whose verdict matches our reference run. |

### Why `passed` is 250, not 259

The app's own suite is not all green: the reference run has 8 failing tests and 1 ignored test, and these fail on every service, with the exception below. A run that behaves exactly like the reference shows `passed = 250` and `matches_reference = 259/259`. `EspressoDeleteTrackTest` fails in the reference but passed on emulator.wtf, on Marathon Cloud and in two Test Lab runs: those runs count it as a mismatch.

### Where the clock starts and stops

The start and the end of a run are not observable in exactly the same way on every service:

- **Firebase Test Lab:** starts when the `gcloud` command is launched, APK upload included (22 to 24 s); ends when the last test step is reported complete.
- **GitHub Actions:** starts at `gh workflow run`; ends when the last job finishes.
- **emulator.wtf:** starts when `ew-cli` is launched; ends when the command returns.
- **Marathon Cloud:** starts when the CLI submits the run; ends when the last test finishes. The CLI itself returned after 10 min 20 s, because it then downloads the full report.
- **Phones in the Shell:** starts at the request, with the APKs already on the service; ends at the last result.

## Billing rules and public prices

| Service | Rate | Rule used | Source |
| --- | --- | --- | --- |
| Firebase Test Lab | $1 per virtual device hour | test time only, each device rounded up to the minute | [Firebase pricing](https://firebase.google.com/docs/test-lab/usage-quotas-pricing) |
| Google's replacement, from April 30, 2027 | $0.06 per minute | per second, with a one-minute minimum per device | [Developer Device Platform pricing](https://cloud.google.com/products/developer-device-platform#pricing) |
| GitHub Actions | $0.006 per minute (standard Linux runner, private repository, checked on December 11, 2026) | each job rounded up to the minute | [GitHub runner pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing) |
| emulator.wtf | $2 per emulator hour | minutes as shown by the service | [emulator.wtf pricing](https://emulator.wtf/pricing) |
| Marathon Cloud | $2 per device hour (Android) | billable time as shown by the service | [Marathon Cloud pricing](https://marathonlabs.io/pricing) |
| Phones in the Shell | $0.60 per emulator hour | test time only, per second | not open yet |

Free quotas and trials are ignored: every cost is what the run would cost at the list price. Test Lab rounding is applied to each device; Google's page does not say how it applies to a sharded run. Firebase Test Lab shuts down on [September 30, 2027](https://firebase.google.com/docs/test-lab/migrate-faq).

## Monthly figures in the README

"Per month" assumes a team of 15 developers each launching 3 runs a day, which gives 900 runs a month, and ignores free quotas.
