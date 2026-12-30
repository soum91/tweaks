#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
platform="${1:-iphoneos}"
sdk="$(xcrun --sdk "$platform" --show-sdk-path)"
if [ "$platform" = "iphonesimulator" ]; then
  target="-target $(uname -m)-apple-ios17.0-simulator"
else
  target="-target arm64-apple-ios17.0"
fi
out="$PWD/build/Payload/Daybreak.app"
mkdir -p "$out"
xcrun --sdk "$platform" clang $target -isysroot "$sdk"   -fobjc-arc -fblocks -Wall -Wextra -Werror=implicit-function-declaration   -framework CoreGraphics -framework UIKit -framework Foundation -framework EventKit -framework HealthKit   -framework BackgroundTasks -framework CoreFoundation main.m DBNativeSleep.m DBPlanner.m -o "$out/Daybreak"
python3 - "$out/Info.plist" <<'PY'
import plistlib,sys
info={
 'CFBundleIdentifier':'com.soum91.daybreak.native27',
 'CFBundleName':'Daybreak Native','CFBundleDisplayName':'Daybreak Native',
 'CFBundleExecutable':'Daybreak','CFBundlePackageType':'APPL',
 'CFBundleShortVersionString':'0.4.1','CFBundleVersion':'4',
 'CFBundleIcons':{'CFBundlePrimaryIcon':{'CFBundleIconFiles':['AppIcon60x60'],'UIPrerenderedIcon':True}},
 'UIBackgroundModes':['fetch'],
 'BGTaskSchedulerPermittedIdentifiers':['com.soum91.daybreak.native27.refresh'],
 'MinimumOSVersion':'17.0','LSRequiresIPhoneOS':True,
 'UIDeviceFamily':[1],'UILaunchScreen':{},
 'UISupportedInterfaceOrientations':['UIInterfaceOrientationPortrait'],
 'NSCalendarsFullAccessUsageDescription':"Daybreak reads tomorrow's morning events to calculate your wake time.",
 'NSHealthShareUsageDescription':'Daybreak checks your existing Sleep wake-up schedule.',
 'NSHealthUpdateUsageDescription':'Daybreak requests a next-only Sleep wake-up change.'
}
with open(sys.argv[1],'wb') as f: plistlib.dump(info,f)
PY
xcrun swift Icon.swift "$out"
codesign --force --sign - "$out"
(cd build && zip -qr Daybreak-Native-0.4.1-4.ipa Payload)
