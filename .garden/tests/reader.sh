#!/bin/sh
# Builds reader.swift into what XCUITest runs in a simulator, without an Xcode project. usage: reader.sh OUT FOLDER APP, where the
# folder is the one the test and the reader talk through, and the app is the one to read.
set -eu
here=$(cd "$(dirname "$0")" && pwd) out=$1 talk=$2 app=$3
p=$(xcode-select -p); p=${DEVELOPER_DIR:-$p}/Platforms/iPhoneSimulator.platform/Developer
rm -rf "$out"; mkdir -p "$out"
r=$out/Reader-Runner.app b=$out/Reader-Runner.app/PlugIns/Reader.xctest
cp -R "$p/Library/Xcode/Agents/XCTRunner.app" "$r"; chmod -R u+w "$out"; mv "$r/XCTRunner" "$r/Reader-Runner"; mkdir -p "$b" "$r/Frameworks"
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable Reader-Runner" -c "Set :CFBundleIdentifier com.joebad.plasma.reader.xctrunner" -c "Set :CFBundleName Reader-Runner" "$r/Info.plist"
xcrun --sdk iphonesimulator swiftc -target arm64-apple-ios26.0-simulator -emit-library -Xlinker -bundle -module-name Reader -F "$p/Library/Frameworks" -I "$p/usr/lib" -L "$p/usr/lib" \
  -Xlinker -rpath -Xlinker @executable_path/Frameworks -Xlinker -rpath -Xlinker @loader_path/Frameworks "$here/reader.swift" -o "$b/Reader"
head='<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict>'
echo "$head<key>CFBundleExecutable</key><string>Reader</string><key>CFBundleIdentifier</key><string>com.joebad.plasma.reader</string><key>CFBundlePackageType</key><string>BNDL</string><key>CFBundleName</key><string>Reader</string><key>CFBundleInfoDictionaryVersion</key><string>6.0</string></dict></plist>" > "$b/Info.plist"
for f in XCTest XCUIAutomation Testing XCTestCore XCTestSupport XCTAutomationSupport XCUnit; do for d in "$p/Library/Frameworks" "$p/Library/PrivateFrameworks"; do
  if [ -d "$d/$f.framework" ]; then cp -R "$d/$f.framework" "$r/Frameworks/"; fi
done; done
cp "$p/usr/lib/libXCTestSwiftSupport.dylib" "$r/Frameworks/"
codesign -s - --force --deep "$b"; codesign -s - --force --deep "$r"
echo "$head<key>Reader</key><dict><key>TestHostPath</key><string>__TESTROOT__/Reader-Runner.app</string><key>TestHostBundleIdentifier</key><string>com.joebad.plasma.reader.xctrunner</string><key>TestBundlePath</key><string>__TESTHOST__/PlugIns/Reader.xctest</string><key>IsUITestBundle</key><true/><key>IsXCTRunnerHostedTestBundle</key><true/><key>UITargetAppPath</key><string>$app</string><key>TestingEnvironmentVariables</key><dict><key>READER</key><string>$talk</string><key>DYLD_FRAMEWORK_PATH</key><string>__TESTROOT__:__PLATFORMS__/iPhoneSimulator.platform/Developer/Library/Frameworks</string></dict></dict></dict></plist>" > "$out/reader.xctestrun"
