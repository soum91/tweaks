(() => {
  // Keep the stock dock, its glass, and the system's real draggable icons.
  let state = null, enabled = true, installed = new Set(), busy = false;
  let pauseUntil = 0;
  const managedModels = [];
  const say = s => log("Harbor: " + s);
  function capacityHooks() {

    // Return the original value for every page, folder and non-dock model.
    const bind = (key,change) => {
      if (installed.has(key)) return;
      if (!hook("SBIconListModel",key,(self,orig) => {
        const stock = orig();
        return enabled && managedModels.some(model=>self.isEqual_(model)) ? change(stock,self) : stock;
      })) throw Error("missing " + key);
      installed.add(key);
    };
    bind("gridSize", g => g && g[0] === 4 && g[1] === 1 ? [6,1] : g);
    bind("maxNumberOfIcons", n => n === 4 ? 6 : n);
    bind("numberOfFreeSlots", (n,m) => Math.max(0,6-m.numberOfIcons()));
    if (!installed.has("setGridSize:")) {
      const ok=hook("SBIconListModel","setGridSize:",(self,original,grid)=>{
        const managed=enabled && managedModels.some(model=>self.isEqual_(model));
        return original(managed && grid[0]===4 && grid[1]===1 ? [6,1] : grid);
      });
      if (ok) installed.add("setGridSize:");
    }
    if (!installed.has("layout")) {
      const ok = hook("SBIconListView", "layout", (self, original) => {
        const result = original();
        if (enabled && state && self.isEqual_(state.list)) {
          const config = result.layoutConfiguration();
          if (config.numberOfPortraitColumns() === 4) config.setNumberOfPortraitColumns_(6);
        }
        return result;
      });
      if (ok) installed.add("layout");
    }

  }
  function layout(list) {
    list.setIconsNeedLayout();
    list.layoutIconsNow();
  }
  // Walk only this dock. Stop at each icon, including folders, so previews
  // inside a folder never get treated as additional dock items.
  function icons(s) {
    const klass = cls("SBIconView"), result = [];
    function visit(parent, depth) {
      for (const v of parent.subviews()) {
        if (v.isHidden()) continue;
        if (v.isKindOfClass_(klass)) {
          const b=v.bounds();
          if (b[2]<1 || b[3]<1) continue;
          const center = parent===s.list ? v.center() : parent.convertPoint_toView_(v.center(),s.list);
          result.push({view:v,x:center[0],y:center[1],width:Math.max(60,b[2])});
        } else if (depth<3) visit(v,depth+1);
      }
    }
    visit(s.list,0);
    return result.sort((a,b)=>a.x-b.x);
  }
  const identity = [1,0,0,1,0,0];
  const same = (a,b) => a && b && a.length===6 && a.every((n,i)=>Math.abs(n-b[i])<0.001);
  function restore(e) {
    if (same(e.view.transform(),e.applied)) e.view.setTransform_(e.original);
  }
  // Recents are separate controls. The six-item dock model stays unchanged.
  const recentHistory = [];
  const recentButtons = new Map();
  let previousFront = null;
  let actionHookReady = false;
  let recentsAvailable = false;
  let historyHookReady = false;
  const responds = (object, selector) => object && object.respondsToSelector_(selector);

  function remember(identifier) {
    if (typeof identifier !== "string" || !identifier || identifier === "com.apple.springboard") return;
    const old = recentHistory.indexOf(identifier);
    if (old !== -1) recentHistory.splice(old, 1);
    recentHistory.unshift(identifier);
    recentHistory.length = Math.min(recentHistory.length, 30);
  }

  function startRecents() {
    if (pref("recents") === false) return;
    if (!actionHookReady) {
      actionHookReady = hook("UIControl", "sendAction:to:forEvent:", (control, original, action, target, event) => {
        const identifier = recentButtons.get(control.hash());
        if (!identifier || !enabled || !state) return original(action, target, event);
        try {
          const springboard = cls("SpringBoard").sharedApplication();
          pauseUntil = Date.now() + 2500;
          hideRecents(state);
          springboard.launchApplicationWithIdentifier_suspended_(identifier, false);
        } catch (error) {
          say("recent app launch failed: " + String(error));
        }
      });
    }
    let launchHookReady = installed.has("launch");
    if (!launchHookReady) {
      for (const selector of ["_handleTap", "_handleTapWithModifierFlags:"]) {
        const ok = hook("SBIconView", selector, (icon, original, ...args) => {
          pauseUntil = Date.now() + 2500;
          if (state) hideRecents(state);
          return original(...args);
        });
        launchHookReady = launchHookReady || ok;
      }
      if (launchHookReady) installed.add("launch");
      for (const selector of ["setEditing:", "setEditing:animated:"]) {
        hook("SBIconView", selector, (icon, original, ...args) => {
          pauseUntil = Date.now() + 2500;
          if (state) hideRecents(state);
          return original(...args);
        });
      }
    }
    const springboard = cls("SpringBoard").sharedApplication();
    const imageClass = cls("UIImage");
    recentsAvailable = Boolean(actionHookReady && launchHookReady &&
      responds(springboard, "_accessibilityFrontMostApplication") &&
      responds(springboard, "launchApplicationWithIdentifier:suspended:") &&
      responds(imageClass, "_applicationIconImageForBundleIdentifier:format:scale:"));
    if (!recentsAvailable) {
      say("recent-app interfaces unavailable; six pinned slots remain active");
      return;
    }
    if (!historyHookReady) {
      historyHookReady = hook("SBRecentDisplayItemsController", "_addOrMoveDisplayItemToFront:", (controller, original, item) => {
        const result = original(item);
        try {
          if (enabled && pref("recents") !== false && responds(item, "bundleIdentifier")) {
            remember(item.bundleIdentifier());
          }
        } catch (_) { /* Foreground sampling remains available. */ }
        return result;
      });
    }
  }

  function sampleFrontApp() {
    if (!enabled || !recentsAvailable || pref("recents") === false) return;
    try {
      const app = cls("SpringBoard").sharedApplication()._accessibilityFrontMostApplication();
      const identifier = responds(app, "bundleIdentifier") ? app.bundleIdentifier() : null;
      if (identifier !== previousFront) {
        previousFront = identifier;
        if (identifier) remember(identifier);
      }
    } catch (error) {
      recentsAvailable = false;
      say("foreground sampling stopped: " + String(error));
    }
  }

  function pinnedIdentifiers(items) {
    const identifiers = new Set();
    for (const {view} of items) {
      if (!responds(view, "applicationBundleIdentifierForShortcuts")) {
        throw Error("pinned app identifiers unavailable");
      }
      const identifier = view.applicationBundleIdentifierForShortcuts();
      if (typeof identifier === "string" && identifier) identifiers.add(identifier);
    }
    return identifiers;
  }

  function hideRecents(s) {
    if (!s.recentPanel) return;
    for (const button of s.recentPanel.buttons) {
      recentButtons.delete(button.hash());
      button.removeTarget_action_forControlEvents_(button, "setNeedsDisplay", 64);
    }
    s.recentPanel.view.removeFromSuperview();
    const current = s.list.transform();
    if (same(current, s.recentPanel.applied)) s.list.setTransform_(s.recentPanel.original);
    s.recentPanel = null;
  }

  function renderRecents(s, items, iconScale) {
    if (!recentsAvailable || pref("recents") === false) { hideRecents(s); return; }
    if (Date.now() < pauseUntil || previousFront ||
        items.some(({view})=>responds(view,"isEditing") && view.isEditing())) {
      hideRecents(s);
      return;
    }
    const pinned = pinnedIdentifiers(items);
    const chosen = recentHistory.filter(identifier => !pinned.has(identifier)).slice(0, 2);
    if (!chosen.length) { hideRecents(s); return; }
    const parent = s.list.superview();
    if (!parent) { hideRecents(s); return; }
    const current = s.list.transform();
    if (!s.recentPanel && !same(current, identity)) return;
    if (s.recentPanel && !parent.isEqual_(s.recentPanel.view.superview())) hideRecents(s);
    if (s.recentPanel && !same(current, s.recentPanel.applied) && !same(current, identity)) {
      hideRecents(s);
      return;
    }
    const bounds = s.list.bounds();
    let frame = s.list.convertRect_toView_(bounds, parent);
    const ratio = 0.72;
    if (s.recentPanel && same(current, s.recentPanel.applied)) {
      const height = frame[3] / ratio;
      frame = [frame[0], frame[1] - (height - frame[3]) / 2, frame[2] / ratio, height];
    }
    const applied = [ratio, 0, 0, ratio, -(1 - ratio) * bounds[2] / 2, 0];
    if (!s.recentPanel) {
      const panel = cls("UIView").alloc().initWithFrame_([0, 0, 1, 1]);
      parent.addSubview_(panel);
      whenGone(panel, "setHidden:", 1);
      s.recentPanel = {view:panel, buttons:[], original:s.list.transform(), applied};
    }
    const panel = s.recentPanel;
    const panelWidth = frame[2] * (1 - ratio) - 4;
    panel.view.setFrame_([frame[0] + frame[2] * ratio + 4, frame[1], panelWidth, frame[3]]);
    if (!same(s.list.transform(), applied)) s.list.setTransform_(applied);
    panel.applied = applied;
    if (panel.key === chosen.join("|") && panel.width === panelWidth && panel.height === frame[3] && panel.iconScale === iconScale) return;

    for (const button of panel.buttons) {
      recentButtons.delete(button.hash());
      button.removeTarget_action_forControlEvents_(button, "setNeedsDisplay", 64);
      button.removeFromSuperview();
    }
    panel.buttons = [];
    const size = Math.min(42, (panelWidth - 8) / 2, frame[3] - 8, 60 * iconScale * ratio);
    for (let index = 0; index < chosen.length; index++) {
      const identifier = chosen[index];
      const image = cls("UIImage")._applicationIconImageForBundleIdentifier_format_scale_(identifier, 2, device.scale || 3);
      if (!image) continue;
      const button = cls("UIButton").buttonWithType_(0);
      button.setFrame_([4 + index * (panelWidth / 2), (frame[3] - size) / 2, size, size]);
      button.setImage_forState_(image, 0);
      button.imageView().setContentMode_(1);
      button.setAccessibilityLabel_("Recent app " + identifier);
      // Harmless existing selector provides a target-action entry point.
      // Our scoped UIControl hook handles this button's launch.
      button.addTarget_action_forControlEvents_(button, "setNeedsDisplay", 64);
      panel.buttons.push(button);
      recentButtons.set(button.hash(), identifier);
      panel.view.addSubview_(button);
    }
    if (!panel.buttons.length) { hideRecents(s); return; }
    panel.key = chosen.join("|");
    panel.width = panelWidth;
    panel.height = frame[3];
    panel.iconScale = iconScale;
  }
  function style(s) {
    const items=icons(s), count=s.model.numberOfIcons();
    if (items.length!==count || items.some(({view})=>responds(view,"isEditing") && view.isEditing())) {
      hideRecents(s);
      return false;
    }
    s.misses=0;
    let pitch=s.list.bounds()[2]/6;
    for(let i=1;i<items.length;i++) pitch=Math.min(pitch,items[i].x-items[i-1].x);
    if (pitch<30) return false; // icons crossing during drag
    const target=Math.max(55,Math.min(90,Number(pref("size"))||76))/100;
    const scale=Math.min(target,(pitch-6)/Math.max(60,...items.map(i=>i.width)));
    const applied=[scale,0,0,scale,0,0];
    const keep=new Set();
    for (const {view} of items) {
      const id=view.hash(), current=view.transform();
      keep.add(id);
      let e=s.saved.get(id);
      if (!same(current,identity) && !same(current,e?.applied) && !same(current,applied)) continue;
      if (!e) { e={view,original:same(current,applied)?identity:current}; s.saved.set(id,e); }
      e.applied=applied;
      if (!same(current,applied)) view.setTransform_(applied);
    }
    for (const [id,e] of s.saved) if (!keep.has(id)) { restore(e); s.saved.delete(id); }
    if (s.last!==count) {
      say(count+" dock items, pitch "+pitch.toFixed(1)+", scale "+scale.toFixed(2));
      s.last=count;
    }
    try { renderRecents(s, items, scale); }
    catch (error) {
      hideRecents(s);
      recentsAvailable = false;
      say("recent display stopped: " + String(error));
    }
    return true;
  }
  function reset() {
    const s=state;
    if (!s) return;
    hideRecents(s);
    if (s.model.numberOfIcons()>4) {
      say("Six-slot layout retained. Move extra pinned apps out before restoring four slots.");
      return;
    }
    state=null;
    const safely = fn => { try { fn(); } catch(e) { say("reset: "+e); } };
    for (const e of s.saved.values()) safely(()=>restore(e));
    const previousModels=managedModels.splice(0);
    for (const model of previousModels) safely(()=>{
      if (model.numberOfIcons()<=4) model.setGridSize_([4,1]);
    });
    safely(()=>s.config.setNumberOfPortraitColumns_(4));
    safely(()=>layout(s.list));
  }
  function apply() {
    if (busy || !enabled) return;
    busy=true;
    try {
      if (device.duo || !String(device.model).startsWith("iPhone")) throw Error("requires a regular iPhone");
      if (!state) {
        const docks=views("SBIconListView").filter(v=>v.iconLocation()==="SBIconLocationDock" && v.window());
        if (docks.length!==1) throw Error("expected one visible iPhone dock, found "+docks.length);
        const list=docks[0], model=list.model(), config=list.layout().layoutConfiguration();
        const grid=model.gridSize();
        if (config.numberOfPortraitRows()!==1 || !([4,6].includes(config.numberOfPortraitColumns())) ||
            !([4,6].includes(grid[0])) || grid[1]!==1 || !([4,6].includes(model.maxNumberOfIcons())) ||
            model.numberOfIcons()>6 || list.bounds()[2]<270) throw Error("expected stock 4 x 1 dock. Disable Atria first");
        if (!responds(model,"setGridSize:")) throw Error("Native dock grid setter unavailable");
        capacityHooks();
        try { startRecents(); } catch (error) { say("recent setup: " + String(error)); }
        state={list,model,config,misses:0,saved:new Map(),recentPanel:null};
        if (responds(list,"transform")) {
          const legacy=[0.72,0,0,0.72,-0.28*list.bounds()[2]/2,0];
          if (same(list.transform(),legacy)) list.setTransform_(identity);
        }
        managedModels.push(model);
        model.setGridSize_([6,1]);
        config.setNumberOfPortraitColumns_(6);
        layout(list);
      }
      const s=state;
      if (!s.list.window()) return;
      const currentModel=s.list.model();
      if (!currentModel.isEqual_(s.model)) {
        if (!responds(currentModel,"setGridSize:")) { hideRecents(s); return; }
        managedModels.push(currentModel);
        s.model=currentModel;
        currentModel.setGridSize_([6,1]);
      }
      const cfg=s.list.layout().layoutConfiguration();
      if (cfg.numberOfPortraitRows()!==1) { hideRecents(s); return; }
      if (cfg.numberOfPortraitColumns()===4) cfg.setNumberOfPortraitColumns_(6);
      s.config=cfg;
      if (s.model.gridSize()[0]===4) s.model.setGridSize_([6,1]);
      if (cfg.numberOfPortraitColumns()!==6 || s.model.gridSize()[0]!==6 ||
          s.model.maxNumberOfIcons()!==6 || s.model.numberOfFreeSlots()!==6-s.model.numberOfIcons())
        throw Error("six-slot check failed");
      if (!style(s)) return;
      if (!s.reported) { say("6 x 1 layout and capacity confirmed. Drag apps into the dock."); s.reported=true; }
    } catch(e) {
      if (state) {
        try {
          hideRecents(state);
          if (!state.reported && state.model.numberOfIcons()<=4) reset();
        } catch (_) {}
      }
      say(String(e));
    }
    finally {busy=false;}
  }
  onSwitch(on=>{enabled=Boolean(on); if (enabled) apply(); else reset();});
  onPrefs(()=>{
    try { startRecents(); } catch (error) { say("recent setup: " + String(error)); }
    apply();
  });
  every(2,()=>{
    sampleFrontApp();
    if (state && !busy && enabled) apply();
  });
  apply();
})();
