#!/bin/sh
# Signs an iPhone or Mac build with the team's cloud-managed certificate and uploads it to TestFlight.
# PLASMA_STORE=1 in the environment makes a build that can also go to the App Store; otherwise it is for internal testers.
# With OUT_DIR it is a Mac app for people to download: signed with a Developer ID, left in OUT_DIR.
# usage: testflight.sh APP IDENTIFIER [OUT_DIR]. Needs ASC_KEY_FILE, ASC_KEY_ID, ASC_ISSUER_ID, APPLE_TEAM_ID.
set -eu
app=$1 id=$2 out=${3:-}; name=$(basename "$1" .app); work=$(mktemp -d); archive="$work/$name.xcarchive"
mkdir -p "$archive/Products/Applications"; cp -R "$app" "$archive/Products/Applications/"
info="$app/Info.plist"; [ -f "$info" ] || info="$app/Contents/Info.plist"
v=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$info"); b=$(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$info")
cat > "$archive/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>ArchiveVersion</key><integer>2</integer><key>Name</key><string>$name</string><key>SchemeName</key><string>$name</string>
<key>CreationDate</key><date>$(date -u +%Y-%m-%dT%H:%M:%SZ)</date>
<key>ApplicationProperties</key><dict><key>ApplicationPath</key><string>Applications/$name.app</string><key>Architectures</key><array><string>arm64</string></array>
<key>CFBundleIdentifier</key><string>$id</string><key>CFBundleShortVersionString</key><string>$v</string><key>CFBundleVersion</key><string>$b</string>
<key>SigningIdentity</key><string>Apple Distribution</string><key>Team</key><string>$APPLE_TEAM_ID</string></dict></dict></plist>
P
if [ "$out" ]; then how='<key>method</key><string>developer-id</string><key>destination</key><string>export</string>'
else how='<key>method</key><string>app-store-connect</string><key>destination</key><string>export</string>'"$([ "${PLASMA_STORE:-}" = 1 ] || echo '<key>testFlightInternalTestingOnly</key><true/>')"'<key>uploadSymbols</key><false/>'; fi
cat > "$work/options.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>$how
<key>signingStyle</key><string>automatic</string><key>teamID</key><string>$APPLE_TEAM_ID</string></dict></plist>
P
xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$work/options.plist" -exportPath "${out:-$work/out}" -allowProvisioningUpdates \
  -authenticationKeyPath "$ASC_KEY_FILE" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID"
[ -z "$out" ] || exit 0

# xcodebuild can upload too, but its uploader was refused at random with "Account credentials have expired",
# with a key that Apple took everywhere else. altool finds a key only by its name, in a folder.
mkdir "$work/keys"; ln -s "$(cd "$(dirname "$ASC_KEY_FILE")" && pwd)/$(basename "$ASC_KEY_FILE")" "$work/keys/AuthKey_$ASC_KEY_ID.p8"
if [ -f "$work/out/$name.ipa" ]; then package="$work/out/$name.ipa" system=ios; else package="$work/out/$name.pkg" system=macos; fi
# Its exit code alone isn't enough: some versions end with 0 after a failure.
API_PRIVATE_KEYS_DIR="$work/keys" xcrun altool --upload-app -f "$package" -t "$system" --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID" > "$work/upload.txt" 2>&1 && code=0 || code=$?
cat "$work/upload.txt"
[ "$code" = 0 ] && grep -q "UPLOAD SUCCEEDED" "$work/upload.txt" || { echo "testflight: $name $v ($b) wasn't uploaded for $system" >&2; exit 1; }
