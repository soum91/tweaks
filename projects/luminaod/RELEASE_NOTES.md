## LuminAOD 0.2.0 (build 2)

Native renderer bridge for iPhone 13 Pro Max / Dopamine iOS 16.1.1.

Changes from 0.1.0:

- Connect the SpringBoard platform-enabled getter to the actual native backlight state machine through Apple's `platformProvider:didChangeAlwaysOnSetting:` callback. The previous release only hooked capability/default getters; the submitted report showed `nativeEnabledReported = 0` and no observed flipbook transition.
- Capture native state-machine, OS-interface and rendering-engine instances during initialization and discover existing instances after startup. Repair their runtime `_deviceSupportsAlwaysOn` caches using checked ivar types, instance bounds and their own locks. Restore original cache values on disable. Do not override the resolved native-enabled getter, native startup gate, suppression or policy-assertion flags.
- Make mode 0 **Native live renderer**: request Apple's `BLSDisableFlipbookAttribute` assertion and a native scene live-rendering assertion while locked and natively enabled. This asks the original AOD pipeline to render in software rather than depend on hardware flipbooks. It does not implement a replacement clock, fake driver completion or force a made-up backlight/display-mode enum.
- Retain the hardware AOD path as mode 2 and the older dim-lock-screen fallback as mode 1. Existing mode-0 users receive the renderer bridge by updating and respringing.
- Record original engine start/frame callbacks, native backlight transitions and actual cached gate/policy state. Reports retain lock/unlock history after opening the app. The UI distinguishes an observed renderer start from visible, verified AOD.
- Add compiled Objective-C runtime tests with substitute objects for late attachment, constructor attachment, real notification delivery, native policy preservation, untouched startup gating, assertion release and capability rollback. These are adapter tests, not physical-device AOD tests.
- Increase package/app version to 0.2.0 / build 2 and update the shared Sileo source without replacing any previously published binary at the same version.

Limitations: visible native AOD on the iPhone 13 Pro Max remains UNVERIFIED. The report was captured unlocked and does not prove that its driver rejects AOD; this release addresses missing software enablement and requests the built-in software renderer, but is not a demonstrated hardware/display-driver port. Software rendering cannot supply missing panel hardware, identical native battery use, or guarantee every native transition. The compatibility adapter uses iOS 16 runtime headers and checked runtime APIs; exact 20B101 implementation bodies have not been disassembled. Copy/Share/Save remain physically unverified and unchanged.

Source: https://github.com/soum91/tweaks/tree/main/projects/luminaod
