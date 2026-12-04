#!/usr/bin/env bash
# Runs GloseCore's tests (`swift test`): the engine, on recorded answers, with no network. On Linux or a Mac, with any
# Swift 6.2 toolchain; the app's own tests need Xcode and run in the CI's ios job.
set -euo pipefail
ios=$(cd "$(dirname "$0")/.." && pwd)
if ! command -v swift > /dev/null; then
  echo "No Swift toolchain on PATH: GloseCore's tests did not run (the CI's core job runs them)." >&2
  exit "${GLOSE_NEEDS_SWIFT:-0}"
fi
swift test --package-path "$ios/GloseCore" "$@"
