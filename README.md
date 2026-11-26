# Tick Tack Toe

Tick Tack Toe is an offline Flutter game for Android and iOS. Play as X against Easy (random), Medium (tactical), or Hard (Minimax). The app saves every accepted move locally. On reopening, choose **Continue game** to resume. Confirming Restart or New game archives an unfinished session as **Abandoned** in History.

## Setup and run

- Flutter 3.44.8 with Dart 3.12.2 was used for development and verification.
- For Android, install Android Studio or the SDK command-line tools and accept the SDK licenses. The Windows build uses SDK platform and build-tools 36.0.0 and Android Studio’s OpenJDK 21.0.10. Use Git Bash on Windows to run the build script.
- For iOS, use macOS with Xcode, its command-line tools, and an installed iOS simulator runtime. Complete Xcode’s first-launch setup before building.
- For device tests, connect and unlock an Android phone with USB debugging enabled, or start an iOS simulator on macOS.

```sh
flutter doctor -v
flutter pub get
dart run build_runner build
flutter devices
flutter run -d <device-id>
```

Initial builds need access to pub.dev, Google Maven, and the SQLite native binaries on GitHub Releases. Installed builds play and save locally without a network connection.

## Build

| Platform | Command | Output |
| --- | --- | --- |
| Android | `bash scripts/build_android.sh` | `build/app/outputs/flutter-apk/app-release.apk` |
| iOS simulator | `bash scripts/build_ios.sh` | Expected at `build/ios/iphonesimulator/Runner.app` |

Both scripts resolve dependencies and regenerate the checked-in Drift source. The Android APK is a release build signed with the template’s local debug key. The iOS script checks for macOS and Xcode before building a debug simulator app without production signing.

## Tests

```sh
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test integration_test/game_flow_test.dart -d <device-id>
```

The integration tests drive the real app and repository against isolated SQLite files. They inject a deterministic Easy opponent to verify the exact board, result, and history entries. Unit tests exercise the production strategies, including every legal human continuation against Hard.

To check restoration on a device, start with a fresh installation and cold-start it in airplane mode. Start a game and wait for O’s reply. Terminate the app at the OS level, reopen it, and verify that Home offers Continue with the saved difficulty and board. Check that History stays empty until you confirm Restart, after which it shows one Abandoned entry. Use `adb shell am force-stop com.example.ticktacktoe` on Android, or `xcrun simctl terminate booted com.example.ticktacktoe` on a booted iOS simulator for the termination check.

## Architecture

- Views render immutable state and forward intents to `GameBloc` or `HistoryCubit`. `get_it` wires the dependencies in one place. One `GameBloc` lives above the router, and each History route owns its subscription.
- The pure Dart `GameEngine` validates moves and calculates outcomes. `OpponentFactory` selects the strategy by the session’s persisted difficulty. The strategy proposes a cell and the engine applies it.
- `GameBloc` handles all gameplay events in one `droppable()` bucket, so rapid taps and overlapping replacements cannot queue stale mutations. Each move is saved before the Bloc exposes it as committed. After an interruption, a saved pending O turn can be resumed from SQLite.
- `GameRepositoryImpl` maps between feature values and records from the core `PersistanceService` contract. Drift owns the schema and queries. A partial unique index limits the database to one active session, and one transaction archives the old session and inserts its replacement.

See the [architecture guide](docs/architecture.md), [product requirements](docs/PRD.md), [acceptance criteria](docs/SPEC.md#7-acceptance-criteria-and-verification-matrix), and [verification ledger](docs/PROGRESS.md#5-verification-ledger).

## Submission status

- Formatting and analysis passed, as did all 82 local tests and both integration scenarios on a Samsung SM S721B running Android 17. The Android build script produced the release APK from a clean source snapshot. The Windows host needed cached SQLite and AndroidX dependencies after the normal download endpoints failed. See [the verification ledger](docs/PROGRESS.md#5-verification-ledger) for the build conditions.
- The installed Android release passed airplane-mode play, force-stop and Continue with the same board and difficulty, and Restart with one Abandoned history entry. A separate Android emulator run force-stopped the debug app after X was saved and before O could move. On reopening, the same session recovered O’s move once and history stayed unchanged.
- iOS build, installation, offline play, and process-restoration checks require macOS with Xcode and an iOS test target. They remain open on the Windows host.
- GitHub submission is pending. The local checkout has no configured remote.
