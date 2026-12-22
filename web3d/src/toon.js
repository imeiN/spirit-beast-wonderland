// 灵兽奇境 3D · 卡通渲染工具库（宝宝巴士质感核心）
// Toon 三阶光照 + 法线外扩描边 + 程序化 Q 弹几何体。全部程序化生成，零外部模型资产。
import * as THREE from 'three';

// ---------- Toon 材质与描边 ----------
const gradient = (() => {
  const tex = new THREE.DataTexture(new Uint8Array([70, 150, 255]), 3, 1, THREE.RedFormat);
  tex.minFilter = tex.magFilter = THREE.NearestFilter;
  tex.generateMipmaps = false; tex.needsUpdate = true;
  return tex;
})();
const toonCache = new Map();
export function toon(color) {
  if (!toonCache.has(color)) toonCache.set(color, new THREE.MeshToonMaterial({ color, gradientMap: gradient }));
  return toonCache.get(color);
}
const outlineMat = new THREE.ShaderMaterial({
  uniforms: { uColor: { value: new THREE.Color(0x4A362B) }, uThickness: { value: 0.024 } },
  vertexShader: `uniform float uThickness; void main(){ vec3 p=position+normal*uThickness; gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.0); }`,
  fragmentShader: `uniform vec3 uColor; void main(){ gl_FragColor=vec4(uColor,1.0); }`,
  side: THREE.BackSide,
});
const SPHERE = new THREE.SphereGeometry(1, 24, 18);
export function ball(parent, color, scale, pos, outline = true) {
  const m = new THREE.Mesh(SPHERE, toon(color));
  m.scale.set(scale[0], scale[1], scale[2]);
  m.position.set(pos[0], pos[1], pos[2]);
  m.castShadow = true;
  if (outline) { const o = new THREE.Mesh(m.geometry, outlineMat); m.add(o); }
  parent.add(m);
  return m;
}
export function cylinder(parent, color, rTop, rBot, h, pos, seg = 24) {
  const m = new THREE.Mesh(new THREE.CylinderGeometry(rTop, rBot, h, seg), toon(color));
  m.position.set(pos[0], pos[1], pos[2]); m.castShadow = true; m.receiveShadow = true;
  const o = new THREE.Mesh(m.geometry, outlineMat); m.add(o);
  parent.add(m); return m;
}
export function box(parent, color, size, pos) {
  const m = new THREE.Mesh(new THREE.BoxGeometry(size[0], size[1], size[2]), toon(color));
  m.position.set(pos[0], pos[1], pos[2]); m.castShadow = true;
  const o = new THREE.Mesh(m.geometry, outlineMat); m.add(o);
  parent.add(m); return m;
}
export function cone(parent, color, r, h, pos, seg = 6) {
  const m = new THREE.Mesh(new THREE.ConeGeometry(r, h, seg), toon(color));
  m.position.set(pos[0], pos[1], pos[2]); m.castShadow = true;
  const o = new THREE.Mesh(m.geometry, outlineMat); m.add(o);
  parent.add(m); return m;
}

// ---------- 主角 / NPC 角色 ----------
// kind: fox / panda / bunny / owl / beaver / lark / boss / deer / mechcoon
const FUR = {
  fox: { fur: 0xF2913D, belly: 0xFFF0DA, ear: 0xFFD2A0, inner: 0xFF9E8A, nose: 0x5A3A2E, cheek: 0xFF7E79, iris: 0x2B2230 },
  panda: { fur: 0xFAF7F0, belly: 0xFAF7F0, ear: 0x3A3A42, inner: 0x8A7B7B, nose: 0x33333A, cheek: 0xFF9E9E, iris: 0x2B2230 },
  bunny: { fur: 0xFFD9E2, belly: 0xFFF3F6, ear: 0xFFD9E2, inner: 0xFF9FB6, nose: 0xE07A92, cheek: 0xFF8FA8, iris: 0x2B2230 },
  owl: { fur: 0xB08968, belly: 0xE8D5B7, ear: 0x8B6B4A, inner: 0xD9A066, nose: 0xE0A040, cheek: 0xD98B6A, iris: 0x2B2230 },
  beaver: { fur: 0xA9744A, belly: 0xD9B189, ear: 0x8A5E3C, inner: 0xC99A72, nose: 0x4A3226, cheek: 0xD98B6A, iris: 0x2B2230 },
  lark: { fur: 0xF0C96B, belly: 0xFFF0C0, ear: 0xD9A84A, inner: 0xFFD98A, nose: 0xE08A3A, cheek: 0xFF9E7A, iris: 0x2B2230 },
  boss: { fur: 0xC9BCE0, belly: 0xEDE6FA, ear: 0xA896CC, inner: 0xD9C8F0, nose: 0x8A78A8, cheek: 0xE8A8C0, iris: 0x3A3050 },
  deer: { fur: 0xE8B98A, belly: 0xFFF1DC, ear: 0xC99566, inner: 0xFFD2B0, nose: 0x6B4630, cheek: 0xFF9E9E, iris: 0x2B2230 },
  mechcoon: { fur: 0x86A8BC, belly: 0xEAF5F8, ear: 0x5D7F95, inner: 0xFFC98A, nose: 0x35404C, cheek: 0xFFA6A6, iris: 0x2B4A5A },
  frog: { fur: 0x8FCF7A, belly: 0xE9F7C8, ear: 0x6FB86A, inner: 0xC9EFA0, nose: 0x4A7A48, cheek: 0xFF9E9E, iris: 0x2B3A2E },
  sheep: { fur: 0xFFF6E6, belly: 0xFFFDF6, ear: 0xF2D9C0, inner: 0xFFC7B8, nose: 0xC98A7A, cheek: 0xFFA6A6, iris: 0x2B2230 },
  // v10 第三章「镜海词湾」海洋小伙伴（沿用圆润小动物体型 + 各自配色）
  whale:      { fur: 0x6FA8E0, belly: 0xEAF4FF, ear: 0x5A8FC8, inner: 0xBFD8F2, nose: 0x3E5F8A, cheek: 0xFFA6B8, iris: 0x22304A },
  dolphin:    { fur: 0x7FC4E8, belly: 0xF2FAFF, ear: 0x66ADDA, inner: 0xC9E6F8, nose: 0x3E6A90, cheek: 0xFF9EB6, iris: 0x22304A },
  coral:      { fur: 0xF28FA0, belly: 0xFFE2E6, ear: 0xE0788A, inner: 0xFFC9D2, nose: 0xC9607A, cheek: 0xFFB0C0, iris: 0x4A2A34 },
  lanternfish:{ fur: 0x6E86C8, belly: 0xE6ECFF, ear: 0x5A72B4, inner: 0xFFE9A6, nose: 0x33406A, cheek: 0xFFB6A6, iris: 0x1F2A4A },
  seahorse:   { fur: 0xF2C26A, belly: 0xFFF0CC, ear: 0xD9A84A, inner: 0xFFE3A8, nose: 0x9C7030, cheek: 0xFFA890, iris: 0x3A2A18 },
  octopus:    { fur: 0xC98FD8, belly: 0xF2E2F8, ear: 0xB078C4, inner: 0xFFB6D8, nose: 0x7A4E90, cheek: 0xFFA0C8, iris: 0x2E1F40 },
  crab:       { fur: 0xE8785A, belly: 0xFFD9C8, ear: 0xC9603E, inner: 0xFFB8A0, nose: 0x7A3420, cheek: 0xFFA090, iris: 0x2E1810 },
  starfish:   { fur: 0xF7B6A0, belly: 0xFFE9DC, ear: 0xE89A80, inner: 0xFFD2C0, nose: 0xB86A52, cheek: 0xFFA0A0, iris: 0x4A2A22 },
};

// 步态参数：每个物种的走路手感（步频/摆臂/迈腿/起伏/侧摆/尾巴/步态类型）
const GAIT = {
  fox:    { freq: 10.6, arm: 0.82, leg: 0.96, hop: 0.075, roll: 0.055, tail: 0.26, tailSpd: 2.2, armOut: 0.10, mode: 'biped' },
  panda:  { freq: 8.2,  arm: 0.62, leg: 0.78, hop: 0.085, roll: 0.090, tail: 0.10, tailSpd: 1.6, armOut: 0.16, mode: 'biped' },
  bunny:  { freq: 5.4,  arm: 0.55, leg: 0.55, hop: 0.230, roll: 0.030, tail: 0.16, tailSpd: 3.2, armOut: 0.16, mode: 'hop' },
  owl:    { freq: 13.0, arm: 0.34, leg: 0.62, hop: 0.034, roll: 0.115, tail: 0.08, tailSpd: 2.0, armOut: 0.14, mode: 'waddle' },
  beaver: { freq: 9.4,  arm: 0.50, leg: 0.74, hop: 0.052, roll: 0.140, tail: 0.30, tailSpd: 2.8, armOut: 0.12, mode: 'waddle' },
  lark:   { freq: 5.8,  arm: 0.62, leg: 0.50, hop: 0.210, roll: 0.045, tail: 0.22, tailSpd: 3.4, armOut: 0.18, mode: 'hop' },
  boss:   { freq: 5.4,  arm: 0.55, leg: 0.68, hop: 0.050, roll: 0.070, tail: 0.05, tailSpd: 1.2, armOut: 0.14, mode: 'biped' },
  deer:   { freq: 6.6,  arm: 0.52, leg: 0.62, hop: 0.160, roll: 0.035, tail: 0.16, tailSpd: 2.4, armOut: 0.16, mode: 'hop' },
  mechcoon: { freq: 10.0, arm: 0.60, leg: 0.72, hop: 0.060, roll: 0.060, tail: 0.34, tailSpd: 2.8, armOut: 0.12, mode: 'biped' },
  frog:  { freq: 6.2,  arm: 0.48, leg: 0.50, hop: 0.215, roll: 0.030, tail: 0.06, tailSpd: 1.6, armOut: 0.17, mode: 'hop' },
  sheep: { freq: 8.6,  arm: 0.46, leg: 0.70, hop: 0.065, roll: 0.085, tail: 0.14, tailSpd: 2.0, armOut: 0.14, mode: 'biped' },
  whale:      { freq: 5.0, arm: 0.40, leg: 0.50, hop: 0.160, roll: 0.080, tail: 0.22, tailSpd: 1.8, armOut: 0.18, mode: 'hop' },
  dolphin:    { freq: 6.0, arm: 0.50, leg: 0.60, hop: 0.180, roll: 0.040, tail: 0.25, tailSpd: 2.6, armOut: 0.16, mode: 'hop' },
  coral:      { freq: 5.8, arm: 0.54, leg: 0.52, hop: 0.170, roll: 0.045, tail: 0.12, tailSpd: 2.0, armOut: 0.16, mode: 'hop' },
  lanternfish:{ freq: 9.0, arm: 0.46, leg: 0.62, hop: 0.060, roll: 0.120, tail: 0.26, tailSpd: 2.6, armOut: 0.14, mode: 'waddle' },
  seahorse:   { freq: 8.0, arm: 0.44, leg: 0.58, hop: 0.070, roll: 0.100, tail: 0.20, tailSpd: 2.4, armOut: 0.14, mode: 'waddle' },
  octopus:    { freq: 7.2, arm: 0.56, leg: 0.60, hop: 0.075, roll: 0.110, tail: 0.10, tailSpd: 1.8, armOut: 0.18, mode: 'waddle' },
  crab:       { freq: 9.6, arm: 0.52, leg: 0.64, hop: 0.055, roll: 0.140, tail: 0.06, tailSpd: 2.0, armOut: 0.16, mode: 'waddle' },
  starfish:   { freq: 5.6, arm: 0.50, leg: 0.52, hop: 0.190, roll: 0.040, tail: 0.10, tailSpd: 1.6, armOut: 0.15, mode: 'hop' },
};
// 动作时长（0 = 持续姿态，直到被下一个 play 覆盖）；未列出默认 1s
const ACTION_DUR = {
  wave: 1.8, nod: 0.75, cheer: 1.2, sad: 1.3, think: 0, push: 0.85, cast: 1.0, shout: 0.9, windup: 0,
  slam: 0.7, stagger: 0.6, hop: 0.55, guard: 0.55, dizzy: 1.0, hit: 0.5,
};

export function buildCritter(kind, opts = {}) {
  // 三位主角已升级为人类小朋友（沿用旧 hero_id）；其余动物 NPC 仍走下方动物建模
  if (KID[kind]) return buildKid(kind, opts);
  const C = FUR[kind] || FUR.fox;
  const G = GAIT[kind] || GAIT.fox;
  const scale = opts.scale || 1;
  const onStep = opts.onStep || null;
  const root = new THREE.Group();
  const bounce = new THREE.Group(); root.add(bounce);
  const body = new THREE.Group(); bounce.add(body);

  // 身体 + 肚皮
  ball(body, C.fur, [0.72, 0.7, 0.66], [0, 0.85, 0]);
  ball(body, C.belly, [0.5, 0.52, 0.3], [0, 0.8, 0.5], false);
  // 大头
  const head = new THREE.Group(); head.position.set(0, 1.95, 0.05); body.add(head);
  ball(head, C.fur, [1.05, 0.98, 0.92], [0, 0, 0]);
  if (kind === 'owl') {
    // 浅色面盘、金边圆眼镜和向下的喙，远景也能分辨猫头鹰老师。
    for (const side of [-1, 1]) {
      ball(head, 0xffedc8, [.5, .55, .23], [side * .39, .04, .7], false);
      const frame = new THREE.Mesh(new THREE.TorusGeometry(.34, .036, 8, 24), toon(0x76472a));
      frame.position.set(side * .4, .06, .95);
      head.add(frame);
    }
    const beak = cone(head, 0xffb131, .15, .32, [0, -.24, 1], 6);
    beak.rotation.x = Math.PI;
  } else {
    ball(head, C.belly, [0.42, 0.34, 0.36], [0, -0.22, 0.78], false);
    ball(head, C.nose, [0.11, 0.085, 0.09], [0, -0.12, 1.08], false);
  }

  // 耳朵（按物种，挂在耳根 Pivot 上，可抖动 / 耷拉 / 腾空后飘）
  const ears = [];
  if (kind === 'owl') {
    for (const side of [-1, 1]) {
      const tuft = cone(head, C.ear, .31, .62, [side * .68, .78, .04], 6);
      tuft.rotation.z = -side * .52;
    }
  } else if (kind === 'bunny') {
    [-1, 1].forEach(s => {
      const piv = new THREE.Group(); piv.position.set(s * 0.42, 0.95, -0.05); piv.rotation.z = -s * 0.12; head.add(piv);
      ball(piv, C.ear, [0.24, 0.78, 0.2], [0, 0.5, 0]);
      ball(piv, C.inner, [0.14, 0.62, 0.1], [0, 0.5, 0.17], false);
      ears.push({ piv, side: s, baseZ: -s * 0.12, idx: ears.length });
    });
  } else if (kind === 'fox') {
    [-1, 1].forEach(s => {
      const piv = new THREE.Group(); piv.position.set(s * 0.6, 0.72, -0.02); head.add(piv);
      const e = cone(piv, C.ear, 0.34, 0.62, [s * 0.06, 0.2, 0]); e.rotation.z = -s * 0.1; e.rotation.y = Math.PI / 4;
      const i2 = cone(piv, C.inner, 0.2, 0.4, [s * 0.06, 0.18, 0.2]); i2.rotation.z = -s * 0.1; i2.rotation.y = Math.PI / 4;
      ears.push({ piv, side: s, baseZ: 0, idx: ears.length });
    });
  } else if (kind === 'boss') {
    [-1, 1].forEach(s => {
      const piv = new THREE.Group(); piv.position.set(s * 0.5, 0.8, -0.05); piv.rotation.z = -s * 0.3; head.add(piv);
      cone(piv, 0xE8C86A, 0.16, 0.5, [0, 0.25, 0]);
      ears.push({ piv, side: s, baseZ: -s * 0.3, idx: ears.length });
    });
    // 云瓣
    ball(body, C.fur, [0.55, 0.5, 0.5], [-0.7, 0.5, -0.1]);
    ball(body, C.fur, [0.55, 0.5, 0.5], [0.7, 0.5, -0.1]);
  } else if (kind === 'deer') {
    // 小鹿：圆耳 + 奶白小鹿角
    [-1, 1].forEach(s => {
      const piv = new THREE.Group(); piv.position.set(s * 0.56, 0.78, -0.02); head.add(piv);
      ball(piv, C.ear, [0.3, 0.34, 0.22], [s * 0.08, 0.12, 0]);
      ball(piv, C.inner, [0.16, 0.18, 0.08], [s * 0.08, 0.12, 0.14], false);
      const horn = cone(piv, 0xF2DDB8, 0.075, 0.5, [s * 0.14, 0.6, 0], 6); horn.rotation.z = -s * 0.2;
      const tine = cone(piv, 0xF2DDB8, 0.055, 0.34, [s * 0.34, 0.56, 0], 6); tine.rotation.z = -s * 0.95;
      ears.push({ piv, side: s, baseZ: 0, idx: ears.length });
    });
  } else if (kind === 'mechcoon') {
    // 小狸猫：圆耳 + 头顶小发条齿轮
    [-1, 1].forEach(s => {
      const piv = new THREE.Group(); piv.position.set(s * 0.64, 0.7, -0.02); piv.rotation.z = -s * 0.16; head.add(piv);
      ball(piv, C.ear, [0.34, 0.36, 0.24], [s * 0.05, 0.1, 0]);
      ball(piv, C.inner, [0.18, 0.2, 0.09], [s * 0.05, 0.1, 0.14], false);
      ears.push({ piv, side: s, baseZ: -s * 0.16, idx: ears.length });
    });
    cylinder(head, 0xD9B25C, 0.2, 0.2, 0.08, [0, 1.04, 0.02], 12).rotation.x = Math.PI / 2;
    ball(head, 0x6B5638, [0.07, 0.07, 0.05], [0, 1.04, 0.1], false);
  } else if (kind === 'frog') {
    // 小蛙：头顶两个鼓鼓的大眼睛包
    [-1, 1].forEach(s => {
      ball(head, C.ear, [0.34, 0.32, 0.3], [s * 0.46, 0.86, 0.2]);
      ball(head, C.inner, [0.18, 0.18, 0.16], [s * 0.46, 0.9, 0.45], false);
    });
  } else if (kind === 'sheep') {
    // 小羊：下垂的圆耳朵 + 头顶一团卷毛
    [-1, 1].forEach(s => {
      const piv = new THREE.Group(); piv.position.set(s * 0.78, 0.56, -0.02); piv.rotation.z = s * 0.5; head.add(piv);
      ball(piv, C.ear, [0.28, 0.2, 0.18], [s * 0.1, 0.06, 0]);
      ball(piv, C.inner, [0.15, 0.1, 0.06], [s * 0.1, 0.08, 0.16], false);
      ears.push({ piv, side: s, baseZ: s * 0.5, idx: ears.length });
    });
    ball(head, 0xFFFDF6, [0.5, 0.32, 0.42], [-0.16, 0.92, 0.05]);
    ball(head, 0xFFFDF6, [0.42, 0.3, 0.38], [0.26, 0.86, 0.02]);
  } else {
    [-1, 1].forEach(s => {
      const piv = new THREE.Group(); piv.position.set(s * 0.72, 0.72, -0.05); head.add(piv);
      ball(piv, C.ear, [0.34, 0.34, 0.26], [s * 0.06, 0.1, 0]);
      ears.push({ piv, side: s, baseZ: 0, idx: ears.length });
    });
  }

  // 眼睛 + 腮红
  const eyes = [];
  [-1, 1].forEach(s => {
    const eye = new THREE.Group(); eye.position.set(s * 0.4, 0.06, kind === 'owl' ? .96 : .84); head.add(eye);
    ball(eye, C.iris, [0.16, 0.2, 0.1], [0, 0, 0], false);
    ball(eye, 0xFFFFFF, [0.055, 0.07, 0.03], [s * -0.05, 0.07, 0.08], false);
    eyes.push(eye);
    ball(head, C.cheek, [0.17, 0.1, 0.05], [s * 0.72, -0.2, 0.62], false);
  });
  // 嘴（微笑弧）
  const mouth = new THREE.Mesh(new THREE.TorusGeometry(0.16, 0.045, 8, 20, Math.PI), toon(C.nose));
  mouth.visible = kind !== 'owl';
  mouth.position.set(0, -0.3, 1.07); mouth.rotation.z = Math.PI; head.add(mouth);

  // 手臂（肩 Pivot）+ 腿脚（髋 Pivot）：可摆臂、挥手、踢腿、收腿
  const arms = [];
  [-1, 1].forEach(s => {
    const piv = new THREE.Group(); piv.position.set(s * 0.66, 1.12, 0.14); body.add(piv);
    ball(piv, C.fur, [0.24, 0.3, 0.24], [0, -0.17, 0.04]);
    arms.push({ piv, side: s });
  });
  const legs = [];
  [-1, 1].forEach(s => {
    const piv = new THREE.Group(); piv.position.set(s * 0.34, 0.42, 0.2); body.add(piv);
    ball(piv, C.fur, [0.28, 0.2, 0.34], [0, -0.24, 0.04]);
    legs.push({ piv, side: s });
  });
  // 尾巴（尾根 Pivot）
  const tailPiv = new THREE.Group(); tailPiv.position.set(0, 0.78, -0.45); body.add(tailPiv);
  if (kind === 'frog') {
    // 小蛙没有大尾巴，只在背后留一个小圆鼓包
    ball(tailPiv, C.fur, [0.18, 0.16, 0.18], [0, -0.14, -0.12]);
  } else if (kind === 'fox') {
    ball(tailPiv, C.fur, [0.42, 0.42, 0.62], [0, -0.03, -0.27]);
    ball(tailPiv, C.belly, [0.3, 0.3, 0.3], [0, 0.2, -0.73]);
  } else if (kind === 'mechcoon') {
    // 环纹大尾巴（发条小狸猫）
    ball(tailPiv, C.fur, [0.26, 0.26, 0.5], [0, 0.02, -0.26]);
    ball(tailPiv, 0x4E6E82, [0.25, 0.26, 0.16], [0, 0.02, -0.56]);
    ball(tailPiv, C.fur, [0.2, 0.2, 0.16], [0, 0.06, -0.76]);
  } else if (kind === 'deer') {
    ball(tailPiv, C.belly, [0.2, 0.2, 0.24], [0, -0.04, -0.2]);
  } else {
    ball(tailPiv, C.fur, [0.24, 0.24, 0.24], [0, -0.18, -0.17]);
  }

  // 帽子
  let hatGroup = new THREE.Group(); head.add(hatGroup);
  function setHat(hatId) {
    hatGroup.clear();
    if (hatId === 'straw_hat') {
      cylinder(hatGroup, 0xFBBF24, 0.62, 0.62, 0.06, [0, 0.92, 0]);
      cylinder(hatGroup, 0xEAB308, 0.38, 0.42, 0.32, [0, 1.1, 0]);
    } else if (hatId === 'scholar_cap') {
      box(hatGroup, 0xDC2626, [0.7, 0.12, 0.7], [0, 1.0, 0]);
      box(hatGroup, 0xB91C1C, [0.3, 0.42, 0.3], [0, 1.24, 0]);
    } else if (hatId === 'wizard_hat') {
      cone(hatGroup, 0x6D28D9, 0.5, 0.9, [0, 1.4, 0], 12);
      cylinder(hatGroup, 0x5B21B6, 0.62, 0.62, 0.08, [0, 0.95, 0]);
    }
  }

  return attachMotion({ root, bounce, body, head, arms, legs, tailPiv, ears, eyes, mouth, G, kind, setHat }, { scale, onStep }, opts);
}

// 共用角色动作状态机：走路/小跑/腾空/转向 + 动作覆盖层（欢呼/挥手/点头/推/施法/受击/晕倒/思考/难过…）
// rig = { root, bounce, body, head, arms, legs, tailPiv, ears, eyes, mouth, G, kind, setHat }
// cfg = { scale, onStep }（afterJoints 供物种追加关节，如人类小朋友的屈膝/屈肘）
function attachMotion(rig, cfg = {}, opts = {}) {
  const { root, bounce, body, head, arms, legs, tailPiv, ears, eyes, mouth, G, kind, setHat } = rig;
  const scale = cfg.scale || 1;
  const onStep = cfg.onStep || null;
  root.scale.setScalar(scale);
  const st = {
    mood: 'normal', autoMood: false, squish: 0, squishV: 0, blink: 1.5 + Math.random() * 2, blinking: 0,
    cheer: 0, walk: false,
    phase: 0, speedN: 0, air: 0, turn: 0, lastHeading: null, _lastStep: 0,
    action: null, earT: 1.5 + Math.random() * 3, earTwitch: 0, seed: Math.random() * 6.28,
  };
  const lerp = (a, b, k) => a + (b - a) * k;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const afterJoints = rig.afterJoints;

  // 播放动作：短时动作播完自动回步态；'think' / 'windup' 为持续姿态；play(null) 清除
  // variant：同一动作的变体（如 windup/cast 按三系法术区分、stagger 的 'break' 重击、shout 的 'shield' 张盾）
  function play(name, dur, variant) {
    if (!name) { st.action = null; if (st.autoMood) { st.mood = 'normal'; st.autoMood = false; } return; }
    const d = dur != null ? dur : (ACTION_DUR[name] != null ? ACTION_DUR[name] : 1);
    st.action = { name, t: 0, dur: d, variant: variant || '' };
    if (name === 'cheer' || name === 'wave' || name === 'hop') { st.mood = 'happy'; st.autoMood = true; }
    else if (name === 'sad' || name === 'stagger' || name === 'dizzy') { st.mood = 'sad'; st.autoMood = true; }
    else if (name === 'shout' || name === 'windup') { st.mood = 'wow'; st.autoMood = true; }
    else if (name === 'cast') { st.mood = 'wow'; st.autoMood = true; }
    else if (name === 'guard') { st.mood = 'normal'; st.autoMood = false; }
  }

  // motion: { speed(单位/秒), vy, grounded, heading } —— 由物理控制器传入；不传则按待机处理
  function update(dt, t, motion) {
    dt = Math.min(dt, 0.1);
    const speed = motion ? Math.max(0, motion.speed || 0) : (st.walk ? 4.6 : 0);
    const grounded = motion ? motion.grounded !== false : true;
    const vy = motion && motion.vy != null ? motion.vy : 0;
    const maxS = opts.maxSpeed || 6.2;
    const targetN = clamp(speed / (maxS * 0.82), 0, 1.15);
    st.speedN += (targetN - st.speedN) * Math.min(1, dt * 9);
    const sn = Math.min(1, st.speedN);
    const idleK = Math.max(0, 1 - st.speedN * 2.2);

    // 腾空程度与升降（起跳收腿举臂，下落张开）
    st.air += ((grounded ? 0 : 1) - st.air) * Math.min(1, dt * 11);
    const air = st.air;
    const airRise = clamp((vy + 1.0) / 6, 0, 1);
    const airFall = clamp((-vy + 0.4) / 6, 0, 1);

    // 转向速率 → 侧倾
    if (motion && motion.heading != null) {
      if (st.lastHeading == null) st.lastHeading = motion.heading;
      let dh = motion.heading - st.lastHeading;
      while (dh > Math.PI) dh -= Math.PI * 2;
      while (dh < -Math.PI) dh += Math.PI * 2;
      st.lastHeading = motion.heading;
      const rate = dt > 1e-4 ? dh / dt : 0;
      st.turn += (clamp(rate, -9, 9) - st.turn) * Math.min(1, dt * 7);
    } else st.turn += (0 - st.turn) * Math.min(1, dt * 7);

    // 步态相位（频率随速度略升）+ 落脚回调
    if (grounded && st.speedN > 0.04) {
      st.phase += dt * G.freq * (0.55 + 0.75 * Math.min(1.5, st.speedN));
      const stepIdx = Math.floor(st.phase / Math.PI);
      if (stepIdx !== st._lastStep) {
        st._lastStep = stepIdx;
        if (onStep && st.speedN > 0.3) onStep(stepIdx & 1 ? 1 : -1);
      }
    }

    // ---- 步态基础姿态 ----
    let armFwdL = 0, armFwdR = 0, armLiftL = G.armOut, armLiftR = G.armOut;
    let legFwdL = 0, legFwdR = 0;
    let hopY = 0, lean = 0, roll = 0, yaw = 0;
    let headX = 0, headZ = 0, earDroop = 0;
    const sw = Math.sin(st.phase);
    if (G.mode === 'hop') {
      const airK = Math.max(0, sw);
      const legA = -Math.sin(st.phase) * G.leg * sn;
      legFwdL = legA; legFwdR = legA;
      const armA = -Math.sin(st.phase) * G.arm * sn * 0.7;
      armFwdL = armA; armFwdR = armA;
      armLiftL += airK * 0.35 * sn; armLiftR += airK * 0.35 * sn;
      hopY = Math.pow(Math.abs(sw), 0.85) * G.hop * sn;
      lean = 0.10 * sn;
      roll = Math.sin(st.phase * 0.5) * G.roll * sn;
    } else {
      const legA = sw * G.leg * sn;
      const armA = sw * G.arm * sn;
      legFwdL = legA; legFwdR = -legA;
      armFwdL = -armA; armFwdR = armA; // 左手配右腿（对角步）
      hopY = Math.abs(sw) * G.hop * sn * (G.mode === 'waddle' ? 1.12 : 1);
      lean = 0.07 * sn;
      roll = sw * G.roll * sn;
      yaw = sw * 0.07 * sn;
    }
    // 待机：轻微重心晃 / 手臂随动
    roll += Math.sin(t * 1.05 + st.seed) * 0.016 * idleK;
    lean += Math.sin(t * 0.8 + st.seed * 1.7) * 0.010 * idleK;
    armFwdL += Math.sin(t * 1.3 + st.seed) * 0.055 * idleK;
    armFwdR += Math.sin(t * 1.3 + st.seed + 1.4) * 0.055 * idleK;
    armLiftL += Math.sin(t * 1.1 + 0.7 + st.seed) * 0.03 * idleK;
    armLiftR += Math.sin(t * 1.1 + 2.1 + st.seed) * 0.03 * idleK;

    // 腾空姿态
    if (air > 0.01) {
      const lift = 1.0 + airFall * 0.45;
      legFwdL = lerp(legFwdL, -0.30 - airRise * 0.25, air);
      legFwdR = lerp(legFwdR, G.mode === 'hop' ? -0.30 - airRise * 0.25 : 0.10 - airRise * 0.20, air);
      armLiftL = lerp(armLiftL, lift, air);
      armLiftR = lerp(armLiftR, lift, air);
      armFwdL = lerp(armFwdL, airFall * 0.25, air);
      armFwdR = lerp(armFwdR, airFall * 0.25, air);
      lean = lerp(lean, 0.05 + airFall * 0.10 - airRise * 0.05, air);
    }
    // 转向侧倾（heading 减小 = 右转 → 向右倾）
    roll -= clamp(st.turn * 0.045, -0.22, 0.22) * (0.25 + 0.75 * Math.min(1, st.speedN + air));

    // ---- 动作覆盖层 ----
    const act = st.action;
    if (act) {
      act.t += dt;
      const env = act.dur > 0
        ? Math.max(0, Math.min(1, act.t * 7, (act.dur - act.t) * 7))
        : Math.min(1, act.t * 7);
      const k = act.dur > 0 ? Math.min(1, act.t / act.dur) : 0;
      const p = act.dur > 0 ? Math.sin(k * Math.PI) : 1;
      switch (act.name) {
        case 'wave':
          armLiftR = lerp(armLiftR, 2.1 + Math.sin(t * 10) * 0.32, env);
          armFwdR = lerp(armFwdR, 0.35, env);
          armLiftL = lerp(armLiftL, G.armOut * 0.6, env);
          roll += 0.05 * env; headZ += 0.08 * env;
          break;
        case 'nod':
          headX += Math.sin(k * Math.PI * 2) * 0.30 * env;
          break;
        case 'cheer': {
          const c = Math.sin(t * 12);
          armLiftL = lerp(armLiftL, 2.25 + c * 0.18, env);
          armLiftR = lerp(armLiftR, 2.25 - c * 0.18, env);
          armFwdL = lerp(armFwdL, 0.12, env); armFwdR = lerp(armFwdR, 0.12, env);
          legFwdL = lerp(legFwdL, 0.16 * Math.sin(t * 12), env);
          legFwdR = lerp(legFwdR, -0.16 * Math.sin(t * 12), env);
          hopY += Math.abs(Math.sin(t * 9)) * 0.32 * env;
          headX -= 0.10 * env; headZ += Math.sin(t * 6) * 0.05 * env;
          break;
        }
        case 'hop':
          hopY += p * 0.42;
          armLiftL = lerp(armLiftL, 1.2, env * p); armLiftR = lerp(armLiftR, 1.2, env * p);
          break;
        case 'sad':
          headX += 0.30 * env; lean += 0.10 * env;
          armLiftL = lerp(armLiftL, 0.04, env); armLiftR = lerp(armLiftR, 0.04, env);
          armFwdL = lerp(armFwdL, -0.10, env); armFwdR = lerp(armFwdR, -0.10, env);
          earDroop += 0.42 * env;
          break;
        case 'think':
          armLiftR = lerp(armLiftR, 0.18, env);
          armFwdR = lerp(armFwdR, 1.28, env);
          armFwdL = lerp(armFwdL, 0.15, env);
          headZ += 0.15 * env + Math.sin(t * 2.4) * 0.04 * env;
          headX -= 0.05 * env;
          roll += 0.03 * env;
          break;
        case 'push':
          armFwdL = lerp(armFwdL, 1.55, env * p); armFwdR = lerp(armFwdR, 1.55, env * p);
          armLiftL = lerp(armLiftL, 0.1, env * p); armLiftR = lerp(armLiftR, 0.1, env * p);
          lean += 0.20 * p; hopY += 0.02 * p;
          break;
        case 'cast': {
          // 施法时间轴：蓄力（0→0.52s，法珠在掌前凝聚）→ 推出（0.3s）→ 收势 → 末段 0.22s 归位
          const v = act.variant || '';
          const W = 0.52, OUT = 0.30, IN = 0.22;
          const tIn = Math.min(1, act.t / 0.16);
          const eOut = 1 - Math.pow(1 - Math.max(0, Math.min(1, (act.t - W) / OUT)), 3);
          const tBack = Math.max(0, Math.min(1, (act.t - (act.dur - IN)) / IN));
          const w = tIn * (1 - tBack * tBack);
          const tr = Math.sin(t * 18) * 0.035 * (1 - eOut) * tIn; // 蓄力微颤
          // 三系各有两个关键姿态：Wp 蓄力 / Tp 推出（四肢前摆、外展角度）
          const P = v === 'water_huiyi' ? {
            // 合字晨光：双手先向两侧张开聚拢晨光，再并拢高举推出
            Wp: { aFL: 0.74 + tr, aFR: 0.74 - tr, aLL: 1.08, aLR: 1.08, lL: 0.20, lR: -0.20, lean: -0.10, hop: -0.055, hx: -0.06, hz: 0, roll: 0 },
            Tp: { aFL: 1.02, aFR: 1.02, aLL: 2.32, aLR: 2.32, lL: 0.54, lR: -0.46, lean: 0.22, hop: 0.13, hx: -0.12, hz: 0, roll: 0 },
          } : v === 'thunder_math' ? {
            // 星数甘露：高举的手引星过头，另一手向前下方轻按洒下甘霖
            Wp: { aFL: 0.12 + tr, aFR: 0.95, aLL: 2.42 + tr, aLR: 0.55, lL: 0.24, lR: -0.22, lean: -0.08, hop: -0.03, hx: -0.26, hz: 0, roll: 0 },
            Tp: { aFL: 1.22, aFR: 0.85, aLL: 0.88, aLR: 1.75, lL: 0.20, lR: -0.20, lean: 0.12, hop: 0.15, hx: 0.08, hz: 0, roll: 0 },
          } : {
            // 对韵之风：近侧手臂向后上方引风蓄势，另一手前指瞄准；推出时双臂高举向前挥出
            Wp: { aFL: -0.42 + tr, aFR: 1.15, aLL: 2.02 + tr, aLR: 0.42, lL: 0.32, lR: -0.30, lean: -0.15, hop: -0.05, hx: 0.02, hz: -0.04, roll: 0 },
            Tp: { aFL: 1.0, aFR: 0.8, aLL: 2.36, aLR: 2.16, lL: 0.66, lR: -0.52, lean: 0.30, hop: 0.05, hx: -0.08, hz: 0.04, roll: -0.07 },
          };
          const m = (a, b) => lerp(a, b, eOut);
          armFwdL = lerp(armFwdL, m(P.Wp.aFL, P.Tp.aFL), w);
          armFwdR = lerp(armFwdR, m(P.Wp.aFR, P.Tp.aFR), w);
          armLiftL = lerp(armLiftL, m(P.Wp.aLL, P.Tp.aLL), w);
          armLiftR = lerp(armLiftR, m(P.Wp.aLR, P.Tp.aLR), w);
          legFwdL = lerp(legFwdL, m(P.Wp.lL, P.Tp.lL), w);
          legFwdR = lerp(legFwdR, m(P.Wp.lR, P.Tp.lR), w);
          lean += m(P.Wp.lean, P.Tp.lean) * w;
          hopY += m(P.Wp.hop, P.Tp.hop) * w;
          headX += m(P.Wp.hx, P.Tp.hx) * w;
          headZ += m(P.Wp.hz, P.Tp.hz) * w;
          roll += m(P.Wp.roll, P.Tp.roll) * w;
          break;
        }
        case 'shout': {
          if (act.variant === 'shield') {
            // 张盾：双臂由身前向两侧撑开 + 跺脚，雾盾随之展开
            const open = 1 - Math.pow(1 - Math.min(1, act.t / (act.dur * 0.36)), 2);
            armLiftL = lerp(armLiftL, 1.62 * open + 0.1, env);
            armLiftR = lerp(armLiftR, 1.62 * open + 0.1, env);
            armFwdL = lerp(armFwdL, 0.95 - 0.45 * open, env);
            armFwdR = lerp(armFwdR, 0.95 - 0.45 * open, env);
            lean -= 0.12 * env; headX -= 0.12 * env;
            hopY += 0.07 * Math.sin(Math.min(1, act.t / 0.3) * Math.PI);
            legFwdL = lerp(legFwdL, 0.16, env); legFwdR = lerp(legFwdR, -0.16, env);
          } else {
            armLiftL = lerp(armLiftL, 1.75, env * p); armLiftR = lerp(armLiftR, 1.75, env * p);
            armFwdL = lerp(armFwdL, -0.25, env); armFwdR = lerp(armFwdR, -0.25, env);
            headX -= 0.18 * p; lean -= 0.10 * p;
          }
          break;
        }
        case 'windup': {
          const w = 0.6 + Math.sin(t * 5) * 0.25;
          lean -= 0.20 * env; hopY -= 0.025 * env;
          armLiftL = lerp(armLiftL, 1.0 + w * 0.5, env); armLiftR = lerp(armLiftR, 1.0 + w * 0.5, env);
          armFwdL = lerp(armFwdL, -0.5, env); armFwdR = lerp(armFwdR, -0.5, env);
          headX += 0.12 * env;
          break;
        }
        case 'slam': {
          const hit = Math.min(1, k * 2.4), rec = Math.max(0, (k - 0.65) / 0.35);
          lean += 0.36 * hit * (1 - rec * 0.55);
          armFwdL = lerp(armFwdL, 1.75, hit); armFwdR = lerp(armFwdR, 1.75, hit);
          armLiftL = lerp(armLiftL, 0.15, env); armLiftR = lerp(armLiftR, 0.15, env);
          hopY -= 0.11 * Math.sin(k * Math.PI);
          headX += 0.22 * hit;
          break;
        }
        case 'stagger': {
          const p2 = Math.sin(k * Math.PI);
          const strong = act.variant === 'break' ? 1.45 : 1;
          lean -= 0.30 * p2 * strong; headX -= 0.24 * p2 * strong;
          roll += Math.sin(k * Math.PI * 4) * 0.16 * p2 * (act.variant === 'break' ? 1.6 : 1);
          hopY += p2 * 0.06 * (strong - 1) * 2;
          armLiftL = lerp(armLiftL, 1.35 + Math.sin(t * 22) * 0.25, env * p2);
          armLiftR = lerp(armLiftR, 1.35 - Math.sin(t * 22) * 0.25, env * p2);
          if (act.variant === 'break') {
            armFwdL = lerp(armFwdL, -0.35, env * p2); armFwdR = lerp(armFwdR, -0.35, env * p2);
            legFwdL = lerp(legFwdL, 0.28, env * p2); legFwdR = lerp(legFwdR, -0.12, env * p2);
          }
          break;
        }
        case 'guard': {
          // 雾盾硬抗：双臂架在身前格挡，身体后坐、小幅震颤
          const hitK = Math.sin(Math.min(1, act.t / act.dur) * Math.PI);
          armFwdL = lerp(armFwdL, 1.34, env); armFwdR = lerp(armFwdR, 1.34, env);
          armLiftL = lerp(armLiftL, -0.30, env); armLiftR = lerp(armLiftR, -0.30, env);
          lean -= 0.13 * hitK * env;
          hopY -= 0.05 * hitK * env;
          legFwdL = lerp(legFwdL, 0.20, env); legFwdR = lerp(legFwdR, -0.20, env);
          headX += 0.12 * hitK * env;
          roll += Math.sin(act.t * 34) * 0.045 * hitK * env;
          break;
        }
        case 'dizzy': {
          // 被击败：摇头晃脑转圈圈，双臂松垂
          const sp = act.t * 8.5;
          lean = Math.sin(sp) * 0.15 * env;
          roll = Math.cos(sp) * 0.20 * env;
          headZ = Math.sin(sp + 1.2) * 0.32 * env;
          headX = 0.10 * env;
          armLiftL = lerp(armLiftL, 0.38 + Math.sin(sp) * 0.28, env);
          armLiftR = lerp(armLiftR, 0.38 - Math.sin(sp) * 0.28, env);
          armFwdL = lerp(armFwdL, 0.22, env); armFwdR = lerp(armFwdR, 0.22, env);
          hopY += Math.abs(Math.sin(act.t * 6.4)) * 0.06 * env;
          earDroop += 0.25 * env;
          break;
        }
      }
      if (act.dur > 0 && act.t >= act.dur) {
        st.action = null;
        if (st.autoMood) { st.mood = 'normal'; st.autoMood = false; }
      }
    }

    // ---- 应用到关节 ----
    body.rotation.x = lean;
    body.rotation.z = roll;
    body.rotation.y = yaw;
    const breath = 1 + Math.sin(t * 2.2 + st.seed) * 0.022;
    body.scale.set(breath, breath, breath);
    bounce.position.y = hopY + Math.sin(t * 1.6 + st.seed) * 0.025 * idleK;
    if (Math.abs(st.squish) > 0.001 || Math.abs(st.squishV) > 0.001) {
      st.squishV += (-st.squish * 220 - st.squishV * 14) * dt;
      st.squish += st.squishV * dt;
    }
    const s = st.squish;
    bounce.scale.set(1 + s * 0.28, 1 - s * 0.32, 1 + s * 0.28);

    arms.forEach((a, i) => {
      a.piv.rotation.x = -(i === 0 ? armFwdL : armFwdR);
      a.piv.rotation.z = a.side * (i === 0 ? armLiftL : armLiftR);
    });
    legs.forEach((l, i) => {
      l.piv.rotation.x = -(i === 0 ? legFwdL : legFwdR);
      l.piv.rotation.z = l.side * 0.02;
    });
    head.rotation.x = headX - lean * 0.55;
    head.rotation.z = headZ + Math.sin(t * 1.3 + st.seed) * 0.025 - roll * 0.55;
    head.rotation.y = -yaw * 0.65 + Math.sin(t * 0.47 + st.seed) * 0.055 * idleK;

    // 耳朵：偶发抖动 + 步态晃动 + 情绪耷拉 + 腾空后飘
    st.earT -= dt;
    if (st.earT <= 0) { st.earT = 2.4 + Math.random() * 3.4; st.earTwitch = 0.32; }
    if (st.earTwitch > 0) st.earTwitch -= dt;
    const tw = st.earTwitch > 0 ? Math.sin(st.earTwitch * 46) * Math.min(1, st.earTwitch * 8) : 0;
    const earSway = Math.sin(t * 1.6 + st.seed) * 0.025 + Math.sin(st.phase * 2) * 0.055 * sn;
    ears.forEach(e => {
      e.piv.rotation.z = e.baseZ - e.side * (earDroop + earSway + tw * 0.13 + airFall * 0.22 * air);
      e.piv.rotation.x = Math.sin(t * 1.9 + e.idx * 1.7) * 0.03 - lean * 0.4 + tw * 0.05 + air * 0.12;
    });
    // 尾巴
    tailPiv.rotation.y = Math.sin(t * G.tailSpd * (1 + sn * 0.7) + st.seed) * G.tail * (0.45 + 0.55 * sn);
    tailPiv.rotation.x = 0.12 * sn + Math.sin(t * 1.7 + st.seed) * 0.05 + airFall * 0.35 * air - lean * 0.4;

    // 脸：眨眼 / 表情
    st.blink -= dt;
    if (st.blink <= 0) { st.blinking = 0.18; st.blink = 2 + Math.random() * 3; }
    let eyeY = 1;
    if (st.blinking > 0) { st.blinking = Math.max(0, st.blinking - dt); eyeY = Math.max(0.08, Math.abs(st.blinking / 0.09 - 1)); }
    if (st.mood === 'happy') eyeY *= KID[kind] ? .8 : .45;
    if (st.mood === 'sad') eyeY *= 0.72;
    if (st.mood === 'wow') eyeY *= 1.35;
    eyes.forEach(e => e.scale.y = eyeY);
    mouth.scale.y = st.mood === 'happy' ? 1.6 : (st.mood === 'sad' ? 0.7 : 1);
    if (afterJoints) afterJoints({ st, t, dt, sn, air });
  }
  function pose() {
    return {
      action: st.action ? st.action.name : '',
      variant: st.action ? st.action.variant : '',
      t: st.action ? +st.action.t.toFixed(3) : 0,
      phase: +st.phase.toFixed(3), speedN: +st.speedN.toFixed(3), air: +st.air.toFixed(3),
      armL: +arms[0].piv.rotation.x.toFixed(3), armR: +arms[1].piv.rotation.x.toFixed(3),
      armZL: +arms[0].piv.rotation.z.toFixed(3), armZR: +arms[1].piv.rotation.z.toFixed(3),
      legL: +legs[0].piv.rotation.x.toFixed(3), legR: +legs[1].piv.rotation.x.toFixed(3),
      lean: +body.rotation.x.toFixed(3), roll: +body.rotation.z.toFixed(3),
      hopY: +bounce.position.y.toFixed(3), mood: st.mood,
    };
  }
  function squash(v = 0.9) { st.squish = v; st.squishV = 0; }
  function cheer(sec = 1.4) { play('cheer', sec); }
  function setMood(m) { st.mood = m; st.autoMood = false; }
  setHat(opts.hat || 'none');

  return { root, update, squash, cheer, setMood, setHat, play, pose, state: st, kind, rig: { arms, legs, tailPiv, ears, head, body, bounce } };
}

// ---------- 人类小朋友主角（阿墨 / 团团 / 糯糯）----------
// 沿用 fox / panda / bunny 三个 hero_id（兼容旧存档与测试）；外观从动物改为 Q 版人类小朋友，
// 动作骨架与 buildCritter 共用同一状态机（走路摆臂屈膝 / 跑 / 跳 / 欢呼 / 挥手 / 推 / 施法 / 受击 / 晕倒 / 思考 / 难过）。
const KID = {
  fox: {
    skin: 0xFFDDC0, blush: 0xFF9E9E, hair: 0x5A3A2E,
    top: 0xF2913D, top2: 0xE07B2A, bottom: 0x4E6E8E, shoe: 0x8B5A2B, accent: 0xFFF0DA,
    iris: 0x4A3226, pack: 0xC98B4E, style: 'boy_explorer',
  },
  panda: {
    skin: 0xFFE3CC, blush: 0xFFA3A3, hair: 0x2F2F38,
    top: 0x86BBD8, top2: 0x639FC2, bottom: 0x445A70, shoe: 0x3A4658, accent: 0xFFF7E8,
    iris: 0x2B2B36, pack: 0xE0B060, style: 'boy_engineer',
  },
  bunny: {
    skin: 0xFFE5D0, blush: 0xFF9FB6, hair: 0x7A4A6A,
    top: 0xF6A8C0, top2: 0xE88CA8, bottom: 0xFFF3F6, shoe: 0xE07A92, accent: 0xFFF0DA,
    iris: 0x4A2E3E, pack: 0xF6C8D8, style: 'girl_poet',
  },
};
const KID_GAIT = {
  fox:   { freq: 9.2, arm: 0.62, leg: 0.66, hop: 0.055, roll: 0.032, tail: 0.0, tailSpd: 0, armOut: 0.045, mode: 'biped' },
  panda: { freq: 8.3, arm: 0.54, leg: 0.60, hop: 0.070, roll: 0.050, tail: 0.0, tailSpd: 0, armOut: 0.060, mode: 'biped' },
  bunny: { freq: 8.8, arm: 0.58, leg: 0.62, hop: 0.085, roll: 0.030, tail: 0.0, tailSpd: 0, armOut: 0.050, mode: 'biped' },
};

// 角色专用柔光。克隆并复用材质，不改变共用同色材质的建筑和场景道具。
const softPalette = new WeakMap();
function softenCast(root) {
  root.traverse(node => {
    const source = node.material;
    if (!source?.isMeshToonMaterial) return;
    if (!softPalette.has(source)) {
      softPalette.set(source, new THREE.MeshLambertMaterial({
        color: source.color, emissive: source.color, emissiveIntensity: .37,
      }));
    }
    node.material = softPalette.get(source);
  });
}

// 以轮廓线旋转生成外套、裙摆和短靴，沿前后方向压扁。
function garment(parent, color, profile, depth) {
  const geo = new THREE.LatheGeometry(profile.map(([r,y])=>new THREE.Vector2(r,y)), 24);
  const mesh = new THREE.Mesh(geo, toon(color));
  mesh.scale.z = depth;
  mesh.castShadow = true;
  parent.add(mesh);
  return mesh;
}

const starBadge = (() => {
  const path = new THREE.Shape();
  for (let i=0;i<10;i++) {
    const a = Math.PI/2+i*Math.PI/5, r = i%2 ? .48 : 1;
    path[i ? 'lineTo' : 'moveTo'](Math.cos(a)*r, Math.sin(a)*r);
  }
  path.closePath();
  return new THREE.ExtrudeGeometry(path,{depth:.12,bevelSize:.06,bevelThickness:.06,bevelSegments:2});
})();
function badge(parent,x,y,z,size,color=0xffd34b) {
  const star = new THREE.Mesh(starBadge,toon(color));
  star.position.set(x,y,z);
  star.scale.setScalar(size);
  parent.add(star);
  return star;
}

export function buildKid(kind, opts = {}) {
  const K = KID[kind] || KID.fox;
  const G = KID_GAIT[kind] || KID_GAIT.fox;
  const root = new THREE.Group();
  const bounce = new THREE.Group(); root.add(bounce);
  const body = new THREE.Group(); bounce.add(body);

  const poet = kind === 'bunny', engineer = kind === 'panda';
  const trim = poet ? 0xb54875 : engineer ? 0x284d72 : 0x187877;
  const hem = poet ? .60 : .49;
  garment(body,K.top,[[0,.94],[hem,.95],[hem,1.05],[.44,1.36],[.49,1.63],[.4,1.76],[.17,1.82],[0,1.82]],.84);
  garment(body,K.accent,[[hem+.006,.98],[hem+.006,1.035]],.85);
  ball(body,K.bottom,[.415,.23,.33],[0,.91,0],false);
  if (engineer) {
    // 工装背带裤、黄铜纽扣和胸袋
    garment(body,trim,[[.50,1.047],[.495,1.15],[.47,1.28]],.86);
    ball(body,trim,[.31,.23,.075],[0,1.32,.346],false);
    for (const side of [-1,1]) {
      ball(body,trim,[.066,.23,.06],[side*.235,1.545,.333],false).rotation.z=-side*.15;
      ball(body,0xffc853,[.052,.052,.026],[side*.21,1.43,.401],false);
    }
    badge(body,0,1.29,.43,.084);
  } else {
    const scarf = new THREE.Group(); scarf.position.set(0,1.715,.408); body.add(scarf);
    ball(body,trim,[.495,.13,.423],[0,1.735,0],false);
    for (const side of [-1,1]) {
      ball(scarf,trim,poet ? [.15,.105,.072] : [.08,.183,.055],
        [side*(poet ? .138 : .083),poet?-.035:-.139,0],false).rotation.z=side*.42;
    }
    badge(scarf,0,-.05,.08,.095);
    for(const y of [1.19,1.345]) ball(body,0xffe397,[.034,.034,.028],[0,y,y < 1.2 ? .399 : .378],false);
    if(!poet) {
      for (const side of [-1,1]) ball(body,K.pack,[.068,.34,.046],[side*.323,1.448,.279],false).rotation.z=-side*.16;
    }
  }

  // 背包 / 工具包 / 星囊
  const pack = new THREE.Group(); pack.position.set(0, 1.36, -0.4); body.add(pack);
  ball(pack, K.pack, [0.36, 0.4, 0.24], [0, 0, 0]);
  ball(pack, 0xF7E7C2, [0.25, 0.18, 0.14], [0, -0.1, -0.17], false);
  const roll = cylinder(pack, 0xEBD4A8, 0.19, 0.19, 0.72, [0, 0.44, 0], 12);
  roll.rotation.z = Math.PI / 2;
  cylinder(pack, 0xC98B4E, 0.2, 0.2, 0.07, [0.26, 0.44, 0], 12).rotation.z = Math.PI / 2;
  ball(pack, K.accent, [0.1, 0.1, 0.06], [0, 0.1, -0.24], false);     // 包扣

  // 腿（髋 Pivot + 膝盖 Pivot）：大腿 / 小腿 / 袜子 / 鞋
  const legs = [];
  [-1, 1].forEach(s => {
    const piv = new THREE.Group(); piv.position.set(s * 0.24, 0.92, 0.02); body.add(piv);
    ball(piv, K.bottom, [0.19, 0.27, 0.2], [0, -0.21, 0]);
    const knee = new THREE.Group(); knee.position.set(0, -0.42, 0); piv.add(knee);
    ball(knee, K.skin, [0.155, 0.21, 0.16], [0, -0.16, 0]);
    ball(knee, 0xFFFFFF, [0.165, 0.09, 0.175], [0, -0.29, 0], false); // 短袜
    ball(knee, K.shoe, [0.185, 0.13, 0.27], [0, -0.37, 0.06]);        // 小鞋
    ball(knee, K.accent, [.194,.055,.275], [0,-.455,.06], false);
    ball(knee, trim, [.18,.08,.12], [0,-.304,.138], false);
    legs.push({ piv, side: s, knee });
  });

  // 手臂（肩 Pivot + 肘 Pivot）：短袖 / 小臂 / 手
  const arms = [];
  [-1, 1].forEach(s => {
    const piv = new THREE.Group(); piv.position.set(s * 0.55, 1.66, 0.02); body.add(piv);
    ball(piv, K.top, [0.17, 0.26, 0.17], [0, -0.17, 0]);
    ball(piv, K.accent, [0.178, 0.07, 0.178], [0, -0.34, 0], false);  // 袖口
    const elbow = new THREE.Group(); elbow.position.set(0, -0.36, 0); piv.add(elbow);
    ball(elbow, K.skin, [0.14, 0.2, 0.14], [0, -0.13, 0]);
    ball(elbow, K.skin, [0.155, 0.155, 0.155], [0, -0.32, 0.02]);
    ball(elbow, K.skin, [.072,.095,.075], [-s*.092,-.292,.12], false);
    arms.push({ piv, side: s, elbow });
  });

  // 头：脖子 + 脑袋 + 耳朵 + 头发 + 刘海 + 发型
  const head = new THREE.Group(); head.position.set(0, 2.14, 0); body.add(head);
  cylinder(head, K.skin, 0.14, 0.17, 0.2, [0, 0.0, 0], 12);
  ball(head, K.accent, [0.2, 0.07, 0.2], [0, -0.06, 0], false);       // 小领子
  ball(head, K.skin, [0.76, 0.72, 0.72], [0, 0.24, 0.02]);
  [-1, 1].forEach(s => ball(head, K.skin, [0.13, 0.17, 0.1], [s * 0.74, 0.18, -0.02], false));
  ball(head, K.hair, [0.79, 0.66, 0.77], [0, 0.46, -0.05]);
  ball(head, K.hair, [0.66, 0.42, 0.6], [0, 0.3, -0.36]);
  // 斜刘海和鬓发沿头部曲面排布，露出眉眼。
  for (const side of [-1,1]) {
    ball(head,K.hair,[.124,.242,.16],[side*.646,.387,.319],false).rotation.z=-side*.31;
    ball(head,0xffb89f,[.068,.102,.05],[side*.766,.18,.056],false);
  }
  for(let i=-2;i<=2;i++) {
    const x = i*.22;
    const lock = ball(head,K.hair,[.17,.157+.018*(i%2),.095],
      [x,.65-.045*Math.abs(i),.66-x*x*.75],false);
    lock.rotation.z = poet ? -.68 : engineer ? .28 : .62;
  }

  // 发型 / 小配件
  const cap = new THREE.Group(); head.add(cap);
  const pigtails = [];
  if (K.style === 'girl_poet') {
    [-1, 1].forEach(s => {
      const pg = new THREE.Group(); pg.position.set(s * 0.71, 0.59, -0.12); head.add(pg);
      ball(pg, K.hair, [0.255, 0.36, 0.26], [s * 0.14, -0.16, 0]);
      ball(pg, K.hair, [0.16, 0.2, 0.16], [s * 0.22, -0.54, 0], false);
      ball(pg, 0xFFE066, [0.11, 0.11, 0.11], [s * 0.17, -0.03, 0.1], false);  // 星星发绳
      pigtails.push({ pg, side: s });
    });
    for (const side of [-1, 1]) {
      ball(head, 0xff7893, [.18,.13,.09], [-.42 + side * .13,.73,.55], false).rotation.z = side * .42;
    }
    // 星星发卡
    badge(head,-.42,.72,.677,.127);
  } else if (K.style === 'boy_engineer') {
    // 护目镜挂在额头
    const gog = new THREE.Group(); gog.position.set(0, .886, .69); head.add(gog);
    [-1, 1].forEach(s => {
      const rim = new THREE.Mesh(new THREE.TorusGeometry(.171, .041, 8, 24), toon(0x8A6E3E));
      rim.position.set(s * .211, 0, 0); gog.add(rim);
      ball(gog, 0x52bde1, [.15,.15,.063], [s*.211,0,.015],false);
      ball(gog,0xf3ffff,[.032,.071,.017],[s*.211-.042,.043,.073],false).rotation.z=-.65;
    });
    const strap = new THREE.Mesh(new THREE.TorusGeometry(0.66, 0.045, 8, 24), toon(0x6B5B3A));
    strap.rotation.x = Math.PI / 2 - 0.22; strap.position.set(0, 0.6, 0); strap.scale.z = 0.95; head.add(strap);
  } else {
    // 小探险家：头顶翘起的一撮头发 + 额带
    ball(cap, 0xffba48, [.54,.065,.29], [0,.63,.68]);
    ball(cap, K.top, [.795,.53,.76], [0,.67,-.01]);
    ball(cap, 0xffe084, [.105,.06,.105], [0,1.21,0], false);
    ball(cap,0xffefbc,[.174,.17,.055],[0,.913,.68],false);
    badge(cap,0,.921,.739,.13,trim);
    const band = new THREE.Mesh(new THREE.TorusGeometry(0.735, 0.05, 8, 28), toon(K.top2));
    band.rotation.x = Math.PI / 2; band.position.set(0, .67, 0); cap.add(band);
  }

  // 眼睛（眼白 + 瞳仁 + 高光，整组 scale.y 眨眼）+ 腮红 + 小鼻子 + 微笑
  const eyes = [], brows = [];
  for(const side of [-1,1]) {
    const eye = new THREE.Group();
    eye.position.set(side*.274,.234,.676);
    eye.rotation.y=side*.235;
    head.add(eye);
    ball(eye,0xfff9ed,[.157,.194,.067],[0,0,0],false);
    ball(eye,K.iris,[.118,.159,.054],[-side*.017,0,.048],false);
    ball(eye,0x281b26,[.089,.117,.032],[-side*.019,.019,.082],false);
    ball(eye,0xffffff,[.042,.046,.016],[-.044,.074,.113],false);
    ball(eye,0xffdfab,[.022,.02,.015],[.043,-.079,.096],false);
    eyes.push(eye);
    const brow = ball(head,K.hair,[.106,.024,.033],[side*.28,.467,.675],false);
    brows.push(brow);
    ball(head,K.blush,[.125,.058,.043],[side*.462,.044,.56],false).rotation.y=side*.54;
  }
  ball(head,0xf1ab85,[.038,.028,.026],[0,.112,.738],false);
  const mouth = new THREE.Mesh(new THREE.TorusGeometry(.092,.019,8,20,Math.PI),toon(0x753334));
  mouth.position.set(0,-.009,.704); mouth.rotation.z=Math.PI; head.add(mouth);
  const open = ball(head,0x772c38,[.10,.076,.031],[0,-.045,.697],false);
  const tongue = ball(head,0xff8591,[.068,.031,.017],[0,-.079,.722],false);
  open.visible = tongue.visible = false;

  // 帽子（帽沿更宽，贴合小朋友头围）
  let hatGroup = new THREE.Group(); head.add(hatGroup);
  function setHat(hatId) {
    cap.visible = !['straw_hat','scholar_cap','wizard_hat'].includes(hatId);
    hatGroup.clear();
    if (hatId === 'straw_hat') {
      cylinder(hatGroup, 0xFBBF24, 0.86, 0.86, 0.06, [0, 0.88, 0]);
      cylinder(hatGroup, 0xEAB308, 0.5, 0.56, 0.3, [0, 1.03, 0]);
      cylinder(hatGroup, 0xE07B2A, 0.57, 0.57, 0.08, [0, 0.93, 0], 24);
    } else if (hatId === 'scholar_cap') {
      box(hatGroup, 0xDC2626, [0.78, 0.14, 0.78], [0, 0.92, 0]);
      box(hatGroup, 0xB91C1C, [0.34, 0.38, 0.34], [0, 1.14, 0]);
      ball(hatGroup, 0xFBBF24, [0.07, 0.07, 0.07], [0.28, 0.86, 0.3], false);
    } else if (hatId === 'wizard_hat') {
      cylinder(hatGroup, 0x5B21B6, 0.72, 0.78, 0.08, [0, 0.88, 0]);
      cone(hatGroup, 0x6D28D9, 0.56, 1.0, [0, 1.4, 0], 12);
      ball(hatGroup, 0xFDE68A, [0.07, 0.07, 0.07], [0.2, 1.05, 0.42], false);
    }
  }

  // 类人细节：屈膝 / 屈肘 / 双马尾甩动 / 背包轻晃
  const tailPiv = new THREE.Group(); tailPiv.position.set(0, 1.0, -0.32); body.add(tailPiv); // 占位（状态机需要）
  function afterJoints({ st, t, sn, air }) {
    const sad = st.mood === 'sad', happy = st.mood === 'happy', wow = st.mood === 'wow';
    open.visible = happy || wow;
    open.scale.x = wow ? .06 : .105;
    tongue.visible = happy;
    mouth.visible = !open.visible;
    mouth.rotation.z = sad ? 0 : Math.PI;
    mouth.position.y = sad ? -.073 : -.009;
    mouth.scale.y = sad ? .55 : .68;
    brows.forEach((b,i) => {
      b.position.y = wow ? .49 : .455;
      b.rotation.z = (i ? 1 : -1) * (sad ? -.34 : st.action?.name === 'think' ? .29 : .085);
    });
    arms.forEach((a, i) => {
      const fwd = -a.piv.rotation.x;
      a.elbow.rotation.x = -(0.2 + Math.max(0, fwd) * 0.55 + Math.abs(Math.sin(st.phase)) * 0.14 * sn);
    });
    legs.forEach(l => {
      // 摆动腿经过身体下方时收膝，支撑腿保持伸展。
      const swing = Math.max(0, -l.side * Math.cos(st.phase));
      l.knee.rotation.x = .045 + swing * sn * .68 + air * .45;
    });
    pigtails.forEach(({ pg, side }) => {
      const sad = st.mood === 'sad' ? 0.3 : 0;
      pg.rotation.z = side * (0.14 + sad + Math.sin(t * 2.3 + side * 1.2) * (0.05 + sn * 0.12));
      pg.rotation.x = -air * 0.35 + Math.sin(st.phase * 2) * 0.06 * sn;
    });
    pack.rotation.x = Math.sin(st.phase * 2) * 0.035 * sn - air * 0.1 + (st.mood === 'sad' ? 0.08 : 0);
    head.position.y = 2.14 + Math.sin(t * 2.1 + st.seed) * 0.008 * (1 - sn);
  }

  softenCast(root);
  return attachMotion(
    { root, bounce, body, head, arms, legs, tailPiv, ears: [], eyes, mouth, G, kind, setHat, afterJoints },
    { scale: opts.scale || 1, onStep: opts.onStep || null },
    opts,
  );
}

// ---------- 宠物 / 灵兽伙伴（分层建模 + 表情/扇翅/进食动画）----------
// 五只初始/章节灵兽：流萤星灵 / 竹笋团子 / 云朵绵绵 / 日曜小金乌 / 发条小狸猫
// 返回 { root, update, cheer, eat, setMood, play, state }；root.position 由场景（跟随主角）控制，动画只作用于 internal group。
let spiritGlowTex = null;
function glowSprite(parent, color, size, pos) {
  if (!spiritGlowTex) {
    const cv = document.createElement('canvas'); cv.width = cv.height = 64;
    const x = cv.getContext('2d');
    const g = x.createRadialGradient(32, 32, 2, 32, 32, 32);
    g.addColorStop(0, 'rgba(255,255,255,0.95)'); g.addColorStop(0.35, 'rgba(255,255,255,0.55)'); g.addColorStop(1, 'rgba(255,255,255,0)');
    x.fillStyle = g; x.fillRect(0, 0, 64, 64);
    spiritGlowTex = new THREE.CanvasTexture(cv);
  }
  const mat = new THREE.SpriteMaterial({ map: spiritGlowTex, color, transparent: true, opacity: 0.36, depthWrite: false, blending: THREE.AdditiveBlending });
  const sp = new THREE.Sprite(mat);
  sp.position.set(pos[0], pos[1], pos[2]); sp.scale.setScalar(size);
  parent.add(sp);
  return sp;
}

export function buildSpirit(id, scale = 1) {
  const root = new THREE.Group();
  const inner = new THREE.Group(); root.add(inner);
  const wings = [], eyes = [], smiles = [], glowMats = [];
  let tail = null, extra = null;
  const st = { id, mood: 'normal', blink: 1 + Math.random() * 2.2, blinking: 0, eatT: 0, seed: Math.random() * 6.28, wing: 0 };

  let reaction = null, restingMood = 'normal';
  // 眼睛工厂：眼白 + 瞳仁 + 高光（整组 scale.y 眨眼）
  const addEyes = (parent, xs, y, z, s = 1, iris = 0x2B2230) => {
    xs.forEach(x => {
      const eye = new THREE.Group();
      eye.position.set(x,y,z+.014);
      eye.rotation.y = Math.sign(x)*.16;
      eye.scale.setScalar(s);
      eye.userData.restScale=s;
      parent.add(eye);
      ball(eye,0xfffbec,[.105,.132,.062],[0,0,0],false);
      ball(eye,iris,[.086,.108,.05],[0,0,.043],false);
      ball(eye,0x241d2a,[.058,.075,.028],[0,.015,.072],false);
      ball(eye,0xffffff,[.03,.034,.014],[-.025,.052,.097],false);
      ball(eye,0xffde9c,[.015,.016,.009],[.033,-.048,.087],false);
      eyes.push(eye);
    });
  };
  const cheeks = (parent, xs, y, z, color = 0xFF9E9E, s = 1) => xs.forEach(x => ball(parent, color, [0.11 * s, 0.07 * s, 0.04 * s], [x, y, z], false));
  const smile = (parent, y, z, r = 0.085, color = 0x6B3A32) => {
    const m = new THREE.Mesh(new THREE.TorusGeometry(r, 0.026, 8, 18, Math.PI), toon(color));
    m.position.set(0, y, z); m.rotation.z = Math.PI; parent.add(m);
    smiles.push(m);
    return m;
  };
  // 翅膀：挂在肩后 Pivot 上，rotation.z 扇动
  const addWing = (parent, side, x, y, z, mat, size, baseZ, rotY = 0) => {
    const piv = new THREE.Group(); piv.position.set(x, y, z); piv.rotation.y = rotY; parent.add(piv);
    const w = new THREE.Mesh(SPHERE, mat);
    w.scale.set(size[0], size[1], size[2]); w.position.set(side * size[0] * 0.86, 0, 0); piv.add(w);
    piv.userData = { side, base: side * baseZ, spd: 14, amp: 0.34 };
    wings.push(piv);
    return piv;
  };
  const glowMat = (color, opacity) => {
    const m = new THREE.MeshBasicMaterial({ color, transparent: true, opacity, depthWrite: false });
    glowMats.push(m); return m;
  };

  if (id === 'sprout') {
    // 竹笋团子：糯米团子 + 头顶两片嫩竹叶 + 小手脚
    glowSprite(inner, 0xB8F08A, 1.7, [0, 0.05, -0.05]);
    ball(inner, 0x8BD46A, [0.42, 0.38, 0.38], [0, 0, 0]);
    ball(inner, 0xFFF7E0, [0.28, 0.23, 0.12], [0, -0.06, 0.28], false);
    ball(inner, 0x6FB84E, [0.4, 0.14, 0.36], [0, -0.3, 0]);          // 笋衣底
    ball(inner, 0xE7C28C, [0.24, 0.07, 0.22], [0, -0.4, 0], false);
    for(const side of [-1,1]) {
      ball(inner,0x489748,[.185,.092,.094],[side*.184,-.29,.254],false).rotation.z=side*.48;
    }
    badge(inner,0,-.30,.353,.065);
    // 头顶竹叶
    const stem = cylinder(inner, 0x5FA845, 0.05, 0.06, 0.26, [0, 0.46, 0], 10);
    [-1, 1].forEach(s => {
      const piv = new THREE.Group(); piv.position.set(0, 0.56, 0); inner.add(piv);
      const leaf = new THREE.Mesh(SPHERE, toon(0x6FC24E));
      leaf.scale.set(0.3, 0.09, 0.17); leaf.position.set(s * 0.24, 0.04, 0); leaf.rotation.z = s * 0.42; piv.add(leaf);
      const vein = new THREE.Mesh(SPHERE, toon(0xA8E07E));
      vein.scale.set(0.2, 0.045, 0.1); vein.position.set(s * 0.22, 0.055, 0.02); vein.rotation.z = s * 0.42; piv.add(vein);
      piv.userData = { side: s, base: 0, spd: 3.4, amp: 0.14, leaf: true };
      wings.push(piv);
    });
    // 小叶子手 + 小脚
    [-1, 1].forEach(s => {
      ball(inner, 0x7BC95C, [0.13, 0.1, 0.12], [s * 0.42, -0.04, 0.08]);
      ball(inner, 0x5FA845, [0.14, 0.09, 0.18], [s * 0.17, -0.36, 0.08]);
    });
    addEyes(inner, [-0.15, 0.15], 0.04, 0.315, 1.0, 0x2E4A2A);
    cheeks(inner, [-0.29, 0.29], -0.08, 0.27, 0xFF9E9E, 1);
    smile(inner,-.101,.404,.055);
    for (let i=0;i<5;i++) {
      const a=i*Math.PI*.4;
      ball(inner,0xfffbe3,[.045,.045,.037],[.084*Math.cos(a),.526+.084*Math.sin(a),.108],false);
    }
    ball(inner,0xffba41,[.054,.054,.033],[0,.526,.14],false);
  } else if (id === 'cloud') {
    // 云朵绵绵：多瓣云团 + 腮红 + 彩虹雨珠 + 小云手
    glowSprite(inner, 0xBFEFFF, 2.0, [0, 0.05, -0.1]);
    const puffs = [
      [0, 0, 0, 0.42, 0.35, 0.38, 0xFFFFFF], [-0.32, -0.06, -0.02, 0.3, 0.27, 0.29, 0xEFF9FF],
      [0.32, -0.06, -0.02, 0.31, 0.28, 0.3, 0xEFF9FF], [-0.15, 0.27, -0.04, 0.29, 0.26, 0.27, 0xFFFFFF],
      [0.18, 0.3, -0.05, 0.27, 0.25, 0.26, 0xFFFFFF], [0, -0.22, -0.06, 0.34, 0.22, 0.3, 0xD8F0FB],
    ];
    puffs.forEach(([x, y, z, a, b, c, col]) => ball(inner, col, [a, b, c], [x, y, z]));
    // 小云手
    [-1, 1].forEach(s => ball(inner, 0xFFFFFF, [0.14, 0.12, 0.13], [s * 0.46, -0.1, 0.08]));
    // 脸部
    addEyes(inner, [-0.16, 0.16], 0.02, 0.335, 1.0, 0x2C4A5A);
    cheeks(inner, [-0.3, 0.3], -0.09, 0.29, 0xFFB3C4, 1);
    smile(inner, -.103, .377, .056, 0x4A5A6A);
    // 跨过云顶的彩虹，留出嘴部轮廓
    for (const [i,color] of [0xff8d9e,0xffda70,0x60cfc1].entries()) {
      const arc = new THREE.Mesh(new THREE.TorusGeometry(.535-i*.066,.038,8,28,Math.PI),toon(color));
      arc.position.set(0,.156,-.16);
      inner.add(arc);
    }
    badge(inner,.391,.245,.18,.106);
    // 三颗小雨珠在云下轻轻晃
    const drops = new THREE.Group(); drops.position.set(0, -0.42, 0.02); inner.add(drops);
    [-0.2, 0, 0.2].forEach((x, i) => {
      const d = ball(drops, 0x8FDCF0, [0.055, 0.08, 0.055], [x, -0.08 - (i % 2) * 0.08, 0], false);
      d.userData.y = d.position.y;
    });
    extra = (t,dt,joy) => drops.children.forEach((d,i) => {
      d.position.y = d.userData.y + Math.sin(t*2.2+i*1.3)*.05 - joy*(.1+.07*Math.sin(t*9+i));
    });
  } else if (id === 'sunbird') {
    // 日曜小金乌：金羽圆鸟 + 冠羽 + 大翅膀 + 扇尾
    glowSprite(inner, 0xFFD45C, 2.3, [0, 0.05, -0.08]);
    ball(inner, 0xF5A623, [0.35, 0.37, 0.33], [0, -0.03, 0]);
    ball(inner, 0xFFF3D0, [0.22, 0.24, 0.13], [0, -0.08, 0.25], false);
    ball(inner, 0xFFC24A, [0.28, 0.27, 0.26], [0, 0.34, 0.05]);
    // 喙
    const beak = cone(inner, 0xFF8A3A, 0.09, 0.22, [0, 0.32, 0.36], 8); beak.rotation.x = Math.PI / 2;
    // 冠羽
    [-0.16, 0, 0.16].forEach((x, i) => {
      const c = cone(inner, i === 1 ? 0xFFE066 : 0xFFD45C, 0.07, 0.3, [x, 0.66, 0.02], 6);
      c.rotation.z = -x * 1.4; c.rotation.x = 0.25;
    });
    addEyes(inner, [-0.14, 0.14], 0.37, 0.275, 0.95, 0x3A2A1A);
    cheeks(inner, [-0.24, 0.24], 0.3, 0.23, 0xFF9E7A, 0.9);
    // 翅膀（两片大羽 + 金色羽尖）
    [-1, 1].forEach(s => {
      const mat = toon(0xF5A623); mat.side = THREE.DoubleSide;
      const piv = new THREE.Group(); piv.position.set(s * 0.3, 0.08, -0.02); inner.add(piv);
      const w = new THREE.Mesh(SPHERE, mat); w.scale.set(0.42, 0.15, 0.24); w.position.set(s * 0.36, 0.02, -0.02); piv.add(w);
      const tipMat = toon(0xFFD45C); tipMat.side = THREE.DoubleSide;
      const tip = new THREE.Mesh(SPHERE, tipMat); tip.scale.set(0.2, 0.12, 0.18); tip.position.set(s * 0.64, 0.05, -0.02); piv.add(tip);
      for(let i=0;i<3;i++) {
        const plume = ball(piv,[0xff8436,0xffb338,0xffda55][i],[.205,.064,.083],[s*(.32+i*.118),-.132+i*.052,.125],false);
        plume.rotation.z = s*(i-1)*.27;
      }
      piv.userData = { side: s, base: s * 0.18, spd: 11, amp: 0.42 };
      wings.push(piv);
    });
    // 扇尾
    const fan = new THREE.Group(); fan.position.set(0, -0.05, -0.3); inner.add(fan);
    [-0.5, -0.22, 0.06, 0.34, 0.58].forEach((a, i) => {
      const f = ball(fan, i % 2 ? 0xFFD45C : 0xE8892B, [0.075, 0.32, 0.06], [Math.sin(a) * 0.34 + Math.sin(a) * 0.1, 0.08, -Math.cos(a) * 0.3 - 0.1], false);
      f.rotation.z = -a * 0.9; f.rotation.x = 0.5;
    });
    tail = fan;
    // 小脚
    [-1, 1].forEach(s => { const leg = cylinder(inner, 0xFF8A3A, 0.035, 0.04, 0.14, [s * 0.11, -0.38, 0.08], 8); });
    badge(inner,0,-.065,.387,.12,0xff9833);
    for (const side of [-1,1]) ball(inner,0xf89337,[.085,.046,.12],[side*.11,-.436,.123],false);
  } else if (id === 'mechcoon') {
    // 发条小狸猫：青灰小浣熊 + 眼罩纹 + 环纹大尾巴 + 头顶发条齿轮
    glowSprite(inner, 0xA8E2F0, 1.9, [0, 0.05, -0.08]);
    ball(inner, 0x86A8BC, [0.35, 0.33, 0.31], [0, -0.02, 0]);
    ball(inner, 0xEAF5F8, [0.23, 0.21, 0.13], [0, -0.04, 0.24], false);
    ball(inner, 0x9CB9CB, [0.34, 0.31, 0.3], [0, 0.34, 0.05]);
    // 圆耳 + 内耳
    [-1, 1].forEach(s => {
      ball(inner, 0x6E8EA4, [0.13, 0.13, 0.09], [s * 0.27, 0.58, 0.02]);
      ball(inner, 0xFFC0A8, [0.07, 0.07, 0.05], [s * 0.27, 0.58, 0.1], false);
    });
    // 眼罩纹 + 眼睛
    [-1, 1].forEach(s => ball(inner, 0x3E5568, [0.16, 0.13, 0.065], [s * 0.16, 0.36, 0.27], false));
    addEyes(inner, [-0.16, 0.16], 0.37, 0.3, 0.92, 0x2B3A44);
    // 白色口鼻 + 鼻头 + 微笑
    ball(inner, 0xF3FAFC, [0.15, 0.11, 0.1], [0, 0.26, 0.32], false);
    ball(inner, 0x2C3A44, [0.045, 0.035, 0.03], [0, 0.29, 0.41], false);
    smile(inner, 0.2, 0.395, 0.05, 0x3A4A54);
    cheeks(inner, [-0.3, 0.3], 0.27, 0.22, 0xFF9E9E, 0.85);
    // 小爪 + 小脚 + 铆钉
    [-1, 1].forEach(s => {
      ball(inner, 0x4E6E82, [0.12, 0.1, 0.11], [s * 0.38, -0.05, 0.08]);
      ball(inner, 0x4E6E82, [0.13, 0.08, 0.17], [s * 0.15, -0.34, 0.08]);
      ball(inner, 0xE8F4FA, [0.04, 0.04, 0.03], [s * 0.2, 0.02, 0.3], false);
    });
    // 环纹尾巴
    const tp = new THREE.Group(); tp.position.set(0, -0.04, -0.26); inner.add(tp);
    ball(tp, 0x86A8BC, [0.2, 0.2, 0.3], [0, 0.02, -0.16]);
    ball(tp, 0x4E6E82, [0.19, 0.19, 0.13], [0, 0.06, -0.4]);
    ball(tp, 0x86A8BC, [0.15, 0.15, 0.13], [0, 0.12, -0.56]);
    tail = tp;
    // 头顶发条齿轮（持续旋转）
    const gear = new THREE.Group(); gear.position.set(0,.761,-.02); inner.add(gear);
    cylinder(gear,0xffbd45,.132,.132,.075,[0,0,0],16).rotation.x=Math.PI/2;
    cylinder(gear,0x98602e,.058,.058,.096,[0,0,0],10).rotation.x=Math.PI/2;
    for (let i=0;i<8;i++) {
      const a = i*Math.PI/4;
      const tooth = new THREE.Mesh(new THREE.BoxGeometry(.068,.064,.06),toon(0xffc35a));
      tooth.position.set(Math.cos(a)*.148,Math.sin(a)*.148,0);
      tooth.rotation.z = a;
      gear.add(tooth);
    }
    ball(inner,0x156284,[.317,.082,.291],[0,.103,.055],false);
    badge(inner,0,.056,.369,.083);
    extra = (t,dt,joy) => { gear.rotation.z += dt*(1.65+joy*8); };
  } else {
    // 流萤星灵（默认）：萤火小精灵 + 半透明双翅 + 触角 + 灯笼腹
    glowSprite(inner, 0xFFE066, 2.1, [0, 0, -0.05]);
    ball(inner, 0xFFE066, [0.34, 0.32, 0.3], [0, 0.02, 0]);
    ball(inner, 0xFFF7D6, [0.22, 0.19, 0.13], [0, -0.05, 0.22], false);
    ball(inner, 0xF6B93B, [0.29, 0.2, 0.27], [0, 0.26, -0.03]);        // 头顶小帽
    badge(inner,0,.303,.238,.079,0xfff1a6);
    // 触角 + 发光小球
    [-1, 1].forEach(s => {
      const an = cylinder(inner, 0xC98B4E, 0.018, 0.022, 0.26, [s * 0.12, 0.46, 0.06], 8);
      an.rotation.z = -s * 0.35;
      const tip = ball(inner, 0xFFF3A8, [0.055, 0.055, 0.055], [s * 0.2, 0.6, 0.06], false);
      tip.material = new THREE.MeshBasicMaterial({ color: 0xFFF3A8 });
    });
    addEyes(inner, [-0.14, 0.14], 0.07, 0.265, 0.95, 0x3A2A1E);
    cheeks(inner, [-0.25, 0.25], -0.02, 0.22, 0xFF9E8A, 0.85);
    smile(inner,-.071,.355,.053,0x6B3A32);
    // 灯笼腹（自发光 + 光晕）
    const lamp = ball(inner, 0xFFE066, [0.19, 0.22, 0.2], [0, -0.32, -0.1], false);
    lamp.material = new THREE.MeshBasicMaterial({ color: 0xFFEB8A });
    const glow = glowSprite(inner, 0xFFE066, .95, [0,-.32,-.1]);
    extra = (t,dt,joy) => {
      glow.scale.setScalar(.95 + joy*.58 + .08*Math.sin(t*4));
      glow.material.opacity = .36 + joy*.44;
    };
    // 两对半透明翅膀
    const wingMat = glowMat(0x86e7ff, 0.78); wingMat.side = THREE.DoubleSide; wingMat.blending = THREE.NormalBlending;
    [-1, 1].forEach(s => {
      const wing = addWing(inner,s,s*.16,.18,-.18,wingMat,[.36,.137,.17],.56);
      ball(wing,0xeaffff,[.112,.031,.022],[s*.46,.036,.131],false);
      badge(wing,s*.506,-.018,.154,.048,0xffffff);
      addWing(inner, s, s * 0.12, 0.02, -0.2, wingMat, [.274,.105,.13], -.27).userData.spd = 18;
    });
    // 小脚
    [-1, 1].forEach(s => ball(inner, 0xD99A3C, [0.07, 0.09, 0.08], [s * 0.12, -0.36, 0.02], false));
  }

  root.scale.setScalar(scale);
  softenCast(root);
  function update(dt,t) {
    let joy = 0, chew = 0;
    if (reaction) {
      reaction.left = Math.max(0,reaction.left-dt);
      const u = 1-reaction.left/reaction.duration;
      if (reaction.name === 'cheer') joy = Math.sin(Math.PI*u);
      if (reaction.name === 'eat') chew = Math.sin(u*Math.PI*4)*Math.sin(u*Math.PI);
      st.eatT = reaction.name === 'eat' ? reaction.left : 0;
      if (!reaction.left) { reaction = null; st.mood = restingMood; }
    }
    st.blink -= dt;
    if (st.blink <= 0) { st.blinking = .16; st.blink = 2+Math.random()*2.6; }
    st.blinking = Math.max(0,st.blinking-dt);
    const sad = st.mood === 'sad';
    const eyeY = Math.max(.08,Math.abs(st.blinking/.08-1)) * (sad ? .72 : 1-.32*joy);
    eyes.forEach(e=>{ e.scale.y=e.userData.restScale*eyeY; });
    smiles.forEach(m=>{
      m.rotation.z = sad ? 0 : Math.PI;
      m.scale.y = sad ? .55 : .8+.32*joy+chew*.32;
    });
    const calm = sad ? .46 : 1;
    const bob = id === 'sprout' ? 3.3 : id === 'cloud' ? 1.85 : 2.5;
    inner.position.y = Math.sin(t*bob+st.seed)*.074*calm+joy*.145+Math.abs(chew)*.07;
    inner.rotation.z = Math.sin(t*1.7+st.seed)*.056*calm + joy*Math.sin(t*10)*.19;
    inner.rotation.y = Math.sin(t*.9+st.seed)*.18;
    inner.rotation.x = sad ? .17 : chew*.12-joy*.09;
    const stretch = .09*chew+.055*joy;
    inner.scale.set(1-stretch*.48,1+stretch,1-stretch*.48);
    wings.forEach(w=>{
      const u=w.userData;
      const lift = u.leaf ? .42 : id === 'sunbird' ? .52 : .075;
      w.rotation.z = u.base + u.side*(joy*lift + Math.sin(t*u.spd+st.seed)*u.amp*calm);
    });
    if(tail) tail.rotation.y = Math.sin(t*2.3+st.seed)*(.32+joy*.45);
    if(extra) extra(t,dt,joy);
    glowMats.forEach(m=>{m.opacity=.77+.09*Math.sin(t*3+st.seed);});
  }
  function setMood(m) {
    restingMood = st.mood = m;
    reaction = null;
    st.eatT = 0;
  }
  function play(name,seconds) {
    if (name !== 'eat' && name !== 'cheer' && name !== 'sad') return setMood('normal');
    if (name === 'sad' && seconds == null) return setMood('sad');
    const duration = Math.max(.01,seconds ?? (name === 'eat' ? .85 : 1.2));
    reaction = {name,duration,left:duration};
    st.mood = name === 'sad' ? 'sad' : 'happy';
    st.eatT = name === 'eat' ? duration : 0;
  }
  function eat() { play('eat'); }
  function cheer(seconds) { play('cheer',seconds); }

  return { root, update, eat, cheer, setMood, play, state: st };
}

// ---------- 家具（程序化）----------
export function buildFurniture(id) {
  const g = new THREE.Group();
  if (id === 'bookshelf') {
    box(g, 0xB4793F, [1.2, 1.8, 0.5], [0, 0.9, 0]);
    [0.4, 0.9, 1.4].forEach(y => box(g, 0x8B5A2B, [1.1, 0.08, 0.55], [0, y, 0]));
    [0, 0.3, 0.6].forEach(x => box(g, 0xC84B4B, [0.16, 0.4, 0.3], [x - 0.3, 0.65, 0]));
  } else if (id === 'lantern') {
    cylinder(g, 0xEAB308, 0.35, 0.35, 0.7, [0, 0.75, 0]);
    ball(g, 0xFFE9A8, [0.3, 0.35, 0.3], [0, 0.75, 0], false);
  } else if (id === 'cushion') {
    cylinder(g, 0xEF7E7E, 0.5, 0.55, 0.24, [0, 0.12, 0], 20);
    ball(g, 0xFFF0F0, [0.2, 0.06, 0.2], [0, 0.26, 0], false);
  } else if (id === 'telescope') {
    cylinder(g, 0xB48A3A, 0.08, 0.12, 1.0, [0, 0.5, 0]);
    const t = cylinder(g, 0xC9A24A, 0.18, 0.12, 0.8, [0, 1.15, 0]); t.rotation.z = 0.5;
  } else if (id === 'bonsai') {
    cylinder(g, 0x9A6B3F, 0.35, 0.3, 0.25, [0, 0.12, 0]);
    ball(g, 0x4E8B57, [0.45, 0.4, 0.4], [0, 0.6, 0]);
    ball(g, 0x5DA068, [0.3, 0.28, 0.3], [0.2, 0.85, 0]);
  } else if (id === 'globe') {
    ball(g, 0x5AA7B8, [0.4, 0.4, 0.4], [0, 0.85, 0]);
    cylinder(g, 0xB48A3A, 0.3, 0.35, 0.1, [0, 0.42, 0]);
  }
  return g;
}

// ---------- 星星粒子（点击/答对反馈）----------
let starTex = null;
function getStarTex() {
  if (starTex) return starTex;
  const cv = document.createElement('canvas'); cv.width = cv.height = 64;
  const x = cv.getContext('2d'); x.translate(32, 32); x.beginPath();
  for (let i = 0; i < 10; i++) { const a = Math.PI / 5 * i - Math.PI / 2; const r = i % 2 ? 12 : 28; x.lineTo(Math.cos(a) * r, Math.sin(a) * r); }
  x.closePath(); x.fillStyle = '#FFD24A'; x.fill(); x.lineWidth = 4; x.strokeStyle = '#FFF3B0'; x.stroke();
  starTex = new THREE.CanvasTexture(cv); return starTex;
}
let puffTex = null;
function getPuffTex() {
  if (puffTex) return puffTex;
  const cv = document.createElement('canvas'); cv.width = cv.height = 64;
  const x = cv.getContext('2d');
  const g = x.createRadialGradient(32, 32, 2, 32, 32, 30);
  g.addColorStop(0, 'rgba(255,255,255,0.95)'); g.addColorStop(0.55, 'rgba(255,255,255,0.45)'); g.addColorStop(1, 'rgba(255,255,255,0)');
  x.fillStyle = g; x.fillRect(0, 0, 64, 64);
  puffTex = new THREE.CanvasTexture(cv); return puffTex;
}
export class ParticleSystem {
  constructor(scene) { this.scene = scene; this.items = []; }
  burst(pos, color = 0xFFD24A, count = 12) {
    for (let i = 0; i < count; i++) {
      const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: getStarTex(), color, transparent: true, depthWrite: false }));
      sp.position.copy(pos); sp.scale.setScalar(0.3 + Math.random() * 0.2);
      this.scene.add(sp);
      this.items.push({ sp, life: 1, v: new THREE.Vector3((Math.random() - 0.5) * 5, 3 + Math.random() * 3, (Math.random() - 0.5) * 3), rot: (Math.random() - 0.5) * 6 });
    }
  }
  // 轻柔尘土团（落脚 / 起步用）：软圆斑，低飘、快散、变大变淡
  puff(pos, color = 0xFFF3D9, count = 3) {
    for (let i = 0; i < count; i++) {
      const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: getPuffTex(), color, transparent: true, opacity: 0.55, depthWrite: false }));
      sp.position.copy(pos);
      sp.position.x += (Math.random() - 0.5) * 0.3; sp.position.z += (Math.random() - 0.5) * 0.3;
      const s = 0.16 + Math.random() * 0.12; sp.scale.setScalar(s);
      this.scene.add(sp);
      this.items.push({
        sp, life: 0.8, decay: 2.6, grow: 1.9, rot: 0,
        v: new THREE.Vector3((Math.random() - 0.5) * 1.1, 0.55 + Math.random() * 0.45, (Math.random() - 0.5) * 1.1),
      });
    }
  }
  update(dt) {
    for (let i = this.items.length - 1; i >= 0; i--) {
      const p = this.items[i]; p.life -= dt * (p.decay || 1.4); p.v.y -= dt * (p.grow ? 1.6 : 9);
      p.sp.position.addScaledVector(p.v, dt); p.sp.material.rotation += (p.rot || 0) * dt;
      p.sp.material.opacity = Math.max(0, Math.min(1, p.life));
      p.sp.scale.multiplyScalar(1 + dt * (p.grow || 0.4));
      if (p.life <= 0) { this.scene.remove(p.sp); p.sp.material.dispose(); this.items.splice(i, 1); }
    }
  }
}

// ---------- 3D 文字标签（Canvas 文字 → billboard Sprite）----------
function roundRectPath(c, x, y, w, h, r) {
  r = Math.min(r, w / 2, h / 2);
  c.moveTo(x + r, y);
  c.arcTo(x + w, y, x + w, y + h, r);
  c.arcTo(x + w, y + h, x, y + h, r);
  c.arcTo(x, y + h, x, y, r);
  c.arcTo(x, y, x + w, y, r);
  c.closePath();
}
export function textSprite(parent, text, opts = {}) {
  const size = opts.size || 56;
  const pad = opts.pad != null ? opts.pad : 20;
  const font = `900 ${size}px "PingFang SC", "Microsoft YaHei", -apple-system, sans-serif`;
  const probe = document.createElement('canvas').getContext('2d');
  probe.font = font;
  const tw = Math.ceil(probe.measureText(text).width);
  const W = Math.max(tw + pad * 2, opts.minW || 0), H = size + pad * 2;
  const cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  const c = cv.getContext('2d');
  const r = opts.radius != null ? opts.radius : H * 0.34;
  if (opts.bg || opts.border) {
    c.beginPath();
    roundRectPath(c, 5, 5, W - 10, H - 10, r);
    if (opts.bg) { c.fillStyle = opts.bg; c.fill(); }
    if (opts.border) { c.lineWidth = opts.borderW || 8; c.strokeStyle = opts.border; c.stroke(); }
  }
  c.font = font; c.textAlign = 'center'; c.textBaseline = 'middle';
  if (opts.stroke) { c.lineWidth = opts.strokeW || 8; c.strokeStyle = opts.stroke; c.lineJoin = 'round'; c.strokeText(text, W / 2, H / 2 + 4); }
  c.fillStyle = opts.color || '#5C4938';
  c.fillText(text, W / 2, H / 2 + 4);
  const tex = new THREE.CanvasTexture(cv);
  if ('colorSpace' in tex) tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = 4;
  const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, transparent: true, depthWrite: false }));
  sp.raycast = () => {}; // 纯装饰标签，不拦截 3D 点击（否则前面的标签会挡住后面的目标）
  const h = opts.scale || 0.6;
  sp.scale.set(W / H * h, h, 1);
  if (parent) parent.add(sp);
  return sp;
}

// ---------- 场景基础：渲染器 / 相机 / 灯光 ----------
export function setupStage(canvas, opts = {}) {
  const fixed = opts.fixed ? true : false;
  const W = fixed ? (opts.w || 300) : innerWidth;
  const H = fixed ? (opts.h || 300) : innerHeight;
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true });
  renderer.setPixelRatio(fixed ? 1 : Math.min(devicePixelRatio, 2));
  renderer.setSize(W, H, false);
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0xAFE0EE);
  scene.fog = new THREE.Fog(0xAFE0EE, 22, 48);
  const camera = new THREE.PerspectiveCamera(42, W / H, 0.1, 420);
  const ambient = new THREE.AmbientLight(0xFFFFFF, 0.46);
  scene.add(ambient);
  const key = new THREE.DirectionalLight(0xFFF6E0, 0.9);
  key.position.set(-8, 16, 9); key.castShadow = true;
  key.shadow.mapSize.set(1024, 1024);
  key.shadow.camera.left = -24; key.shadow.camera.right = 24;
  key.shadow.camera.top = 24; key.shadow.camera.bottom = -24;
  key.shadow.bias = -0.0008;
  scene.add(key);
  const fill = new THREE.DirectionalLight(0xBFE4FF, 0.22);
  fill.position.set(8, 6, -6); scene.add(fill);
  const particles = new ParticleSystem(scene);
  function resize() {
    if (fixed) return;
    camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix();
    renderer.setSize(innerWidth, innerHeight);
  }
  if (!fixed) addEventListener('resize', resize);
  return { renderer, scene, camera, particles, resize, lights: { ambient, key, fill } };
}

// ---------- 环境道具（统一造型语言：圆润、轻描边、亮面高光）----------
function lighten(hex, k) { return new THREE.Color(hex).lerp(new THREE.Color(0xFFFFFF), k).getHex(); }

export function tree(parent, x, z, opts = {}) {
  const s = opts.scale || 1, kind = opts.kind || 'round';
  const g = new THREE.Group();
  const trunk = opts.trunk || 0x9C6F47;
  const main = opts.color || 0x5CA85E;
  if (kind === 'pine') {
    cylinder(g, trunk, 0.13, 0.22, 0.9, [0, 0.45, 0], 8);
    cone(g, main, 0.9, 1.3, [0, 1.25, 0], 9);
    cone(g, main, 0.66, 1.05, [0, 1.98, 0], 9);
    cone(g, lighten(main, 0.06), 0.42, 0.82, [0, 2.6, 0], 9);
  } else {
    cylinder(g, trunk, 0.16, 0.27, 1.05, [0, 0.52, 0], 8);
    ball(g, main, [0.98, 0.86, 0.98], [0, 1.62, 0]);
    ball(g, lighten(main, 0.12), [0.62, 0.54, 0.62], [0.46, 1.34, 0.28], false);
    ball(g, lighten(main, 0.05), [0.52, 0.46, 0.52], [-0.48, 1.42, -0.18], false);
  }
  g.position.set(x, 0, z); g.scale.setScalar(s);
  parent.add(g);
  return g;
}

export function bush(parent, x, z, opts = {}) {
  const g = new THREE.Group();
  const c = opts.color || 0x6DB56B;
  ball(g, c, [0.55, 0.42, 0.55], [0, 0.32, 0]);
  ball(g, lighten(c, 0.1), [0.42, 0.36, 0.42], [0.42, 0.28, 0.16]);
  ball(g, lighten(c, 0.04), [0.38, 0.32, 0.38], [-0.4, 0.26, -0.1]);
  if (opts.flower) {
    ball(g, opts.flower, [0.085, 0.085, 0.085], [0.2, 0.66, 0.28], false);
    ball(g, opts.flower, [0.085, 0.085, 0.085], [-0.28, 0.56, 0.14], false);
    ball(g, opts.flower, [0.075, 0.075, 0.075], [0.5, 0.52, 0.1], false);
  }
  g.position.set(x, 0, z); g.scale.setScalar(opts.scale || 1);
  g.rotation.y = opts.rot || 0;
  parent.add(g);
  return g;
}

export function rock(parent, x, z, opts = {}) {
  const g = new THREE.Group();
  const c = opts.color || 0xBFB6AC;
  ball(g, c, [0.64, 0.48, 0.54], [0, 0.32, 0]);
  ball(g, lighten(c, 0.16), [0.4, 0.32, 0.38], [0.3, 0.48, 0.14], false);
  g.rotation.y = opts.rot || 0.6;
  g.position.set(x, 0, z); g.scale.setScalar(opts.scale || 1);
  parent.add(g);
  return g;
}

export function flower(parent, x, z, color = 0xFF8FA8, s = 1) {
  const g = new THREE.Group();
  const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.03, 0.22, 6), toon(0x6BB162));
  stem.position.set(0, 0.11, 0); g.add(stem);
  ball(g, color, [0.105, 0.075, 0.105], [0, 0.26, 0], false);
  ball(g, 0xFFE27A, [0.045, 0.05, 0.045], [0, 0.3, 0], false);
  g.position.set(x, 0, z); g.scale.setScalar(s);
  parent.add(g);
  return g;
}

export function softShadowTexture() {
  const cv = document.createElement('canvas'); cv.width = cv.height = 128;
  const x = cv.getContext('2d');
  const g = x.createRadialGradient(64, 64, 4, 64, 64, 60);
  g.addColorStop(0, 'rgba(60,80,50,0.4)'); g.addColorStop(1, 'rgba(60,80,50,0)');
  x.fillStyle = g; x.fillRect(0, 0, 128, 128);
  return new THREE.CanvasTexture(cv);
}
