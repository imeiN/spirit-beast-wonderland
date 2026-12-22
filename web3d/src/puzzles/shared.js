// 谜题母题模板共享小工具：不可见点击热区、象形古画石牌
// 各模板通过 env（场景壳注入的服务）拿舞台 / 物理 / 路由，不直接依赖 scene 壳内部状态。
import * as THREE from 'three';

export function hitBox(parent, pos, r) {
  const m = new THREE.Mesh(new THREE.SphereGeometry(r, 10, 8),
    new THREE.MeshBasicMaterial({ transparent: true, opacity: 0, depthWrite: false }));
  m.position.set(pos[0], pos[1], pos[2]);
  parent.add(m);
  return m;
}

// 古画石正面牌：米色圆牌 + 象形简笔画（照实物画的太阳/大山/溪水/月牙）
export function glyphSprite(parent, ch, scale = 0.9) {
  const S = 160, cv = document.createElement('canvas'); cv.width = cv.height = S;
  const c = cv.getContext('2d');
  c.beginPath(); c.arc(S / 2, S / 2, S / 2 - 5, 0, Math.PI * 2);
  c.fillStyle = '#FBF4E4'; c.fill();
  c.lineWidth = 9; c.strokeStyle = '#C8B18D'; c.stroke();
  c.lineWidth = 9; c.strokeStyle = '#5C4630'; c.fillStyle = '#5C4630';
  c.lineCap = 'round'; c.lineJoin = 'round';
  if (ch === '日') {
    c.beginPath(); c.arc(S / 2, S / 2, 25, 0, Math.PI * 2); c.stroke();
    for (let k = 0; k < 8; k++) {
      const a = k * Math.PI / 4;
      c.beginPath();
      c.moveTo(S / 2 + Math.cos(a) * 37, S / 2 + Math.sin(a) * 37);
      c.lineTo(S / 2 + Math.cos(a) * 52, S / 2 + Math.sin(a) * 52);
      c.stroke();
    }
  } else if (ch === '月') {
    c.beginPath();
    c.arc(S / 2, S / 2, 40, Math.PI * 0.32, Math.PI * 1.68);
    c.arc(S / 2 - 16, S / 2, 32, Math.PI * 1.5, Math.PI * 0.5, true);
    c.closePath(); c.stroke();
  } else if (ch === '山') {
    c.beginPath();
    c.moveTo(34, 120); c.lineTo(62, 62); c.lineTo(80, 90); c.lineTo(98, 48); c.lineTo(126, 120);
    c.stroke();
  } else if (ch === '水') {
    for (let row = 0; row < 3; row++) {
      const y = 58 + row * 24;
      c.beginPath();
      for (let x = 36; x <= 124; x += 4) {
        const yy = y + Math.sin((x - 36) / 9) * 8;
        if (x === 36) c.moveTo(x, yy); else c.lineTo(x, yy);
      }
      c.stroke();
    }
  }
  const tex = new THREE.CanvasTexture(cv);
  if ('colorSpace' in tex) tex.colorSpace = THREE.SRGBColorSpace;
  const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, transparent: true, depthWrite: false }));
  sp.raycast = () => {}; // 古画牌纯展示，不拦截点击
  sp.scale.set(scale, scale, 1);
  parent.add(sp);
  return sp;
}
