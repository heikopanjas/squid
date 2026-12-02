#!/usr/bin/env bash
# Reports line and region coverage for every Squid Sources/ target.
# The 100% coverage goal (see Docs/squid_software_design.md phase plan and
# AGENTS.md) is tracked with this script rather than by eyeballing test output.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

swift test --enable-code-coverage

BIN=$(swift build --show-bin-path)
PROFDATA="$BIN/codecov/default.profdata"

# Swift Build emits one .xctest bundle per test target; the legacy build
# system emits a single SquidPackageTests bundle. Cover whichever exist.
OBJECTS=()
for BUNDLE in "$BIN"/*.xctest; do
  OBJECTS+=(-object "$BUNDLE/Contents/MacOS/$(basename "$BUNDLE" .xctest)")
done

xcrun llvm-cov report "${OBJECTS[@]}" \
  -instr-profile="$PROFDATA" \
  -ignore-filename-regex=".build|Tests"
