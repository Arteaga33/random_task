# Run Random Task Picker on your emulator

## In VS Code

1. Open this project folder (`random_task`), not just a Dart file.
2. Start the existing **Pixel 9 Pro** AVD from Android Studio Device Manager.
   Wait for Android to finish booting; a cold boot with software graphics is slower.
3. In VS Code's Run and Debug panel, select
   **Random Task Picker - Android emulator** and press **F5**.
4. The project launch configuration targets `lib/main.dart` on `emulator-5554`.
   It is a normal attached debug session: hot reload/restart are available.

If another emulator already occupies port 5554, select the desired device and
update `deviceId` in `.vscode/launch.json`, or stop the other emulator first.
Do not start duplicate instances of the same AVD.

## In a terminal

From this project directory:

```sh
flutter pub get
flutter devices
flutter run -d emulator-5554
```

Do not add `--no-resident` when you want an attached debugger. In the Flutter
terminal, `r` hot-reloads, `R` hot-restarts, `d` detaches while leaving the app
running, and `q` stops the application.

## What fixed the native exit

A controlled launch with the old `hw.gpu.mode=auto` configuration reproduced a
native emulator exit with **SIGILL (exit -4)**. The same worker's OOM-kill counter
was zero. Increasing guest RAM is not a remedy for that observed illegal
instruction failure.

The working AVD renderer is now explicitly:

```ini
hw.gpu.enabled=yes
hw.gpu.mode=swiftshader
```

This bypasses the automatic Lavapipe/SwANGLE selection observed in the failing
launch. The exact failing native instruction was not symbolicated, so the
underlying driver/emulator defect is not claimed to be fully identified.

The only deliberately changed saved AVD property is `hw.gpu.mode` in:
`~/.android/avd/Pixel_9_Pro.avd/config.ini`.
The pre-change file is backed up beside it as
`config.ini.before-renderer-fix-20261218T173705`.
No AVD data was wiped, no system image was replaced, and no RAM increase was
used as the repair. The emulator itself writes its effective RAM back into the
profile; the tested full-resolution launch reports 4096 MB and 1280x2856.

Leave the explicit SwiftShader setting in place rather than switching back to
Auto. Software graphics trades speed for compatibility. App startup frame-skip
messages are not themselves fatal errors, and debug-mode software rendering is
not a production performance benchmark.

## Warning and dependency cleanup

- The speech feature remains. Its private port under `packages/flutter_tts`
  uses AGP's built-in Kotlin instead of applying the old Kotlin Gradle Plugin.
  The Android build/run no longer emits the `flutter_tts` KGP migration warning.
- Jetifier is disabled because the resolved Android runtime graph is AndroidX;
  unnecessary engine-JAR rewriting had exhausted the Gradle heap during migration.
- The unused `cupertino_icons` dependency was removed. Required Flutter,
  MaterialUI, Provider, date formatting, duration picker, speech, and legacy HTTP
  imports remain. Removing every import would make the app uncompilable.
- Runtime speech library sources remain included in strict analysis. Three web
  JS-cast warnings were fixed with explicit JS-to-Dart conversions, not ignored.
  Only the upstream speech package's separate example app is excluded from its
  package analysis; it has independent package resolution.
- `web/index.html` now uses the SDK's `flutter_bootstrap.js` loader instead of the
  deprecated hand-written Flutter service-worker bootstrap. This does not retain
  the old custom offline caching behavior. No web deployment was performed.

The app-owned `lib/` directory still contains only this application's code and
its documentation. Third-party compatibility ports are outside it in `packages/`,
with upstream licenses and local-change notes. See `lib/README.md` for the code map.

## Verification performed

- The explicit-renderer run survived about 11 minutes of observation and real
  Android UI checks, then exited normally when deliberately stopped for the next
  cold-boot test.
- Android UI checks: empty-state guard; create; drag duration from 0 to 15 minutes;
  save; edit; random selection; speech-button invocation; delete; empty state.
  These checks used synthetic local data, not Firebase.
- A second cold launch uses the saved AVD configuration without any `-gpu`
  override. Its effective renderer is SwiftShader. A normal attached
  `flutter run -d emulator-5554` session has successfully hot-reloaded and
  hot-restarted without the previous disconnect.
- Strict analysis and the existing 16 unit/widget tests pass. The added real
  Chrome test verifies speech boundary-event conversion and progress values.
- Android debug and release web builds succeed. The speech KGP and old web
  service-worker deprecation warnings are absent from the repaired builds.
- Audible output quality was not assessed. Other operating systems' speech
  implementations were preserved but not built or tested on this Linux host.

Tasks are still local/in-memory and disappear after app restart. Prototype
settings/filter features and the disabled legacy backend were not implemented as
part of the emulator repair. No Firebase data/rules, Git commits, pushes, or PRs
were changed/published for this task. Work is on `fix/emulator-launch-stability`.
