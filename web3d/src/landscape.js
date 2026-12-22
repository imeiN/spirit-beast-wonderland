import * as THREE from 'three';

// 在岛面世界坐标绘制地表，路和阴影随岛面一次提交，不增设点击平面。
function randomSequence(seed) {
  let n = Math.abs(Math.round(seed)) + 1;
  return () => (n = (n * 16807) % 2147483647) / 2147483647;
}

function paintGround(is, chapter, houses, plants, routes) {
  const canvas = document.createElement('canvas');
  const size = is.id === 'main' ? 1536 : 768;
  canvas.width = canvas.height = size;
  const ctx = canvas.getContext('2d');
  const rnd = randomSequence(is.x * 173 + is.z * 7 + is.r);
  const scale = size / (2 * is.r);
  ctx.scale(scale, scale);
  ctx.translate(is.r - is.x, is.r - is.z);
  const dot = (x, z, w, h, fill, rot = 0) => {
    ctx.fillStyle = fill;
    ctx.beginPath();
    ctx.ellipse(x, z, w, h, rot, 0, Math.PI * 2);
    ctx.fill();
  };
  function shade(x, z, r, color) {
    const g = ctx.createRadialGradient(x, z, 0, x, z, r);
    g.addColorStop(0, color);
    g.addColorStop(1, color.slice(0, 7) + '00');
    ctx.fillStyle = g;
    ctx.fillRect(x - r, z - r, r * 2, r * 2);
  }
  const main = is.id === 'main';
  const sand = chapter === 'ch3' ? '#ffe7c3' : '#f8d895';
  ctx.fillStyle = '#' + is.topColor.toString(16).padStart(6, '0');
  ctx.fillRect(is.x - is.r, is.z - is.r, 2 * is.r, 2 * is.r);
  const area = is.r * is.r;
  for (let i = 0; i < area * 0.19; i++) {
    const x = is.x + (rnd() * 2 - 1) * is.r,
      z = is.z + (rnd() * 2 - 1) * is.r;
    shade(x, z, 2 + rnd() * 10, i % 3 ? '#fff79930' : '#12676a46');
    for (let j = 0; j < 6; j++) {
      dot(
        x + rnd() * 5 - 2,
        z + rnd() * 3 - 1,
        0.5 + rnd() * 2,
        0.25 + rnd(),
        i % 3 ? '#fffbb519' : '#18725713',
        rnd() - 0.5,
      );
    }
  }
  // 主路为手绘曲线，桥两端分开收笔，未修桥时水面不出现通路。
  function trail(line, width) {
    for (const [k, color] of [
      [1.3, '#a6a15b28'],
      [1.075, '#e6c484'],
      [1, sand],
    ]) {
      ctx.beginPath();
      ctx.lineCap = ctx.lineJoin = 'round';
      ctx.lineWidth = width * k;
      ctx.strokeStyle = color;
      for (const p of line) ctx.lineTo(p.x, p.z);
      ctx.stroke();
    }
    for (const p of line) {
      const x = p.x + (rnd() - 0.5) * width,
        z = p.z + (rnd() - 0.5) * width;
      dot(
        x,
        z,
        0.08 + rnd() * 0.19,
        0.065 + rnd() * 0.09,
        rnd() < 0.5 ? '#b3773842' : '#fffbe799',
        rnd() - 0.5,
      );
      if (rnd() < 0.17) dot(p.x, p.z, 0.35, 0.22, '#fff2d4a8', rnd() * 2);
    }
  }
  if (main) for (const { line, width } of routes) trail(line, width);
  for (const h of houses) {
    dot(h.x, h.z + 1.15, 3.35, 2.65, '#bc864e56', -h.rot);
    dot(h.x, h.z + 1.15, 3.13, 2.44, sand, -h.rot);
    shade(h.x, h.z, 3.45, '#592d1fc9');
    for (let i = 0; i < 28; i++) {
      const a = rnd() * Math.PI * 2;
      dot(h.x + Math.cos(a) * 3, h.z + 1.15 + Math.sin(a) * 2.4, 0.18, 0.11, '#fff1ccaa', a);
    }
  }
  for (const { x, z, s } of plants) shade(x, z, s * 1.9, '#174a40a1');
  for (let i = 0; i < area * 3; i++) {
    const x = is.x + (rnd() * 2 - 1) * is.r,
      z = is.z + (rnd() * 2 - 1) * is.r;
    const fill = i % 2 ? '#faffb965' : '#38664936';
    dot(x, z, 0.06, 0.15, fill, -0.6);
    dot(x + 0.13, z, 0.048, 0.12, fill, 0.65);
  }
  const map = new THREE.CanvasTexture(canvas);
  map.colorSpace = THREE.SRGBColorSpace;
  map.anisotropy = 4;
  return map;
}

function islandRoutes(chapter, streamX, bridge) {
  const routes = [];
  function trail(points, width) {
    const curve = new THREE.CatmullRomCurve3(points.map(([x, z]) => new THREE.Vector3(x, 0, z)));
    const line = curve.getSpacedPoints(Math.ceil(curve.getLength() * 3));
    routes.push({ line, width });
  }

  const bx = streamX(bridge.z);
  const west = [bx - 2.7, bridge.z],
    east = [bx + 2.7, bridge.z];
  if (chapter === 'ch1') {
    trail([west, [-6, 2], [-10, -7], [-9, -16], [-14, -24], [-16, -32.5]], 2.2);
    trail(
      [
        [-6, 2],
        [-8, 9],
        [-12, 16],
        [-15, 19],
        [-22, 22],
        [-24, 25],
      ],
      2.3,
    );
    trail(
      [
        [-15, 19],
        [-20, 16],
        [-21, 10],
      ],
      1.45,
    );
    trail(
      [
        [-15, 19],
        [-13, 23],
        [-10, 24],
      ],
      1.55,
    );
    trail([east, [12, 4], [19, 13], [30, 20], [36, 28]], 2);
  } else {
    trail([west, [-6, 4], [-9, 11], [-14, 16], [-12, 21], [-8, 26]], 2.3);
    trail(
      [
        [-14, 16],
        [-20, 12],
        [-26, 12],
        [-32, 7],
      ],
      1.65,
    );
    trail([east, [10, 5], [23, 3], [36, 6]], 2);
  }

  return routes;
}

// 以分区为单位合并静态景物，保留视锥剔除，避免每片叶子单独绘制。
export function landscape(scene, chapter, houses, streamX, bridge, spans) {
  const routes = islandRoutes(chapter, streamX, bridge);
  function onRoad(x, z) {
    return routes.some(({ line, width }) =>
      line.some((p) => (x - p.x) ** 2 + (z - p.z) ** 2 < (width * 0.6) ** 2),
    );
  }
  const plants = [],
    grounds = [],
    batches = new Map(),
    meshes = [];
  const shapes = {
    leaf: new THREE.DodecahedronGeometry(1, 0),
    mound: new THREE.SphereGeometry(1, 10, 6),
    box: new THREE.BoxGeometry(),
    pine: new THREE.ConeGeometry(1, 1, 9),
    trunk: new THREE.CylinderGeometry(0.7, 1, 1, 7),
  };
  const material = new THREE.MeshLambertMaterial({ flatShading: true });
  const item = new THREE.Object3D();
  function add(shape, color, x, y, z, w, h, d, yaw = 0, tilt = 0) {
    const key = [shape, Math.floor(x / 32), Math.floor(z / 32)].join('/');
    if (!batches.has(key)) batches.set(key, { shape, parts: [] });
    item.position.set(x, y, z);
    item.rotation.set(0, yaw, tilt, 'YXZ');
    item.scale.set(w, h, d);
    item.updateMatrix();
    batches.get(key).parts.push([item.matrix.clone(), new THREE.Color(color)]);
  }
  function ground(group, is, seg) {
    const geo = new THREE.CylinderGeometry(is.r, is.r + 0.35, 0.5, seg);
    const { position, uv } = geo.attributes;
    for (let i = 0; i < position.count; i++) {
      uv.setXY(i, 0.5 + position.getX(i) / (2 * is.r), 0.5 - position.getZ(i) / (2 * is.r));
    }
    const top = new THREE.Mesh(geo, new THREE.MeshToonMaterial());
    top.position.y = -0.25;
    top.receiveShadow = true;
    group.add(top);
    grounds.push({ top, is });
    // 峭壁外沿起伏，最内侧距岛心至少 r - 0.8，给桥头、瀑布留出净空。
    const rnd = randomSequence(is.r * 87 + is.x);
    for (let i = 0; i < is.r; i++) {
      const a = (2 * Math.PI * (i + rnd() * 0.46)) / is.r;
      const x = is.x + (is.r + 0.16) * Math.cos(a),
        z = is.z + (is.r + 0.16) * Math.sin(a);
      if (spans.some((sp) => Math.hypot(x - sp.ax, z - sp.az) < 8 || Math.hypot(x - sp.bx, z - sp.bz) < 8))
        continue;
      if (is.id === 'main' && Math.abs(x - streamX(z)) < 6) continue;
      const height = 0.8 + rnd() * 1.9,
        length = 1.8 + rnd() * 2.4;
      add('leaf', is.cliffColor, x, -1.25, z, 0.96, height, length, -a);
      add('mound', is.topColor, x, Math.max(-0.45, height * 0.77 - 1.33), z, 0.92, 0.47, length * 0.96, -a);
    }
  }
  function tree(x, z, { scale: s, kind, color, trunk = 0x925c3b }) {
    plants.push({ x, z, s });
    const rnd = randomSequence(x * 199 + z * 89);
    const tint = (v) =>
      new THREE.Color(color).lerp(new THREE.Color(v > 0 ? 0xfff292 : 0x154858), Math.abs(v));
    // 围绕树根塑出低土坡，限制在树干附近，保留行走面。
    add('mound', 0x76ae5a, x, -0.085 * s, z, 1.12 * s, 0.31 * s, 0.96 * s, rnd());
    add('trunk', trunk, x, 0.76 * s, z, 0.25 * s, 1.52 * s, 0.25 * s);
    if (kind === 'pine') {
      for (let i = 0; i < 4; i++) {
        const r = (1.1 - i * 0.19) * s;
        add('pine', tint(i * 0.13 - 0.25), x, (1.21 + i * 0.55) * s, z, r, (1.4 - i * 0.09) * s, r, i * 0.81);
      }
    } else {
      for (let i = 0; i < 5; i++) {
        const a = i * 1.257,
          r = (0.65 + rnd() * 0.25) * s;
        add(
          'leaf',
          tint(rnd() * 0.22 - 0.18),
          x + Math.cos(a) * s * 0.52,
          (1.55 + rnd() * 0.4) * s,
          z + Math.sin(a) * s * 0.48,
          r,
          r * 0.91,
          r,
          a,
        );
      }
      add('leaf', tint(0.21), x - 0.13 * s, 2.34 * s, z, 0.89 * s, 0.78 * s, 0.87 * s, rnd());
    }
    for (let i = 0; i < 4; i++) {
      const a = rnd() * 6.28;
      add(
        'leaf',
        tint(-0.24),
        x + Math.cos(a) * 0.48 * s,
        0.15 * s,
        z + Math.sin(a) * 0.48 * s,
        0.43 * s,
        0.29 * s,
        0.37 * s,
        a,
      );
    }
  }
  function bush(x, z, { scale: s, color = 0x69b66a, flower, rot }) {
    plants.push({ x, z, s: s * 0.65 });
    for (let i = -1; i <= 1; i++) {
      const dx = i * 0.42 * s;
      add(
        'leaf',
        new THREE.Color(color).multiplyScalar(1 + i * 0.18),
        x + dx,
        0.32 * s,
        z,
        0.53 * s,
        (i ? 0.39 : 0.55) * s,
        0.51 * s,
        rot + i,
      );
      if (flower) add('leaf', flower, x + dx, 0.7 * s, z + 0.18 * s, 0.11 * s, 0.1 * s, 0.11 * s);
    }
  }
  function rock(x, z, { scale: s, color, rot }) {
    plants.push({ x, z, s: s * 0.62 });
    add('leaf', color, x, 0.31 * s, z, 0.74 * s, 0.58 * s, 0.61 * s, rot);
    add('leaf', 0xd6cabe, x + 0.49 * s, 0.16 * s, z + 0.22 * s, 0.32 * s, 0.26 * s, 0.36 * s, rot);
  }
  // 用同一批次的几何体叠出四角屋顶和六角塔顶的瓦檐。
  function shingles(h, radius, base, height, sides, rotation) {
    for (let i = 0; i < 4; i++) {
      const shape = 'roof' + sides + '-' + i;
      if (!shapes[shape])
        shapes[shape] = new THREE.CylinderGeometry(1 - (i + 1) / 5, 1 - i / 5 + 0.035, 0.2, sides, 1, true);
      const color = new THREE.Color(h.roof).multiplyScalar(0.86 + i * 0.065);
      add(
        shape,
        color,
        h.x,
        base + (height * (i + 0.5)) / 5,
        h.z,
        radius,
        height,
        radius,
        (h.rot || 0) + rotation,
      );
    }
  }
  function cottage(h) {
    const w = h.w || 2.6,
      d = h.d || 2.2,
      yaw = h.rot || 0;
    const front = d / 2 + 0.1,
      door = h.floors ? -w * 0.18 : 0;
    const part = (shape, color, x, y, z, a, b, c) =>
      add(
        shape,
        color,
        h.x + x * Math.cos(yaw) + z * Math.sin(yaw),
        y,
        h.z + z * Math.cos(yaw) - x * Math.sin(yaw),
        a,
        b,
        c,
        yaw,
      );
    const beam = 0x975835,
      linen = 0xffefc4;
    const roof = new THREE.Color(h.roof).multiplyScalar(0.91);
    for (let i = -3; i <= 3; i++) {
      const x = door + i * 0.16;
      part('box', i % 2 ? roof : linen, x, h.floors ? 1.54 : 1.29, front + 0.24, 0.16, 0.11, 0.63);
      part('leaf', i % 2 ? roof : linen, x, h.floors ? 1.47 : 1.22, front + 0.55, 0.11, 0.105, 0.06);
    }
    for (const sign of [-1, 1]) {
      part('box', beam, sign * (w / 2 - 0.08), 1, front - 0.1, 0.105, 1.96, 0.14);
      const x = sign * (w / 2 + 0.25);
      part('leaf', 0x488b58, x, 0.3, front - 0.22, 0.58, 0.52, 0.52);
      part('leaf', 0x85bf52, x + 0.18, 0.5, front - 0.05, 0.39, 0.36, 0.41);
      for (let j = 0; j < 3; j++)
        part(
          'leaf',
          j === 1 ? 0xffad42 : 0xffeee2,
          x + j * 0.18 - 0.09,
          0.725,
          front + 0.12,
          0.105,
          0.11,
          0.09,
        );
    }
    for (let floor = 0; floor < (h.floors || 1); floor++) {
      const ww = w * (1 - 0.06 * floor);
      const face = (d * (1 - 0.06 * floor)) / 2 + 0.105;
      const y = h.floors ? 0.4 + floor * 1.62 + (floor ? 0.56 : 0.58) * 1.62 : 1.25;
      for (const sign of [-1, 1]) {
        if (h.floors && !floor && sign < 0) continue;
        const x = sign * (h.floors ? ww * (floor ? 0.22 : 0.24) : 0.75);
        part('box', beam, x, y, face, 0.045, 0.53, 0.045);
        part('box', beam, x, y, face, 0.465, 0.045, 0.046);
        part('box', beam, x, y - 0.3, face, 0.68, 0.095, 0.21);
        if (floor === 1) {
          part('box', 0x538345, x, y - 0.22, face + 0.05, 0.59, 0.12, 0.15);
          for (let k = -1; k <= 1; k++)
            part(
              'leaf',
              k === 0 ? 0xffb44e : 0xff8178,
              x + k * 0.18,
              y - 0.14,
              face + 0.1,
              0.092,
              0.09,
              0.09,
            );
        }
      }
    }
  }
  function verge() {
    const rnd = randomSequence(205);
    const colors = {
      ch1: [0xffbe46, 0xfff5cb, 0xff8e72],
      ch2: [0xff94b1, 0xffd45b, 0xfffcea],
      ch3: [0xb68aff, 0xbcecff, 0xfffaf6],
    }[chapter];
    for (const { line, width } of routes) {
      for (let i = 3; i < line.length - 3; i += 4 + Math.floor(rnd() * 7)) {
        const a = line[i],
          b = line[i + 1];
        const angle = Math.atan2(b.z - a.z, b.x - a.x) + ((rnd() > 0.5 ? 1 : -1) * Math.PI) / 2;
        const offset = width / 2 + 0.75 + rnd() * 1.3;
        const x = a.x + Math.cos(angle) * offset,
          z = a.z + Math.sin(angle) * offset;
        if (
          onRoad(x, z) ||
          Math.abs(x - streamX(z)) < 3.6 ||
          houses.some((h) => Math.hypot(x - h.x, z - h.z) < 3.6)
        )
          continue;
        const color = colors[Math.floor(rnd() * colors.length)];
        for (let j = 0; j < 5; j++) {
          const px = x + rnd() - 0.5,
            pz = z + rnd() - 0.5,
            h = 0.15 + rnd() * 0.19;
          add('leaf', 0x5eae55, px, 0.085, pz, 0.19, h * 0.55, 0.18, rnd());
          add('leaf', 0x97c947, px + 0.08, h * 0.55, pz, 0.055, h * 0.66, 0.085, 0.08, -0.55);
          if (j < 3) {
            add('leaf', color, px, h, pz, 0.125, 0.09, 0.11);
            add('leaf', 0xffcf49, px, h + 0.08, pz, 0.045, 0.04, 0.045);
          }
        }
      }
    }
  }
  function finish() {
    verge();
    for (const { is, top } of grounds) {
      const inside = (p) => Math.hypot(p.x - is.x, p.z - is.z) < is.r;
      top.material.map = paintGround(is, chapter, houses.filter(inside), plants.filter(inside), routes);
    }
    houses.forEach(cottage);
    for (const { shape, parts } of batches.values()) {
      const mesh = new THREE.InstancedMesh(shapes[shape], material, parts.length);
      parts.forEach(([matrix, color], i) => {
        mesh.setMatrixAt(i, matrix);
        mesh.setColorAt(i, color);
      });
      mesh.castShadow = mesh.receiveShadow = true;
      scene.add(mesh);
      meshes.push(mesh);
    }
    batches.clear();
    plants.length = 0;
  }
  function dispose() {
    for (const { top } of grounds) {
      top.material.map?.dispose();
      top.material.dispose();
      top.geometry.dispose();
    }
    for (const mesh of meshes) {
      scene.remove(mesh);
      mesh.dispose();
    }
    Object.values(shapes).forEach((g) => g.dispose());
    material.dispose();
  }
  return { shingles, onRoad, ground, tree, bush, rock, finish, dispose };
}
