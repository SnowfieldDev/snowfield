// WAFFENBAUER (COD-Mobile-Stil): Aufsätze + drehbare 3D-Ansicht im Arsenal. Liegt neben index.html.
(()=>{
const OPT={mag:[['std','Standard-Magazin',0,{}],['ext','Erweitertes Magazin',150,{mag:1.4,rl:1.15},'+40% Magazin · langsamer nachladen'],['fast','Schnellmagazin',150,{rl:.75},'25% schneller nachladen'],['drum','Trommelmagazin',300,{mag:2,rl:1.35},'+100% Magazin · deutlich langsamer nachladen']],
bar:[['std','Standard-Lauf',0,{}],['long','Langer Lauf',200,{rg:1.25,sp:.9},'+25% Reichweite · etwas weniger Streuung'],['comp','Kompensator',200,{sp:.7},'30% weniger Streuung']],
grip:[['std','Kein Griff',0,{}],['vert','Vordergriff',150,{sp:.85},'15% weniger Streuung'],['ang','Winkelgriff',150,{sp:.92,rl:.92},'Etwas stabiler · schneller nachladen']]},
NM={mag:'MAGAZIN',bar:'LAUF',grip:'GRIFF'};
S.gs=S.gs&&typeof S.gs=='object'?S.gs:{};S.gsOwn=Array.isArray(S.gsOwn)?S.gsOwn:[];
const cur=id=>Object.assign({mag:'std',bar:'std',grip:'std'},S.gs[id]),def=(t,k)=>OPT[t].find(o=>o[0]==k)||OPT[t][0];
function mul(id){const a=cur(id),m={mag:1,rl:1,rg:1,sp:1};for(const t in OPT){const o=def(t,a[t])[3];for(const k in o)m[k]*=o[k]}return m}
const oal=applyLoadout;applyLoadout=function(){oal.apply(this,arguments);for(let i=0;i<4;i++){const m=mul(S.load[i]);W0[i].mag=Math.max(1,Math.round(W0[i].mag*m.mag));W0[i].rl*=m.rl;W[i].rg*=m.rg;W[i].sp*=m.sp}applyUp()};
const GS={r:null,ry:.9,drag:0,on:0,pv:null};
function stage(el,cat,a){
 if(!GS.r){const r=GS.r=new THREE.WebGLRenderer({antialias:true,alpha:true});r.setPixelRatio(Math.min(2,devicePixelRatio));r.setSize(320,170);GS.sc=new THREE.Scene();GS.sc.add(new THREE.AmbientLight(0xffffff,1.1));const d=new THREE.DirectionalLight(0xffffff,1.4);d.position.set(3,4,5);GS.sc.add(d);GS.cam=new THREE.PerspectiveCamera(30,320/170,.1,50);GS.cam.position.set(0,.5,6.4);GS.cam.lookAt(0,0,0);const c=r.domElement;c.style.cssText='width:100%;max-width:320px;cursor:grab;touch-action:none';c.onpointerdown=e=>{GS.drag=e.clientX;c.setPointerCapture(e.pointerId)};c.onpointermove=e=>{if(GS.drag){GS.ry+=(e.clientX-GS.drag)*.012;GS.drag=e.clientX}};c.onpointerup=()=>GS.drag=0}
 if(GS.pv)GS.sc.remove(GS.pv);
 const pv=GS.pv=new THREE.Group(),inner=new THREE.Group(),g=mkVG(cat);inner.add(g);pv.add(inner);GS.sc.add(pv);inner.updateMatrixWorld(true);
 const bb=new THREE.Box3().setFromObject(g),sz=bb.getSize(new THREE.Vector3()),u=Math.max(sz.z,.01),cx=(bb.min.x+bb.max.x)/2,cy=(bb.min.y+bb.max.y)/2,mt=c=>new THREE.MeshLambertMaterial({color:c}),add=(w,h,d,x,y,z,c)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),mt(c||0x2a2d30));m.position.set(x,y,z);inner.add(m)};
 if(a.mag!='std')add(u*(a.mag=='drum'?.12:.05),u*(a.mag=='ext'?.2:a.mag=='drum'?.16:.14),u*(a.mag=='drum'?.12:.06),cx,bb.min.y-u*.06,bb.min.z+u*.55,a.mag=='fast'?0x3a6a9a:0x2a2d30);
 if(a.bar=='long')add(u*.03,u*.03,u*.2,cx,cy+u*.02,bb.min.z-u*.1,0x4a4f55);if(a.bar=='comp')add(u*.05,u*.05,u*.06,cx,cy+u*.02,bb.min.z-u*.03,0x6a6f75);
 if(a.grip!='std')add(u*.035,u*.12,u*.035,cx,bb.min.y-u*.04,bb.min.z+u*.25,a.grip=='ang'?0x6a4a2a:0x2a2d30);
 const b2=new THREE.Box3().setFromObject(inner),c2=b2.getCenter(new THREE.Vector3()),s2=b2.getSize(new THREE.Vector3());inner.position.sub(c2);pv.scale.setScalar(3/Math.max(s2.x,s2.y,s2.z,.01));
 el.innerHTML='';el.appendChild(GS.r.domElement);
 if(!GS.on){GS.on=1;(function L(){if(!GS.r.domElement.isConnected){GS.on=0;return}requestAnimationFrame(L);if(!GS.drag)GS.ry+=.008;GS.pv.rotation.y=GS.ry;GS.r.render(GS.sc,GS.cam)})()}}
function deco(){const i=ARSEL.slot;if(i==4)return;const c=CATM[S.load[i]],a=cur(c.id),big=document.querySelector('.ar-big'),att=document.querySelector('.ar-att'),tabs=att&&att.querySelector('.ar-tabs');
 if(big)try{stage(big,c,a)}catch(e){console.error('3D-Ansicht',e)}
 if(!tabs)return;const t=document.createElement('button');t.textContent='AUFSÄTZE';t.className=ARSEL.tab=='att'?'on':'';t.onclick=()=>arsenal(i,'','att');tabs.appendChild(t);
 if(ARSEL.tab!='att')return;[...att.children].forEach(n=>n!==tabs&&n.remove());
 att.insertAdjacentHTML('beforeend',Object.keys(OPT).map(k=>`<small style="display:block;margin:6px 0 2px">${NM[k]}</small>`+OPT[k].map(o=>{const key=k+':'+o[0],own=o[2]==0||S.gsOwn.includes(key),on=a[k]==o[0];return`<button class="ar-it${on?' on':''}" style="--rc:${on?'#ffd36b':'#55b7ff'}" onclick="gsPick('${k}','${o[0]}')"><b>${o[1]}</b><small>${o[4]||''}</small>${on?'<em>AKTIV</em>':own?'<em>ANLEGEN</em>':'<em>◎ '+o[2]+'</em>'}</button>`}).join('')).join(''))}
window.gsPick=(k,v)=>{const i=ARSEL.slot,id=S.load[i],o=def(k,v),key=k+':'+v;if(o[2]>0&&!S.gsOwn.includes(key)){if(S.coins<o[2])return arsenal(i,'Nicht genug Coins – dir fehlen '+(o[2]-S.coins)+'.');S.coins-=o[2];S.gsOwn.push(key)}S.gs[id]=Object.assign(cur(id),{[k]:v});save();applyLoadout();arsenal(i,'')};
const oa=arsenal;arsenal=function(slot,note,tab){if(tab=='att')ARSEL.tab='att';oa.apply(this,arguments);try{deco()}catch(e){console.error(e)}};

// ---- WAFFEN-SHOP als Waffenbauer (COD-Mobile-Stil) ----
const GSEL={slot:0,tab:'scope'},TABS=[['scope','VISIER'],['mag','MAGAZIN'],['bar','LAUF'],['grip','GRIFF'],['up','UPGRADE']];
window.gsSel=(i,t)=>{if(i!==null&&i!==undefined)GSEL.slot=i;if(t)GSEL.tab=t;shop()};
window.gsEq=(i,id)=>{if(CATM[id]&&CATM[id].s==i&&S.own.includes(id)){S.load[i]=id;applyLoadout();save();shop(CATM[id].n+' ausgerüstet.')}else shop()};
window.gsScope=id=>{const c=CATM[S.load[GSEL.slot]],o=SCOPM[id];if(!o)return;if(!S.scopeOwn.includes(id)){if(S.coins<o.p)return shop('Nicht genug Coins – dir fehlen '+(o.p-S.coins)+'.');S.coins-=o.p;S.scopeOwn.push(id)}S.scopes[c.id]=id;save();applyLoadout();shop(o.n+' montiert.')};
window.gsBuy=(k,v)=>{const id=S.load[GSEL.slot],o=def(k,v),key=k+':'+v;if(o[2]>0&&!S.gsOwn.includes(key)){if(S.coins<o[2])return shop('Nicht genug Coins – dir fehlen '+(o[2]-S.coins)+'.');S.coins-=o[2];S.gsOwn.push(key)}S.gs[id]=Object.assign(cur(id),{[k]:v});save();applyLoadout();shop(o[1]+' montiert.')};
window.shop=function(note){
 const i=Math.min(3,GSEL.slot),c=CATM[S.load[i]],a=cur(c.id),sc=scopeOf(c.id),tab=GSEL.tab,L=S.up[i]|0,max=L>=3,uc=UPC[L],w=W[i],r2=x=>Math.round(x*100)/100,
 list=CAT.filter(x=>x.s==i).map(x=>{const h=S.own.includes(x.id);return`<button class="ar-w${x.id==c.id?' on':''}${h?'':' lock'}" style="--rc:${RAR[x.q].c}" onclick="${h?`gsEq(${i},'${x.id}')`:'locker()'}">${wSVG(x,30)}<span>${h?x.n:'GESPERRT'}</span></button>`}).join('');
 let items;
 if(tab=='scope')items=SCOPES.map(o=>{const own=S.scopeOwn.includes(o.id),on=sc.id==o.id;return`<button class="ar-it${on?' on':''}" style="--rc:${on?'#ffd36b':'#55b7ff'}" onclick="gsScope('${o.id}')"><span class="sw ov">${o.zm?'×'+(Math.round(10/o.zm)/10):'IR'}</span><b>${o.n}</b>${on?'<em>AKTIV</em>':own?'<em>ANLEGEN</em>':'<em>◎ '+o.p+'</em>'}</button>`}).join('');
 else if(tab=='up')items=`<small>Stufe ${L}/3</small>`+(max?'<small style="color:#ffd36b">MAXIMAL AUFGERÜSTET</small>':`<button class="ar-it" onclick="buyUp(${i})"><b>UPGRADE auf Stufe ${L+1}</b><small>+12% Schaden, +25% Magazin, +20% Reserve, schneller nachladen</small><em>◎ ${uc}</em></button>`);
 else items=OPT[tab].map(o=>{const key=tab+':'+o[0],own=o[2]==0||S.gsOwn.includes(key),on=a[tab]==o[0];return`<button class="ar-it${on?' on':''}" style="--rc:${on?'#ffd36b':'#55b7ff'}" onclick="gsBuy('${tab}','${o[0]}')"><b>${o[1]}</b><small>${o[4]||''}</small>${on?'<em>AKTIV</em>':own?'<em>ANLEGEN</em>':'<em>◎ '+o[2]+'</em>'}</button>`}).join('');
 show(`<div class="wk-top"><h1>WAFFENBAUER</h1><span class="wk-chip">◎ <b>${S.coins}</b></span></div><small>Waffe wählen, Aufsätze anpassen und in 3D ansehen (ziehen zum Drehen).</small>${note?`<div class="wk-note">${note}</div>`:''}<div class="ar-slots">${[0,1,2,3].map(k=>`<button class="${k==i?'on':''}" onclick="gsSel(${k})">${ARSEC[k]}<small>${CATM[S.load[k]].n}</small></button>`).join('')}</div><div class="ar-wrap"><div class="ar-list">${list}</div><div class="ar-stage" style="--rc:${RAR[c.q].c}"><div class="ar-big"></div><div class="wk-name">${c.n} <em>${RAR[c.q].n}</em></div>${wBars(c)}<div class="ar-tags"><span>MAG ${w.mag}</span><span>REICHW. ${Math.round(w.rg)}</span><span>STREUUNG ${r2(w.sp)}</span><span>NACHLADEN ${r2(w.rl)}s</span></div></div><div class="ar-att"><div class="ar-tabs">${TABS.map(t=>`<button class="${t[0]==tab?'on':''}" onclick="gsSel(null,'${t[0]}')">${t[1]}</button>`).join('')}</div>${items}</div></div><div class="wk-nav"><button class="wk-go" onclick="arsenal(${i})">ARSENAL</button><button class="wk-go" onclick="locker()">KISTEN</button><button onclick="menu(true)">ZURÜCK</button></div>`);U.className='wk';
 const big=document.querySelector('.ar-big');if(big)try{stage(big,c,a)}catch(e){console.error('3D-Ansicht',e)}};
applyLoadout();
})();
