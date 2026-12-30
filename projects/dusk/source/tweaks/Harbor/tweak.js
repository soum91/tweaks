(() => {
  // Keep the stock dock, its glass, and the system's real draggable icons.
  let state = null, enabled = true, installed = new Set(), busy = false;
  const say = s => log("Harbor: " + s);
  const supports = (v,k) => v && v.respondsToSelector_(k);
  function capacityHooks() {

    // Return the original value for every page, folder and non-dock model.
    const bind = (key,change) => {
      if (installed.has(key)) return;
      if (!hook("SBIconListModel",key,(self,orig) => {
        const stock = orig();
        return enabled && state && self.isEqual_(state.model) ? change(stock,self) : stock;
      })) throw Error("missing " + key);
      installed.add(key);
    };
    bind("gridSize", g => g && g[0] === 4 && g[1] === 1 ? [6,1] : g);
    bind("maxNumberOfIcons", n => n === 4 ? 6 : n);
    bind("numberOfFreeSlots", (n,m) => Math.max(0,6-m.numberOfIcons()));

  }
  function layout(list) {
    list.setIconsNeedLayout();
    list.layoutIconsNow();
  }
  function icons(s) {
    const klass = cls("SBIconView");
    const result = [];
    for (const v of s.list.subviews()) {
      if (v.isKindOfClass_(klass) && supports(v,"setIconContentScale:") &&
          supports(v,"iconContentScale")) result.push(v);
    }
    return result;
  }
  function style(s) {
    const width = s.list.bounds()[2];
    const scale = Math.min(Math.max(65,Math.min(90,Number(pref("size")) || 80))/100,
                           (width/6-4)/60);
    const items = icons(s);
    const next = new Map();
    for (const item of items) {
      const id = item.hash();
      const current = item.iconContentScale();
      if (!s.saved.has(id)) s.saved.set(id,{view:item,scale:current});
      next.set(id,s.saved.get(id));
      if (Math.abs(current-scale)>0.005) item.setIconContentScale_(scale);
    }
    for (const [id,entry] of s.saved) {
      if (!next.has(id)) entry.view.setIconContentScale_(entry.scale);
    }
    s.saved = next;
    if (pref("divider") && items.length === 6) {
      const pts = items.map(i=>i.center()).sort((a,b)=>a[0]-b[0]);
      const x = (pts[3][0]+pts[4][0])/2, y = pts[3][1];
      if (!s.bar) {
        s.bar = cls("UIView").alloc().initWithFrame_([0,0,1,34]);
        s.bar.setUserInteractionEnabled_(false);
        s.bar.setBackgroundColor_(cls("UIColor").separatorColor());
        s.list.addSubview_(s.bar);
        whenGone(s.bar,"setHidden:",1);
      }
      s.bar.setFrame_([Math.round(x),y-17,1,34]);
    } else if (s.bar) { s.bar.removeFromSuperview(); s.bar=null; }
  }
  function reset() {
    const s=state; state=null;
    if (!s) return;
    const safely = fn => { try { fn(); } catch(e) { say("reset: "+e); } };
    safely(()=>{ if (s.bar) s.bar.removeFromSuperview(); });
    for (const e of s.saved.values()) safely(()=>e.view.setIconContentScale_(e.scale));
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
        if (config.numberOfPortraitRows()!==1 || config.numberOfPortraitColumns()!==4 ||
            grid[0]!==4 || grid[1]!==1 || model.maxNumberOfIcons()!==4 ||
            model.numberOfIcons()>4 || list.bounds()[2]<270) throw Error("expected stock 4 x 1 dock. Disable Atria first");
        capacityHooks();
        state={list,model,config,saved:new Map(),bar:null};
        whenGone(config,"setNumberOfPortraitColumns:",4);
        config.setNumberOfPortraitColumns_(6);
        layout(list);
      }
      const s=state;
      if (!s.list.window() || !s.list.model().isEqual_(s.model)) throw Error("dock replaced, toggle Harbor again");
      const cfg=s.list.layout().layoutConfiguration();
      if (cfg.numberOfPortraitColumns()!==6 || s.model.gridSize()[0]!==6 ||
          s.model.maxNumberOfIcons()!==6 || s.model.numberOfFreeSlots()!==6-s.model.numberOfIcons())
        throw Error("six-slot check failed");
      style(s);
      if (!s.reported) { say("6 x 1 layout and capacity confirmed. Drag apps into the dock."); s.reported=true; }
    } catch(e) { reset(); say(String(e)); }
    finally {busy=false;}
  }
  onSwitch(on=>{enabled=Boolean(on); if (enabled) apply(); else reset();});
  onPrefs(apply);
  every(4,()=>{if (state && !busy && enabled) apply();});
  apply();
})();
