#!/usr/bin/env bash
# Renders AppIconView's light, dark and tinted variants into the AppIcon asset catalog.
#
# The export test (AppIconExportTests) lives in the unit test target and only runs when
# APP_ICON_DIR is set, so regular test runs never overwrite the icon.
set -euo pipefail

cd "$(dirname "$0")/.."

DEVICE="${DEVICE:-iPhone 17}"
OUTPUT_DIR="$PWD/BudgetTracker/Assets.xcassets/AppIcon.appiconset"

TEST_RUNNER_APP_ICON_DIR="$OUTPUT_DIR" xcodebuild test \
  -project BudgetTracker.xcodeproj \
  -scheme BudgetTracker \
  -destination "platform=iOS Simulator,name=$DEVICE" \
  -only-testing BudgetTrackerTests/AppIconExportTests \
  -resultBundlePath "${RESULT_BUNDLE:-$(mktemp -d)/app-icon.xcresult}" \
  -quiet

echo "App icon written to $OUTPUT_DIR"
