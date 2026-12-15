# Android CI emulator benchmark

The same 259 instrumentation tests, from the open-source app OpenTracks, run on five ways of running Android emulators in CI: Firebase Test Lab, emulator.wtf, Marathon Cloud, GitHub Actions with a self-managed emulator, and Phones in the Shell. All runs took place on December 11 and 12, 2026, before Firebase Test Lab shuts down on September 30, 2027. This repository holds the per-run results, the method, and the commands and workflows needed to repeat the measurements on four of the five.

**Who wrote this:** I am building one of the five services, Phones in the Shell. It is not open yet. Keep that in mind when you read the numbers below.

## Results

259-test suite, Android 14, app data cleared before every test, no retries.

| Service | Setup | Time per run | Cost per run | Per month (900 runs) |
| --- | --- | --- | --- | --- |
| Phones in the Shell (declared, see below) | 8 emulators | 2 min 44 s | ≈ $0.09 | ≈ $77 |
| Firebase Test Lab, today | 8 shards on 8 virtual devices | ≈ 3 min | ≈ $0.17 | ≈ $150 |
| emulator.wtf | 3 emulators, 2-minute shard target | ≈ 2 min 10 s | ≈ $0.20 | ≈ $180 |
| GitHub Actions, 8 jobs in parallel | 1 emulator per job, 8 fixed shards | ≈ 7 min | ≈ $0.28 | ≈ $250 |
| GitHub Actions, 1 job | 1 emulator | ≈ 13 min | ≈ $0.08 | ≈ $75 |
| Marathon Cloud | 10 devices, chosen by the service | 4 min 20 s | ≈ $0.42 | ≈ $375 |
| Google's replacement for Test Lab, from April 30, 2027 | the Test Lab runs above, at the announced rate | ≈ 3 min | ≈ $0.52 | ≈ $468 |

Costs are public list prices applied to the billable time of each run, without free quotas. "Per month" assumes 15 developers each launching 3 runs a day. The last row was not measured: it applies Google's announced rate, $0.06 a minute, to the Test Lab runs. Every run, including the slower settings I also tried, is in [`results/runs.csv`](results/runs.csv).

A ten-times heavier suite (2,590 tests) was run on two services only: Phones in the Shell took 3 min 25 s to 3 min 35 s (median 3 min 34 s) over 3 runs, and emulator.wtf took 2 min 28 s to 5 min 01 s (median 2 min 37 s) over 3 runs, with 26 emulators. Those rows are in the CSV with `suite_tests = 2590`.

## What the numbers show

- **emulator.wtf is the fastest:** about 2 min 10 s per run.
- **GitHub Actions on a single job costs about the same as Phones in the Shell** (≈ $75 against ≈ $77 a month), **but takes five times as long** (≈ 13 min against 2 min 44 s). Splitting it into 8 jobs halves the time and multiplies the cost by about 3.4, because every job repeats the whole setup.
- **Firebase Test Lab is as fast as Phones in the Shell today, for twice the price.** At the rate announced for April 30, 2027, the same runs would cost six times the Phones in the Shell price.
- **Marathon Cloud** was measured once, on 10 devices that it chose itself.

## What you can reproduce, and what you can't

Four services can be checked with this repository: Firebase Test Lab, emulator.wtf, Marathon Cloud and GitHub Actions. **The Phones in the Shell figures are declared, not reproducible:** nobody outside can run them until the service opens. Treat them as a claim from an interested party.

## Repeating the measurements

### 1. Build the APKs

You need JDK 21 and the Android SDK. Build OpenTracks v4.22.0 (commit `3c23a9f`):

```bash
git clone https://github.com/OpenTracksApp/OpenTracks.git
cd OpenTracks
git checkout 3c23a9f5400c7b5b914a221469d76cc019a18296
./gradlew assembleIrreproducibleDebug assembleIrreproducibleDebugAndroidTest
mkdir -p ../apk
cp build/outputs/apk/irreproducible/debug/*.apk ../apk/app.apk
cp build/outputs/apk/androidTest/irreproducible/debug/*.apk ../apk/tests.apk
```

All scripts below read `apk/app.apk` and `apk/tests.apk`. Set `APP` and `TESTS` to use other paths.

### 2. Run each service

| Service | You need | Command | Expected cost per run at list price |
| --- | --- | --- | --- |
| Firebase Test Lab | `gcloud`, a Google Cloud project with billing and the Cloud Testing and Tool Results APIs enabled, a Cloud Storage bucket | `PROJECT=... BUCKET=... firebase-test-lab/run.sh e2-1 8` | ≈ $0.17 (10 billable minutes), whether 1 device or 8. The Blaze plan includes 60 free virtual-device minutes a day. |
| emulator.wtf | `ew-cli` ([docs](https://docs.emulator.wtf)) and an API token | `EW_API_TOKEN=... emulator-wtf/run.sh out/ew-2m-1 2m` | $0.17 to $0.23 (5 to 7 billed minutes). New accounts get free hours. |
| Marathon Cloud | the `marathon-cloud` CLI ([docs](https://docs.marathonlabs.io/)) and an API key | `MARATHON_CLOUD_API_KEY=... marathon-cloud/run.sh out/marathon-1` | ≈ $0.42 (12 min 30 s billable). New accounts get free device hours. |
| GitHub Actions | a private repository, and the `gh` CLI or the Actions tab | see below | ≈ $0.08 for 1 job, ≈ $0.28 for 8 jobs, plus one warm-up run to fill the cache |

### 3. GitHub Actions

1. Create a **private** repository (the free runners of public repositories have 4 cores and 16 GB instead of 2 and 8, so they are not the machine priced above).
2. Copy into it `github-actions/run-tests.sh`, your `apk/` folder, and the two workflows of one variant into `.github/workflows/`.
3. Run the workflow once to fill the AVD cache, and leave that run out of your results.
4. Start the measured runs: `gh workflow run suite.yml` (1 job) or `gh workflow run suite-8.yml` (8 jobs).

The workflows and `run-tests.sh` are written for OpenTracks (package `de.dennisguse.opentracks.debug`); change `PKG` and `RUNNER` in `run-tests.sh` for another app. Each job uploads a `results-<shard>` artifact with timestamps and the raw `am instrument` output. The workflow passes as long as the suite runs to the end, even if some tests fail.

#### The two cache variants

- [`github-actions/cache-readme-recipe/`](github-actions/cache-readme-recipe/) uses the AVD cache recipe from the `reactivecircus/android-emulator-runner` README, unchanged. In our runs it saved nothing useful: after creating the AVD, the emulator is stopped before it can write its snapshot, and the log shows no save. All 18 jobs of that series cold-booted Android, and none reported an error.
- [`github-actions/cache-fixed/`](github-actions/cache-fixed/) adds `ANDROID_EMULATOR_WAIT_TIME_BEFORE_KILL: 120` so the snapshot is saved, and uses a new cache key. Android then boots in 12 to 14 s instead of 35 to 39 s.

The fix did not make the runs shorter overall: the tests themselves ran longer in three of the four fixed runs. Both series are in the CSV. The table above uses the fixed one.

## Limitations

- **Few repetitions:** 1 to 9 runs per setup, all within two days. A gap of a few tens of seconds between two services proves nothing.
- **A single run on Marathon Cloud.**
- **A different device on Test Lab:** the Pixel 2 virtual device is no longer offered there, so Test Lab ran on `MediumPhone.arm`, an ARM image with a taller screen. The other services ran a Pixel 2 profile or an x86_64 emulator.
- **Billable minutes are calculated, not read from an invoice:** from the test time Test Lab shows per device, and from job durations on GitHub, whose API reported 0 billable minutes.
- **Fixed shards on Test Lab and GitHub Actions:** both split the suite into 8 shards in advance, without looking at test durations. The busiest shard sets the end of the run. Duration-based sharding would probably help both.
- **Pre-built suite:** every service received the same pre-compiled APKs. A real team would also pay for the build.
- **Extra failures on GitHub Actions:** 5 of the 8 GitHub runs failed 1 to 4 tests that pass in the reference. I did not find the cause.

## Corrections welcome

If a setting here puts a service at a disadvantage, or if you get different numbers, please open an issue. I will look into it and update the results.

## License

MIT, for the code and configuration files. See [LICENSE](LICENSE).

---

Phones in the Shell: https://phonesintheshell.com/?utm_source=github&utm_medium=social&utm_campaign=banc (waitlist, not a live service yet)
