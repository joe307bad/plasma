#!/bin/sh
# Signs an iPhone or Mac build with the team's cloud-managed certificate and uploads it to TestFlight.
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
else how='<key>method</key><string>app-store-connect</string><key>destination</key><string>upload</string><key>testFlightInternalTestingOnly</key><true/><key>uploadSymbols</key><false/>'; fi
cat > "$work/options.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>$how
<key>signingStyle</key><string>automatic</string><key>teamID</key><string>$APPLE_TEAM_ID</string></dict></plist>
P
xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$work/options.plist" -exportPath "${out:-$work/out}" -allowProvisioningUpdates \
  -authenticationKeyPath "$ASC_KEY_FILE" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID"
