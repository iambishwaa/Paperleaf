#!/bin/bash
set -eu
cd "$(dirname "$0")"
target=Paperleaf.app
id=local.paperleaf.mac
if [[ ${1:-} == --test ]]; then
 target=Test.app
 id=local.paperleaf.test
fi
mkdir -p "$target/Contents/"{MacOS,Resources}
cat > "$target/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Paperleaf</string>
<key>CFBundleExecutable</key><string>Paperleaf</string>
<key>CFBundleIdentifier</key><string>$id</string>
<key>CFBundleVersion</key><string>4</string>
<key>CFBundleShortVersionString</key><string>1.3</string>
<key>CFBundleIconFile</key><string>Paperleaf</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
export MACOSX_DEPLOYMENT_TARGET=14.0
if [[ ${1:-} == --universal ]]; then
 work=$(mktemp -d)
 trap 'rm -rf "$work"' EXIT
 for arch in arm64 x86_64; do
  swiftc -target "$arch-apple-macosx14.0" -O *.swift -o "$work/$arch"
 done
 xcrun lipo -create "$work/arm64" "$work/x86_64" -output "$target/Contents/MacOS/Paperleaf"
else
 swiftc -O *.swift -o "$target/Contents/MacOS/Paperleaf"
fi
if [[ -f Paperleaf.icns ]]; then cp Paperleaf.icns "$target/Contents/Resources/"; fi
codesign --force -s - "$target"
codesign --verify --strict "$target"
if [[ $id == local.paperleaf.test ]]; then
 mkdir -p previews
 "$target/Contents/MacOS/Paperleaf" --test "$PWD/previews"
fi
