#!/bin/sh
# Wraps a Mac program in a sandboxed app bundle. Run on a Mac with Xcode 26.
# usage: bundle.sh PROGRAM NAME IDENTIFIER VERSION BUILD FOLDER OUT_DIR ICON.png [FILE...]
# PLASMA_LANGUAGES in the environment is every language the app has beside English, such as "ar de".
# FOLDER is the one folder in the person's home that the app may use, such as .myapp. With - it has none, and keeps its
# files in its own container: App Store review may not accept the exception that a folder needs.
# PLASMA_CATEGORY in the environment is the app's category, such as public.app-category.utilities.
# PLASMA_OFFLINE=1 leaves out the right to use the network.
set -eu
program=$1 name=$2 id=$3 version=$4 build=$5 folder=$6 out=$7 icon=$8; shift 8
here=$(cd "$(dirname "$0")" && pwd)
app="$out/$name.app"; work="$out/$name-mac-work"; set_=$work/Assets.xcassets/AppIcon.appiconset
rm -rf "$app" "$work"; mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/records" "$set_"
cp "$program" "$app/Contents/MacOS/$name"
echo '{"info":{"author":"xcode","version":1}}' > "$work/Assets.xcassets/Contents.json"
images=
for s in 16 32 128 256 512; do for x in 1 2; do
  sips -z $((s*x)) $((s*x)) "$icon" --out "$set_/$s@$x.png" >/dev/null
  images="$images{\"filename\":\"$s@$x.png\",\"idiom\":\"mac\",\"scale\":\"${x}x\",\"size\":\"${s}x$s\"},"
done; done
echo "{\"images\":[${images%,}],\"info\":{\"author\":\"xcode\",\"version\":1}}" > "$set_/Contents.json"
xcrun actool "$work/Assets.xcassets" --compile "$app/Contents/Resources" --platform macosx --minimum-deployment-target 26.0 \
  --app-icon AppIcon --output-partial-info-plist "$work/icon.plist" >/dev/null
sdk=$(xcrun --sdk macosx --show-sdk-version); sdk_build=$(xcrun --sdk macosx --show-sdk-build-version)
xcode=$(xcodebuild -version | awk '/^Xcode/{split($2,v,"."); printf "%02d%d%d", v[1], v[2], v[3]}'); xcode_build=$(xcodebuild -version | awk '/Build version/{print $3}')
languages="<string>en</string>"; for l in ${PLASMA_LANGUAGES:-}; do languages="$languages<string>$l</string>"; done
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string><key>CFBundleLocalizations</key><array>$languages</array><key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleName</key><string>$name</string><key>CFBundleDisplayName</key><string>$name</string><key>CFBundleExecutable</key><string>$name</string>
<key>CFBundleIdentifier</key><string>$id</string><key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string><key>CFBundleVersion</key><string>$build</string>
<key>CFBundleSupportedPlatforms</key><array><string>MacOSX</string></array><key>LSMinimumSystemVersion</key><string>26.0</string>
<key>CFBundleURLTypes</key><array><dict><key>CFBundleURLName</key><string>$id</string><key>CFBundleURLSchemes</key><array><string>${id##*.}</string></array></dict></array>
<key>LSApplicationCategoryType</key><string>${PLASMA_CATEGORY:-public.app-category.developer-tools}</string>
<key>NSHighResolutionCapable</key><true/><key>ITSAppUsesNonExemptEncryption</key><false/>
<key>DTPlatformName</key><string>macosx</string><key>DTPlatformVersion</key><string>$sdk</string><key>DTPlatformBuild</key><string>$sdk_build</string>
<key>DTSDKName</key><string>macosx$sdk</string><key>DTSDKBuild</key><string>$sdk_build</string>
<key>DTXcode</key><string>$xcode</string><key>DTXcodeBuild</key><string>$xcode_build</string>
<key>BuildMachineOSBuild</key><string>$(sw_vers -buildVersion)</string><key>DTCompiler</key><string>com.apple.compilers.llvm.clang.1_0</string>
</dict></plist>
P
merge=$(mktemp); cp "$work/icon.plist" "$merge"; /usr/libexec/PlistBuddy -c "Merge $merge" "$app/Contents/Info.plist"; rm -f "$merge"; plutil -lint "$app/Contents/Info.plist"
cp "$here/../phone/PrivacyInfo.xcprivacy" "$app/Contents/Resources/"
for f in "$@"; do cp "$f" "$app/Contents/Resources/records/"; done
sed "s/@FOLDER@/$folder/" "$here/sandbox.entitlements" > "$work/sandbox.entitlements"
[ "$folder" != - ] || sed -i '' '/temporary-exception/d' "$work/sandbox.entitlements"
[ -z "${PLASMA_OFFLINE:-}" ] || sed -i '' '/network.client/d' "$work/sandbox.entitlements"
codesign -s - --force --options runtime --entitlements "$work/sandbox.entitlements" --generate-entitlement-der "$app"
codesign --verify --verbose "$app"; echo "$app"
