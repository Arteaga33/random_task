# Running the recovered Random Task Picker

## Current emulator launch and warning fix

See [RUN_ANDROID.md](RUN_ANDROID.md) for the latest verified owner launch steps.
The existing Pixel 9 Pro AVD now saves an explicit SwiftShader renderer; no AVD
data was wiped. Controlled reproduction captured a native SIGILL with Auto,
while the explicit renderer survived real UI checks and a second saved-profile
cold launch with normal attached Flutter debugging, hot reload, and hot restart.
The speech package now uses built-in Kotlin through a private, licensed local
port; its KGP warning is resolved. Web JS-cast and old service-worker bootstrap
warnings are repaired. This section supersedes older failure/limitation notes
below. Required app imports remain; the unused Cupertino icons dependency was
removed. No Firebase backend operations were enabled.

## Latest diagnostics and documentation repair

This section supersedes the historical analysis/test counts below. On the
current `feature/task-ui-refresh` checkout, the photographed 23 diagnostics were
reproduced and repaired rather than suppressed:

- Restored the duration-picker dependency and migrated app/test Material imports
  to the official `material_ui` package recommended by the installed SDK.
- The hosted duration picker still used legacy Material types. A private,
  repository-local port in `packages/duration_picker` retains all six upstream
  Dart files and the MIT license; only three Material imports were changed.
  No pub-cache/SDK edits or deprecated compatibility bridge are required.
- Applied the super-parameter, child-order, and string-interpolation lint fixes.
  Existing newer dependency constraints and the zero-viewport layout fix remain.
- Documented all 11 root `lib/` Dart files with library/API/lifecycle notes and
  added [the app code guide](lib/README.md). That guide explicitly distinguishes
  implemented local demo behavior from unfinished settings, speech lifecycle,
  and remote-backend functionality.
- Strict `flutter analyze` reports **No issues found**, without `--no-fatal-infos`
  and without adding analyzer exclusions or ignore directives.
- **16 unit/widget tests pass**, including the startup layout test and a new
  duration-picker migration regression covering a saved duration change.
- The migrated debug APK builds successfully. `flutter run --no-resident`
  reported installation/startup on `emulator-5554`, but the emulator disappeared
  from ADB before the subsequent UI readback. A new live interaction pass is
  therefore NOT claimed; no matching recent kernel crash/OOM event was found.
  The existing `flutter_tts` Kotlin Gradle Plugin future-compatibility warning is
  a separate dependency warning, not a Dart diagnostic or failed build.

No Firebase calls/rule changes, live-data edits, commits, pushes, or PRs were
performed for this repair. Existing work was preserved in place on the current
feature branch rather than stashed, reset, or moved to another branch.

## Safe demonstration mode

The normal `Tasks()` provider is now **local-only by default**. Create, edit,
refresh, delete, and random selection operate on in-memory tasks. Closing or
restarting the application discards those tasks. No sample data is hardcoded.

The original remote Firebase implementation remains in `Tasks(localOnly: false)`
for reference, but the UI never enables it. Its authentication, permissions,
response handling, and availability have NOT been validated. Do not enable it
against a live project as a shortcut; use a separate Firebase emulator migration
and security review first. No Firebase rules or live database data were changed.

## Run and verify

From this project directory, using the configured Flutter SDK:

```sh
flutter pub get
flutter test --reporter expanded
flutter analyze
flutter run -d emulator-5554
```

The last verified run used `--no-resident` to detach after installation; the app
continues to run on the emulator, but hot reload is not attached. The debug APK is
`build/app/outputs/flutter-apk/app-debug.apk`.

## Android toolchain repair

- Replaced legacy imperative Flutter Gradle loading with the plugin DSL.
- Matched the already-working local Flutter sample: Gradle 9.5.0, Android Gradle
  Plugin 9.3.1, Kotlin plugin 2.4.20, JVM compilation target 17. The installed
  Android Studio JDK is Java 25; Gradle 6.7 could not execute under that JDK.
- Added the Android namespace and removed the obsolete manifest package field.
- Retained the original application ID: `com.example.random_task`.
- Updated the Dart constraint for the migrated code and upgraded the two blocking
  plugins: `duration_picker` 2.0.0 and `flutter_tts` 4.2.5. The duration picker now
  uses its v2 minute-unit API rather than the removed `snapToMins` argument.
- Left unrelated dependency upgrades alone. Android release signing is still
  demo/debug signing, not a production release setup.

## Application repairs

- Fetch once outside build; await loading, show failure/retry, guard empty random
  selection, and use a local dice icon rather than a network image.
- Validate before saving, save current fields before update, await writes, disable
  duplicate saves, keep failed forms open, and pop only after successful saves.
- Preserve existing due dates and durations; cancellation no longer advances to
  another picker or destroys the existing date.
- Replace removed `ThemeData.errorColor`; provide contrasting backgrounds for the
  original white toolbar/action labels under current Material defaults.
- Let `ChangeNotifierProvider(create: ...)` own and dispose the task provider.

## Emulator launch troubleshooting

The existing `Pixel_9_Pro` AVD appeared as `emulator-5554` (Android 17 / API 37).
One launch exited with SIGILL. A later software-rendering launch was explicitly
killed by the kernel for exceeding its Hermes worker memory cgroup; that second
failure was not a Dart exception or evidence of global host RAM exhaustion.

The working, lower-resource launch used temporary CLI overrides (no AVD wipe or
saved host AVD configuration edits):

```sh
DISPLAY=:0 XAUTHORITY="$HOME/.Xauthority" \
  "$HOME/Android/Sdk/emulator/emulator" \
  -avd Pixel_9_Pro -port 5554 -no-snapshot -no-boot-anim \
  -gpu swiftshader -memory 1536 -cores 2 -skin 720x1600
```

Those display/authentication values were discovered from the live desktop
session; do not assume another machine uses the same values. A missing DISPLAY
can produce misleading Qt/xcb startup diagnostics even when Qt is installed.

For readable UI at the smaller framebuffer, the running Android guest's density
was changed from its physical 480 dpi to a **240 dpi override**:

```sh
"$HOME/Android/Sdk/platform-tools/adb" -s emulator-5554 shell wm density 240
```

Unlike the CLI launch flags, that guest override can persist. To restore Android's
normal density (especially when returning to the original full-size AVD launch):

```sh
"$HOME/Android/Sdk/platform-tools/adb" -s emulator-5554 shell wm density reset
```

Software graphics is a compatibility workaround, not a performance benchmark.
The exact cause of the earlier SIGILL has not been isolated to a specific driver.

## Debugger disconnect recovery

The debugger disconnect was reproduced with a normal `flutter run`: the entire
emulator disappeared from `adb devices` after the Dart VM service connected.
That is different from a Dart exception. No host OOM or crash signal was
identified for the first reproduction, so its exact native failure is not proven.
A subsequent full-resolution SwiftShader run was killed with SIGKILL: kernel
logs explicitly identify `CONSTRAINT_MEMCG` in the emulator's Hermes worker
scope. Software graphics alone was therefore not sufficient for this worker.

The local `Pixel_9_Pro` AVD now saves `hw.gpu.mode=swiftshader`,
`fastboot.forceColdBoot=yes`, and `fastboot.forceFastBoot=no` in
`~/.android/avd/Pixel_9_Pro.avd/config.ini`. These are workstation settings,
not APK or repository settings. The original file is backed up beside it as
`config.ini.before-debug-disconnect-fix`. No device data was wiped. Software
graphics trades performance for compatibility; cold boots take longer.
The saved resource settings are also reduced to 1536 MB guest RAM, two CPU
cores, a 720x1600 display at 240 dpi, and no decorative device frame. The default
AVD launch (without CLI resource overrides) reports that size and density.

A separate real-device startup assertion was also found:
`BoxConstraints has a negative minimum height`. Before window metrics arrive,
subtracting the toolbar from a zero-height viewport produced negative list
constraints. `TasksOverview` now clamps the calculated height to zero until
metrics arrive. `test/tasks_overview_layout_test.dart` reproduces the assertion
before the fix and covers zero, undersized, and normal viewport heights.

For editor debugging, select the running emulator and launch `lib/main.dart`
normally with F5. The `flutter_tts` KGP warning remains a future compatibility
warning, not a build failure. No plugin upgrade or rendering change inside the
application was needed for the emulator recovery.

The disconnect repair is on `fix/emulator-debug-disconnect`; existing local work
was carried forward without staging, committing, or discarding it. The full
suite now passes 15 tests. Analysis with `--no-fatal-infos` passes with ten
Material import deprecation infos (including the new test), no errors/warnings.

## Earlier verification and remaining scope

- 14 automated unit/widget tests pass. Includes the real app launch, provider
  CRUD/refresh with HTTP creation forbidden, empty random guard, form validation,
  create/edit, preserved fields, save error/retry, pending-save controls,
  load error/retry, random navigation/delete, picker cancellation, and contrast.
- `flutter analyze --no-fatal-infos` exits successfully: zero errors/warnings;
  nine existing Material import deprecation infos remain. Strict analysis without
  that flag still reports those infos; they were not suppressed in source.
- Debug APK built and installed, and the app was exercised on emulator-5554.
- Device UI checks: create a synthetic task, edit its title, select it with the
  random button, delete it, and observe empty state plus disabled random button.
- Voice audio has not been audibly verified. The latest speech plugin still
  emits a future-compatibility warning about its Kotlin Gradle Plugin usage.
- No release, iOS/web/Linux build, backend migration, rule deployment, commit,
  push, or PR was performed for this task.

Earlier recovery changes were on `fix/run-random-task-emulator`. The pre-existing `.gitignore`
change and Tom identification header were preserved.
