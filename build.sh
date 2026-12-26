#!/bin/sh
# Builds build/Filer.app. No dependencies beyond Apple's command line tools.
set -e
cd "$(dirname "$0")"
A=build/Filer.app/Contents
mkdir -p $A/MacOS $A/Resources
cp rules.json assets/Filer.icns $A/Resources/
swiftc -O -swift-version 5 Sources/*.swift Sources/UI/*.swift -o $A/MacOS/Filer
cat > $A/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>io.github.sinisk3r.filer</string>
<key>CFBundleName</key><string>Filer</string>
<key>CFBundleExecutable</key><string>Filer</string>
<key>CFBundleIconFile</key><string>Filer</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.2</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSDownloadsFolderUsageDescription</key><string>Filer sorts new downloads into folders by your rules.</string>
<key>NSDesktopFolderUsageDescription</key><string>Filer moves old screenshots off the Desktop.</string>
<key>NSDocumentsFolderUsageDescription</key><string>Filer keeps sorted documents in Documents/Filed.</string>
</dict></plist>
P
codesign -s - -f build/Filer.app 2>/dev/null
echo "Built build/Filer.app"
