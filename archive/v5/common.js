function addDays5_(date,n){return new Date(Date.parse(date)+n*86400000).toISOString().slice(0,10)}
function distance5_(d,t){return Math.round((Date.parse(t)-Date.parse(d))/86400000)}
function split5_(n,p){
  const parts=p.map(v=>Math.floor(n*v/100)),order=p.map((v,i)=>[i,n*v%100]).sort((a,b)=>b[1]-a[1]);
  const rest=n-parts.reduce((a,b)=>a+b,0);
  for(let i=0;i<rest;i++)parts[order[i][0]]++;
  return parts;
}
function subscriptionDates5_(m,from,until){
  const paid=new Set(m.rows.filter(r=>r.ref&&!r.deleted).map(r=>r.ref)),out=[];
  for(const s of m.subs){
    if(s.stopped)continue;
    const start=s.legacy?m.day.slice(0,7):s.start.slice(0,7),d=s.legacy?s.anchor:Number(s.start.slice(8));
    const diff=12*(+from.slice(0,4)-Number(start.slice(0,4)))+Number(from.slice(5,7))-Number(start.slice(5,7));
    for(let off=Math.max(0,Math.floor(diff/s.months))*s.months;off<2400;off+=s.months){
      const month=shift_(start,off),date=when_(month,d);
      if(date>until)break;
      const key=s.legacy?month+'|'+s.name:'sub:'+s.id+':'+date;
      if(date>=from&&!paid.has(key))out.push({date,n:s.n,name:s.name,id:s.id,key});
    }
  }
  return out.sort((a,b)=>a.date.localeCompare(b.date));
}
