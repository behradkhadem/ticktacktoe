#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != Darwin ]] || ! xcodebuild -version >/dev/null 2>&1; then
  printf '%s\n' 'The iOS simulator build requires macOS with Xcode selected.' >&2
  exit 1
fi

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
flutter pub get
dart run build_runner build
flutter build ios --simulator --debug
