# 06 A reusable drag test for the Simulator

**Goal:** one command that builds the app, drags the head with real touches and saves screenshots, so no checker has to rebuild this. Later modules add their own drags to it.
**May touch:** only a new folder `work/ui-tests/`. Nothing in `My App.swiftpm`, the specs or `CLAUDE.md`.
**Start from:** the round 2 checker's project, described in `work/reports/04-round2.md` (scratch folder `/var/folders/3s/rk7phf_n2zzf_4lcvtsfc4f00000gn/T/chk04r2.kREnsS4ChG`, if it still exists), and the commands in `work/reports/T-14.md`.

1. A small Xcode UI test project that drives the installed playground app by its bundle id. It contains no app code, so it is not an Xcode app project for Blyndfold (D-177).
2. Tests: drag down, up, left and right in Turn; left and right in Lean; the largest diagonal; a quick flick; a tap; a second drag during the spring back; Control Centre mid-drag. Each saves a screenshot while held and about 2 s after release.
3. `run.sh`: takes an app folder (default: `My App.swiftpm`), a simulator name and an output folder. Builds the app, installs it, runs the tests, exports the screenshots, prints one line per test, exits non-zero on a failure, shuts down only its own simulator. Derived data goes in a temporary folder.
4. `README.md`: how to run it and how to add a drag, in under 20 lines.

**Done when:** `run.sh` passes twice in a row from a shut-down simulator, and `git status` shows nothing new outside `work/ui-tests/`.
