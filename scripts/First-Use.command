#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-only
# A separate, disposable window for trying first launch without changing the user's study library.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/.build/AI Study Coach 0.3.app"
if [[ ! -x "$app/Contents/MacOS/AIStudyCoach" ]]; then
    scripts/mac-preview.sh
fi
open -n --env "TIDELEAF_TEST_SESSION=$(uuidgen)" "$app" --args -ApplePersistenceIgnoreState YES
