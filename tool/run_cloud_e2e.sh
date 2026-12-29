#!/usr/bin/env bash
# Runs Flutter integration_test/app_test.dart on a run.cloud iOS Simulator or
# Android Emulator and exits non-zero if any E2E flow fails.
#
# Usage:
#   ./tool/run_cloud_e2e.sh ios [--device "iPhone 17e" | "iPad (A16)"] [--rotate landscape_left] [--flow reference_selector] [--skip-build]
#   ./tool/run_cloud_e2e.sh android [--rotate landscape_left] [--flow reference_selector] [--skip-build]
set -euo pipefail

PLATFORM="${1:-ios}"
shift || true

DEVICE_NAME="iPhone 17e"
ROTATE=""
TARGET="integration_test/app_test.dart"
FLOW=""
TIMEOUT_SEC=180
SKIP_BUILD=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --device)
      DEVICE_NAME="$2"
      shift 2
      ;;
    --rotate)
      ROTATE="$2"
      shift 2
      ;;
    --target)
      TARGET="$2"
      shift 2
      ;;
    --flow)
      FLOW="$2"
      shift 2
      ;;
    --timeout)
      TIMEOUT_SEC="$2"
      shift 2
      ;;
    --skip-build)
      SKIP_BUILD=1
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

FLUTTER="${FLUTTER_BIN:-$(command -v flutter || true)}"
RUNCLOUD="${RUNCLOUD_BIN:-$(command -v runcloud || true)}"

if [[ -z "$FLUTTER" || -z "$RUNCLOUD" ]]; then
  echo "Both flutter and runcloud must be on PATH (or set FLUTTER_BIN / RUNCLOUD_BIN)." >&2
  exit 1
fi

SESSION_ID=""
ASSET_ID=""
ARCHIVE=""
LOG_FILE="$(mktemp "${TMPDIR:-/tmp}/bowser-e2e-logs.XXXXXX")"
LOG_PID=""
cleanup() {
  if [[ -n "$LOG_PID" ]]; then
    kill "$LOG_PID" >/dev/null 2>&1 || true
  fi
  if [[ -n "${BOWSER_E2E_LOG_OUT:-}" && -f "$LOG_FILE" ]]; then
    cp "$LOG_FILE" "$BOWSER_E2E_LOG_OUT" || true
  fi
  if [[ -n "$SESSION_ID" ]]; then
    "$RUNCLOUD" "$PLATFORM" delete "$SESSION_ID" >/dev/null 2>&1 || true
    echo "Released $PLATFORM session $SESSION_ID"
  fi
  if [[ -n "$ASSET_ID" ]]; then
    "$RUNCLOUD" asset delete "$ASSET_ID" >/dev/null 2>&1 || true
  fi
  if [[ -n "$ARCHIVE" && -f "$ARCHIVE" ]]; then
    rm -f "$ARCHIVE"
  fi
  rm -f "$LOG_FILE"
}
trap cleanup EXIT

DART_DEFINE_ARGS=()
if [[ -n "$FLOW" ]]; then
  DART_DEFINE_ARGS+=("--dart-define=E2E_FLOW=$FLOW")
fi

if [[ "$PLATFORM" == "ios" ]]; then
  if [[ "$SKIP_BUILD" -eq 0 ]]; then
    echo "Building iOS simulator app for $TARGET${FLOW:+ (flow: $FLOW)}..."
    "$FLUTTER" build ios --simulator --debug ${DART_DEFINE_ARGS[@]+"${DART_DEFINE_ARGS[@]}"} "$TARGET"
  fi
  ARCHIVE="build/ios/iphonesimulator/Runner-e2e.tar.gz"
  tar -C build/ios/iphonesimulator -czf "$ARCHIVE" Runner.app

  ASSET_ID=$("$RUNCLOUD" asset push "$ARCHIVE" --name bowser-ios-e2e --json \
    | node -e "const d = JSON.parse(require('fs').readFileSync(0,'utf8')); console.log(d.id ?? '');")
  if [[ -z "$ASSET_ID" ]]; then
    echo "Failed to push iOS E2E asset to run.cloud." >&2
    exit 1
  fi

  echo "Creating run.cloud iOS session ($DEVICE_NAME)..."
  SESSION_ID=$("$RUNCLOUD" ios create \
    --device-name "$DEVICE_NAME" \
    --install-asset "$ASSET_ID" \
    --inactivity-timeout 3m \
    --hard-timeout 10m \
    --json | node -e "const d = JSON.parse(require('fs').readFileSync(0,'utf8')); console.log(d.id ?? '');")
elif [[ "$PLATFORM" == "android" ]]; then
  if [[ "$SKIP_BUILD" -eq 0 ]]; then
    echo "Building Android debug APK for $TARGET${FLOW:+ (flow: $FLOW)}..."
    "$FLUTTER" build apk --debug ${DART_DEFINE_ARGS[@]+"${DART_DEFINE_ARGS[@]}"} "$TARGET"
  fi
  APK="build/app/outputs/flutter-apk/app-debug.apk"

  ASSET_ID=$("$RUNCLOUD" asset push "$APK" --name bowser-android-e2e --json \
    | node -e "const d = JSON.parse(require('fs').readFileSync(0,'utf8')); console.log(d.id ?? '');")
  if [[ -z "$ASSET_ID" ]]; then
    echo "Failed to push Android E2E asset to run.cloud." >&2
    exit 1
  fi

  echo "Creating run.cloud Android session..."
  SESSION_ID=$("$RUNCLOUD" android create \
    --install-asset "$ASSET_ID" \
    --inactivity-timeout 3m \
    --hard-timeout 10m \
    --json | node -e "const d = JSON.parse(require('fs').readFileSync(0,'utf8')); console.log(d.id ?? '');")
else
  echo "Unsupported platform: $PLATFORM (expected ios or android)" >&2
  exit 2
fi

if [[ -z "$SESSION_ID" ]]; then
  echo "Failed to create run.cloud session." >&2
  exit 1
fi
echo "Session ID: $SESSION_ID"

# Attach log follower before cleanly restarting the app so we never miss fast
# test output between chatty OS simulator daemon logs.
"$RUNCLOUD" "$PLATFORM" logs "$SESSION_ID" --follow >"$LOG_FILE" 2>&1 &
LOG_PID=$!
sleep 2

"$RUNCLOUD" "$PLATFORM" terminate-app "$SESSION_ID" com.example.bowser --json >/dev/null 2>&1 || true
if [[ -n "$ROTATE" ]]; then
  "$RUNCLOUD" "$PLATFORM" rotate "$SESSION_ID" "$ROTATE" --json >/dev/null
  sleep 2
fi
"$RUNCLOUD" "$PLATFORM" launch-app "$SESSION_ID" com.example.bowser --json >/dev/null

TARGET_DESC="$PLATFORM"
if [[ "$PLATFORM" == "ios" ]]; then
  TARGET_DESC="$PLATFORM / $DEVICE_NAME"
fi
if [[ -n "$ROTATE" ]]; then
  TARGET_DESC="$TARGET_DESC / $ROTATE"
fi

echo "Waiting for E2E results..."
DEADLINE=$((SECONDS + TIMEOUT_SEC))
SUMMARY_LINE=""
while (( SECONDS < DEADLINE )); do
  SUMMARY_LINE=$(grep "BOWSER_E2E_SUMMARY:" "$LOG_FILE" | tail -n 1 || true)
  if [[ -n "$SUMMARY_LINE" ]]; then
    echo "--- E2E Results ($TARGET_DESC) ---"
    grep "BOWSER_E2E_RESULT:" "$LOG_FILE" || true
    echo "$SUMMARY_LINE"
    if echo "$SUMMARY_LINE" | grep -q "failed=0"; then
      exit 0
    else
      exit 1
    fi
  fi
  sleep 1
done

echo "Timed out after ${TIMEOUT_SEC}s waiting for BOWSER_E2E_SUMMARY." >&2
grep -iE "flutter|bowser|exception|error" "$LOG_FILE" | tail -n 60 || true
exit 1
