#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p output
exec > >(tee output/run.log) 2>&1

if [[ "$(uname -s)" != Darwin ]]; then
  echo "ERROR: This script requires a hosted macOS runner with Xcode."
  exit 1
fi
# Prefer the stable 27.2 toolchain, not the 27.3 release candidate.
export DEVELOPER_DIR="/Applications/Xcode_27.2.app/Contents/Developer"
test -x "$DEVELOPER_DIR/usr/bin/xcodebuild"
{
  sw_vers
  uname -m
  xcodebuild -version
  swift --version
  xcodebuild -showsdks
  xcrun simctl list devices available
} | tee output/environment.txt
xcodebuild -version | grep -q '^Xcode 27\.2$'
xcrun --sdk iphoneos --show-sdk-version | grep -q '^27\.2$'
xcrun --sdk iphonesimulator --show-sdk-version | grep -q '^27\.2$'
xcrun simctl list devices available -j > output/simulators.json

SIM_ID="$(python3 - <<'PY'
import json
from pathlib import Path
devices = json.loads(Path("output/simulators.json").read_text())["devices"]
phones = [d for key, items in devices.items() if key.endswith(".iOS-27-2")
          for d in items if d.get("isAvailable", True) and d["name"].startswith("iPhone")]
assert phones, "No available iOS 27.2 iPhone simulator"
phones.sort(key=lambda d: (d["name"] != "iPhone 18 Pro Max", d["name"]))
print(phones[0]["udid"])
PY
)"
echo "Selected simulator: $SIM_ID"
xcrun simctl bootstatus "$SIM_ID" -b
xcodebuild -project Smoke.xcodeproj -scheme Smoke -configuration Debug \
    -destination "platform=iOS Simulator,id=$SIM_ID" \
    -derivedDataPath "$PWD/output/DerivedData" build | tee output/simulator-build.log
grep -q '\*\* BUILD SUCCEEDED \*\*' output/simulator-build.log

xcodebuild -project Smoke.xcodeproj -scheme Smoke -configuration Debug \
    -destination "platform=iOS Simulator,id=$SIM_ID" \
    -derivedDataPath "$PWD/output/DerivedData" -resultBundlePath "$PWD/output/Smoke.xcresult" \
    -parallel-testing-enabled NO test | tee output/simulator-test.log
grep -q '\*\* TEST SUCCEEDED \*\*' output/simulator-test.log
xcrun xcresulttool get test-results summary --path output/Smoke.xcresult | tee output/test-summary.json
python3 - <<'PY'
import json
from pathlib import Path
summary=json.loads(Path("output/test-summary.json").read_text())
assert summary["passedTests"] == 2, summary
assert summary["failedTests"] == 0, summary
assert summary["totalTestCount"] == 2, summary
PY

SIM_APP=output/DerivedData/Build/Products/Debug-iphonesimulator/Smoke.app
test -f "$SIM_APP/Smoke"
xcrun vtool -show-build "$SIM_APP/Smoke" | tee output/simulator-platform.txt
xcrun simctl bootstatus "$SIM_ID" -b
xcrun simctl install "$SIM_ID" "$SIM_APP"
xcrun simctl launch "$SIM_ID" org.example.swiftuismoke
sleep 3
xcrun simctl io "$SIM_ID" screenshot output/simulator.png

# Build a separate physical-device binary; this is not a simulator build.
xcodebuild -project Smoke.xcodeproj -target Smoke -configuration Release -sdk iphoneos \
    CONFIGURATION_BUILD_DIR="$PWD/output/device" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
    ARCHS=arm64 ONLY_ACTIVE_ARCH=NO build | tee output/device-build.log
grep -q '\*\* BUILD SUCCEEDED \*\*' output/device-build.log
DEVICE_APP=output/device/Smoke.app
test -f "$DEVICE_APP/Smoke"
xcrun lipo -archs "$DEVICE_APP/Smoke" | tee output/device-arch.txt
grep -qx arm64 output/device-arch.txt
xcrun vtool -show-build "$DEVICE_APP/Smoke" | tee output/device-platform.txt
grep -Eq 'platform[[:space:]]+IOS([[:space:]]|$)' output/device-platform.txt
# A device IPA without a development signature is not installable until re-signed.
mkdir -p output/Payload
ditto "$DEVICE_APP" output/Payload/Smoke.app
(
  cd output
  ditto -c -k --keepParent Payload Smoke-device-unsigned.ipa
  ditto -c -k --keepParent Smoke.xcresult Smoke.xcresult.zip
  ditto -c -k --keepParent DerivedData/Build/Products/Debug-iphonesimulator/Smoke.app Smoke-simulator.app.zip
  shasum -a 256 Smoke-device-unsigned.ipa Smoke-simulator.app.zip Smoke.xcresult.zip simulator.png > SHA256SUMS.txt
)
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  {
    echo '## SwiftUI smoke test'
    echo '- Xcode / SDK 27.2 / public standard macOS runner'
    echo '- Simulator build: passed'
    echo '- XCUITest: 2 passed, 0 failed'
    echo '- arm64 device build: passed (unsigned, requires on-device development signing)'
    echo '### SHA-256'
    echo '```'
    cat output/SHA256SUMS.txt
    echo '```'
  } >> "$GITHUB_STEP_SUMMARY"
fi
