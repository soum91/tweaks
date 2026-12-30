const fs=require('node:fs'), vm=require('node:vm'), assert=require('node:assert/strict');
const entry=require('./public/repo.json').packages.find(x=>x.id==='dev.dusk.homescreen');
const data=fs.readFileSync('public/'+entry.file);
assert.equal(require('node:crypto').createHash('sha256').update(data).digest('hex'), entry.sha256);
const pkg=JSON.parse(data);
assert.equal(pkg.script,fs.readFileSync('source/tweaks/Dusk/tweak.js','utf8'));
const prefs=Object.fromEntries(pkg.prefs.map(x=>[x.key,x.default]));
let h=21, alpha=1, hidden=false, toggle, tick, refresh, reads=0;
const elements={SBIconView:[{setIconLabelAlpha_:v=>alpha=v}], SBIconListPageControl:[{isHidden:()=>hidden,setHidden_:v=>hidden=v}]};
vm.runInNewContext(pkg.script,{Date:class{getHours(){return h}},pref:k=>prefs[k],views:k=>{reads++;return elements[k]},onPrefs:f=>refresh=f,onSwitch:f=>toggle=f,every:(s,f)=>{assert.equal(s,15);tick=f}});
assert.equal(reads,0);
function check(a,b){assert.deepEqual([alpha,hidden],[a,b])}
h=22; tick();check(0,true);
prefs.labels=false;refresh();check(1,true);
prefs.labels=true;prefs.dots=false;refresh();check(0,false);
toggle(false);check(1,false);const prev=reads;tick();refresh();assert.equal(reads,prev);
prefs.dots=true;toggle(true);check(0,true);
for(let a=0;a<24;a++)for(let b=0;b<24;b++)for(h=0;h<24;h++){
  prefs.start=a;prefs.end=b;tick();
  const expected=(h-a+24)%24<((b-a+24)%24||24);
  check(expected?0:1,expected);
}
console.log('Passed 13,824 hourly combinations, toggles, preference changes, script match and checksum');
