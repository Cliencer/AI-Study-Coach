#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/render Docs/Previews
cp -R Tideleaf/Resources/*.lproj Tideleaf/Resources/AIAccounts.plist .build/render/
xcrun swiftc -swift-version 5 -target "$(uname -m)-apple-macosx14.0" -parse-as-library -D RENDER \
    Tideleaf/*.swift Tideleaf/{Core,UI,Services}/*.swift scripts/Render.swift -o .build/render/Render
.build/render/Render
