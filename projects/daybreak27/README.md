# Daybreak Native 0.4.0 (3)

Automatic wake updates are enabled by default. Open once and grant full Calendar access. After noon, Daybreak reads tomorrow’s earliest morning event, subtracts the preparation time, or uses the fallback. It submits a native next-only Sleep request automatically. The original enabled-alarm, next-day, recurring-schedule and saved-read-back checks remain active.

Triggers include activation, Calendar changes and foreground timer checks. Background refresh requests become eligible during daytime hours, but iOS chooses whether and when to launch them. Force-quitting prevents background execution until the app opens again. No exact locked-screen wake time is guaranteed. The switch disables future automatic requests. An already submitted native request can still finish.

Successful changes and attempts are tracked separately. The same target is attempted at most once per hour. Changed targets can be attempted sooner. Diagnostics persist locally and are bounded. The existing manual preview/Apply controls remain available.

iPhone 17 Sleep-service access, native writes while locked and Watch propagation remain unverified. A denied service request is reported as a failure. Background registration does not grant Sleep service access.

# Daybreak Native 0.3.0 (1)

Native iPhone compatibility target using the original Calendar planner and Sleep writer from soum91/daybreak. Intended first test device is iPhone 17 on iOS 27.2.

Read Calendar and preview tomorrow, then Apply native next wake-up. The write keeps the original validation, recurring-day comparison and asynchronous completion with read-back. Full Calendar permission is required. Submission occurs after noon for tomorrow, with a preview no older than ten minutes and an existing enabled native Sleep alarm. The report includes actual installed version/build, OS and fixed service codes. Event titles and calendar names are omitted.

This target runs in its own application. The original Dopamine writer ran inside Apple Health. Sleep service access in this application on iOS 27.2 is unverified and may be denied. This target does not grant permissions or implement kernel access, process injection, service entitlement changes, lock-screen scheduling or Watch acknowledgements. A matching service read-back still requires checking Clock and the paired Watch.

jinsb's JavaScript bridge cannot pass the native completion blocks required by the writer or EventKit authorization. The current Dusk-source Daybreak script remains a separate preview. No native script update is claimed.

Build on macOS with Xcode using ./build.sh. The IPA is ad-hoc signed for packaging and must be signed for device installation. GitHub Actions produces a build artifact only. Compile success and device permission checks are separate verification stages. Physical Copy, Share, Save and alarm tests remain required.

Source provenance: original DBNativeSleep.m/h and DBPlanner.m/h from soum91/daybreak commit 55643eaaf422c1ef14795c237ecf57e07c066358. The port replaces cross-process preference/notification request handling with in-process request/status callbacks. Original Sleep algorithm and validation are retained.
