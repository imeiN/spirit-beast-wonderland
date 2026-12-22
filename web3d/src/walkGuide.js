// 灵兽奇境 3D · 点击走步路径指引（箭头特效）
// 每次点击地面 / 小伙伴走路时：
//   1) 落点弹出一枚悬浮大金箭头（深棕描边 + 上下弹跳 + 落地压扁）
//   2) 落点脚下：金色光环 + 周期性扩散圈 + 点击瞬间的爆闪环
//   3) 从主角脚下到落点沿路径铺开一串金色 chevron 箭头，波浪式向前推进（跟着寻路走，含木桥折线）
// 走到附近后箭头逐一淡出，抵达时整体收掉；再次点击立刻替换为新的一条。
import * as THREE from 'three';

const GOLD = 0xFFC32E, GOLD_DEEP = 0xF2A922, CREAM = 0xFFF6D6, INK = 0x4A362B;
const SPACING = 0.95;        // 路径箭头间距
const START_PAD = 0.78;      // 主角脚下留空
const END_PAD = 0.95;        // 落点大箭头附近留空

function chevronGeometry() {
  const s = new THREE.Shape();
  s.moveTo(0, 0.40);
  s.lineTo(0.32, 0.065);
  s.lineTo(0.32, -0.09);
  s.lineTo(0, 0.20);
  s.lineTo(-0.32, -0.09);
  s.lineTo(-0.32, 0.065);
  s.closePath();
  const g = new THREE.ShapeGeometry(s);
  g.rotateX(Math.PI / 2); // 形状的 +Y → 世界 +Z（朝前）
  return g;
}

function outlined(mesh, scale, mat) {
  const o = new THREE.Mesh(mesh.geometry, mat);
  o.scale.setScalar(scale);
  mesh.add(o);
  return o;
}

export class WalkGuide {
  constructor(scene, opts = {}) {
    this.scene = scene;
    this.groundY = opts.groundY || (() => 0);
    this.chevGeo = chevronGeometry();
    this.ringGeo = new THREE.RingGeometry(0.36, 0.50, 44);
    this.burstGeo = new THREE.RingGeometry(0.30, 0.42, 44);
    this.glowGeo = new THREE.CircleGeometry(0.64, 36);
    this.matInk = new THREE.MeshBasicMaterial({ color: INK, transparent: true, opacity: 1, depthWrite: false, depthTest: false, side: THREE.DoubleSide });
    this.shaftGeo = new THREE.CylinderGeometry(0.165, 0.165, 0.5, 18);
    this.headGeo = new THREE.ConeGeometry(0.37, 0.56, 22);
    this.capGeo = new THREE.CylinderGeometry(0.195, 0.195, 0.09, 18);
    this.matGold = new THREE.MeshBasicMaterial({ color: GOLD });
    this.matGoldDeep = new THREE.MeshBasicMaterial({ color: GOLD_DEEP });
    this.matCream = new THREE.MeshBasicMaterial({ color: CREAM });
    this.matInkArrow = new THREE.MeshBasicMaterial({ color: INK, side: THREE.BackSide, depthTest: false, depthWrite: false });
    this.beacon = null;
    this.chevrons = [];
    this.active = false;
    this.age = 0;
    this.shows = 0;
    this.hideT = -1;
    this.fade = 1;
    this.lastInfo = null;
  }

  // pts: 路径路点数组（Vector3，最后一个是落点）；start: 主角当前位置
  show(pts, start) {
    this._clearAll();
    const path = [new THREE.Vector3(start.x, 0, start.z), ...pts.map(p => new THREE.Vector3(p.x, 0, p.z))];
    // 去掉重复点
    const clean = [path[0]];
    for (let i = 1; i < path.length; i++) {
      const a = clean[clean.length - 1], b = path[i];
      if (Math.hypot(b.x - a.x, b.z - a.z) > 0.05) clean.push(b);
    }
    const dest = clean[clean.length - 1];
    const gy = this.groundY(dest.x, dest.z);
    this.age = 0; this.hideT = -1; this.fade = 1; this.active = true; this.shows++;

    // ---- 路径 chevron ----
    let total = 0;
    const segs = [];
    for (let i = 0; i < clean.length - 1; i++) {
      const a = clean[i], b = clean[i + 1];
      const len = Math.hypot(b.x - a.x, b.z - a.z);
      if (len < 1e-3) continue;
      segs.push({ a, b, len, dirX: (b.x - a.x) / len, dirZ: (b.z - a.z) / len, start: total, end: total + len });
      total += len;
    }
    const endAt = total - END_PAD;
    for (const s of segs) {
      // 段内第一个采样距离（相对整条路径）
      const segStartD = Math.max(s.start + 0.25, START_PAD);
      let d = s.start + Math.ceil((segStartD - s.start) / SPACING) * SPACING;
      for (; d < s.end - 0.15 && d <= endAt; d += SPACING) {
        const local = d - s.start;
        const x = s.a.x + s.dirX * local, z = s.a.z + s.dirZ * local;
        const y = this.groundY(x, z);
        const c = this._makeChevron(x, y, z, s.dirX, s.dirZ, d);
        this.chevrons.push(c);
      }
    }

    // ---- 落点大箭头 + 光环 ----
    this.beacon = this._makeBeacon(dest.x, gy, dest.z);
    this.lastInfo = { dest: [dest.x, dest.z], total, chevrons: this.chevrons.length };
  }

  _makeChevron(x, y, z, dx, dz, dist) {
    const g = new THREE.Group();
    g.position.set(x, y, z);
    g.rotation.y = Math.atan2(dx, dz);
    const rimMat = new THREE.MeshBasicMaterial({ color: INK, transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide });
    const goldMat = new THREE.MeshBasicMaterial({ color: GOLD, transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide });
    const rim = new THREE.Mesh(this.chevGeo, rimMat);
    rim.position.y = 0.074; rim.scale.setScalar(1.22); rim.renderOrder = 20;
    const fill = new THREE.Mesh(this.chevGeo, goldMat);
    fill.position.y = 0.08; fill.scale.setScalar(1.0); fill.renderOrder = 21;
    g.add(rim, fill);
    g.visible = false;
    this.scene.add(g);
    return { g, rim, fill, rimMat, goldMat, dist, x, z, baseY: y, visible: false };
  }

  _makeBeacon(x, gy, z) {
    const g = new THREE.Group();
    g.position.set(x, gy, z);
    // 光晕地盘
    const glowMat = new THREE.MeshBasicMaterial({ color: 0xFFEFA8, transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide });
    const glow = new THREE.Mesh(this.glowGeo, glowMat);
    glow.rotation.x = -Math.PI / 2; glow.position.y = 0.06; // 相对落点组
    // 常驻脉冲环
    const ringMat = new THREE.MeshBasicMaterial({ color: GOLD, transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide });
    const ring = new THREE.Mesh(this.ringGeo, ringMat);
    ring.rotation.x = -Math.PI / 2; ring.position.y = 0.075;
    // 扩散环（周期扩散）
    const waveMat = new THREE.MeshBasicMaterial({ color: 0xFFE28A, transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide });
    const wave = new THREE.Mesh(this.ringGeo, waveMat);
    wave.rotation.x = -Math.PI / 2; wave.position.y = 0.08;
    // 点击瞬发爆闪环
    const burstMat = new THREE.MeshBasicMaterial({ color: 0xFFF6D8, transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide });
    const burst = new THREE.Mesh(this.burstGeo, burstMat);
    burst.rotation.x = -Math.PI / 2; burst.position.y = 0.085;

    // 悬浮金箭头（朝下）：不参与深度遮挡，隔着树屋/灌木也一眼看得见
    const arrow = new THREE.Group();
    const head = new THREE.Mesh(this.headGeo, this.matGold);
    head.rotation.x = Math.PI; head.position.y = 0.28;
    head.renderOrder = 41;
    const o1 = outlined(head, 1.15, this.matInkArrow); o1.renderOrder = 40;
    const shaft = new THREE.Mesh(this.shaftGeo, this.matGold);
    shaft.position.y = 0.8;
    shaft.renderOrder = 41;
    const o2 = outlined(shaft, 1.15, this.matInkArrow); o2.renderOrder = 40;
    const cap = new THREE.Mesh(this.capGeo, this.matCream);
    cap.position.y = 1.07;
    cap.renderOrder = 41;
    const o3 = outlined(cap, 1.13, this.matInkArrow); o3.renderOrder = 40;
    arrow.add(head, shaft, cap);
    arrow.traverse(o => { if (o.material) { o.material.depthTest = false; o.material.depthWrite = false; } });
    arrow.scale.setScalar(0.92);

    g.add(glow, ring, wave, burst, arrow);
    this.scene.add(g);
    return { g, glow, glowMat, ring, ringMat, wave, waveMat, burst, burstMat, arrow, x, gy, z };
  }

  // 抵达 / 主动收起：快速淡出
  arrive() { if (this.active && this.hideT < 0) this.hideT = 0.28; }

  update(dt, t, heroPos) {
    // 整体淡出
    if (this.hideT >= 0) {
      this.hideT -= dt;
      if (this.hideT <= 0) { this._clearAll(); return; }
    }
    const b = this.beacon;
    if (b) {
      this.age += dt;
      const fadeIn = Math.min(1, this.age / 0.12);
      const fadeOut = this.hideT >= 0 ? Math.max(0, this.hideT / 0.28) : 1;
      const k = fadeIn * fadeOut;
      // 悬浮箭头：弹跳 + 落地压扁 + 轻微摇摆
      const bounce = Math.abs(Math.sin(t * 4.4));
      b.arrow.position.y = 0.76 + bounce * 0.26;
      const sq = 1 - Math.pow(1 - bounce, 6) * 0.11;
      b.arrow.scale.set(0.92 * (1 + (1 - sq) * 0.45), 0.92 * sq, 0.92 * (1 + (1 - sq) * 0.45));
      b.arrow.rotation.y = Math.sin(t * 2.3) * 0.32;
      b.arrow.visible = k > 0.01;
      b.g.visible = k > 0.01;
      b.glowMat.opacity = (0.30 + 0.10 * Math.sin(t * 5)) * k;
      b.ringMat.opacity = (0.72 + 0.18 * Math.sin(t * 6.5)) * k;
      const rs = 1 + 0.07 * Math.sin(t * 5.2);
      b.ring.scale.setScalar(rs);
      // 周期扩散圈
      const ph = (this.age * 1.05) % 1;
      b.wave.scale.setScalar(0.62 + ph * 1.6);
      b.waveMat.opacity = (1 - ph) * 0.62 * k * Math.min(1, this.age / 0.2);
      // 点击爆闪
      const bt = this.age / 0.42;
      if (bt < 1) {
        b.burst.scale.setScalar(0.55 + bt * 2.8);
        b.burstMat.opacity = (1 - bt) * (1 - bt) * 0.9;
      } else b.burstMat.opacity = 0;
    }
    // 路径箭头：错峰弹出 + 向前推进的亮波 + 主角走近即淡出
    let vis = 0;
    for (const c of this.chevrons) {
      const wait = c.dist * 0.028;
      if (this.age < wait) { if (c.visible) { c.g.visible = false; c.visible = false; } continue; }
      const life = this.age - wait;
      const pop = Math.min(1, life / 0.16);
      let near = 1;
      if (heroPos) {
        const d = Math.hypot(heroPos.x - c.x, heroPos.z - c.z);
        near = Math.max(0, Math.min(1, (d - 0.7) / 0.9));
      }
      const fadeOut = this.hideT >= 0 ? Math.max(0, this.hideT / 0.28) : 1;
      const wave = 0.5 + 0.5 * Math.sin(t * 8.2 - c.dist * 2.15);
      const op = (0.44 + 0.56 * wave) * pop * near * fadeOut;
      if (op < 0.02) { if (c.visible) { c.g.visible = false; c.visible = false; } continue; }
      c.g.visible = true; c.visible = true; vis++;
      const s = (0.76 + 0.26 * wave) * (0.55 + 0.45 * pop);
      c.g.scale.set(s, 1, s);
      c.rimMat.opacity = op * 0.92;
      c.goldMat.color.setHex(wave > 0.55 ? 0xFFDE6E : GOLD);
      c.goldMat.opacity = op;
      c.g.position.y = c.baseY + 0.002 * Math.sin(t * 9 - c.dist * 2.1);
    }
    if (this.beacon) this.beacon.visibleChevrons = vis;
  }

  stats() {
    const b = this.beacon;
    return {
      active: this.active,
      shows: this.shows,
      chevrons: this.chevrons.length,
      visible: b && b.visibleChevrons != null ? b.visibleChevrons : 0,
      beaconVisible: !!(b && b.g.visible),
      last: this.lastInfo,
    };
  }

  _clearAll() {
    if (this.beacon) {
      this.scene.remove(this.beacon.g);
      this.beacon.glowMat.dispose(); this.beacon.ringMat.dispose(); this.beacon.waveMat.dispose(); this.beacon.burstMat.dispose();
      this.beacon = null;
    }
    for (const c of this.chevrons) {
      this.scene.remove(c.g);
      c.rimMat.dispose(); c.goldMat.dispose();
    }
    this.chevrons = [];
    this.active = false;
    this.hideT = -1;
  }

  dispose() {
    this._clearAll();
    this.chevGeo.dispose(); this.ringGeo.dispose(); this.burstGeo.dispose(); this.glowGeo.dispose();
    this.shaftGeo.dispose(); this.headGeo.dispose(); this.capGeo.dispose();
    this.matInk.dispose(); this.matGold.dispose(); this.matGoldDeep.dispose(); this.matCream.dispose(); this.matInkArrow.dispose();
  }
}
