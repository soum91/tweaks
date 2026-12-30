const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const source = fs.readFileSync('source/tweaks/Harbor/tweak.js', 'utf8');

function scenario(unavailable = false) {
  const identity = [1, 0, 0, 1, 0, 0];
  const hooks = new Map();
  const prefs = {size:76, recents:true};
  const logs = [];
  const launches = [];
  let serial = 100;
  let front = null;
  let milliseconds = Date.now();
  let count = 4;
  let columns = 4;
  let rawGrid = 4;
  let editing = false;
  let tick, toggle, refresh;

  function view(kind = 'UIView') {
    const instance = {
      id: serial++, kind, matrix: identity.slice(), frame: [0,0,360,68], children: [],
      hash() { return this.id; },
      respondsToSelector_() { return true; },
      isEqual_(other) { return this === other; },
      isHidden() { return false; },
      isKindOfClass_(klass) { return this.kind === klass.name; },
      window() { return true; },
      superview() { return this.parent; },
      subviews() { return this.children; },
      addSubview_(child) { child.parent=this;this.children.push(child); },
      removeFromSuperview() { this.parent.children=this.parent.children.filter(x=>x!==this);this.parent=null; },
      bounds() { return [0,0,this.frame[2],this.frame[3]]; },
      setFrame_(frame) { this.frame=Array.from(frame); },
      transform() { return this.matrix; },
      setTransform_(matrix) { this.matrix=Array.from(matrix); },
      convertRect_toView_(rect) {
        const [a,b,c,d,tx,ty]=this.matrix;
        return [rect[0]+(1-a)*rect[2]/2+tx,rect[1]+(1-d)*rect[3]/2+ty,rect[2]*a,rect[3]*d];
      },
      setUserInteractionEnabled_() {},
      setImage_forState_() {},
      imageView() { return {setContentMode_(){}}; },
      setAccessibilityLabel_(text) { this.label=text; },
      addTarget_action_forControlEvents_() { this.targeted=true; },
      removeTarget_action_forControlEvents_() { this.targeted=false; }
    };
    return instance;
  }
  const parent = view();
  const list = view();
  parent.addSubview_(list);
  const model = {numberOfIcons:()=>count,isEqual_:other=>other===model,respondsToSelector_:()=>true,setGridSize_:g=>{rawGrid=g[0]}};
  const configuration = {
    numberOfPortraitRows:()=>1,
    numberOfPortraitColumns:()=>columns,
    setNumberOfPortraitColumns_:value=>columns=value
  };
  const stock = {gridSize:()=>[rawGrid,1],maxNumberOfIcons:()=>rawGrid,numberOfFreeSlots:()=>rawGrid-count};
  for(const selector of Object.keys(stock)) {
    model[selector]=()=>hooks.get('SBIconListModel.'+selector)?.(model,stock[selector])??stock[selector]();
  }
  Object.assign(list,{
    iconLocation:()=>'SBIconLocationDock', model:()=>model,
    layout:()=>({layoutConfiguration:()=>configuration}),
    setIconsNeedLayout(){},layoutIconsNow(){},
    subviews:()=>icons.slice(0,count)
  });
  const icons = Array.from({length:6},(_,i)=>{
    const icon=view('SBIconView');
    icon.isEditing=()=>editing;
    icon.center=()=>[(i+.5)*60,34];
    icon.frame=[0,0,60,60];
    icon.applicationBundleIdentifierForShortcuts=()=>i===0?'app.pinned':null;
    return icon;
  });
  const springboard = {
    respondsToSelector_:()=>!unavailable,
    _accessibilityFrontMostApplication:()=>front ? {
      respondsToSelector_:()=>true,bundleIdentifier:()=>front
    } : null,
    launchApplicationWithIdentifier_suspended_:(id,suspended)=>launches.push([id,suspended])
  };
  const imageClass = {
    respondsToSelector_:()=>true,
    _applicationIconImageForBundleIdentifier_format_scale_:id=>({id})
  };
  const classes = {
    SBIconView:{name:'SBIconView'},SpringBoard:{sharedApplication:()=>springboard},
    UIImage:imageClass,UIView:{alloc:()=>({initWithFrame_:frame=>{
      const result=view();result.setFrame_(frame);return result;
    }})},
    UIButton:{buttonWithType_:()=>view('UIButton')}
  };
  vm.runInNewContext(source,{
    Date: class extends Date { static now() { return milliseconds; } },
    device:{model:'iPhone18,3',scale:3},cls:name=>classes[name],
    hook:(name,selector,callback)=>{hooks.set(name+'.'+selector,callback);return true;},
    views:()=>[list],pref:key=>prefs[key],log:text=>logs.push(text),whenGone(){},
    every:(seconds,fn)=>tick=fn,onSwitch:fn=>toggle=fn,onPrefs:fn=>refresh=fn
  });
  const buttons=()=>parent.children.flatMap(child=>child.children).filter(child=>child.kind==='UIButton');
  const open=id=>{front=id;tick();front=null;tick();};
  assert.equal(columns,6);
  open('app.pinned');
  assert.equal(buttons().length,0);
  open('app.one');
  if(unavailable) {
    assert.equal(buttons().length,0);
    assert.deepEqual(list.matrix,identity);
    toggle(false);
    assert.equal(columns,4);
    return;
  }
  assert.equal(buttons().length,1);
  open('app.two');
  open('app.three');
  assert.deepEqual(buttons().map(button=>button.label),['Recent app app.three','Recent app app.two']);
  open('app.two');
  assert.deepEqual(buttons().map(button=>button.label),['Recent app app.two','Recent app app.three']);
  assert.equal(count,4,'Recents must never insert icons into the pinned model');
  count=6;tick();
  assert.equal(model.maxNumberOfIcons(),6);
  assert.equal(model.numberOfFreeSlots(),0);
  const tap=hooks.get('UIControl.sendAction:to:forEvent:');
  let originalCalls=0;
  tap(buttons()[0],()=>originalCalls++,'setNeedsDisplay',null,null);
  assert.deepEqual(launches,[['app.two',false]]);
  assert.equal(originalCalls,0);
  tap(view(),()=>originalCalls++,'setNeedsDisplay',null,null);
  assert.equal(originalCalls,1,'Other controls must pass through');
  assert.equal(buttons().length,0,'Hide recents before starting a native launch');
  assert.equal(model.maxNumberOfIcons(),6,'Launching must retain six pinned slots');
  milliseconds+=3000;tick();
  const rect=parent.children.find(child=>child!==list).frame;
  assert(rect[0]>=360*.72);
  assert(list.matrix[0]===.72);
  assert(Math.abs(buttons()[0].frame[2]-icons[0].matrix[0]*60*.72)<0.001);
  hooks.get('SBIconView._handleTap')(icons[0],()=>{});
  assert.equal(buttons().length,0);
  assert.equal(columns,6);
  milliseconds+=3000;tick();
  editing=true;tick();
  assert.equal(buttons().length,0);
  assert.equal(model.maxNumberOfIcons(),6);
  editing=false;tick();
  assert.equal(buttons().length,2);
  // Enabling/disabling recents restores the original list independently.
  prefs.recents=false;refresh();
  assert.equal(buttons().length,0);
  assert.deepEqual(list.matrix,identity);
  prefs.recents=true;refresh();
  assert.equal(buttons().length,2);
  toggle(false);
  assert.equal(columns,6,'Disabling with six pins must preserve capacity');
  assert.equal(model.maxNumberOfIcons(),6);
  toggle(true);
  count=4;
  toggle(false);
  assert.equal(buttons().length,0);
  assert.deepEqual(list.matrix,identity);
  assert.equal(columns,4);
  const before=launches.length;
  tick();
  assert.equal(launches.length,before);
  count=4;toggle(true);
  assert.equal(columns,6);
  assert.equal(buttons().length,2);
  toggle(false);
}
scenario();
scenario(true);
console.log('Recents PASS: usage order, duplicates, pinned filtering, two-slot limit, tap launch, other controls, restoration and missing interfaces');
