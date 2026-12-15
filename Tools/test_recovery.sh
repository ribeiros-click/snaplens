#!/bin/bash
# Regressões de estabilidade sem exigir instalação completa do Xcode/XCTest.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$(mktemp -d "${TMPDIR:-/tmp}/snaplens-recovery.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
swiftc -D WATCHDOG_REGRESSION Sources/SnapLens/HangWatchdog.swift \
  Tests/SnapLensTests/WatchdogTests.swift -o "$OUT/watchdog"
"$OUT/watchdog"
swiftc -D CLOUD_RECOVERY_REGRESSION Sources/SnapLens/CloudRecovery.swift \
  Tests/SnapLensTests/CloudRecoveryTests.swift -o "$OUT/cloud"
"$OUT/cloud"
