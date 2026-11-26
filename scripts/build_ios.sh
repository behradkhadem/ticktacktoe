#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
flutter pub get
dart run build_runner build
flutter build ios --simulator --debug
