#!/usr/bin/env bash
# Reports line and region coverage for every RedBook Sources/ target.
# The 100% coverage goal (see Docs/redbook_software_design.md phase plan and
# AGENTS.md) is tracked with this script rather than by eyeballing test output.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

swift test --enable-code-coverage

BIN=$(swift build --show-bin-path)
XCTEST="$BIN/RedBookPackageTests.xctest/Contents/MacOS/RedBookPackageTests"
PROFDATA="$BIN/codecov/default.profdata"

xcrun llvm-cov report "$XCTEST" \
  -instr-profile="$PROFDATA" \
  -ignore-filename-regex=".build|Tests"
