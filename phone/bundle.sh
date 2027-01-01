#!/bin/sh
# Links an iPhone and iPad app written in Blood and wraps it in a bundle. Nothing but Apple's linker and
# asset compiler touches it. Run on a Mac with Xcode 26. The last part of IDENTIFIER is also what
# the app's links start with.
# PLASMA_LANGUAGES in the environment is every language the app has beside English, such as "ar de".
# usage: bundle.sh PACKAGE ENTRY NAME IDENTIFIER VERSION BUILD (sim|device) OUT_DIR ICON.png [FILE...]
set -eu
package=$1 entry=$2 name=$3 id=$4 version=$5 build=$6 kind=$7 out=$8 icon=$9; shift 9
here=$(cd "$(dirname "$0")" && pwd)
if [ "$kind" = sim ]; then target=ios-sim-arm64 sdk=iphonesimulator triple=arm64-apple-ios26.0-simulator platform=iPhoneSimulator
else target=ios-arm64 sdk=iphoneos triple=arm64-apple-ios26.0 platform=iPhoneOS; fi
app="$out/$name.app"; work="$out/$name-$kind-work"
rm -rf "$app" "$work"; mkdir -p "$app" "$work/Assets.xcassets/AppIcon.appiconset"
blood build "$package" --target "$target" --emit staticlib -o "$work/app.a"
xcrun --sdk "$sdk" clang -target "$triple" "$work/app.a" -Wl,-e,"_$entry" -Wl,-dead_strip \
  -framework UIKit -framework AVKit -framework ImageIO -framework AVFoundation -framework PhotosUI -framework UniformTypeIdentifiers -framework Foundation -framework CoreGraphics -framework Security -framework SystemConfiguration -o "$app/$name"
# An app icon may not have an alpha channel, even an opaque one; JPEG has none.
sips -s format jpeg -s formatOptions 100 "$icon" --out "$work/icon.jpg" >/dev/null
sips -s format png "$work/icon.jpg" --out "$work/Assets.xcassets/AppIcon.appiconset/icon.png" >/dev/null
echo '{"info":{"author":"xcode","version":1}}' > "$work/Assets.xcassets/Contents.json"
echo '{"images":[{"filename":"icon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}' > "$work/Assets.xcassets/AppIcon.appiconset/Contents.json"
xcrun actool "$work/Assets.xcassets" --compile "$app" --platform "$sdk" --minimum-deployment-target 26.0 --target-device iphone --target-device ipad \
  --app-icon AppIcon --output-partial-info-plist "$work/icon.plist" >/dev/null
sdk_version=$(xcrun --sdk "$sdk" --show-sdk-version); xcode=$(xcodebuild -version | awk '/Build version/{print $3}')
sdk_build=$(xcrun --sdk "$sdk" --show-sdk-build-version); os_build=$(sw_vers -buildVersion)
xcode_number=$(xcodebuild -version | awk '/^Xcode/{split($2,v,"."); printf "%02d%d%d", v[1], v[2], v[3]}')
languages="<string>en</string>"; for l in ${PLASMA_LANGUAGES:-}; do languages="$languages<string>$l</string>"; done
sed -e "s|@LANGUAGES@|$languages|" -e "s/@SCHEME@/${id##*.}/g" -e "s/@NAME@/$name/g" -e "s/@ID@/$id/g" -e "s/@VERSION@/$version/g" -e "s/@BUILD@/$build/g" -e "s/@PLATFORM@/$platform/g" \
  -e "s/@SDK_KIND@/$sdk/g" -e "s/@SDK@/$sdk$sdk_version/g" -e "s/@SDK_VERSION@/$sdk_version/g" -e "s/@SDK_BUILD@/$sdk_build/g" -e "s/@XCODE@/$xcode_number/g" \
  -e "s/@XCODE_BUILD@/$xcode/g" -e "s/@OS_BUILD@/$os_build/g" "$here/Info.plist" > "$app/Info.plist"
# PlistBuddy splits its command on spaces, so the merged file goes where its path has none.
merge=$(mktemp); cp "$work/icon.plist" "$merge"; /usr/libexec/PlistBuddy -c "Merge $merge" "$app/Info.plist"; rm -f "$merge"
plutil -lint "$app/Info.plist"
cp "$here/PrivacyInfo.xcprivacy" "$app/"
for f in "$@"; do mkdir -p "$app/records"; cp "$f" "$app/records/"; done
codesign -s - --force --generate-entitlement-der "$app"
codesign --verify --verbose "$app"; xcrun otool -l "$app/$name" | grep -A4 "LC_MAIN\|LC_BUILD_VERSION"
echo "$app"
