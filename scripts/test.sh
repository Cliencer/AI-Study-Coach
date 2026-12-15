#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/checks
cp -R Tideleaf/Resources/*.lproj Tideleaf/Resources/AIAccounts.plist .build/checks/
flags=(-swift-version 5 -target "$(uname -m)-apple-macosx14.0" -parse-as-library -warnings-as-errors)
xcrun swiftc "${flags[@]}" -D DEBUG -typecheck Tideleaf/*.swift Tideleaf/{Core,UI,Services}/*.swift
xcrun swiftc "${flags[@]}" -D RENDER Tideleaf/*.swift Tideleaf/{Core,UI,Services}/*.swift Tests/*.swift -o .build/checks/Checks
.build/checks/Checks
python3 scripts/verify.py
