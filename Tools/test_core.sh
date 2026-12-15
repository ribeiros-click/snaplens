#!/bin/bash
# Executa as mesmas regressões de StoreRegressionTests sem exigir XCTest/Xcode completo.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$(mktemp -d "${TMPDIR:-/tmp}/snaplens-core.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
swiftc -D CORE_REGRESSION Sources/SnapLens/Store.swift Sources/SnapLens/CaptureMode.swift \
  Tests/SnapLensTests/StoreRegressionTests.swift Tests/CoreRunner/Runner.swift -o "$OUT/tests"
"$OUT/tests"
