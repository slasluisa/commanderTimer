SHELL := /bin/zsh
REPO_ROOT := $(CURDIR)
PROJECT := SpeedCommander.xcodeproj
SCHEME := SpeedCommander
SIMULATOR_ID ?= $(shell zsh ./scripts/find-simulator-id.sh 'iPhone' 2>/dev/null)
IOS_SIM_DESTINATION := platform=iOS Simulator,id=$(SIMULATOR_ID)
DERIVED_DATA := /tmp/speedCommander-build
UNIT_RESULT_BUNDLE := /tmp/SpeedCommander-unit.xcresult
UI_RESULT_BUNDLE := /tmp/SpeedCommander-ui.xcresult

.PHONY: format lint maintainability performance build build-for-testing unit-test ui-test test coverage all

format:
	./scripts/format-swift.sh "$(REPO_ROOT)"

lint:
	./scripts/check-quality.sh "$(REPO_ROOT)"
	./scripts/check-static-rules.sh "$(REPO_ROOT)"
	swiftlint lint --quiet

maintainability:
	./scripts/check-maintainability.sh "$(REPO_ROOT)"

performance:
	SIMULATOR_ID="$(SIMULATOR_ID)" ./scripts/check-performance-budgets.sh "$(REPO_ROOT)"

build:
	xcodebuild build \
		-scheme "$(SCHEME)" \
		-project "$(PROJECT)" \
		-destination 'generic/platform=iOS Simulator' \
		-derivedDataPath "$(DERIVED_DATA)" \
		CODE_SIGNING_ALLOWED=NO

build-for-testing:
	xcodebuild build-for-testing \
		-scheme "$(SCHEME)" \
		-project "$(PROJECT)" \
		-destination 'generic/platform=iOS Simulator' \
		-derivedDataPath "$(DERIVED_DATA)" \
		-enableCodeCoverage YES \
		CODE_SIGNING_ALLOWED=NO

unit-test:
	@if [ -z "$(SIMULATOR_ID)" ]; then echo "No available iPhone simulator found."; exit 1; fi
	xcodebuild test \
		-scheme "$(SCHEME)" \
		-project "$(PROJECT)" \
		-destination '$(IOS_SIM_DESTINATION)' \
		-derivedDataPath "$(DERIVED_DATA)" \
		-resultBundlePath "$(UNIT_RESULT_BUNDLE)" \
		-enableCodeCoverage YES \
		-only-testing:SpeedCommanderTests \
		CODE_SIGNING_ALLOWED=NO

ui-test:
	@if [ -z "$(SIMULATOR_ID)" ]; then echo "No available iPhone simulator found."; exit 1; fi
	xcodebuild test \
		-scheme "$(SCHEME)" \
		-project "$(PROJECT)" \
		-destination '$(IOS_SIM_DESTINATION)' \
		-derivedDataPath "$(DERIVED_DATA)" \
		-resultBundlePath "$(UI_RESULT_BUNDLE)" \
		-enableCodeCoverage YES \
		-only-testing:SpeedCommanderUITests \
		CODE_SIGNING_ALLOWED=NO

test: unit-test ui-test

coverage: unit-test ui-test
	./scripts/check-coverage.sh "$(UNIT_RESULT_BUNDLE)" "$(UI_RESULT_BUNDLE)"

all: lint maintainability build test coverage
