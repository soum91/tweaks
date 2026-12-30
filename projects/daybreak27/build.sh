#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
out="$PWD/build/Payload/Daybreak.app"
mkdir -p "$out"
xcrun --sdk iphoneos clang -arch arm64 -isysroot "$sdk" -miphoneos-version-min=17.0   -fobjc-arc -fblocks -Wall -Wextra -Werror=implicit-function-declaration   -framework UIKit -framework Foundation -framework EventKit -framework HealthKit   -framework CoreFoundation main.m DBNativeSleep.m DBPlanner.m -o "$out/Daybreak"
python3 - "$out/Info.plist" <<'PY'
import plistlib,sys
info={
 'CFBundleIdentifier':'com.soum91.daybreak.native27',
 'CFBundleName':'Daybreak Native','CFBundleDisplayName':'Daybreak Native',
 'CFBundleExecutable':'Daybreak','CFBundlePackageType':'APPL',
 'CFBundleShortVersionString':'0.3.0','CFBundleVersion':'1',
 'MinimumOSVersion':'17.0','LSRequiresIPhoneOS':True,
 'UIDeviceFamily':[1],'UILaunchScreen':{},
 'UISupportedInterfaceOrientations':['UIInterfaceOrientationPortrait'],
 'NSCalendarsFullAccessUsageDescription':"Daybreak reads tomorrow's morning events to calculate your wake time.",
 'NSHealthShareUsageDescription':'Daybreak checks your existing Sleep wake-up schedule.',
 'NSHealthUpdateUsageDescription':'Daybreak requests a next-only Sleep wake-up change.'
}
with open(sys.argv[1],'wb') as f: plistlib.dump(info,f)
PY
codesign --force --sign - "$out"
(cd build && zip -qr Daybreak-Native-0.3.0-1.ipa Payload)
