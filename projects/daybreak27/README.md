# Daybreak Native 0.4.0 (3)

Automatic wake updates are enabled by default. Open once and grant full Calendar access. After noon, Daybreak reads tomorrow’s earliest morning event, subtracts the preparation time, or uses the fallback. It submits a native next-only Sleep request automatically. The original enabled-alarm, next-day, recurring-schedule and saved-read-back checks remain active.

Triggers include activation, Calendar changes and foreground timer checks. Background refresh requests become eligible during daytime hours, but iOS chooses whether and when to launch them. Force-quitting prevents background execution until the app opens again. No exact locked-screen wake time is guaranteed. The switch disables future automatic requests. An already submitted native request can still finish.

Successful changes and attempts are tracked separately. The same target is attempted at most once per hour. Changed targets can be attempted sooner. Diagnostics persist locally and are bounded. The existing manual preview/Apply controls remain available.

iPhone 17 Sleep-service access, native writes while locked and Watch propagation remain unverified. A denied service request is reported as a failure. Background registration does not grant Sleep service access.

# Daybreak Native 0.3.0 (1)

Source provenance: DBNativeSleep and DBPlanner originate from soum91/daybreak commit 55643eaaf422c1ef14795c237ecf57e07c066358. The port uses in-process request/status callbacks. Build with ./build.sh on macOS/Xcode. The IPA requires device signing. Runtime installed version/build is displayed in the app. Diagnostic reports support selectable text, verified Copy, Share and native Save. Physical export behavior remains unverified.
