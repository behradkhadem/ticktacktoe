.DEFAULT_GOAL := help

BASH ?= bash
DEVICE ?=
DART_DIRS := lib test integration_test

# Flutter commands and native scripts share build and generated files.
.NOTPARALLEL:
.PHONY: help doctor setup deps generate devices emulators run format format-check \
        analyze test coverage integration-test check build-android build-ios \
        build-ios-device clean

define HELP_TEXT
Setup and development
  doctor                 Check the Flutter and native toolchains
  setup                  Fetch dependencies and regenerate Drift source
  deps                   Fetch dependencies
  generate               Regenerate Drift source
  devices                List connected devices
  emulators              List available emulators
  run DEVICE=id          Run the app on a selected device

Verification
  format                 Format Dart source and tests
  format-check           Check formatting without writing files
  analyze                Run Flutter static analysis
  test                   Run local tests
  coverage               Run local tests with coverage
  check                  Check formatting, analyze, and run local tests
  integration-test DEVICE=id   Run the game flow test on a mobile target

Builds and cleanup
  build-android          Build the release APK
  build-ios              Build for the iOS simulator on macOS
  build-ios-device       Build an unsigned iPhone release on macOS
  clean                  Clean Flutter build outputs and tooling state
endef

help:
	$(info $(HELP_TEXT))

doctor:
	flutter doctor -v

setup: deps generate

deps:
	flutter pub get

generate:
	dart run build_runner build

devices:
	flutter devices

emulators:
	flutter emulators

run:
	$(if $(strip $(DEVICE)),,$(error Set DEVICE to a device ID from make devices))
	flutter run -d "$(DEVICE)"

format:
	dart format $(DART_DIRS)

format-check:
	dart format --output=none --set-exit-if-changed $(DART_DIRS)

analyze:
	flutter analyze

test:
	flutter test

coverage:
	flutter test --coverage

integration-test:
	$(if $(strip $(DEVICE)),,$(error Set DEVICE to a mobile device ID from make devices))
	flutter test integration_test/game_flow_test.dart -d "$(DEVICE)"

check: format-check analyze test

build-android:
	"$(BASH)" scripts/build_android.sh

build-ios:
	"$(BASH)" scripts/build_ios.sh --simulator

build-ios-device:
	"$(BASH)" scripts/build_ios.sh --device

clean:
	flutter clean
