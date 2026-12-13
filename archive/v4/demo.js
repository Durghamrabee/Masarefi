const sample={rows:[],log:[]},prefs={daily:'on',wallet:'كاش'};
function simDay(){return new Date(Date.now()+10800000).toISOString().slice(0,10)}
function simulate(a){
 const stamp=new Date(Date.now()+10800000).toISOString().replace('T',' ').slice(0,19);
 const x=action4_(sample,prefs,a,stamp,sample.rows.length+sample.log.length+100);
 if(x.row)sample.rows[x.index]=x.row;
 if(x.event){const [t,id,type,name,n,ref]=x.event;sample.log.push([t.slice(0,10),t.slice(11),type,name,n,ref,id])}
 if(x.backups)prefs.backups=x.backups;
 if(x.fx)prefs.fx=x.fx;
 if(x.setting)prefs.daily=x.setting;
 if(x.wallet)prefs.wallet=x.wallet;
 return {model:model4_(sample,prefs,simDay()),demo:true};
}
function demoBoot(){
 const day=simDay();
 for(const [name,n,w,time] of [['تصميم / محل علي',150000,'كاش','09:10'],['تصميم / محل علي',-25000,'كاش','09:25'],['غداء',-5000,'كاش','12:40'],['برمجة / متجر',80000,'زين كاش','14:15'],['بنزين',-10000,'كاش','16:00']])
  sample.rows.push(cashRow_({note:name,amount:n,wallet:w},day+' '+time,sample.rows.length+1));
 simulate({op:'newLoan',name:'أحمد',side:'لي',n:75000,due:day});
 simulate({op:'newLoan',name:'مكتب نور',side:'علي',n:40000,due:''});
 simulate({op:'newSub',name:'الإنترنت',months:1,n:35000,due:day});
 simulate({op:'newSub',name:'مساحة تخزين',months:12,n:21000,due:shift_(day.slice(0,7),1)+'-15'});
 return simulate({op:'newFee',name:'صيانة / محل النور',n:50000});
}
