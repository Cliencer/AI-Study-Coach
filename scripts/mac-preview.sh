#!/bin/bash
# Local resizable macOS preview of the shared SwiftUI views. No App Store transactions.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/.build/AI Study Coach 0.3.app"
contents="$app/Contents"
res="$contents/Resources"
icons=".build/StudyCoach.iconset"
mkdir -p "$contents/MacOS" "$res" "$icons"
xcrun swiftc -swift-version 5 -target "$(uname -m)-apple-macosx14.0" -parse-as-library -D PREVIEW \
   Tideleaf/*.swift Tideleaf/{Core,UI,Services}/*.swift -o "$contents/MacOS/AIStudyCoach"
cp -R Tideleaf/Resources/*.lproj Tideleaf/Resources/AIAccounts.plist LICENSE NOTICE "$res/"
for size in 16 32 128 256 512; do
    for mult in 1 2; do
        suffix=""
        if [[ "$mult" == 2 ]]; then suffix="@2x"; fi
        sips -z "$((size*mult))" "$((size*mult))" Tideleaf/Assets.xcassets/AppIcon.appiconset/StudyCoach.png \
            --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
    done
done
iconutil -c icns "$icons" -o "$res/AIStudyCoach.icns"
cat > "$contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>AIStudyCoach</string>
    <key>CFBundleIdentifier</key><string>app.tideleaf.preview</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>AIStudyCoach</string>
    <key>CFBundleName</key><string>AI Study Coach</string>
    <key>CFBundleDisplayName</key><string>AI Study Coach</string>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleShortVersionString</key><string>0.3.0</string>
    <key>CFBundleVersion</key><string>3</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSPrincipalClass</key><string>NSApplication</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
scripts/package-source.sh "$res/AIStudyCoach-Source.zip"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
