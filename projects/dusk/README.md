# Harbor 0.1.1 for jinsb

Add https://raw.githubusercontent.com/soum91/tweaks/main/projects/dusk/public/ in jinsb Sources. Refresh if already added. Install Harbor. Start with a stock four-app iPhone dock and Atria off. Keep jinsb running. Enable Harbor, then drag two more apps into the dock. The fourth and fifth icons are separated by an optional divider. Maximum icon scale defaults to 76%. Harbor measures the spacing between icons and shrinks apps and folders together to keep a gap.

All six apps are pinned. This uses the Home Screen dock only. There are no automatic recents or in-app gestures. This experimental version targets portrait iPhones. It has only been tested with a simulated dock. The system may refuse drops or rearrange icons if the session ends. Move the last two apps out before switching off or ending jinsb. Check the log for Harbor messages if the layout stays unchanged. Avoid running other dock layout tweaks at the same time.

Run `node harbor.test.cjs` for the simulated layout and package checks.

# Dusk 0.1.0 for jinsb

Dusk hides Home Screen labels and page dots from 22:00 until 07:00 local time by default. Set either feature independently. Equal start and end hours enable all-day mode. The start hour is inclusive and the end hour exclusive.

Add this source in jinsb → Sources\n\n`https://raw.githubusercontent.com/soum91/tweaks/main/projects/dusk/public/`\n\nDusk is a JavaScript package for jinsb. FlareStore cannot install it directly.\n\nThe public folder contains the complete static source. Its root holds repo.json. Only publish that folder. Add the hosted folder URL in jinsb Sources, then select Dusk. No separate Dusk app is required.

## Verification
Run node test.cjs with Node 18+ from this directory. To rebuild after changes, use Python 3 with the upstream 34306/jinsb tools/make_source.py script, passing source -o public. Increment the package version before republishing.

## Device test still needed
Set both hours equal, check each switch separately, change pages, then disable Dusk and verify visibility. Test the schedule with the host backgrounded. Timers depend on jinsb running. Newly drawn items may appear until the next 15-second refresh. Disable before closing the host. Disabling requests standard visibility, so avoid combining with LabelFade, NoPageDots or other tweaks that change the same properties. If the host stops abruptly, the changes can persist until the Home Screen redraws.
