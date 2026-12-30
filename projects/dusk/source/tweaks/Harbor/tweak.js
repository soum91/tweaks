(() => {
  // Keep the stock dock, its glass, and the system's real draggable icons.
  let state = null, enabled = true, installed = new Set(), busy = false;
  const say = s => log("Harbor: " + s);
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
  function style(s) {
    const items=icons(s), count=s.model.numberOfIcons();
    if (items.length!==count) {
      if (++s.misses>=3) throw Error("found "+items.length+" views for "+count+" items");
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
      if (!same(current,identity) && !same(current,e?.applied)) continue;
      if (!e) { e={view,original:current}; s.saved.set(id,e); }
      e.applied=applied;
      if (!same(current,applied)) view.setTransform_(applied);
    }
    for (const [id,e] of s.saved) if (!keep.has(id)) { restore(e); s.saved.delete(id); }
    if (pref("divider") && items.length===6) {
      const x=(items[3].x+items[4].x)/2, y=items[3].y;
      if (!s.bar) {
        s.bar=cls("UIView").alloc().initWithFrame_([0,0,1,34]);
        s.bar.setUserInteractionEnabled_(false);
        s.bar.setBackgroundColor_(cls("UIColor").separatorColor());
        s.list.addSubview_(s.bar);
        whenGone(s.bar,"setHidden:",1);
      }
      s.bar.setFrame_([Math.round(x),y-17,1,34]);
    } else if (s.bar) { s.bar.removeFromSuperview(); s.bar=null; }
    if (s.last!==count) {
      say(count+" dock items, pitch "+pitch.toFixed(1)+", scale "+scale.toFixed(2));
      s.last=count;
    }
    return true;
  }
  function reset() {
    const s=state; state=null;
    if (!s) return;
    const safely = fn => { try { fn(); } catch(e) { say("reset: "+e); } };
    safely(()=>{ if (s.bar) s.bar.removeFromSuperview(); });
    for (const e of s.saved.values()) safely(()=>restore(e));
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
        state={list,model,config,misses:0,saved:new Map(),bar:null};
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
      if (!style(s)) return;
      if (!s.reported) { say("6 x 1 layout and capacity confirmed. Drag apps into the dock."); s.reported=true; }
    } catch(e) { reset(); say(String(e)); }
    finally {busy=false;}
  }
  onSwitch(on=>{enabled=Boolean(on); if (enabled) apply(); else reset();});
  onPrefs(apply);
  every(2,()=>{if (state && !busy && enabled) apply();});
  apply();
})();
