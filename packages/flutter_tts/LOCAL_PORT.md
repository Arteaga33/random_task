# Private flutter_tts 4.2.5 Android build port

## Provenance and scope

This directory is a complete copy of the published `flutter_tts` **4.2.5**
package from `https://pub.dev/packages/flutter_tts/versions/4.2.5`
(upstream: https://github.com/dlutton/flutter_tts). The original MIT `LICENSE`,
README, changelog, tests, example, generated support files, and every platform
implementation are retained. This is not a new upstream release and must not be
published (`publish_to: none`). Native Kotlin, Swift/Objective-C, C++, and plugin
registrations are unchanged; speech remains enabled. The web boundary callback
has the explicit JavaScript-to-Dart conversions described below.

Local differences from the published package:

- `android/build.gradle`: remove explicit KGP application, KGP classpath and
  explicit Kotlin stdlib version; use `kotlin.compilerOptions` with JVM 11,
  matching the existing Java 11 target. Flutter/AGP provides Kotlin and stdlib.
- `pubspec.yaml`: mark private; require Dart 3.12 / Flutter 3.44 or newer per
  Flutter's plugin migration guide. The host needs Flutter **3.47+** to enable
  built-in Kotlin and AGP 9+; this application's AGP is 9.3.1.
- `lib/flutter_tts_web.dart`: convert the boundary event index/name through
  `JSNumber.toDartInt` / `JSString.toDart` and read the typed utterance text getter
  rather than casting JavaScript values directly to Dart primitives. A real
  Chrome test verifies the resulting word-progress event.
- `analysis_options.yaml`: exclude only `example/**`, the standalone upstream
  example app with its own package resolution. Runtime `lib/**` stays included
  in strict analysis; no library or Flutter/Gradle warning is suppressed.
- This document records the port and its replacement procedure.

The host sets `android.builtInKotlin=true`, retains `android.newDsl=false`
(Flutter's separate legacy-DSL requirement), and removes the unused KGP plugin
version declaration. `android.enableJetifier=false` avoids unnecessary Flutter
engine jar rewriting: the resolved Android runtime dependency graph uses
AndroidX, not `com.android.support`. With Jetifier enabled, the first migrated
build failed in `JetifyTransform` with `Java heap space` at the existing 1536 MB
Gradle heap limit; disabling this unnecessary transform fixed that build without
raising memory limits.

## Verification / regression gate

Run from the application root using the installed Flutter SDK:

```sh
flutter build apk --debug 2>&1 | tee build/tts-build.log
# Check the build exit status as well as the warning gate (pipefail on bash).
! grep -F 'plugins that apply Kotlin Gradle Plugin (KGP)' build/tts-build.log
flutter analyze --fatal-infos
flutter test
flutter test --platform chrome test/web/tts_boundary_test.dart
```

The baseline build succeeded but printed the KGP warning naming `flutter_tts`.
The migrated build succeeds without that warning. A compiled APK is not proof
of audible output: on-device speech/engine availability and emulator launch are
separate runtime checks. No emulator or SDK configuration is changed here.

## Replace with upstream when available

1. Inspect an actual published upstream release's Android Gradle file and
   changelog for built-in Kotlin support; do not assume a version exists.
2. Replace the root `flutter_tts` path dependency with that released version and
   run `flutter pub get`, updating the lockfile.
3. Keep built-in Kotlin enabled, build the debug APK, and confirm the KGP warning
   is absent. Run strict analysis and tests, then verify speech on a device.
4. Verify Android, iOS, macOS, Windows, and web registrations are still supplied
   by the replacement before deleting this directory. Other platforms' sources
   are preserved here but have not been built on this Linux host.

Official migration references:

- https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers
- https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-plugin-authors
