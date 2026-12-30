# Changelog

## Daybreak Native 0.4.1 (5) · 2026-12-30

Invalidate the old preview when preparation/fallback fields change and defer automatic submissions while either field is being edited. Split the generic native_schedule_unavailable error into native model read errors, missing model/schedule objects, missing schedule/enabled methods and disabled-or-empty schedules. A fresh native schedule read reports enabled/occurrence flags or error domain/code, including underlying error codes. No schedule values or event titles are added to error diagnostics. This diagnoses the reported iPhone 17 failure; a successful native Sleep write is still outstanding. Automatic triggers from 0.4.0 remain enabled.


## Harbor 0.2.1 · 2026-12-30

Preserve six-slot capacity across temporary missing icon views and replaced dock layout configurations. Synchronize the native dock grid through its setter, scope layout hooks to the managed dock, and retain six-slot state when disabled while more than four apps remain pinned. Suspend recents during icon launch and editing. Stop toggling the list transform merely to measure geometry, and recover the known previous-version list scale on startup. Added regression coverage for missing icon views over multiple ticks, editing, configuration repair, launches and disabling with six pins. Device verification remains pending.


## Daybreak Native 0.4.0 (3) · 2026-12-30

Added default-on automatic Calendar calculation and native next-wake requests after noon. Rechecks on activation, Calendar changes and a foreground timer. Registers BGAppRefresh with permitted identifier and hourly daytime eligibility. Background timing is controlled by iOS. Persists configuration, bounded diagnostics, separate attempt keys and verified wake dates. Repeated same-hour targets are skipped, busy submissions are deferred, and successful save status requires native read-back. Background expiration stops unsubmitted calculations and completes its task once. Full Calendar permission requires initial authorization. Service acceptance, locked execution and Watch propagation on iPhone 17 remain unverified.


## Daybreak Native 0.3.1 (2) · 2026-12-30

Assign the completed UIButtonConfiguration to each button so titles render. Enforce 48-point button and 44-point text-field heights and retain action buttons against vertical compression. Bundle the existing Daybreak sunrise icons and declare them in Info.plist. Add simulator checks for all five rendered button titles, touch heights and screen placement, plus a screenshot artifact. Native Sleep service access on iPhone 17 remains unverified.


## Harbor 0.2.0 · 2026-12-30

Added two separate recent-app buttons beside the six pinned dock slots. Captures foreground apps while the host runs, optionally consumes recent-display controller events, filters direct pinned apps and duplicates, and opens selected apps through SpringBoard. Reserves right-side space by scaling the pinned list and matches recent-icon sizes. Restores views on explicit disable. Added compatibility guards and mock regression tests for ordering, taps, filtering, geometry and cleanup. Recents start empty each host session. Native historical seeding, in-app gestures and iPhone 17 device verification remain outstanding. Abrupt host termination may leave the pinned-list scale until a system redraw.


## Harbor 0.1.2 · 2026-12-30

Removed the decorative divider after the fourth pinned app and its setting. Old saved divider preferences are ignored. All six slots remain pinned apps in one group. Recent-app suggestions are unimplemented. Verified local mock layout, capacity, scaling and rollback regressions, including an old enabled divider preference. Physical update behavior remains unverified.


## Daybreak Native 0.3.0 (1) development target · 2026-12-30

Added a native iPhone app with EventKit Calendar preview and an explicit Apply request through the original Sleep writer. Replaced shared preferences and Darwin notification request transport with in-process callbacks. Preserved next-day validation, enabled-alarm checks, recurring schedule comparison and save read-back. Added runtime version/build display and Copy, Share and native Save diagnostics. Added an unsigned/ad-hoc IPA build workflow. iOS 27.2 service permission, locked execution, Clock/Watch propagation and physical diagnostic export remain unverified. No device-ready release is claimed.


## Daybreak for jinsb 0.1.0 · 2026-12-30

Added a wake-time preview with manually entered weekday starts, dated overrides and an optional Home Screen label. Ported [DBWakePlan](https://github.com/soum91/daybreak/blob/55643eaaf422c1ef14795c237ecf57e07c066358/tweak/DBPlanner.m) into projects/dusk/source/tweaks/Daybreak. No automatic Calendar import, alarms or Watch sync. Device UI unverified. Updated the Dusk test to locate its package by ID.

## [luminaod-v0.2.0] - 2026-11-28

## Verified changes since luminaod-v0.1.0

- Select macOS SDK explicitly for native renderer bridge runtime tests ([`4d138215`](https://github.com/soum91/tweaks/commit/4d138215239798f07736c281bee8e3ba185b5883); `.github/workflows/luminaod.yml`)
- Connect native AOD state machine and request Apple live rendering in LuminAOD 0.2.0 ([`431367c4`](https://github.com/soum91/tweaks/commit/431367c4d4f7e776a14b7a7e5e952cf2726e8c3e); `.github/workflows/luminaod.yml`, `projects/luminaod/README.md`, `projects/luminaod/RELEASE_NOTES.md`, and 13 more)
- ci(chatgpt16): avoid SIGPIPE when verifying DEB payload under pipefail ([`34ec9191`](https://github.com/soum91/tweaks/commit/34ec91919a037dceb897aca90bf25d079c1e289a); `.github/workflows/chatgpt16.yml`)
- ci(chatgpt16): align publisher with verified FINALPACKAGE version 0.1.0 ([`73564bf2`](https://github.com/soum91/tweaks/commit/73564bf2d139deb30a328f376c78653c8494e710); `.github/workflows/chatgpt16.yml`)
- ci(chatgpt16): build FINALPACKAGE and validate Debian 0.1.0-1 release revision ([`1deabe9c`](https://github.com/soum91/tweaks/commit/1deabe9ccb5eb81349fe463dbef37802d2bd79f2); `.github/workflows/chatgpt16.yml`)
- ci(chatgpt16): expose package metadata and payload on publisher validation failure ([`07ba3285`](https://github.com/soum91/tweaks/commit/07ba3285dbfed77fb6e2158b51b6d9404a529e19); `.github/workflows/chatgpt16.yml`)
- ci(chatgpt16): publish compiled experimental rootless package to Sileo and prerelease with explicit device caveat ([`8532a5e5`](https://github.com/soum91/tweaks/commit/8532a5e51d2e3147a69b7a92af1b95c4d37432c9); `.github/workflows/chatgpt16.yml`)
- fix(chatgpt16): scan UIWindowScene windows instead of deprecated UIApplication windows ([`3293f847`](https://github.com/soum91/tweaks/commit/3293f847d18af8df5efb5a417b1ac18bafcfe0d0); `projects/chatgpt16/ModelSwitcher/LegacyModelSelectionPersistence.m`)
- fix(chatgpt16): use iOS 16-compatible Bluetooth audio session option ([`d81c7dbf`](https://github.com/soum91/tweaks/commit/d81c7dbf6b08ff38faf68c711f6a3dd013c87f10); `projects/chatgpt16/VoiceBridge/LegacyRealtimeVoice.m`)
- feat(chatgpt16): integrate GPL legacy-native bridge, rootless build CI and honest 2026 binary blocker track ([`cb60530d`](https://github.com/soum91/tweaks/commit/cb60530db8b0186ab94a79c6e49b0ca9747b1601); `.github/workflows/chatgpt16.yml`, `README.md`, `projects/chatgpt16/.gitignore`, and 7 more)
- feat(chatgpt16): add native realtime, image and model compatibility tests (part 3) ([`f08dda86`](https://github.com/soum91/tweaks/commit/f08dda86d9a312a7abdb354a43ec17f51a231094); `projects/chatgpt16/VoiceBridge/LegacyRealtimeVoice.m`, `projects/chatgpt16/VoiceBridge/LegacySDPTransform.h`, `projects/chatgpt16/VoiceBridge/LegacySDPTransform.m`, and 4 more)
- feat(chatgpt16): add native model and voice bridge sources (part 2) ([`febb414b`](https://github.com/soum91/tweaks/commit/febb414bcbb0a023a1bc89902582af3e57f7edde); `projects/chatgpt16/ModelSwitcher/LegacyModelSwitcher.h`, `projects/chatgpt16/ModelSwitcher/LegacyModelSwitcher.m`, `projects/chatgpt16/Runtime/ChatGPTRuntimeResolver.h`, and 4 more)
- feat(chatgpt16): import GPL native legacy bridges for iOS 16 (part 1) ([`887c616b`](https://github.com/soum91/tweaks/commit/887c616b42ca0d54524530ec23480a06d4639fba); `projects/chatgpt16/ChatGBeFree.plist`, `projects/chatgpt16/CopyBridge/LegacyCopyBridge.h`, `projects/chatgpt16/CopyBridge/LegacyCopyBridge.m`, and 4 more)
- Document AppVault 0.7.2 rootless prerelease \[catalog only\] ([`38dd2158`](https://github.com/soum91/tweaks/commit/38dd2158f5ce06b949bd15574cc8ebbee463515c); `sileo/README.md`)
- Accept build-numbered AppVault release assets in the Sileo sync \[catalog only\] ([`6818325b`](https://github.com/soum91/tweaks/commit/6818325bd274651aac231039c78b8652734c59e2); `scripts/sync_appvault.py`, `tests/test_appvault_source.py`)
- Rebase generated Sileo catalog onto concurrent main changes before publish ([`35377f59`](https://github.com/soum91/tweaks/commit/35377f5942cb91a47d5f630f646f8d22eb654339); `.github/workflows/sync.yml`)
- Explain stock AppVault and standalone rootless Decryptor separation ([`f8572677`](https://github.com/soum91/tweaks/commit/f8572677d2664aa493f893077dc757a27d93dbb1); `projects/appvault/README.md`)
- Distribute AppVault 0.6.5 split rootless Decryptor through shared Sileo catalog ([`4f2dedba`](https://github.com/soum91/tweaks/commit/4f2dedbabea5d4943f3efc98cd33125668d5cdcc); `sileo/README.md`)
- Publish AppVault 0.6.4 rootless signer resilience through shared Sileo catalog ([`0d0542d1`](https://github.com/soum91/tweaks/commit/0d0542d13ec761542f74280299bb3c04715531f9); `sileo/README.md`)
- Authenticate AppVault catalog discovery with GitHub Actions token ([`96189164`](https://github.com/soum91/tweaks/commit/9618916403677ff7a2d23f4c1c7035604ec2fb6e); `.github/workflows/sync.yml`, `scripts/sync_appvault.py`)
- Sync AppVault 0.6.3 rootless trusted-device verification code update ([`ef3b7079`](https://github.com/soum91/tweaks/commit/ef3b7079f6e2b426a0104af466fd739baad0926a); `sileo/README.md`)
- Document and trigger Sileo sync for AppVault 0.6.2 local signing error fix ([`30c341b1`](https://github.com/soum91/tweaks/commit/30c341b1b717d494637403b465de323207745149); `sileo/README.md`)
- Sync AppVault 0.6.1 authentication diagnostics release to Sileo \[catalog only\] ([`7ea3ed95`](https://github.com/soum91/tweaks/commit/7ea3ed950b63dc413de45887b400095ad06507a9); `sileo/README.md`)
- Document AppVault rootless 0.6.0 fix and refresh shared Sileo catalog ([`bb017d91`](https://github.com/soum91/tweaks/commit/bb017d9152479b6d062ba8c568391aa63dc65c53); `.github/workflows/sync.yml`, `projects/appvault/README.md`, `sileo/README.md`)
- Parse Debian control field labels correctly during AppVault package verification ([`c0177a99`](https://github.com/soum91/tweaks/commit/c0177a993f028f5482bc7b030b0f1fc0c43b737e); `scripts/sync_appvault.py`)
- Use GitHub JSON media type for AppVault release discovery ([`3c6a314f`](https://github.com/soum91/tweaks/commit/3c6a314f395b2c39a425e44dd641601af55401e4); `scripts/sync_appvault.py`)
- Integrate verified AppVault rootless releases into shared Sileo catalog ([`cdeef8f4`](https://github.com/soum91/tweaks/commit/cdeef8f44d96d7cce7493512a52a91d9415361d2); `.github/workflows/sync.yml`, `projects/appvault/README.md`, `scripts/sync_appvault.py`, and 1 more)
- Fix WatchLink source-fetch API quota with read-only job token ([`cb5fce56`](https://github.com/soum91/tweaks/commit/cb5fce5630b07ea40559ce0e39f1fb13d5b51ff5); `.github/workflows/watchlink-firmware.yml`)
- Update watchlink-firmware.ymlPreserve complete offline WatchLink protocol disassembly ([`3ffddac3`](https://github.com/soum91/tweaks/commit/3ffddac3d88ed80d7ae6548f227374ad625719e0); `.github/workflows/watchlink-firmware.yml`)
- Trace WatchLink protocol callbacks and authentication inputs ([`1223121e`](https://github.com/soum91/tweaks/commit/1223121e65e6282691fad7fb19657a78b8a2e648); `.github/workflows/watchlink-firmware.yml`)
- Create watchlink-firmware.ymlAdd manual read-only WatchLink firmware analysis ([`e8612445`](https://github.com/soum91/tweaks/commit/e8612445dc47f83ed05e477b0e44127e1ba9dc96); `.github/workflows/watchlink-firmware.yml`)

[Inspect exact code changes](https://github.com/soum91/tweaks/compare/luminaod-v0.1.0...luminaod-v0.2.0)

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


## [chatgptlegacy16-v0.1.0] - 2026-11-19 (experimental rootless build; device unverified)

- Import the GPLv3 ChatGBeFree 2.4.0 compatibility source and tests under `projects/chatgpt16/` with upstream attribution.
- Create a separate rootless package identity and iOS 16.1 target, plus a macOS compile/package validation workflow without publishing a release.
- Document that ChatGPT 1.2026.314 cannot yet launch on iOS 16.1.1 because of unresolved SwiftUI/Observation imports. No runtime compatibility or sign-in success is claimed.


## [luminaod-v0.1.0] - 2026-11-15

## Verified changes since project start

- Add LuminAOD native iOS 16 support hooks and reversible capability editor ([`10e48fa8`](https://github.com/soum91/tweaks/commit/10e48fa80b47ee5d2b692ffa8b775d2f0ad77e2d); `.github/workflows/luminaod.yml`, `README.md`, `projects/luminaod/README.md`, and 17 more)
- Publish USBKeys 0.1.7 phone-only source trace recording ([`7872d187`](https://github.com/soum91/tweaks/commit/7872d1876ea7f88f0778383965afc5ac8ea5cb28); `sileo/Packages`, `sileo/Packages.bz2`, `sileo/Packages.gz`, and 5 more)
- Publish USBKeys 0.1.6 and follow live upstream package indexes ([`9db991ba`](https://github.com/soum91/tweaks/commit/9db991ba2f49b3c7f54cf6b3ead422a52182bcc2); `sileo/Packages`, `sileo/Packages.bz2`, `sileo/Packages.gz`, and 6 more)
- Publish canonical consolidated Sileo repository ([`ea8c657e`](https://github.com/soum91/tweaks/commit/ea8c657ec2fe36430169e5e35d9a0783cc68cab3); `.github/workflows/sync.yml`, `.gitignore`, `README.md`, and 28 more)

[Inspect exact code changes](https://github.com/soum91/tweaks/commits/luminaod-v0.1.0)

## LuminAOD 0.1.0 (build 1)

First experimental release for iPhone 13 Pro Max on Dopamine iOS 16.1.1.

- Add runtime hooks for the native SpringBoard Always-On Display support check, forceAndromedaSupport and enableAlwaysOn defaults, plus the backlight OS-interface support getter.
- Override the iOS 16-era AlwaysOnTime MobileGestalt answer in SpringBoard and Settings; add a searchable runtime editor for Boolean, Integer, Real and String answers without writing the system cache.
- Add an explicit Live Lock Screen fallback using Apple's existing Cover Sheet at low brightness, with touch restoration and idle-hold release for proximity, face-down, low power, heat, passcode and leaving the lock screen main page.
- Add a companion app with actual installed version/build, disable/reset and respring controls, software backlight/hook status, and selectable diagnostics with verified Copy, native Share and Save to Files.
- Package for rootless Dopamine with signed arm64 and current-ABI arm64e slices; enforce package/version/signature/catalog checks before publishing.

Known limitations: native visible AOD and hardware flipbooks have not been tested on a physical iPhone 13 Pro Max. Support flags may be insufficient for its display hardware. The fallback keeps the display/processor awake and does not reproduce native power efficiency, every native transition, Sleep Focus, Watch-away detection or AOD privacy redaction. Copy/Share/Save have not been tested on a signed physical device. No system MobileGestalt cache is changed.

Source: https://github.com/soum91/tweaks/tree/main/projects/luminaod


## USBKeys 0.1.7 (8): phone-only source trace

- Add timestamped source-side HID control metadata, callback/reply stages, interrupt transfer lengths/errors and native state transitions to report exports. Payloads and key values are omitted. No compatibility fix is claimed.


## USBKeys 0.1.6 (7)

- Mirror the signed upstream build enabling IN/OUT control completion callbacks and adding separate interrupt transfer counters. Correction: its address-to-token change is a no-op on native 20B101, whose allocation outputs 0 and 2 are identical; no root cause or working input fix has been demonstrated. Source commit: soum91/daybreak@87a9994185d3b83622853c743eba1e153414233c.
- Replace frozen local Daybreak and USBKeys source indexes with their live upstream indexes so the hourly job can discover future versions.
- Target iPhone input remains unverified.

## 2026-11-13

- Created the canonical `soum91/tweaks` Sileo repository.
- Consolidated seven verified rootless package artifacts and their APT indexes.
- Added an hourly verified catalog refresh workflow.
