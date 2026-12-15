#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-only
# Build from an explicit allowlist. Never package the checkout, DerivedData, logs,
# user schemes, certificates, signing profiles, tokens, app data or earlier exports.
set -euo pipefail
cd "$(dirname "$0")/.."
dest="${1:-$PWD/.build/AIStudyCoach-Source.zip}"
mkdir -p "$(dirname "$dest")"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
files=(.gitignore LICENSE NOTICE README.md README.zh-Hans.md Docs/Privacy.md Docs/Release.md Docs/Providers.md project.yml
       Docs/Previews/{Connect,Phone,Lesson,TabletDark}.png
       Tideleaf.xcodeproj/project.pbxproj Tideleaf.xcodeproj/project.xcworkspace/contents.xcworkspacedata Tideleaf.xcodeproj/xcshareddata/xcschemes/*.xcscheme
       StoreKit/Tideleaf.storekit Tideleaf/*.swift Tideleaf/PrivacyInfo.xcprivacy Tideleaf/Resources/AIAccounts.plist
       Tideleaf/{UI,Core,Services}/*.swift Tideleaf/Resources/*.lproj/*.strings
       Tideleaf/Assets.xcassets/{Contents.json,AppIcon.appiconset/Contents.json,AppIcon.appiconset/StudyCoach*.png}
       Tests/*.swift UITests/*.swift scripts/*.sh scripts/*.command scripts/*.swift scripts/*.py)
for f in "${files[@]}"; do
    if [[ ! -f "$f" || -L "$f" ]]; then echo "Missing or invalid source: $f" >&2; exit 1; fi
done
COPYFILE_DISABLE=1 /usr/bin/zip -Xq "$stage/src.zip" "${files[@]}"
/usr/bin/unzip -tq "$stage/src.zip" >/dev/null
mv "$stage/src.zip" "$dest"
