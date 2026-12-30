(() => {
  const keys = ['sun','mon','tue','wed','thu','fri','sat'];
  const pad = n=>String(n).padStart(2,'0');
  const dayKey = d=>[d.getFullYear(),pad(d.getMonth()+1),pad(d.getDate())].join('-');
  const time = d=>pad(d.getHours())+':'+pad(d.getMinutes());
  function plan(now,read) {
    const day=new Date(now.getFullYear(),now.getMonth(),now.getDate()+1,12);
    const key=dayKey(day), weekday=keys[day.getDay()];
    let starts=String(read(weekday)||'').trim(), override=false;
    for (const row of String(read('dates')||'').split(/[;\n]/)) {
      if(!row.trim()) continue;
      const match=/^(\d{4}-\d\d-\d\d)\s+(.+)$/.exec(row.trim());
      if(!match || dayKey(new Date(match[1]+'T12:00:00'))!==match[1]) throw Error('Check override date');
      if(match[1]===key) {
        if(override) throw Error('Duplicate override');
        starts=match[2];override=true;
      }
    }
    function local(t) {
      if(!/^([01]?\d|2[0-3]):[0-5]\d$/.test(t)) throw Error('Use HH:mm');
      const [h,m]=t.split(':').map(Number), d=new Date(day);
      d.setHours(h,m,0,0);
      if(d.getHours()!==h || d.getMinutes()!==m || dayKey(d)!==key) throw Error('Skipped clock time');
      const later=new Date(+d+3600000);
      if(time(d)===time(later)) throw Error('Ambiguous clock time');
      return d;
    }
    const lead=Number(read('lead')??60);
    if(!Number.isInteger(lead)||lead<0||lead>720) throw Error('Check preparation time');
    const events=(!starts||/^off$/i.test(starts))?[]:starts.split(/[,\s]+/).map(local).filter(d=>d<day).sort((a,b)=>a-b);
    const wake=events.length?new Date(+events[0]-lead*60000):local(String(read('fallback')??'08:30').trim());
    if(dayKey(wake)!==key||wake<=now) throw Error('Wake falls today');
    local(time(wake)); // Reject a repeated wake time as well as a repeated event time.
    const tag=weekday[0].toUpperCase()+weekday.slice(1);
    return tag+' '+time(wake)+' · '+(events.length?'start '+time(events[0]):'fallback');
  }
  let active=true,label=null,last='';
  function remove() { if(label) label.removeFromSuperview(); label=null; }
  function refresh() {
    if(!active) return;
    let message;
    try { message=plan(new Date(),pref); } catch(e) { message=e.message; }
    const text='Plan · '+message;
    if(text!==last) { log('Daybreak: '+text+' (no alarm set)'); last=text; }
    if(!pref('show')) { remove(); return; }
    try {
      const dock=views('SBDockView').find(v=>v.window() && !v.isHidden());
      if(!dock) {remove();return;}
      const b=dock.bounds(),w=Math.min(238,b[2]-12);
      if(w<160) {remove();return;}
      if(label && !dock.isEqual_(label.superview())) remove();
      if(!label) {
        label=cls('UILabel').alloc().initWithFrame_([0,0,w,18]);
        label.setUserInteractionEnabled_(false);
        label.setTextAlignment_(1);
        label.setFont_(cls('UIFont').systemFontOfSize_(12));
        label.setTextColor_(cls('UIColor').whiteColor());
        label.setBackgroundColor_(cls('UIColor').colorWithWhite_alpha_(0,0.65));
        label.setAdjustsFontSizeToFitWidth_(true);
        label.layer().setCornerRadius_(9);
        label.setClipsToBounds_(true);
        dock.addSubview_(label);
        whenGone(label,'setHidden:',1);
      }
      label.setFrame_([(b[2]-w)/2,dock.clipsToBounds()?0:-20,w,18]);
      label.setText_(text);
    } catch(e) { remove();log('Daybreak display: '+String(e)); }
  }
  onPrefs(refresh);
  onSwitch(on=>{active=!!on;if(active)refresh();else remove();});
  every(60,refresh);
  refresh();
})();
