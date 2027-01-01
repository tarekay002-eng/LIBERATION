import * as THREE from 'https://cdn.jsdelivr.net/npm/three@0.160.0/build/three.module.js';

const host=document.querySelector('#game');
const scene=new THREE.Scene();
scene.background=new THREE.Color(0x9eb6c4);
scene.fog=new THREE.Fog(0x9eb6c4,48,155);
const camera=new THREE.PerspectiveCamera(62,innerWidth/innerHeight,.1,220);
const renderer=new THREE.WebGLRenderer({antialias:false,powerPreference:'high-performance'});
renderer.setPixelRatio(Math.min(devicePixelRatio,1.5)); renderer.setSize(innerWidth,innerHeight);
renderer.shadowMap.enabled=true; renderer.shadowMap.type=THREE.PCFSoftShadowMap;
renderer.outputColorSpace=THREE.SRGBColorSpace; host.appendChild(renderer.domElement);
scene.add(new THREE.HemisphereLight(0xdcecff,0x79634d,2));
const sun=new THREE.DirectionalLight(0xffdfb0,2.1); sun.position.set(-25,42,22); sun.castShadow=true; sun.shadow.mapSize.set(1024,1024); scene.add(sun);
const M=(c,r=.9)=>new THREE.MeshStandardMaterial({color:c,roughness:r});
const stone=[0xb99d7b,0xc8ae8c,0xa98e70,0xd1b997,0x9d8065].map(c=>M(c));
const road=M(0x34383a), trim=M(0x75644f), wood=M(0x62442e), glass=M(0x496575,.25);
function cube(parent,w,h,d,material,x,y,z){const o=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),material);o.position.set(x,y,z);o.castShadow=true;o.receiveShadow=true;parent.add(o);return o}
function cylinder(parent,rt,rb,h,material,x,y,z){const o=new THREE.Mesh(new THREE.CylinderGeometry(rt,rb,h,12),material);o.position.set(x,y,z);o.castShadow=true;parent.add(o);return o}
cube(scene,150,.4,150,M(0x9a896e),0,-.35,0);
cube(scene,11,.15,130,road,0,-.05,0);
for(const s of [-1,1]) cube(scene,.4,.25,130,M(0x81796d),s*5.7,.02,0);
for(let z=-62;z<64;z+=8) cube(scene,.13,.02,3,M(0xd9caa7),0,.04,z);
// Traditional stone street frontage, balconies, timber shop doors and awnings.
for(const side of [-1,1]) for(let z=-55;z<=55;z+=10){
 const depth=7+Math.random()*2,width=7.5+Math.random()*1.5,h=8+Math.random()*4,x=side*(7.5+depth/2),fac=stone[Math.floor(Math.random()*stone.length)];
 cube(scene,depth,h,width,fac,x,h/2,z); cube(scene,depth+.2,.32,width+.2,trim,x,h+.12,z);
 for(let level=0;level<2;level++) for(let k=0;k<2;k++){
  const wz=z+(k-.5)*3,wy=3.4+level*2.35,fx=x-side*(depth/2+.07);
  cube(scene,.13,1.45,1.12,wood,fx,wy,wz); cube(scene,.07,1.12,.82,glass,fx-side*.08,wy,wz);
  cube(scene,.28,.12,1.38,trim,fx-side*.12,wy-.78,wz);
 }
 cube(scene,.18,2.45,2.2,M(0x302b26),x-side*(depth/2+.12),1.3,z);
 cube(scene,.24,.25,2.65,wood,x-side*(depth/2+.25),2.65,z);
 cube(scene,1,.16,2.85,M(0x9c4935),x-side*(depth/2+.58),2.45,z);
 cube(scene,1.05,.14,3.1,trim,x-side*(depth/2+.52),4.05,z);
 for(let q=-1.35;q<=1.36;q+=.34) cube(scene,.06,.7,.06,wood,x-side*(depth/2+1),4.45,z+q);
}
// Minaret silhouette in the skyline.
const tower=new THREE.Group();tower.position.set(-25,0,-43);scene.add(tower);
cylinder(tower,1,.8,13,stone[1],0,6.5,0);cylinder(tower,1.35,1.05,.45,trim,0,13,0);
cylinder(tower,.68,1.1,2.2,stone[1],0,14.25,0);cylinder(tower,.1,.1,1.6,wood,0,16.15,0);
// Planter trees
for(const side of [-1,1])for(let z=-50;z<=50;z+=20){const x=side*5.15;cube(scene,1.25,.45,1.25,trim,x,.25,z);cylinder(scene,.15,.2,2,wood,x,1.4,z);const crown=new THREE.Mesh(new THREE.SphereGeometry(1.05,8,7),M(0x456447));crown.position.set(x,2.75,z);crown.castShadow=true;scene.add(crown)}
// Civilian character
const player=new THREE.Group();scene.add(player);
const skin=M(0xb9815e),shirt=M(0x314b50),pants=M(0x292c35),shoe=M(0x17191b);
cylinder(player,.27,.3,1.02,shirt,0,1.1,0);
const head=new THREE.Mesh(new THREE.SphereGeometry(.23,12,10),skin);head.position.y=1.78;player.add(head);
for(const s of [-1,1]){cube(player,.16,.7,.17,pants,s*.15,.48,0);cube(player,.19,.13,.3,shoe,s*.15,.08,.06);cube(player,.13,.62,.14,shirt,s*.34,1.18,0)}
player.position.set(0,0,36);
// Drivable sedan
const car=new THREE.Group();scene.add(car);const red=M(0x87352a,.45),rubber=M(0x17191a),metal=M(0xb5b9b7,.3);
cube(car,2.05,.62,4.1,red,0,.75,0);cube(car,1.68,.72,1.95,glass,0,1.34,-.08);cube(car,1.82,.14,1.9,red,0,1.02,-.08);
for(const x of [-1,1])for(const z of [-1.35,1.35]){const w=new THREE.Mesh(new THREE.CylinderGeometry(.36,.36,.22,14),rubber);w.rotation.z=Math.PI/2;w.position.set(x,.4,z);car.add(w)}
car.position.set(3,0,23);
const goal=new THREE.Group();scene.add(goal);cylinder(goal,.14,.14,2.5,M(0xe7c34f),0,1.25,0);
const ring=new THREE.Mesh(new THREE.TorusGeometry(.8,.12,8,24),M(0xffd75a));ring.rotation.x=Math.PI/2;ring.position.y=2.65;goal.add(ring);goal.position.set(-1,0,-28);
const ui=document.createElement('div');ui.id='hud';ui.innerHTML='<div class="top"><b>دمشق الحرة</b><span id="mission">المهمة: توجّه إلى نقطة اللقاء</span><span id="mode">على الأقدام</span></div><div class="hint">اسحب للنظر • الأسهم أو WASD للحركة • اقترب من السيارة واضغط دخول</div><div class="controls"><div class="pad"><button data-key="w">▲</button><div><button data-key="a">◀</button><button data-key="s">▼</button><button data-key="d">▶</button></div></div><button id="action">دخول السيارة</button></div>';
host.appendChild(ui);
const keys={};let driving=false,done=false,yaw=0,pitch=.15,drag=null,speed=0;
addEventListener('keydown',e=>{keys[e.key.toLowerCase()]=true;if(e.key.toLowerCase()==='f')toggleCar()});
addEventListener('keyup',e=>keys[e.key.toLowerCase()]=false);
ui.querySelectorAll('[data-key]').forEach(b=>{const k=b.dataset.key;b.addEventListener('pointerdown',e=>{e.preventDefault();keys[k]=true});['pointerup','pointerleave','pointercancel'].forEach(t=>b.addEventListener(t,()=>keys[k]=false))});
ui.querySelector('#action').onclick=toggleCar;
function toggleCar(){if(driving){driving=false;player.position.copy(car.position);player.position.x+=2.2;player.visible=true;speed=0;ui.querySelector('#mode').textContent='على الأقدام';ui.querySelector('#action').textContent='دخول السيارة'}else if(player.position.distanceTo(car.position)<5){driving=true;player.visible=false;ui.querySelector('#mode').textContent='داخل السيارة';ui.querySelector('#action').textContent='خروج من السيارة'}}
renderer.domElement.addEventListener('pointerdown',e=>{drag={x:e.clientX,y:e.clientY,id:e.pointerId};renderer.domElement.setPointerCapture(e.pointerId)});
renderer.domElement.addEventListener('pointermove',e=>{if(!drag||drag.id!==e.pointerId)return;yaw-=(e.clientX-drag.x)*.006;pitch=THREE.MathUtils.clamp(pitch+(e.clientY-drag.y)*.003,-.2,.65);drag.x=e.clientX;drag.y=e.clientY});
renderer.domElement.addEventListener('pointerup',()=>drag=null);
ui.querySelector('#action').addEventListener('pointerdown',e=>e.stopPropagation());
const clock=new THREE.Clock();
function animate(){requestAnimationFrame(animate);const dt=Math.min(clock.getDelta(),.04);const forward=(keys.w||keys.arrowup?1:0)-(keys.s||keys.arrowdown?1:0),side=(keys.d||keys.arrowright?1:0)-(keys.a||keys.arrowleft?1:0);
if(driving){speed+=(forward*13-speed*1.8)*dt;speed=THREE.MathUtils.clamp(speed,-7,18);car.rotation.y-=side*dt*(.9+Math.abs(speed)*.045);car.position.x+=Math.sin(car.rotation.y)*speed*dt;car.position.z+=Math.cos(car.rotation.y)*speed*dt;if(!forward)speed*=Math.pow(.94,dt*60)}
else{const move=new THREE.Vector3(side,0,-forward);if(move.lengthSq()){move.normalize().applyAxisAngle(new THREE.Vector3(0,1,0),yaw);player.position.addScaledVector(move,dt*4);player.rotation.y=Math.atan2(move.x,move.z)}}
const target=driving?car.position:player.position;const angle=driving?car.rotation.y:player.rotation.y;const distance=driving?8:6.5;
const desired=new THREE.Vector3(target.x-Math.sin(angle+yaw)*distance,target.y+(driving?4.2:3.4)+pitch*3,target.z-Math.cos(angle+yaw)*distance);
camera.position.lerp(desired,.09);camera.lookAt(target.x,target.y+1.1,target.z);
goal.rotation.y+=dt*.7;goal.children[1].rotation.z+=dt;
if(!done&&player.position.distanceTo(goal.position)<3){done=true;ui.querySelector('#mission').textContent='وصلت إلى نقطة اللقاء! المهمة الأولى اكتملت.'}
if(!done&&driving&&car.position.distanceTo(goal.position)<4){done=true;ui.querySelector('#mission').textContent='وصلت بالسيارة إلى نقطة اللقاء! المهمة الأولى اكتملت.'}
renderer.render(scene,camera)}
animate();
addEventListener('resize',()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight)});
