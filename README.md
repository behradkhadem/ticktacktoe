# Tick Tack Toe

Tick Tack Toe is an offline Flutter game for Android and iOS. Play as X against Easy (random), Medium (tactical), or Hard (Minimax). The app saves every accepted move locally. On reopening, choose **Continue game** to resume. Confirming Restart or New game archives an unfinished session as **Abandoned** in History.

## Setup and run

- Flutter 3.44.8 with Dart 3.12.2 was used for development and verification.
- For Android, install Android Studio or the SDK command-line tools and accept the SDK licenses. The Windows build uses SDK platform and build-tools 36.0.0 and Android Studio’s OpenJDK 21.0.10. Use Git Bash on Windows to run the build script.
- For iOS, use macOS with Xcode 15 or later (16 or later recommended by Flutter 3.44), its command-line tools, and iOS platform support. Install an iOS Simulator runtime to run Simulator tests. Complete Xcode’s first-launch setup before building. Keep Flutter’s default Swift Package Manager integration enabled. [Flutter iOS setup](https://docs.flutter.dev/platform-integration/ios/setup)
- For device tests, connect and unlock an Android phone with USB debugging enabled, or start an iOS simulator on macOS.

```sh
flutter doctor -v
flutter pub get
dart run build_runner build
flutter devices
flutter run -d <device-id>
```

Initial builds need access to pub.dev and the platform build dependencies, including Google Maven for Android and the pinned SQLite binaries on GitHub Releases. Installed builds play and save locally without a network connection.

## Make commands

Install GNU Make and put it on your `PATH` alongside `flutter` and `dart`. Run `make` from the repository root to list the available targets. On Windows, use Git Bash for the build targets. From PowerShell, point `BASH` to Git Bash if `bash` resolves to WSL, for example `make build-android "BASH=C:/Program Files/Git/bin/bash.exe"`.

```sh
make doctor
make setup
make devices
make run DEVICE=emulator-5554
make check
make integration-test DEVICE=emulator-5554
```

Replace `emulator-5554` with the Android or iOS device ID from `make devices`. The iOS simulator and both iOS build targets require macOS and Xcode.

| Workflow | Targets |
| --- | --- |
| Setup and generation | `make setup` fetches dependencies and regenerates Drift source. Run `make deps` or `make generate` to do either step on its own. |
| Device discovery | `make devices` lists connected targets. `make emulators` lists available emulators. |
| Local checks | `make check` runs `make format-check`, `make analyze`, and `make test`. Use `make format` to apply formatting or `make coverage` to write `coverage/lcov.info`. |
| Mobile flow | `make run DEVICE=<device-id>` launches the app. `make integration-test DEVICE=<device-id>` runs the game flow test. |
| Native builds | `make build-android`, `make build-ios`, and `make build-ios-device` call the build scripts listed below. |
| Cleanup | `make clean` runs `flutter clean`. Run `make setup` to restore dependencies and regenerate Drift source afterward. |

## Build

| Platform | Command | Output |
| --- | --- | --- |
| Android | `bash scripts/build_android.sh` | `build/app/outputs/flutter-apk/app-release.apk` |
| iOS simulator | `bash scripts/build_ios.sh` | Verified at `build/ios/iphonesimulator/Runner.app` |
| iPhone release (unsigned) | `bash scripts/build_ios.sh --device` | Expected at `build/ios/iphoneos/Runner.app` |

Both scripts resolve dependencies and regenerate the checked-in Drift source. The Android APK is a release build signed with the template’s local debug key. The iOS script checks the selected Xcode SDK and looks for the app executable and the embedded Flutter, app, SQLite and Objective-C frameworks. The project declares iOS 13.0 as its deployment target. Use a modern Simulator runtime on Apple Silicon, since the pinned arm64 Simulator SQLite binary requires iOS 14.0 or later.

For a physical iPhone, prepare the project on macOS with `flutter build ios --config-only --no-codesign`, then open `ios/Runner.xcworkspace` in Xcode. In **Runner → Signing & Capabilities**, select your Apple development team and enable automatic signing. The team must be able to provision `com.example.ticktacktoe`. Pair and trust the iPhone, enable Developer Mode if prompted, and run `flutter run --release -d <device-id>` to install a signed Release build for the standalone offline and restoration checks. The `--device` script is a compile and packaging check. [Flutter iOS signing and deployment](https://docs.flutter.dev/deployment/ios)

After the device build, verify that both storage libraries report platform `IOS` in their Mach-O build metadata. This catches a Simulator framework in the iPhone bundle even when both use ARM64.

```sh
app=build/ios/iphoneos/Runner.app
xcrun vtool -show-build "$app/Frameworks/sqlite3.framework/sqlite3"
xcrun vtool -show-build "$app/Frameworks/objective_c.framework/objective_c"
```

## Tests

```sh
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test integration_test/game_flow_test.dart -d <device-id>
```

The integration tests drive the real app and repository against isolated SQLite files. They inject a deterministic Easy opponent to verify the exact board, result, and history entries. Unit tests exercise the production strategies, including every legal human continuation against Hard.

### Device verification

Start with a fresh installation. On a phone, enable airplane mode and turn off Wi-Fi before launching. Start a game and confirm that X goes first. After O replies, record the board and difficulty. Terminate the app at the OS level, relaunch it, and verify that Home offers **Continue game** and restores both. History should be empty until you confirm Restart, after which it should contain exactly one Abandoned entry. With the device set to light appearance and a non-English language, also check the display name, dark theme, English labels and dates, and left-to-right layout.

On Android, terminate the installed app with `adb shell am force-stop com.example.ticktacktoe` and reopen it from the launcher.

On macOS, boot an iPhone simulator and run these commands from a clean checkout. Use the simulator UUID shown by `xcrun simctl list devices booted` for `SIMULATOR_ID`.

```sh
xcodebuild -version
bash scripts/build_ios.sh
xcrun simctl list devices booted
xcrun simctl install "$SIMULATOR_ID" build/ios/iphonesimulator/Runner.app
xcrun simctl launch "$SIMULATOR_ID" com.example.ticktacktoe
# Play until O replies, then terminate and relaunch.
xcrun simctl terminate "$SIMULATOR_ID" com.example.ticktacktoe
xcrun simctl launch "$SIMULATOR_ID" com.example.ticktacktoe
```

Run the integration test separately with `flutter test integration_test/game_flow_test.dart -d "$SIMULATOR_ID"`. For an offline Simulator smoke test, disconnect the Mac from the network after installation and before cold launch. Use a physical iPhone for the airplane-mode check and record the actual test target. [Apple’s Simulator guide](https://developer.apple.com/library/archive/documentation/IDEs/Conceptual/iOS_Simulator_Guide/TestingontheiOSSimulator/TestingontheiOSSimulator.html)

To check recovery between the two saves, launch a debug build and set a Dart breakpoint at the call to `_playOpponent` in `GameBloc._playHuman`. Tap an empty cell and terminate the process at that breakpoint, after X has saved. Relaunch, select **Continue game**, and verify that the original X is present, exactly one O was added, the turn is back to X, and History is unchanged.

## Architecture

- Views render immutable state and forward intents to `GameBloc` or `HistoryCubit`. `get_it` wires the dependencies in one place. One `GameBloc` lives above the router, and each History route owns its subscription.
- `GameBloc` depends on `GameRepository`. The repository applies and saves each move through the pure Dart `GameEngine` and the storage service. For computer turns it waits 500 ms, then uses `OpponentFactory` to select the strategy by persisted difficulty.
- `GameBloc` handles all gameplay events in one `droppable()` bucket, so rapid taps and overlapping replacements cannot queue stale mutations. Each move is saved before the Bloc exposes it as committed. After an interruption, a saved pending O turn can be resumed from SQLite.
- `GameRepositoryImpl` maps between feature values and records from the core `PersistanceService` contract. Drift owns the schema and queries. A partial unique index limits the database to one active session, and one transaction archives the old session and inserts its replacement.

See the [architecture guide](docs/architecture.md), [product requirements](docs/PRD.md), [acceptance criteria](docs/SPEC.md#7-acceptance-criteria-and-verification-matrix), and [verification ledger](docs/PROGRESS.md#5-verification-ledger).

## Submission status

- The final audit at `8311464` passed `make check`, including formatting, static analysis and all 88 local tests. Both integration scenarios passed on the Pixel 8 API 34 emulator.
- The standard Android script produced the release APK from a clean source snapshot of `8311464`. APK inspection confirmed the Tick Tack Toe label, SQLite libraries for all three Android ABIs, and no Internet permission. [Verification ledger](docs/PROGRESS.md#5-verification-ledger)
- On the Pixel 8 API 34 emulator, the audited release cold-started in airplane mode with Wi-Fi off. After a force-stop, Continue restored the same Hard board. Restart kept the difficulty, reset the board and added one Abandoned entry. Earlier Android checks covered a physical Samsung phone and emulator recovery after termination between the X and O saves.
- On macOS with Xcode 26.5 and Flutter 3.44.9, `bash scripts/build_ios.sh` passed from a clean source archive and verified `build/ios/iphonesimulator/Runner.app`. The app installed and reached Home on the iPhone 16 Pro simulator (iOS 18.4) with the existing source and project configuration. The first attempt on the iPhone 17 Pro simulator (iOS 26.5) stalled during Simulator startup.
- Both iOS Simulator integration scenarios passed on a fresh iPhone 16 Pro (iOS 18.4). They cover a completed game appearing once in History, Back preserving progress, and Restart archiving one session. Formatting, static analysis and all 88 local tests also passed on macOS.
- iOS offline play, OS-level process restoration and physical-device verification remain open. The standalone restoration attempt was blocked by the Simulator loading screen on relaunch. [Verification ledger](docs/PROGRESS.md#5-verification-ledger)
- GitHub hosts the implementation on `develop`. At the final audit, GitHub’s default branch `main` still pointed to the initial Flutter project, and the Makefile commit was local. The reviewer needs the submitted branch or revision with the full source.
