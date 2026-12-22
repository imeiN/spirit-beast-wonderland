import * as THREE from 'three';

// 场心星盘只绘制一次，施法阶段让纹路随蓄力点亮。
function dialMap() {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 1024;
  const c = canvas.getContext('2d');
  c.translate(512,512);
  c.strokeStyle = '#fff';
  c.fillStyle = '#fff';
  for (const r of [105,145,355,415,426,482,496]) {
    c.lineWidth = r===415 ? 5 : 2;
    c.beginPath(); c.arc(0,0,r,0,2*Math.PI); c.stroke();
  }
  for(let i=0;i<48;i++) {
    c.rotate(Math.PI/24);
    c.beginPath();
    c.moveTo(454,0);
    c.lineTo(465,i%4?4:10);
    c.lineTo(i%4?474:485,0);
    c.lineTo(465,i%4?-4:-10);
    c.fill();
    if(i%4) continue;
    c.beginPath();
    c.moveTo(140,0);
    c.quadraticCurveTo(302,80,404,0);
    c.quadraticCurveTo(302,-80,140,0);
    c.stroke();
    c.beginPath(); c.arc(355,0,8,0,2*Math.PI); c.fill();
  }
  c.beginPath();
  for (let i=0;i<16;i++) {
    const a = i*Math.PI/8, r = i%2?37:95;
    c.lineTo(Math.cos(a)*r,Math.sin(a)*r);
  }
  c.fill();
  return new THREE.CanvasTexture(canvas);
}

export function starArena(scene) {
  const root = new THREE.Group();
  scene.add(root);
  const map = dialMap();
  const dial = new THREE.Mesh(new THREE.PlaneGeometry(13.2,13.2),new THREE.MeshBasicMaterial({
    map, color:0xffe7ad, transparent:true, opacity:.48, depthWrite:false,
  }));
  dial.rotation.x=-Math.PI/2;
  dial.position.y=.065;
  root.add(dial);
  // 晶簇和星灯分布在对战双方后方，正中留出法术飞行通道。
  const crystals = new THREE.InstancedMesh(new THREE.OctahedronGeometry(),new THREE.MeshPhongMaterial({
    flatShading:true,shininess:28,emissive:0x38265d,
  }),36);
  const obj = new THREE.Object3D();
  let index=0;
  for (const side of [-1,1]) {
    for(let j=0;j<6;j++) {
      const x=side*(2.1+j*1.52), z=-9+Math.sin(j)*1.7;
      for(let k=-1;k<=1;k++) {
        const h=(k ? .68:1.26)*(.87+.46*Math.cos(j*3.2));
        obj.position.set(x+.45*k,h*.51-.16,z+Math.abs(k)*.22);
        obj.rotation.set(0,j,-k*.32);
        obj.scale.set(.43,h,.43);
        obj.updateMatrix();
        crystals.setMatrixAt(index,obj.matrix);
        crystals.setColorAt(index++,new THREE.Color([0x7adacc,0xc4acff,0x88d1ff][(j+k+1)%3]));
      }
    }
  }
  root.add(crystals);
  const sparks = new THREE.InstancedMesh(new THREE.OctahedronGeometry(),new THREE.MeshBasicMaterial({
    color:0xffefb3,transparent:true,depthWrite:false,fog:false,
  }),152);
  for(let i=0;i<sparks.count;i++) {
    const size=.023+.044*(i%7)/6;
    obj.position.set(22*Math.sin(i*24.89),.24+(i*3.729)%23,-3-(i*2.7)%25);
    obj.scale.set(size,size*(i%3?1:2.55),size);
    obj.rotation.set(0,0,0);
    obj.updateMatrix();
    sparks.setMatrixAt(i,obj.matrix);
  }
  root.add(sparks);
  const reduced=matchMedia('(prefers-reduced-motion: reduce)');
  let charge=0;
  return {
    update(dt,t,casting) {
      charge=THREE.MathUtils.damp(charge,casting?1:0,5,dt);
      dial.material.opacity=.38+charge*.51;
      if (!reduced.matches) {
        dial.rotation.z+=dt*(.021+charge*.35);
        sparks.position.y=.35*Math.sin(.65*t);
        sparks.material.opacity=.7+.22*Math.sin(t*2);
      }
    },
    dispose() {
      scene.remove(root);
      map.dispose();
      for(const m of root.children) {
        if(m.isInstancedMesh) m.dispose();
        m.geometry.dispose();
        m.material.dispose();
      }
    },
  };
}
