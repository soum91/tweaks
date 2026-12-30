const vm=require('node:vm'),fs=require('node:fs'),assert=require('node:assert/strict');
const entry=require('./public/repo.json').packages.find(e=>e.id==='dev.dusk.harbor');
const data=fs.readFileSync('public/'+entry.file);
assert.equal(require('node:crypto').createHash('sha256').update(data).digest('hex'),entry.sha256);
const pkg=JSON.parse(data);
assert.equal(pkg.script,fs.readFileSync('source/tweaks/Harbor/tweak.js','utf8'));
function run(width=360,stock=4,fail='',duo=false,nested=false){
 let cols=stock,tick,toggle,refresh,bar,count=4, rawGrid=4, temporary=false, editing=false;
 const logs=[],hooks={},prefs={size:80,divider:true,recents:false};
 const config={numberOfPortraitColumns:()=>cols,numberOfPortraitRows:()=>1,setNumberOfPortraitColumns_:v=>{if(fail!=='layout')cols=v}};
 const model={isEqual_:x=>x===model,numberOfIcons:()=>count,respondsToSelector_:()=>true,setGridSize_:g=>{rawGrid=g[0]}};
 for(const [key,fn] of Object.entries({gridSize:()=>[rawGrid,1],maxNumberOfIcons:()=>rawGrid,numberOfFreeSlots:()=>rawGrid-count}))
   model[key]=()=>hooks[key]?hooks[key](model,fn):fn();
 const apps=Array.from({length:6},(_,i)=>({
   matrix:[1,0,0,1,0,0],hash:()=>i,center:()=>[(i+.5)*(nested?50:width/6),34],
   respondsToSelector_:()=>true,isEditing:()=>editing,isKindOfClass_:()=>true,isHidden:()=>false,bounds:()=>[0,0,60,60],
   transform(){return this.matrix},setTransform_(t){this.matrix=t},get scale(){return this.matrix[0]},
   subviews(){throw Error('folder contents must stay untouched')}
 }));
 const wrapper={isHidden:()=>false,isKindOfClass_:()=>false,subviews:()=>apps.slice(0,count),convertPoint_toView_:p=>p};
 const list={respondsToSelector_:()=>false,window:()=>true,iconLocation:()=>'SBIconLocationDock',model:()=>model,layout:()=>({layoutConfiguration:()=>config}),bounds:()=>[0,0,width,68],subviews:()=>nested?[wrapper]:apps.slice(0,temporary?count-1:count),setIconsNeedLayout(){},layoutIconsNow(){},addSubview_(v){bar=v}};
 const ctx={device:{duo,model:'iPhone18,3'},log:x=>logs.push(x),pref:k=>prefs[k],onSwitch:f=>toggle=f,onPrefs:f=>refresh=f,every:(s,f)=>tick=f,whenGone(){},views:()=>[{iconLocation:()=>'SBIconLocationRoot'},list],hook:(c,k,f)=>{if(k===fail)return false;assert(!hooks[k]);hooks[k]=f;return true},
 cls:()=>({separatorColor:()=>1,alloc:()=>({initWithFrame_:()=>({setUserInteractionEnabled_(){},setBackgroundColor_(){},setFrame_(v){this.frame=v},removeFromSuperview(){bar=null}})})})};
 vm.runInNewContext(pkg.script,ctx);
 if(stock!==4 || fail || duo || width<270){assert([stock,6].includes(cols));assert(!logs.some(x=>x.includes('confirmed')));return}
 assert.equal(cols,6);assert.equal(model.maxNumberOfIcons(),6);assert.equal(model.numberOfFreeSlots(),2);
 const other={isEqual_:()=>false};for(const [key,f] of Object.entries(hooks)) { if(key==="setGridSize:") continue; assert.equal(f(other,()=>17),17); }
 if(nested) assert(apps.slice(0,4).every(x=>x.scale*60<=44.01));
 count=6;tick();assert.equal(model.numberOfFreeSlots(),0);assert(!bar,"Six pinned apps must stay in one group even with an old divider preference");
 assert(apps.every(x=>x.scale<=.8&&x.scale*60<width/6));
 temporary=true;
 for(let i=0;i<5;i++)tick();
 assert.equal(cols,6);assert.equal(model.maxNumberOfIcons(),6);
 temporary=false;editing=true;tick();
 assert.equal(cols,6);assert.equal(model.maxNumberOfIcons(),6);
 editing=false;cols=4;tick();assert.equal(cols,6);
 prefs.size=65;refresh();assert(!bar);assert.equal(apps[3].scale,.65);
 count=4;tick(); assert.equal(apps[5].scale,1);
 toggle(false);assert.equal(cols,4);assert.equal(model.maxNumberOfIcons(),4);assert(apps.every(x=>x.scale===1));
 toggle(true);assert.equal(cols,6);toggle(false);
}
for(let w=270;w<=450;w++)run(w);
run(360,4,'',false,true);run(260);run(350,5);run(370,4,'',true);
for(const fail of ['layout','gridSize','maxNumberOfIcons','numberOfFreeSlots'])run(360,4,fail);
console.log('Harbor mock tests passed: 181 widths, exclusions, failed setters/hooks, capacity, stale divider preference, scale, restore and re-enable');
