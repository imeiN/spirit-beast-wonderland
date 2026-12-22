// 灵兽奇境 3D · 舞台布局与美术系统
// 统一构图四层：渐变天空 → 远山丘陵/云 → 地面或圆形舞台 → 主体。
// 所有场景从同一套主题色板取色，保证全游戏气质一致（清新绘本 / 低饱和背景 + 高饱和主体）。
import * as THREE from 'three';

export const THEMES = {
  // 主世界：晴朗上午（底部给淡天蓝，浮岛四周露出的天/云不会像白洞）
  island: {
    top: 0x57BEE8, mid: 0xA4E1F3, bot: 0xD8EFF6, fog: 0xD8EFF6,
    ground: 0x95D27C, hillNear: 0x8FCB88, hillFar: 0xB4DCD2, cloud: 0xFFFFFF,
    key: 0xFFF6E0, keyI: 0.9, ambI: 0.46, fillI: 0.22, fogNear: 29, fogFar: 184,
  },
  // 创角：清晨奶油色
  select: {
    top: 0x6AC6EA, mid: 0xCDEBF2, bot: 0xFFF3DF, fog: 0xFFF3DF,
    ground: 0xB5D986, hillNear: 0xBFE0B8, hillFar: 0xC9E4DA, cloud: 0xFFFFFF,
    key: 0xFFF3DC, keyI: 0.95, ambI: 0.5, fillI: 0.25, fogNear: 26, fogFar: 96,
  },
  // 祭坛谜题：日出暖金
  altar: {
    top: 0x7CC9EC, mid: 0xFFD9A6, bot: 0xFFF2D2, fog: 0xFFE7C2,
    ground: 0x96D27F, hillNear: 0x8DC98A, hillFar: 0xD9CBB8, cloud: 0xFFF7E8,
    key: 0xFFEBC8, keyI: 0.95, ambI: 0.5, fillI: 0.2, fogNear: 22, fogFar: 90,
  },
  // 木桥谜题：清爽正午
  bridge: {
    top: 0x4FBDEB, mid: 0xA9E4F4, bot: 0xF1F7E2, fog: 0xD6EEF0,
    ground: 0x90D07A, hillNear: 0x89C884, hillFar: 0xB2DCD6, cloud: 0xFFFFFF,
    key: 0xFFF8E6, keyI: 0.92, ambI: 0.48, fillI: 0.22, fogNear: 22, fogFar: 92,
  },
  // 音律谜题：淡紫暮色
  sonic: {
    top: 0x7E8BE0, mid: 0xD3BCF2, bot: 0xFFEAD8, fog: 0xEBDCF2,
    ground: 0x9BD188, hillNear: 0x9BB8D8, hillFar: 0xC8C2E6, cloud: 0xFFF2FA,
    key: 0xFFF0DE, keyI: 0.95, ambI: 0.52, fillI: 0.24, fogNear: 22, fogFar: 92,
  },
  // Boss 战：暮紫橙霞
  battle: {
    top: 0x3F4C9C, mid: 0x9C79C8, bot: 0xFFC99E, fog: 0xE2B9C4,
    ground: 0x7FBF8A, hillNear: 0x8A86BE, hillFar: 0xB79BD0, cloud: 0xFFD9DC,
    key: 0xFFE2C4, keyI: 0.95, ambI: 0.42, fillI: 0.3, fogNear: 22, fogFar: 96,
  },
  // 图鉴：薄荷书房
  compendium: {
    top: 0x8FD4C8, mid: 0xCDEBDD, bot: 0xF6F4E4, fog: 0xE6F0E2,
    ground: 0xB9DFA8, hillNear: 0xA9D6B4, hillFar: 0xBEDCCB, cloud: 0xFFFFFF,
    key: 0xFFF6E6, keyI: 0.95, ambI: 0.5, fillI: 0.22, fogNear: 26, fogFar: 96,
  },
};

export const toonMat = (color, extra = {}) => new THREE.MeshToonMaterial({ color, ...extra });

// 应用主题：背景、雾、三盏灯强度
export function applyTheme(stage, name) {
  const t = THEMES[name] || THEMES.island;
  stage.scene.background = new THREE.Color(t.bot);
  stage.scene.fog = new THREE.Fog(t.fog, t.fogNear, t.fogFar);
  if (stage.lights) {
    // 主题里写的是相对亮度；×系数换算到 three r155+ 物理光照单位的可读区间
    stage.lights.key.intensity = t.keyI * 1.9;
    stage.lights.key.color.setHex(t.key);
    stage.lights.ambient.intensity = t.ambI * 1.28;
    stage.lights.fill.intensity = t.fillI * 1.5;
    stage.lights.key.position.set(-8, 16, 9);
  }
  return t;
}

// ---------- 渐变天空穹顶（顶点色，稳定不走 shader 色彩空间坑）----------
function skyDome(top, mid, bot, radius = 150) {
  const geo = new THREE.SphereGeometry(radius, 32, 20);
  const pos = geo.attributes.position;
  const colors = new Float32Array(pos.count * 3);
  const cTop = new THREE.Color(top), cMid = new THREE.Color(mid), cBot = new THREE.Color(bot);
  const c = new THREE.Color();
  const ss = (x, a, b) => { const k = Math.min(1, Math.max(0, (x - a) / (b - a))); return k * k * (3 - 2 * k); };
  for (let i = 0; i < pos.count; i++) {
    const y = pos.getY(i) / radius; // -1..1
    if (y < 0.2) c.copy(cBot).lerp(cMid, ss(y, -0.1, 0.24));
    else c.copy(cMid).lerp(cTop, ss(y, 0.2, 0.8));
    colors[i * 3] = c.r; colors[i * 3 + 1] = c.g; colors[i * 3 + 2] = c.b;
  }
  geo.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  const mat = new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.BackSide, fog: false, depthWrite: false });
  const mesh = new THREE.Mesh(geo, mat);
  mesh.renderOrder = -10;
  return mesh;
}

// ---------- 远山一圈 ----------
function hillRing(t, radius, count, seed = 3) {
  const g = new THREE.Group();
  const rand = (s) => { const x = Math.sin(s * 127.1) * 43758.5453; return x - Math.floor(x); };
  const geo = new THREE.SphereGeometry(1, 18, 12);
  const near = toonMat(t.hillNear);
  const far = toonMat(t.hillFar);
  for (let i = 0; i < count; i++) {
    const a = (i / count) * Math.PI * 2 + rand(i + seed) * 0.25;
    const isNear = i % 2 === 0;
    const r = radius * (isNear ? 0.82 : 1.02) + rand(i + 11) * 8;
    const w = (isNear ? 11 : 19) + rand(i + 17) * 9;
    const h = (isNear ? 4.2 : 8.4) + rand(i + 23) * 5.5;
    const m = new THREE.Mesh(geo, isNear ? near : far);
    m.position.set(Math.cos(a) * r, -h * 0.32, Math.sin(a) * r);
    m.scale.set(w, h, w * 0.9);
    g.add(m);
  }
  return g;
}

// ---------- 云朵一圈（靠近地平线，低处飘） ----------
function cloudRing(t, radius, seed = 7) {
  const g = new THREE.Group();
  const rand = (s) => { const x = Math.sin(s * 91.7) * 23421.63; return x - Math.floor(x); };
  const geo = new THREE.SphereGeometry(1, 14, 10);
  const mat = new THREE.MeshBasicMaterial({ color: t.cloud, fog: false, transparent: true, opacity: 0.94 });
  for (let i = 0; i < 9; i++) {
    const a = (i / 9) * Math.PI * 2 + rand(i) * 0.5;
    const r = radius + rand(i + 5) * 16;
    const cloud = new THREE.Group();
    const n = 3 + (i % 2);
    for (let k = 0; k < n; k++) {
      const m = new THREE.Mesh(geo, mat);
      const s = 3.2 + rand(i * 3 + k) * 2.6;
      m.position.set((k - n / 2) * 3.4, rand(i * 5 + k) * 1.2, 0);
      m.scale.set(s * 1.5, s * 0.72, s);
      cloud.add(m);
    }
    cloud.position.set(Math.cos(a) * r, 4.5 + rand(i + 2) * 5.5, Math.sin(a) * r);
    cloud.lookAt(0, cloud.position.y, 0);
    g.add(cloud);
  }
  return g;
}

// 单朵云（可摆位置/大小，用于浮空岛四周点缀）
export function cloud(parent, color, x, y, z, s = 1) {
  const geo = new THREE.SphereGeometry(1, 14, 10);
  const mat = new THREE.MeshBasicMaterial({ color, fog: false, transparent: true, opacity: 0.92 });
  const g = new THREE.Group();
  [[0, 0, 0, 3.6], [3.2, -0.4, 0.2, 2.7], [-3.1, -0.5, -0.2, 2.5], [1.2, 1.0, 0, 2.3], [-1.4, 0.8, 0.3, 2.0]].forEach(([dx, dy, dz, r]) => {
    const m = new THREE.Mesh(geo, mat);
    m.position.set(dx, dy, dz); m.scale.set(r * 1.5, r * 0.7, r);
    g.add(m);
  });
  g.position.set(x, y, z);
  g.scale.setScalar(s);
  parent.add(g);
  return g;
}

// ---------- 舞台背景总装 ----------
export function buildBackdrop(stage, themeName, opts = {}) {
  const t = applyTheme(stage, themeName);
  const g = new THREE.Group();
  g.name = '__backdrop__';
  g.add(skyDome(t.top, t.mid, t.bot));
  if (opts.ground !== false) {
    const radius = opts.groundR || 190;
    const ground = new THREE.Mesh(new THREE.CircleGeometry(radius, 56), toonMat(t.ground));
    ground.rotation.x = -Math.PI / 2;
    ground.position.y = opts.groundY != null ? opts.groundY : -0.03;
    ground.receiveShadow = true;
    g.add(ground);
  }
  if (opts.hills !== false) g.add(hillRing(t, opts.hillR || 62, opts.hillCount || 16, opts.seed || 3));
  if (opts.clouds !== false) g.add(cloudRing(t, opts.cloudR || 54, (opts.seed || 3) + 4));
  stage.scene.add(g);
  return g;
}

// ---------- 柔光贴片（台座外圈微光，可选） ----------
export function softGlowTexture(hex = '#FFD24A') {
  const cv = document.createElement('canvas'); cv.width = cv.height = 128;
  const x = cv.getContext('2d');
  const g = x.createRadialGradient(64, 64, 2, 64, 64, 64);
  g.addColorStop(0, hex); g.addColorStop(1, 'rgba(255,255,255,0)');
  x.fillStyle = g; x.fillRect(0, 0, 128, 128);
  return new THREE.CanvasTexture(cv);
}
