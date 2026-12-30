(() => {
  let enabled = true, labels = false, dots = false;
  function hour(key, fallback) {
    const n = Number(pref(key) ?? fallback);
    return Number.isInteger(n) && n >= 0 && n <= 23 ? n : fallback;
  }
  function update() {
    const h = new Date().getHours();
    const a = hour("start",22), b = hour("end",7);
    const active = enabled && (a === b || (a < b ? h >= a && h < b : h >= a || h < b));
    const hideLabels = active && Boolean(pref("labels") ?? true);
    const hideDots = active && Boolean(pref("dots") ?? true);
    if (hideLabels || labels) {
      for (const icon of views("SBIconView")) {
        icon.setIconLabelAlpha_(hideLabels ? 0 : 1);
      }
      labels = hideLabels;
    }
    if (hideDots || dots) {
      for (const control of views("SBIconListPageControl")) {
        if (Boolean(control.isHidden()) !== hideDots) control.setHidden_(hideDots);
      }
      dots = hideDots;
    }
  }
  onSwitch(value => { enabled = Boolean(value); update(); });
  onPrefs(update);
  every(15, () => { if (enabled) update(); });
  update();
})();
