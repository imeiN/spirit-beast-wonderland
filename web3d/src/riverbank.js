import { Color, InstancedMesh, MeshLambertMaterial, Object3D, SphereGeometry } from 'three';

// 共用一个实例批次。河岸只作装饰，不加入拾取或碰撞列表。
export function plantBanks(scene, center, length, bridgeZ, chapter) {
  const flowers = {
    ch1: [0xffbd4a, 0xff8373, 0xfff8dd],
    ch2: [0xff9bbb, 0xffe573, 0xfff6ed],
    ch3: [0xafa1ff, 0x80e2ee, 0xfffaff],
  }[chapter];
  let seed = 31;
  const rand = () => (seed = seed * 16807 % 2147483647) / 2147483647;
  const mesh = new InstancedMesh(new SphereGeometry(1,6,4), new MeshLambertMaterial(), 2600);
  const item = new Object3D(), tint = new Color();
  let count = 0;
  function add(x,y,z,w,h,d,angle,color) {
    item.position.set(x,y,z);
    item.scale.set(w,h,d);
    item.rotation.z = angle;
    item.updateMatrix();
    mesh.setMatrixAt(count,item.matrix);
    mesh.setColorAt(count++,tint.setHex(color));
  }
  for (const side of [-1,1]) {
    for (let z = 4-length; z < length-4; z += 1.45 + rand()*1.6) {
      if (Math.abs(z-bridgeZ) < 3) continue;
      const color = flowers[Math.floor(rand()*flowers.length)];
      const gap = 1.78 + rand()*1.3;
      for (let j=0; j<5; j++) {
        const pz = z + rand()*1.4;
        const x = center(pz) + side*(gap + rand()*.88);
        const h = .14 + rand()*.2;
        add(x,.012,pz,.44,.018,.32,0,0x83bf69);
        for (const dir of [-1,1]) {
          add(x+dir*.085,h*.45,pz,.072,h,.09,-dir*.57,dir>0 ? 0x4eaa72 : 0x92cc53);
        }
        if (j%2) {
          add(x,h,pz,.14,.092,.14,0,color);
          add(x,h+.075,pz,.065,.05,.065,0,0xffdc55);
        }
      }
    }
  }
  mesh.count = count;
  scene.add(mesh);
  return () => {
    scene.remove(mesh);
    mesh.dispose();
    mesh.geometry.dispose();
    mesh.material.dispose();
  };
}
