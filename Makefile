# Override any of these on the command line: make run SIMULATOR='iPad mini (A17 Pro)'
SIMULATOR ?= iPhone 18 Pro
SIMULATOR_OS ?= 27.0
# The first paired iPhone. For another device: make install DEVICE='<its name>'
DEVICE ?= $(shell xcrun devicectl list devices --hide-headers --hide-default-columns --columns Identifier \
	--filter "properties.hardware.deviceType = 'iPhone' AND properties.hardware.reality = 'physical'" \
	2>/dev/null | awk '/UDID/ { print $$1; exit }')
# The first team signed in to Xcode, so that the ID stays out of git.
DEVELOPMENT_TEAM ?= $(shell /usr/libexec/PlistBuddy -c 'Print :IDEProvisioningTeamByIdentifier' \
	~/Library/Preferences/com.apple.dt.Xcode.plist 2>/dev/null | awk '/teamID = / { print $$3; exit }')

BUNDLE_ID := com.unidentifiedstealthstartup.DeckSmash
KIT := Packages/DeckSmashKit
SWIFT_FILES := App AppTests $(KIT)/Package.swift $(KIT)/Sources $(KIT)/Tests
PRODUCTS := build/DerivedData/Build/Products
XCODEBUILD := xcodebuild -quiet -project DeckSmash.xcodeproj -scheme DeckSmash -derivedDataPath build/DerivedData
ON_SIMULATOR := -destination 'platform=iOS Simulator,name=$(SIMULATOR),OS=$(SIMULATOR_OS)'

.DEFAULT_GOAL := help
.PHONY: help check format-check lint test-kit test-app format generate open run install clean

help: ## List the commands
	@awk -F ':.*## ' '/^[a-z-]+:.*## / { printf "  make %-13s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

check: ## Run every check: format, lint and all tests
	@$(MAKE) --no-print-directory -k -j4 format-check lint test-kit test-app
	@echo 'All checks passed.'

format-check: ## Check formatting without changing files
	@swift format lint --strict --parallel --recursive $(SWIFT_FILES)

lint: ## Run SwiftLint
	@swiftlint lint --strict --quiet

test-kit: ## Test the three layers on the Mac
	@swift test --quiet --package-path $(KIT)

test-app: generate ## Test the app in the simulator
	@$(XCODEBUILD) test $(ON_SIMULATOR)

format: ## Format all Swift files
	@swift format --in-place --parallel --recursive $(SWIFT_FILES)

generate: ## Create DeckSmash.xcodeproj from project.yml
	@DEVELOPMENT_TEAM='$(DEVELOPMENT_TEAM)' xcodegen generate --quiet

open: generate ## Open the project in Xcode
	@open DeckSmash.xcodeproj

run: generate ## Run the app in the simulator
	@$(XCODEBUILD) build $(ON_SIMULATOR)
	@xcrun simctl bootstatus '$(SIMULATOR)' -b
	@xcrun simctl install '$(SIMULATOR)' $(PRODUCTS)/Debug-iphonesimulator/DeckSmash.app
	@xcrun simctl launch --terminate-running-process '$(SIMULATOR)' $(BUNDLE_ID)
	@open -b com.apple.dt.Devices

# Installs over the old copy, which keeps its data. Never uninstall first.
install: generate ## Install on the iPhone. Repeat every 7 days
	@test -n '$(DEVICE)' || { echo 'No paired iPhone found.'; exit 1; }
	@test -n '$(DEVELOPMENT_TEAM)' || { echo 'No team found. Sign in under Xcode > Settings > Accounts.'; exit 1; }
	@$(XCODEBUILD) build -configuration Release -destination 'generic/platform=iOS' -allowProvisioningUpdates
	@xcrun devicectl device install app --device '$(DEVICE)' $(PRODUCTS)/Release-iphoneos/DeckSmash.app
	@xcrun devicectl device process launch --terminate-existing --device '$(DEVICE)' $(BUNDLE_ID) || { \
		echo 'Installed, but it did not open. Unlock the phone. If the developer is not trusted yet, allow it'; \
		echo 'in Settings > General > VPN & Device Management. Then open the app or run this again.'; exit 1; }

clean: ## Delete everything make has built
	@rm -rf build DeckSmash.xcodeproj $(KIT)/.build
