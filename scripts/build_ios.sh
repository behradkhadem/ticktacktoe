#!/usr/bin/env bash
set -euo pipefail

case "${1:---simulator}" in
  --simulator)
    sdk=iphonesimulator
    build_args=(--simulator --debug)
    ;;
  --device)
    sdk=iphoneos
    build_args=(--release --no-codesign)
    ;;
  *)
    printf 'Usage: %s [--simulator|--device]\n' "$0" >&2
    exit 2
    ;;
esac

if (( $# > 1 )); then
  printf 'Usage: %s [--simulator|--device]\n' "$0" >&2
  exit 2
fi

if [[ "$(uname -s)" != Darwin ]] || ! xcodebuild -version >/dev/null 2>&1; then
  printf '%s\n' 'The iOS build requires macOS with Xcode selected.' >&2
  exit 1
fi

if ! xcrun --sdk "$sdk" --show-sdk-path >/dev/null; then
  printf 'Install Xcode iOS platform support for %s and try again.\n' "$sdk" >&2
  exit 1
fi

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
flutter pub get --enforce-lockfile
dart run build_runner build
flutter build ios "${build_args[@]}"

app="build/ios/$sdk/Runner.app"
for binary in Runner Frameworks/App.framework/App Frameworks/Flutter.framework/Flutter \
  Frameworks/objective_c.framework/objective_c Frameworks/sqlite3.framework/sqlite3; do
  if [[ ! -f "$app/$binary" ]]; then
    printf 'Missing iOS build output: %s/%s\n' "$app" "$binary" >&2
    exit 1
  fi
done
printf 'Verified expected files in %s\n' "$app"
