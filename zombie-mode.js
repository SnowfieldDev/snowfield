// SNOWFIELD ZOMBIES (BO2-Stil) – Solo auf der Map "Snowfield". Liegt neben index.html.
(()=>{
const Z={on:0,r:0,pts:500,left:0,alive:0,zs:[],pus:[],sp:[],nx:0,sc:0,ins:0,dbl:0,jug:0,over:0,rt:0,hurtT:0,cl:0,box:null};
const HD=()=>typeof HDM=='number'?HDM:3,MAXHP=()=>Z.jug?250:100;
const hud=document.createElement('div');hud.style.cssText='position:fixed;left:12px;bottom:12px;z-index:30;color:#e8d9a8;font:bold 15px Arial;text-shadow:0 0 4px #000;pointer-events:none;white-space:pre';document.body.appendChild(hud);
const rnd=document.createElement('div');rnd.style.cssText='position:fixed;right:16px;bottom:8px;z-index:30;color:#a31515;font:bold 64px Georgia,serif;text-shadow:0 0 6px #000;pointer-events:none';document.body.appendChild(rnd);
const box=(c,w,h)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,w),new THREE.MeshBasicMaterial({color:c}));return m};
const ZP=[[0,0],[-12,-10],[12,-10],[-12,12],[12,12],[0,-3]],ZS=[[44,0],[-44,0],[0,44],[0,-44],[40,40],[-40,40],[40,-40],[-40,-40]];
function spots(){const s=Z.map=='b'?ZP:SP;return[{k:'w',i:1,c:1200,n:'STURMGEWEHR',p:s[1],col:0x8a6a2a},{k:'w',i:2,c:500,n:'SCHROTFLINTE',p:s[2],col:0x8a6a2a},{k:'w',i:3,c:1500,n:'SNIPER',p:s[3],col:0x8a6a2a},{k:'box',c:950,n:'MYSTERY BOX',p:s[4],col:0x2a6a9a},{k:'jug',c:2500,n:'JUGGER-NOG',p:s[5],col:0xaa2222}].map(o=>{o.x=o.p[0];o.z=o.p[1];o.m=box(o.col,1.2,1.6);o.m.position.set(o.x,hAt(o.x,o.z)+.8,o.z);scene.add(o.m);return o})}
function clear(){if(Z.deco){scene.remove(Z.deco);Z.deco=null;(Z.sol||[]).forEach(q=>{const i=solids.indexOf(q);if(i>=0)solids.splice(i,1)});Z.sol=[];Z.fires=[];TMAT.color.set(0xffffff)}Z.zs.forEach(z=>scene.remove(z.m));Z.pus.forEach(p=>scene.remove(p.m));Z.sp.forEach(s=>scene.remove(s.m));Z.zs=[];Z.pus=[];Z.sp=[];hud.textContent='';rnd.textContent=''}
function startRound(){Z.r++;Z.left=Z.r<=5?[6,8,13,18,24][Z.r-1]:24+(Z.r-5)*6;Z.nx=2;rnd.textContent=Z.r;say('RUNDE '+Z.r,3);snd(200,.8,.15,'sawtooth')}
const zhp=r=>r<10?150+100*(r-1):950*Math.pow(1.1,r-9);
function spawn(){const L=Z.map=='b'?ZS:SP,c=L.filter(s=>Math.hypot(s[0]-P.x,s[1]-P.z)>14),s=(c.length?c:L)[Math.random()*(c.length||L.length)|0],m=mk(0x56734a,0x9ab088);scene.add(m);const h=zhp(Z.r);Z.zs.push({m,x:s[0],z:s[1],h,cd:0,a:0,hd:0});Z.alive++;Z.left--}
function drop(x,z){const t=['max','ins','dbl','nuke'][Math.random()*4|0],col={max:0x33ee55,ins:0xee3333,dbl:0xeeee33,nuke:0xffffff}[t],m=new THREE.Mesh(new THREE.SphereGeometry(.5,10,8),new THREE.MeshBasicMaterial({color:col}));m.position.set(x,hAt(x,z)+1,z);scene.add(m);Z.pus.push({t,x,z,m,life:30})}
function kill(z,head){Z.pts+=(head?100:60)*(Z.dbl>0?2:1);scene.remove(z.m);Z.zs.splice(Z.zs.indexOf(z),1);Z.alive--;if(Math.random()<.04)drop(z.x,z.z)}
function pick(t){snd(700,.3,.12,'sine');if(t=='max'){W.forEach((w,i)=>{if(i==0||RS[i]>0||A[i]>0){A[i]=w.mag;RS[i]=w.mag*6}});say('MAX AMMO',2)}else if(t=='ins'){Z.ins=30;say('INSTA-KILL',2)}else if(t=='dbl'){Z.dbl=30;say('DOUBLE POINTS',2)}else{say('KABOOM!',2);for(const z of Z.zs.slice())kill(z,0);Z.pts+=400}}
function buy(){const o=Z.sp.find(s=>Math.hypot(P.x-s.x,P.z-s.z)<2.4);if(!o)return;if(Z.pts<o.c){say('Nicht genug Punkte',1.5);return}
 if(o.k=='w'){Z.pts-=o.c;A[o.i]=W[o.i].mag;RS[o.i]=W[o.i].mag*6;cw=o.i;say(o.n+' gekauft',2)}
 else if(o.k=='box'){Z.pts-=o.c;const i=1+(Math.random()*3|0);A[i]=W[i].mag;RS[i]=W[i].mag*6;cw=i;say('MYSTERY BOX: '+W[i].n,3)}
 else if(!Z.jug){Z.pts-=o.c;Z.jug=1;P.hp=250;say('JUGGER-NOG · 250 HP',3)}else say('Schon gekauft',1.5)}
document.addEventListener('keydown',e=>{if(Z.on&&mode=='play'&&e.code=='KeyE')buy()});
const os=shoot;shoot=function(){os.apply(this,arguments);if(!Z.on)return;const w=W[cw];for(let i=0;i<w.pl;i++){const a=yaw+Math.PI+(Math.random()-.5)*2*w.sp*(K.Aim?.3:1),dx=Math.sin(a),dz=Math.cos(a);let b=null,bt=w.rg,hd=0;for(const z of Z.zs){const rx=z.x-P.x,rz=z.z-P.z,t=rx*dx+rz*dz;if(t<0||t>bt)continue;const p=Math.abs(rx*dz-rz*dx);if(p>.7||rayBlock(P.x,P.z,dx,dz,t)<t-.5)continue;b=z;bt=t;hd=p<.18}if(b){b.h-=Z.ins>0?1e9:w.d*(hd?HD():1);if(b.h<=0)kill(b,hd);else Z.pts+=10*(Z.dbl>0?2:1)}}};

function burnt(){let sd=7;const R=()=>(sd=(sd*16807)%2147483647)/2147483647,g=Z.deco=new THREE.Group(),sol=Z.sol=[],fires=Z.fires=[],M=c=>new THREE.MeshLambertMaterial({color:c}),CH=[0x211d1a,0x2b2622,0x1a1715,0x33291f];
const bx=(x,y,z,w,h,d,c,rx,rz,ry)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),M(c));m.position.set(x,y+h/2,z);m.rotation.set(rx||0,ry||0,rz||0);g.add(m);return m};
const wall=(x0,x1,z0,z1,h)=>{bx((x0+x1)/2,0,(z0+z1)/2,x1-x0,h,z1-z0,CH[R()*4|0]);const q=[x0,x1,z0,z1,h];solids.push(q);sol.push(q)};
const fire=(x,z)=>{const f=new THREE.Mesh(new THREE.ConeGeometry(.55,1.7,6),new THREE.MeshBasicMaterial({color:0xff7a1e}));f.position.set(x,.9,z);g.add(f);const l=fires.length<4?new THREE.PointLight(0xff7722,1.8,24):null;if(l){l.position.set(x,2.2,z);g.add(l)}fires.push({f,l,ph:R()*9})};
[[-28,-26],[2,-30],[28,-26],[-32,2],[32,4],[-28,28],[4,32],[30,30]].forEach(([cx,cz],n)=>{const w=9+R()*3,d=7+R()*2,x0=cx-w/2,x1=cx+w/2,z0=cz-d/2,z1=cz+d/2,t=.45;
 bx(cx,0,cz,w-1,.06,d-1,0x141210);
 const seg=(a,b,fix,ax,door)=>{for(let u=a;u<b-.1;u+=3){const e=Math.min(u+3,b),mid=(u+e)/2;if(door&&Math.abs(mid-(a+b)/2)<1.6)continue;const h=[0,1.1,2.2,3.3,3.3][R()*5|0];if(h<=0)continue;ax?wall(u,e,fix-t/2,fix+t/2,h):wall(fix-t/2,fix+t/2,u,e,h)}};
 seg(x0,x1,z1,1,1);seg(x0,x1,z0,1,0);seg(z0,z1,x0,0,0);seg(z0,z1,x1,0,0);
 for(let i=0;i<5;i++)bx(x0+R()*w,3.1,z0+R()*d,.3,.3,5+R()*3,0x1c1713,0,(R()-.5)*.7,R()*3);
 for(let i=0;i<5;i++)bx(x0+R()*w,0,z0+R()*d,.8+R(),.35+R()*.5,.8+R(),CH[R()*4|0],R(),R(),R()*3);
 if(n%2==0||n==5)fire(cx+(R()-.5)*3,cz+(R()-.5)*2)});
[[-18,-22],[16,-14],[-20,16],[20,18],[-8,24],[10,-26]].forEach(([x,z])=>{bx(x,.2,z,4,1.2,1.9,0x1f1c1a);const q=[x-2,x+2,z-.95,z+.95,1.4];solids.push(q);sol.push(q);bx(x,1.4,z,2,.7,1.6,0x151311)});
for(let i=0;i<14;i++){const x=(R()-.5)*84,z=(R()-.5)*84;if(Math.hypot(x,z)<6)continue;bx(x,0,z,.45,3+R()*3,.45,0x15110e);bx(x+.5,2.5,z,1.6,.18,.18,0x15110e,0,.5);const q=[x-.3,x+.3,z-.3,z+.3,4];solids.push(q);sol.push(q)}
for(let i=0;i<30;i++)bx((R()-.5)*88,0,(R()-.5)*88,.6+R()*1.4,.2+R()*.4,.6+R()*1.4,CH[R()*4|0],R(),R(),R()*3);
scene.add(g)}
function over(){Z.on=0;const r=Z.r;clear();show('<h1>DU BIST GEFALLEN</h1><small>Überlebt bis Runde '+r+'</small><button onclick="zmStart(\''+Z.map+'\')">NOCHMAL</button><button onclick="menu(true)">HAUPTMENÜ</button>')}
function tk(dt){if(Z.ins>0)Z.ins-=dt;if(Z.dbl>0)Z.dbl-=dt;
 if(Z.left>0&&Z.alive<24&&(Z.nx-=dt)<=0){spawn();Z.nx=Math.max(.5,2-Z.r*.1)}
 else if(Z.left<=0&&Z.alive<=0&&(Z.nx-=dt)<=-6){startRound()}
 const sp=1.6+Math.min(Z.r,12)*.22;Z.hurtT+=dt;
 for(const z of Z.zs){const dx=P.x-z.x,dz=P.z-z.z,d=Math.hypot(dx,dz)||1;z.cd-=dt;if(d>1.15){const[x,y]=hit(z.x+dx/d*sp*dt,z.z+dz/d*sp*dt,.5);z.x=x;z.z=y}else if(z.cd<=0){z.cd=1;P.hp-=50;P.hurt=.35;Z.hurtT=0;snd(120,.15,.2,'sawtooth')}anim(z.m,z.x,z.z,hAt(z.x,z.z),Math.atan2(dx,dz),1,dt)}
 for(const p of Z.pus.slice()){p.life-=dt;p.m.position.y+=Math.sin(performance.now()/300)*.004;if(Math.hypot(P.x-p.x,P.z-p.z)<1.6){scene.remove(p.m);Z.pus.splice(Z.pus.indexOf(p),1);pick(p.t)}else if(p.life<=0){scene.remove(p.m);Z.pus.splice(Z.pus.indexOf(p),1)}}
 if(Z.hurtT>4&&P.hp<MAXHP())P.hp=Math.min(MAXHP(),P.hp+40*dt);
 if(P.hp<=0){P.hp=1;over();return}
 if(Z.map=='b'){const t=performance.now()/1000;scene.fog.near=6;scene.fog.far=70;for(const q of Z.fires){q.f.scale.set(1+Math.sin(t*9+q.ph)*.15,1+Math.sin(t*7+q.ph*2)*.25,1);if(q.l)q.l.intensity=1.5+Math.sin(t*11+q.ph)*.5}}
 const o=Z.sp.find(s=>Math.hypot(P.x-s.x,P.z-s.z)<2.4);
 hud.textContent='PUNKTE '+Z.pts+(Z.ins>0?'   INSTA-KILL':'')+(Z.dbl>0?'   2x PUNKTE':'')+(o?'\nE: '+o.n+' ['+o.c+']':'')}
function lp(){requestAnimationFrame(lp);if(!Z.on||mode!='play')return;const n=performance.now(),dt=Math.min(.05,(n-(Z.t||n))/1000);Z.t=n;G.forEach(g=>g.on=0);tk(dt)}
lp();
window.zmStart=(m)=>{clear();leave();Z.map=m=='b'?'b':'s';netGame=false;MK=NMAP=Z.map=='b'?'erf':'inf';mode=0;go();G.forEach(g=>g.on=0);MI.goal=null;if(Z.map=='b'){solids.length=0;circ.length=0;HOUSES.length=0;LAD.length=0;MP.erf.g.visible=false;snow.visible=false;const c=TG.attributes.color;for(let i=0;i<c.count;i++){const n=Math.random()*.03;c.setXYZ(i,.15+n,.13+n,.12+n)}c.needsUpdate=true;TMAT.color.set(0x6a5e55);scene.background.set(0x1a1412);scene.fog.color.set(0x241a16);amb.color.set(0x9a7a68);amb.intensity=.6;dl.color.set(0xff9a5a);dl.intensity=.4;burnt();[P.x,P.z]=hit(0,18,.5)}MI.o='ZOMBIES';Object.assign(Z,{on:1,r:0,pts:500,left:0,alive:0,nx:0,ins:0,dbl:0,jug:0,hurtT:9});for(let i=1;i<4;i++){A[i]=0;RS[i]=0}cw=0;Z.sp=spots();Z.t=0;startRound()};
const om=menu;menu=function(f){om.apply(this,arguments);if(f){Z.on=0;clear()}};
const ol=lobby;lobby=function(){ol.apply(this,arguments);const s=document.querySelector('#lobbyOptions select[onchange^="setMode"]');if(s&&!s.querySelector('[value=zs]'))for(const[v,t]of[['zs','Zombies · Snowfield'],['zb','Zombies · Verbranntes Dorf']]){const o=document.createElement('option');o.value=v;o.textContent=t;s.appendChild(o)}};
const osm=setMode;setMode=function(v){if(v=='zs'||v=='zb')return zmStart(v=='zb'?'b':'s');osm.apply(this,arguments)};
})();
