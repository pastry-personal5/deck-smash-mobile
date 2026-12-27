# Override any of these on the command line: make run SIMULATOR='iPad mini (A17 Pro)'
SIMULATOR ?= iPhone 18 Pro
SIMULATOR_OS ?= 27.0
# Override the paired device of the requested family by name or identifier.
DEVICE ?=
# The first team signed in to Xcode, so that the ID stays out of git.
DEVELOPMENT_TEAM ?= $(shell /usr/libexec/PlistBuddy -c 'Print :IDEProvisioningTeamByIdentifier' \
	~/Library/Preferences/com.apple.dt.Xcode.plist 2>/dev/null | awk '/teamID = / { print $$3; exit }')

BUNDLE_ID := com.unidentifiedstealthstartup.DeckSmash
KIT := Packages/DeckSmashKit
SWIFT_FILES := App AppTests $(KIT)/Package.swift $(KIT)/Sources $(KIT)/Tests
PRODUCTS := build/DerivedData/Build/Products
XCODEBUILD := xcodebuild -project DeckSmash.xcodeproj -scheme DeckSmash -derivedDataPath build/DerivedData
ON_SIMULATOR := -destination 'platform=iOS Simulator,name=$(SIMULATOR),OS=$(SIMULATOR_OS)'

# Runs tests with their output in a log. Prints the test count, or only what went wrong.
# The quiet flags of both tools also hide the reason for a failure, so they are not used.
# No tests run counts as a failure, because a mistyped ONLY would otherwise pass.
define run_tests
@mkdir -p build/logs; log=build/logs/$@.log; \
if ! $(1) >$$log 2>&1; then \
	grep -E '[0-9]: [^ ]*error:|recorded an issue|[0-9]: Fatal error:' $$log | head -40 | grep . || tail -20 $$log; \
	echo "$@ failed. Full log: $$log"; exit 1; \
fi; \
count=$$(awk '/Test run with [0-9]+ test/ { sub(/.*Test run with /, ""); n += $$1 } END { print n + 0 }' $$log); \
test $$count -gt 0 || { echo "$@ ran no tests. Is ONLY='$(ONLY)' right?"; exit 1; }; \
echo "$@: $$count passed"
endef

# An empty file per test group, dated when the group last passed. Folders are listed to notice
# deleted files. An override runs the tests anyway, because the files do not record it.
PASSED := build/passed
OVERRIDE := $(filter command environment,$(origin ONLY) $(origin SIMULATOR) $(origin SIMULATOR_OS))
GROUPS := $(addprefix $(if $(OVERRIDE),,$(PASSED)/),test-kit test-app)

# Xcode reuses a signing profile until it ends, and the installed app stops opening with it. So this
# puts aside our profiles that are over a day old, and Xcode asks for a new one. When the shell ends
# for any reason, the old one goes if a new one came, and otherwise it comes back.
PROFILES := $(HOME)/Library/Developer/Xcode/UserData/Provisioning Profiles
define renew_profile
is_ours() { \
	id=$$(security cms -D -i "$$1" 2>/dev/null | plutil -extract Entitlements.application-identifier raw - 2>/dev/null); \
	test "$${id#*.}" = '$(BUNDLE_ID)'; \
}; \
settle() { \
	new=; for p in '$(PROFILES)'/*.mobileprovision; do if is_ours "$$p"; then new=1; fi; done; \
	for old in '$(PROFILES)'/*.deck-smash-old; do \
		test -e "$$old" || continue; \
		if test "$$new"; then rm "$$old"; else mv "$$old" "$${old%.deck-smash-old}"; fi; \
	done; \
}; \
settle; trap settle EXIT; trap 'exit 130' INT TERM HUP; \
find '$(PROFILES)' -name '*.mobileprovision' -mmin +1440 2>/dev/null | while read -r p; do \
	if is_ours "$$p"; then mv "$$p" "$$p.deck-smash-old"; fi; \
done
endef

.DEFAULT_GOAL := help
.PHONY: help check format-check lint test-kit test-app format generate open run install install-iphone install-ipad clean

# Both installs use the same signed app and provisioning-profile directory.
ifneq ($(filter install install-iphone install-ipad,$(MAKECMDGOALS)),)
.NOTPARALLEL:
endif

help: ## List the commands
	@awk -F ':.*## ' '/^[a-z-]+:.*## / { printf "  make %-13s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

check: ## Check format, lint and the tests whose code changed. All tests: make -B check
	@$(MAKE) --no-print-directory -k -j4 format-check lint $(GROUPS)
	@echo 'All checks passed.'

$(PASSED)/test-kit: Makefile $(shell find $(KIT)/Package.swift $(KIT)/Sources $(KIT)/Tests)
$(PASSED)/test-app: Makefile project.yml $(shell find App AppTests assets $(KIT)/Package.swift $(KIT)/Sources $(KIT)/Tests/InfrastructureTests/Decks)
# Dated before the run, so that an edit made during the run is tested next time.
$(PASSED)/%:
	@mkdir -p $(PASSED) && touch $@.started
	@$(MAKE) --no-print-directory $*
	@mv $@.started $@

format-check: ## Check formatting without changing files
	@swift format lint --strict --parallel --recursive $(SWIFT_FILES)

lint: ## Run SwiftLint
	@swiftlint lint --strict --quiet

# Selected suites share one build and one run: make test-kit ONLY='DomainTests ApplicationTests'
test-kit: ## Test the three layers on the Mac. Some suites: ONLY='DomainTests'
	$(call run_tests,swift test --package-path $(KIT) $(foreach s,$(ONLY),--filter '$(s)'))

test-app: generate ## Test the app in the simulator. Some suites: ONLY='AppConfigurationTests'
	$(call run_tests,$(XCODEBUILD) test $(ON_SIMULATOR) $(foreach s,$(ONLY),-only-testing:'DeckSmashTests/$(s)'))

format: ## Format all Swift files
	@swift format --in-place --parallel --recursive $(SWIFT_FILES)

generate: ## Create DeckSmash.xcodeproj from project.yml
	@DEVELOPMENT_TEAM='$(DEVELOPMENT_TEAM)' xcodegen generate --quiet

open: generate ## Open the project in Xcode
	@open DeckSmash.xcodeproj

run: generate ## Run the app in the simulator
	@$(XCODEBUILD) build -quiet $(ON_SIMULATOR)
	@xcrun simctl bootstatus '$(SIMULATOR)' -b >/dev/null
	@xcrun simctl install '$(SIMULATOR)' $(PRODUCTS)/Debug-iphonesimulator/DeckSmash.app
	@xcrun simctl launch --terminate-running-process '$(SIMULATOR)' $(BUNDLE_ID) >/dev/null
	@open -b com.apple.dt.Devices

install: install-iphone ## Install on the iPhone
install-iphone: DEVICE_FAMILY := iPhone
install-ipad: DEVICE_FAMILY := iPad
install-iphone: generate ## Install on the iPhone
install-ipad: generate ## Install on the iPad

# Installs over the old copy, which keeps its data. Never uninstall first.
install-iphone install-ipad: export DECK_SMASH_DEVICE = $(DEVICE)
install-iphone install-ipad:
	@family='$(DEVICE_FAMILY)'; device="$$DECK_SMASH_DEVICE"; \
	if test -z "$$device"; then \
		devices=$$(xcrun devicectl list devices --hide-headers --hide-default-columns --columns Identifier \
			--filter "properties.hardware.productFamily = '$$family' AND properties.hardware.fidelity = 'physical'") || exit 1; \
		device=$$(printf '%s\n' "$$devices" | awk '/\(UDID\)/ { print $$1; exit }'); \
	fi; \
	test -n "$$device" || { echo "No paired $$family found. Connect it and trust this Mac."; exit 1; }; \
	details=$$(xcrun devicectl device info details --device "$$device" --quiet \
		--json-output - --omit-deprecated-fields-in-json) || exit 1; \
	property() { printf '%s' "$$details" | plutil -extract "result.properties.$$1" raw -o - -; }; \
	test "$$(property hardware.fidelity)" = physical && test "$$(property hardware.productFamily)" = "$$family" || { \
		echo "Choose a physical $$family for $@."; exit 1; }; \
	if printf '%s' "$$details" | plutil -extract result.properties.state.developerModeStatus.disabled json -o - - >/dev/null 2>&1; then \
		echo "Enable Developer Mode on the $$family in Settings > Privacy & Security, then reconnect it."; exit 1; \
	fi; \
	udid=$$(property hardware.udid) || exit 1; \
	test -n '$(DEVELOPMENT_TEAM)' || { echo 'No team found. Sign in under Xcode > Settings > Accounts.'; exit 1; }; \
	$(renew_profile); \
	$(XCODEBUILD) build -quiet -configuration Release -destination "platform=iOS,id=$$udid" \
		-allowProvisioningUpdates -allowProvisioningDeviceRegistration || { \
		echo 'If signing failed, check the internet and the account in Xcode > Settings > Accounts.'; exit 1; }; \
	xcrun devicectl device install app --device "$$udid" $(PRODUCTS)/Release-iphoneos/DeckSmash.app >/dev/null || exit 1; \
	xcrun devicectl device process launch --terminate-existing --device "$$udid" $(BUNDLE_ID) >/dev/null || { \
		echo "Installed, but it did not open. Unlock the $$family. If the developer is not trusted yet, allow it"; \
		echo 'in Settings > General > VPN & Device Management. Then open the app or run this again.'; exit 1; }

clean: ## Delete everything make has built
	@rm -rf build DeckSmash.xcodeproj $(KIT)/.build
