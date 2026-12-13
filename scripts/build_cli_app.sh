#!/usr/bin/env bash
# Build a universal app on Macs with Command Line Tools but no full Xcode.
set -euo pipefail
app="$1"
work="$2"
sdk="${HOVER_SDK:-$(xcrun --show-sdk-path)}"
# CLT 27.2 lacks the SwiftUI macro plugin required by its SDK.
if [[ -z "${HOVER_SDK:-}" && -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ]]; then
  sdk=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
fi
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
project_setting() {
  awk -v key="$1" '$1 == key {gsub(/;/, "", $3); value=$3} END {if (!value) exit 1; print value}' Hover.xcodeproj/project.pbxproj
}
minimum=$(project_setting MACOSX_DEPLOYMENT_TARGET)
version=$(project_setting MARKETING_VERSION)
build=$(project_setting CURRENT_PROJECT_VERSION)
identifier=$(project_setting PRODUCT_BUNDLE_IDENTIFIER)
sed -e 's/$(DEVELOPMENT_LANGUAGE)/en/g' -e 's/$(EXECUTABLE_NAME)/Hover/g' \
    -e 's/$(PRODUCT_NAME)/Hover/g' -e "s/\$(PRODUCT_BUNDLE_IDENTIFIER)/$identifier/g" \
    -e "s/\$(MARKETING_VERSION)/$version/g" -e "s/\$(CURRENT_PROJECT_VERSION)/$build/g" \
    -e "s/\$(MACOSX_DEPLOYMENT_TARGET)/$minimum/g" Hover/Info.plist > "$app/Contents/Info.plist"
plutil -insert CFBundleIconFile -string AppIcon.icns "$app/Contents/Info.plist"
assets=Hover/Resources/Assets.xcassets
resources="$app/Contents/Resources"
mkdir -p "$work/AppIcon.iconset"
cp "$assets"/AppIcon.appiconset/icon_*.png "$work/AppIcon.iconset/"
iconutil -c icns "$work/AppIcon.iconset" -o "$resources/AppIcon.icns"
for scale in '' @2x @3x; do
  cp "$assets/HoverLogo.imageset/hover-logo$scale.png" "$resources/HoverLogo$scale.png"
  cp "$assets/HoverMenuBarIcon.imageset/menubar-icon$scale.png" "$resources/HoverMenuBarIcon$scale.png"
done
for arch in arm64 x86_64; do
  swiftc -target "$arch-apple-macosx$minimum" -sdk "$sdk" -module-cache-path "$PWD/build/cache" \
    -O -whole-module-optimization Hover/*.swift Hover/*/*.swift -o "$work/Hover-$arch"
done
lipo -create "$work/Hover-arm64" "$work/Hover-x86_64" -output "$app/Contents/MacOS/Hover"
