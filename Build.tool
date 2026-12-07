#!/bin/bash
# Builds build/OC-Theme-Builder.app: universal (arm64 + x86_64), macOS 11 or later.
# Needs Xcode or the Xcode Command Line Tools. No Homebrew, no third-party tools.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="OC-Theme-Builder"
EXE="OCThemeBuilder"
BUILD="build"
APP="$BUILD/$APP_NAME.app"
SDK="$(xcrun --sdk macosx --show-sdk-path)"

rm -rf "$BUILD"
mkdir -p "$BUILD"

for ARCH in arm64 x86_64; do
    echo "Compiling $ARCH..."
    xcrun --sdk macosx swiftc -O -parse-as-library \
        -sdk "$SDK" -target "$ARCH-apple-macos11.0" \
        -module-name "$EXE" \
        Sources/OCThemeBuilder/*.swift \
        -o "$BUILD/$EXE-$ARCH"
done

echo "Creating $APP..."
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create "$BUILD/$EXE-arm64" "$BUILD/$EXE-x86_64" -output "$APP/Contents/MacOS/$EXE"
rm -f "$BUILD/$EXE-arm64" "$BUILD/$EXE-x86_64"
cp Info.plist "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cp -R Resources/*.lproj "$APP/Contents/Resources/"

echo "Signing (ad hoc)..."
codesign --force --sign - "$APP"

echo "Done: $APP"
open "$BUILD" 2>/dev/null || true
