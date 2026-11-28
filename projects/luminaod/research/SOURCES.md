# Evidence and implementation boundary

Reviewed 2026-11-15. These are primary code/header sources; headers establish
selector availability, not successful display behavior on an unsupported panel.

- iOS 16.0 runtime header index (SDK/platform 16.0):
  https://github.com/donato-fiore/iOS-Runtime-Header-Browser
- Native platform support and policies:
  https://github.com/donato-fiore/iOS-Runtime-Headers/blob/main/16.0/PrivateFrameworks/SpringBoard.framework/Headers/SBBacklightPlatformProvider.h
- enableAlwaysOn and forceAndromedaSupport defaults:
  https://github.com/donato-fiore/iOS-Runtime-Headers/blob/main/16.0/PrivateFrameworks/SpringBoardFoundation.framework/Headers/SBAlwaysOnDefaults.h
- CoreBrightness interface and completion selectors:
  https://github.com/donato-fiore/iOS-Runtime-Headers/blob/main/16.0/PrivateFrameworks/BacklightServicesHost.framework/Headers/BLSHBacklightOSInterfaceProvider.h
- Actual idle-hold API used by the fallback:
  https://github.com/donato-fiore/iOS-Runtime-Headers/blob/main/16.0/PrivateFrameworks/SpringBoard.framework/Headers/SBDashBoardIdleTimerController.h
- MobileGestalt key mapping:
  https://github.com/PoomSmart/MGKeys/blob/master/deobfuscated.py
- Theos arm64e ABI requirement:
  https://theos.dev/docs/arm64e-deployment
- Apple states 14 Pro AOD uses a new 1 Hz display mode:
  https://www.apple.com/ie/newsroom/2022/09/apple-debuts-iphone-14-pro-and-iphone-14-pro-max/

Do not interpret later-OS `DeviceSupportsAlwaysOnDisplay` or `DeviceSupportsAODVibrancy`
MobileGestalt presets as a verified iOS 16 unlock. Do not claim native AOD works
until lock, minute updates, notifications, wake, proximity, focus and restoration
have been tested on the target device. No hardware-driver success is faked here.


## 0.2.0 native renderer bridge

Rechecked 2026-11-28 against donato-fiore/iOS-Runtime-Headers revision
`031ec3a8b25d1751646143551d2ea630bbb04cf9` (iOS 16.0 header tree).

- `BLSHBacklightStateMachine.h`: `_deviceSupportsAlwaysOn`, separate
  startup/resolved/assertion/suppression state, original platform-enabled callback.
- `BLSHBacklightOSInterfaceProvider.h`: separate cached support and hardware
  flipbook support, native completion/error callbacks.
- `BLSHBacklightTransitionStateMachine.h`: native flipbook-disabled setting,
  platform/OS-interface references and native presentation engine.
- `BacklightServices.framework/Headers/BLSDisableFlipbookAttribute.h`:
  `+disableFlipbook` (use the native assertion instead of forcing engine states).
- `BacklightServices.framework/Headers/BLSAssertion.h`:
  `+acquireWithExplanation:observer:attributes:` and acquisition/invalidation state.
- `SpringBoardFoundation.framework/Headers/SBFAlwaysOnLiveRenderingAssertionManager.h`:
  `+sharedInstance`, `-acquireLiveRenderingAssertionForUIScene:reason:`.
- `BLSHAlwaysOnPresentationEngine.h`: original `startLiveUpdates`, `startFlipbook`,
  rendered-frame and failure callbacks. Only observe these; never fabricate them.

Paths above are under
`https://github.com/donato-fiore/iOS-Runtime-Headers/tree/031ec3a8b25d1751646143551d2ea630bbb04cf9/16.0/PrivateFrameworks/`.

The 0.1.0 device report showed the tweak present but native-enabled false. Its
sample was unlocked, so it does not prove a driver error during lock. The source
adapter addresses missing enablement/cached capability routing and requests
Apple's existing live renderer. Header declarations alone cannot prove exact
20B101 method internals or guarantee the result; do not label it a completed
native hardware port without real-device evidence.
