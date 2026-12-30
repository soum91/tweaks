# Daybreak 0.1.0 for jinsb

Refresh the Dusk source in jinsb, install Daybreak and open its settings. This preview displays tomorrow’s suggested wake time near the Home Screen dock and in the jinsb log. **No alarm is set.** No calendar, Health or Watch access. Keep using your existing alarm.

Enter weekday start times like `09:15 11:30` and optional overrides like `2027-01-04 10:00; 2027-01-05 off`. An override replaces the weekday. Off, empty or afternoon-only days use the fallback. The earliest start before noon minus preparation time gives the wake time. Invalid times and previous-day results show warnings. The plan refreshes on settings changes and once per minute while the host runs.

Ported from [Daybreak’s planner](https://github.com/soum91/daybreak/blob/55643eaaf422c1ef14795c237ecf57e07c066358/tweak/DBPlanner.m). Run `node daybreak.test.cjs` for package and simulated display tests. Untested on device.

# Harbor 0.2.0 for jinsb

Refresh the Dusk source in jinsb, open Harbor and install its update. Package updates take effect after fully closing jinsb, reopening it and injecting again. Move extra pinned apps out before ending the old session.

Six pinned dock slots remain available. The Show two recent apps switch adds a separate pair of tappable app buttons on the right. The pinned group scales down to reserve room and both groups use matching icon sizes. Recents are populated as apps are used while the host runs. Session history starts empty and is held in memory. Apps pinned directly in the dock are excluded. Apps inside pinned folders remain eligible for recents.

Foreground sampling runs every two seconds. When available, the existing recent-display controller event supplies additional updates. No app-switcher singleton is initialized. A missing foreground, app-launch or icon-image interface leaves the six pinned slots active and logs a local compatibility message.

Tested with mocked SpringBoard objects for recent ordering, duplicate suppression, filtering, launch actions, unrelated controls, display geometry, disabled recents, missing interfaces and explicit cleanup. Physical iPhone 17/iOS 27.2 behavior remains unverified. In-app dock gestures are unimplemented. Turn recents off before ending the host to restore the pinned list transform. Abrupt host termination may leave its scale in place until SpringBoard reconstructs the view.

Run `node harbor.test.cjs` and `node harbor-recents.test.cjs`.

# Dusk 0.1.0 for jinsb

Dusk hides Home Screen labels and page dots from 22:00 until 07:00 local time by default. Set either feature independently. Equal start and end hours enable all-day mode. The start hour is inclusive and the end hour exclusive.

Add this source in jinsb → Sources\n\n`https://raw.githubusercontent.com/soum91/tweaks/main/projects/dusk/public/`\n\nDusk is a JavaScript package for jinsb. FlareStore cannot install it directly.\n\nThe public folder contains the complete static source. Its root holds repo.json. Only publish that folder. Add the hosted folder URL in jinsb Sources, then select Dusk. No separate Dusk app is required.

## Verification
Run node test.cjs with Node 18+ from this directory. To rebuild after changes, use Python 3 with the upstream 34306/jinsb tools/make_source.py script, passing source -o public. Increment the package version before republishing.

## Device test still needed
Set both hours equal, check each switch separately, change pages, then disable Dusk and verify visibility. Test the schedule with the host backgrounded. Timers depend on jinsb running. Newly drawn items may appear until the next 15-second refresh. Disable before closing the host. Disabling requests standard visibility, so avoid combining with LabelFade, NoPageDots or other tweaks that change the same properties. If the host stops abruptly, the changes can persist until the Home Screen redraws.
