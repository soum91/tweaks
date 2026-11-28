# LuminAOD

Rootless Dopamine tweak and companion editor for **iPhone 13 Pro Max
(iPhone14,3), iOS 16.1.1**. Other models/versions do not install any hooks.
Package: `com.soum91.luminaod`, version 0.2.0, app build 2.

## Install and use

Add `https://raw.githubusercontent.com/soum91/tweaks/main/sileo/` in Sileo,
install **LuminAOD**, open the LuminAOD home-screen app, and tap **Respring**.
Native live renderer is enabled by default (mode 0). Update from 0.1.0, open the app and respring; no manual MobileGestalt edits are required. Lock the phone and check whether the
actual screen stays visible and the clock advances. Native operation is
**experimental and has not been verified on a physical device**.

If the native pipeline produces a black screen or does not update, open
LuminAOD, choose **Mode > Legacy dim lock screen**, respring, and lock again. This
fallback uses Apple's existing live Cover Sheet with its clock, wallpaper,
widgets and notifications at 3% brightness. It is **not equivalent to native
low-power AOD**, keeps the application processor/display active, and cannot
supply the 14 Pro panel's 1 Hz hardware behavior. Prolonged display use can
increase power use and OLED wear. No claim of matching native power use,
brightness curves, privacy redaction, or every native transition is made.

In live mode, a touch restores brightness and releases the idle hold. The
next normal screen-off can enter live mode again. Pressing the side button
while live mode is active releases the hold and leaves the screen off until
the next manual wake. Low Power Mode, serious thermal state, proximity and
face-down orientation release the hold; screen-off then follows normal iOS
idle timing. Camera/passcode/remote content and leaving the main lock-screen
page also release the hold. Sleep Focus, Watch-away detection, and
native-style notification redaction are not implemented in the fallback.

## Native renderer bridge (0.2.0)

The supplied 0.1.0 diagnostics showed that support hooks loaded while
`nativeEnabledReported` remained false. The sample was unlocked, with no
successful AOD flipbook transition in the report. It did **not** establish that
the display driver rejected native AOD. The old release only changed capability
and defaults getters; it did not connect cached eligibility or send the actual
native platform-enabled notification.

0.2.0 reuses the existing Apple AOD pipeline already present in iOS 16:

1. Keep the original native support/default hooks.
2. Capture native provider/state-machine/OS-interface/engine instances at init
   and discover instances that existed before injection.
3. Repair only the `_deviceSupportsAlwaysOn` runtime cache on the state machine
   and OS interface using type/bounds checks and their own unfair locks. Save
   original values for rollback. Do not touch the native startup gate,
   suppression, policy assertions or resolved-enabled getter.
4. Connect the tweak's enable request to the platform-enabled getter and
   deliver Apple's real `platformProvider:didChangeAlwaysOnSetting:` callback.
   Apple computes the resolved state using its original implementation.
5. In mode 0, acquire `BLSDisableFlipbookAttribute.disableFlipbook` through
   `BLSAssertion` and request a native scene live-rendering assertion while
   locked and natively enabled. The original native pipeline selects its live
   renderer. No custom clock, dim overlay or screenshot is used in this mode.
6. Keep all original rendering and CoreBrightness callbacks, record actual
   engine starts/frames/errors and leave driver completion results untouched.

Modes: **0 Native live renderer** (default), **2 Native hardware pipeline**,
and **1 Legacy dim lock screen**. The last is the older ordinary-lock-screen
fallback, separate from the native renderer bridge. Native software rendering
may consume more power. A true native renderer start is observable but is not
proof of correct visible output or working panel flipbooks.

This remains an experimental compatibility adapter, **not a demonstrated
hardware/display-driver port**. It uses iOS 16 runtime header evidence; exact
20B101 method bodies have not been disassembled. If the original native startup
gate or a native policy remains false, the adapter records it rather than
forcing success. Runtime eligibility/notification changes might still be
insufficient. No 1 Hz hardware, driver acknowledgments or successful rendering
results are fabricated. Physical testing is required before claiming success.

## Runtime MobileGestalt editor

Browse/search the read-only CacheExtra fields or add a key. Save an override
as Boolean, Integer, Real or String, then respring. Overrides apply to
`MGCopyAnswer` and `MGGetBoolAnswer` only in SpringBoard and Settings while
master Enabled is on. Other processes and direct typed/multiple-answer APIs
are outside this editor's scope. Unknown keys may have no effect. In native
mode the preset owns the AlwaysOnTime query.

**The system MobileGestalt plist and CacheData are never written.** Only this
package's preferences and diagnostic status files are written. Disable and
clear overrides, then respring to recover original answers. A normal reboot
without re-jailbreaking also removes runtime changes. To uninstall, remove
LuminAOD in Sileo and restart SpringBoard or reboot.

## Diagnostics

The app exposes the original native enabled state, cached eligibility and policy
flags, native engine start/frame counters, numeric backlight/flipbook state,
installed hooks and bounded transition logs retained across lock/unlock. A software
"enabled" flag is not proof of visible native AOD or working hardware flipbooks.
Reports have verified clipboard read-back, native Share, native Save to Files,
and selectable full text. Cross-app Copy/Share/Save and physical display
behavior still require signed-device verification. Override values are omitted
from reports to avoid disclosing potentially sensitive user-entered values.

## Build

The workflow uses the pinned Theos iOS 16.5 SDK and a modern Apple compiler,
packages an arm64 + current-ABI arm64e dylib plus an arm64 companion app, and
signs both ad hoc for Dopamine. The validator rejects old arm64e ABI slices,
missing signatures, missing icons, metadata mismatches and incorrect rootless
paths. The Sileo catalog is only updated after compilation and validation.

On macOS, install `dpkg`, `ldid` and Pillow, then set `SDKROOT`, `CC`, `LDID`,
`LIPO` and run `bash projects/luminaod/scripts/build.sh` from the repository
root. Run `python3 scripts/check_version_ui.py` and
`python3 -m unittest discover -s projects/luminaod/tests -v` first. The workflow
also compiles `tests/NativeBridgeTests.m` with `src/NativeBridge.m` against macOS
Foundation to verify runtime routing, policy preservation and rollback with
substitute native objects. These tests do not establish on-device output.
