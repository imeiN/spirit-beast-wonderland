// 灵兽奇境 3D · 战斗法术特效
// 设计原则：一个发光法珠 + 一条弧形拖尾 + 一次克制的落地冲击（柔光/光环/少量星屑花瓣），
// 三张卡各有配色与轨迹；不做全屏闪白、不遮角色、不堆粒子，保持绘本感与可读性。
import * as THREE from 'three';

const TEX = {};
function makeTex(key, w, h, draw) {
  if (TEX[key]) return TEX[key];
  const cv = document.createElement('canvas'); cv.width = w; cv.height = h;
  draw(cv.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(cv);
  TEX[key] = t;
  return t;
}
const glowTex = () => makeTex('glow', 64, 64, (c, w) => {
  const g = c.createRadialGradient(w / 2, w / 2, 0, w / 2, w / 2, w / 2);
  g.addColorStop(0, 'rgba(255,255,255,1)');
  g.addColorStop(0.28, 'rgba(255,255,255,0.72)');
  g.addColorStop(0.62, 'rgba(255,255,255,0.2)');
  g.addColorStop(1, 'rgba(255,255,255,0)');
  c.fillStyle = g; c.fillRect(0, 0, w, w);
});
const ringTex = () => makeTex('ring', 128, 128, (c, w) => {
  const g = c.createRadialGradient(w / 2, w / 2, w * 0.26, w / 2, w / 2, w * 0.5);
  g.addColorStop(0, 'rgba(255,255,255,0)');
  g.addColorStop(0.55, 'rgba(255,255,255,0.1)');
  g.addColorStop(0.78, 'rgba(255,255,255,0.95)');
  g.addColorStop(0.9, 'rgba(255,255,255,0.32)');
  g.addColorStop(1, 'rgba(255,255,255,0)');
  c.fillStyle = g; c.fillRect(0, 0, w, w);
});
const sparkTex = () => makeTex('spark', 64, 64, (c, w) => {
  c.translate(w / 2, w / 2);
  c.fillStyle = '#fff';
  c.shadowColor = '#fff'; c.shadowBlur = 8;
  c.beginPath();
  for (let i = 0; i < 8; i++) {
    const a = Math.PI / 4 * i - Math.PI / 2;
    const r = i % 2 ? 5.5 : 27;
    c.lineTo(Math.cos(a) * r, Math.sin(a) * r);
  }
  c.closePath(); c.fill();
});
const petalTex = () => makeTex('petal', 64, 64, (c, w) => {
  c.translate(w / 2, w / 2); c.rotate(-0.6);
  c.fillStyle = '#fff';
  c.beginPath();
  c.moveTo(0, -23);
  c.bezierCurveTo(16, -13, 16, 12, 0, 23);
  c.bezierCurveTo(-16, 12, -16, -13, 0, -23);
  c.closePath(); c.fill();
});
const GLYPH = new Map();
function glyphTex(ch) {
  if (GLYPH.has(ch)) return GLYPH.get(ch);
  const t = makeTex('glyph:' + ch, 128, 128, (c, w) => {
    c.font = '900 90px "PingFang SC","Microsoft YaHei",sans-serif';
    c.textAlign = 'center'; c.textBaseline = 'middle';
    c.shadowColor = 'rgba(255,255,255,0.9)'; c.shadowBlur = 14;
    c.fillStyle = '#ffffff';
    c.fillText(ch, w / 2, w / 2 + 4);
  });
  GLYPH.set(ch, t);
  return t;
}

// 每系配色：core 高光芯 / main 主色 / soft 柔和辅色 / leaf 叶片星屑
const PALETTES = {
  fire_couplet: { core: 0xF4FFF4, main: 0x8AD9A8, soft: 0xC2F0D2, ring: 0xA6E7BC, leaf: 0x8FDDB0 },
  water_huiyi: { core: 0xFFFBEC, main: 0xFFD489, soft: 0xFFE9B8, ring: 0xFFDE9C, leaf: 0xBFE3FF },
  thunder_math: { core: 0xFFF6DC, main: 0xFFC866, soft: 0xB6E8BE, ring: 0xFFDE9A, leaf: 0xFFE6A3 },
};
const CAST = {
  fire_couplet: { charge: 0.18, travel: 0.46, radius: 0.44 },
  water_huiyi: { charge: 0.2, travel: 0.4, radius: 0.46 },
  thunder_math: { charge: 0.16, travel: 0.34, radius: 0.38 },
};

export class BattleVFX {
  constructor(scene) {
    this.scene = scene;
    this.parts = [];
    this.waves = [];
    this.projs = [];
    this.ringGeo = new THREE.RingGeometry(0.82, 1, 64);
    this.impacts = 0;
    this.lastSkill = '';
    this.lastShieldBreak = false;
    this.glyphCount = 0;
  }

  // ---------- 基础粒子 ----------
  _sprite(tex, pos, color, cfg = {}) {
    const { s0 = 0.4, s1 = 0.05, life = 0.4, vel = null, gravity = 0, drag = 0, opacity = 0.9, additive = false, rot = 0, spin = 0 } = cfg;
    const mat = new THREE.SpriteMaterial({
      map: tex, color, transparent: true, opacity: 0, depthWrite: false, depthTest: false,
      blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending,
    });
    mat.rotation = rot;
    const sp = new THREE.Sprite(mat);
    sp.position.copy(pos);
    sp.scale.setScalar(s0);
    this.scene.add(sp);
    const item = { sp, vel: vel || new THREE.Vector3(), gravity, drag, life: 0, maxLife: life, s0, s1, baseOpacity: opacity, spin };
    this.parts.push(item);
    return item;
  }

  _groundRing(pos, color, r0, r1, life, opacity = 0.7, y = 0.36) {
    const mat = new THREE.MeshBasicMaterial({ color, transparent: true, opacity, side: THREE.DoubleSide, depthWrite: false });
    const mesh = new THREE.Mesh(this.ringGeo, mat);
    mesh.rotation.x = -Math.PI / 2;
    mesh.position.set(pos.x, y, pos.z);
    mesh.scale.setScalar(r0);
    this.scene.add(mesh);
    this.waves.push({ mesh, r0, r1, life, t: 0, opacity });
  }

  // ---------- 施法：起手蓄力 → 法珠飞行 → 命中 ----------
  // opts: { glyphs?: ['日','月'], shielded?: bool, shieldBroken?: bool, onImpact?: fn }
  cast(skillId, from, to, opts = {}) {
    const pal = PALETTES[skillId] || PALETTES.fire_couplet;
    const tm = CAST[skillId] || CAST.fire_couplet;
    const group = new THREE.Group();
    group.position.copy(from);
    const mk = (tex, color, scale, opacity) => {
      const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, color, transparent: true, opacity, depthWrite: false }));
      s.scale.setScalar(scale);
      group.add(s);
      return s;
    };
    const halo = mk(glowTex(), pal.main, 2.1, 0.58);
    const ring = mk(ringTex(), pal.ring, 1.35, 0.8);
    const core = mk(glowTex(), pal.core, 1.0, 0.96);
    this.scene.add(group);

    // 环绕小装饰：风系是叶片，光系是小星
    const orbit = [];
    if (skillId !== 'thunder_math') {
      for (let i = 0; i < 2; i++) {
        const isLeaf = skillId === 'fire_couplet';
        const sp = new THREE.Sprite(new THREE.SpriteMaterial({
          map: isLeaf ? petalTex() : sparkTex(), color: isLeaf ? pal.leaf : pal.soft, transparent: true, opacity: 0.9, depthWrite: false,
          blending: THREE.NormalBlending,
        }));
        sp.scale.setScalar(isLeaf ? 0.34 : 0.27);
        this.scene.add(sp);
        orbit.push(sp);
      }
    }

    const p = {
      skillId, pal, from: from.clone(), to: to.clone(), opts, group, halo, core, ring, orbit,
      t: 0, charge: opts.charge != null ? opts.charge : tm.charge, travel: opts.travel != null ? opts.travel : tm.travel,
      radius: tm.radius, launchFrom: opts.launchFrom ? opts.launchFrom.clone() : null,
      trailAcc: 0, motesAcc: 0, glyphs: [], launched: false,
    };

    // 合字卡：两张部件字牌在掌前合拢，融入法珠
    if (Array.isArray(opts.glyphs) && opts.glyphs.length === 2 && opts.glyphs.every(Boolean)) {
      opts.glyphs.forEach((ch, i) => {
        const mat = new THREE.SpriteMaterial({ map: glyphTex(ch), color: pal.main, transparent: true, opacity: 0.95, depthWrite: false });
        const sp = new THREE.Sprite(mat);
        sp.scale.setScalar(0.64);
        const ang = i === 0 ? -0.75 : 0.75;
        sp.position.set(from.x + Math.cos(ang) * 1.0, from.y + Math.sin(ang) * 1.0, from.z + 0.45);
        this.scene.add(sp);
        p.glyphs.push({ sp, ang: i === 0 ? -0.75 : 0.75, dir: i === 0 ? -1 : 1 });
        this.glyphCount++;
      });
    }

    this.projs.push(p);
    // 脚下聚气环（向内收）
    this._groundRing(from, pal.soft, 1.2, 0.3, 0.24, 0.5);
    return p;
  }

  _convergeMotes(p) {
    const isWind = p.skillId === 'fire_couplet';
    const a = Math.random() * Math.PI * 2, r = 0.95 + Math.random() * 0.4;
    const from = new THREE.Vector3(p.group.position.x + Math.cos(a) * r, p.group.position.y + Math.sin(a) * r * 0.8, p.group.position.z + 0.22 * Math.sin(a * 2));
    const v = p.group.position.clone().sub(from).multiplyScalar(5.2);
    this._sprite(isWind ? petalTex() : glowTex(), from, p.pal.soft, {
      s0: isWind ? 0.24 : 0.3, s1: 0.05, life: 0.18, vel: v, opacity: 0.85,
      additive: !isWind, rot: Math.random() * 6, spin: (Math.random() - 0.5) * 6,
    });
  }

  _trail(p, pos) {
    const pal = p.pal;
    const at = new THREE.Vector3(pos.x + (Math.random() - 0.5) * 0.16, pos.y + (Math.random() - 0.5) * 0.16, pos.z + (Math.random() - 0.5) * 0.16);
    if (p.skillId === 'fire_couplet') {
      this._sprite(glowTex(), at, pal.soft, { s0: 0.62, s1: 0.06, life: 0.36, vel: new THREE.Vector3(-0.5, 0.14, (Math.random() - 0.5) * 0.6), opacity: 0.56 });
      if (Math.random() < 0.65) {
        this._sprite(petalTex(), at, pal.leaf, {
          s0: 0.4, s1: 0.12, life: 0.6,
          vel: new THREE.Vector3(-0.75 - Math.random() * 0.5, 0.2 + Math.random() * 0.5, (Math.random() - 0.5) * 0.7),
          gravity: 0.7, drag: 1.4, opacity: 0.72, additive: false, rot: Math.random() * 6, spin: (Math.random() - 0.5) * 5,
        });
      }
    } else if (p.skillId === 'water_huiyi') {
      this._sprite(glowTex(), at, pal.main, { s0: 0.58, s1: 0.05, life: 0.32, opacity: 0.54 });
      if (Math.random() < 0.6) {
        this._sprite(sparkTex(), at, pal.core, { s0: 0.32, s1: 0.05, life: 0.4, vel: new THREE.Vector3(-0.3, 0.2, (Math.random() - 0.5) * 0.5), opacity: 0.88, spin: 3 });
      }
    } else {
      this._sprite(glowTex(), at, pal.soft, { s0: 0.5, s1: 0.05, life: 0.3, opacity: 0.52 });
      if (Math.random() < 0.55) {
        this._sprite(sparkTex(), at, pal.core, { s0: 0.28, s1: 0.04, life: 0.34, opacity: 0.82, spin: 2 });
      }
    }
  }

  _onLaunch(p) {
    this._groundRing(p.from, p.pal.ring, 0.3, 1.7, 0.36, 0.42);
    for (let i = 0; i < 7; i++) {
      const v = new THREE.Vector3(Math.random() * 2.4 + 0.6, (Math.random() - 0.5) * 1.6, (Math.random() - 0.5) * 1.2);
      this._sprite(sparkTex(), p.from, p.pal.soft, { s0: 0.36, s1: 0.08, life: 0.34, vel: v, drag: 2.2, opacity: 0.82, spin: (Math.random() - 0.5) * 7 });
    }
  }

  _updateProj(p, dt, t) {
    if (p.t < p.charge) {
      // 蓄力：法珠在掌前凝聚
      const k = p.t / p.charge;
      p.group.position.copy(p.from);
      p.group.position.y += Math.sin(k * Math.PI) * 0.06;
      const s = 0.5 + 0.75 * k;
      p.core.scale.setScalar(1.0 * s);
      p.halo.scale.setScalar(2.1 * s);
      p.ring.scale.setScalar(Math.max(0.12, 1.9 * (1 - k)));
      p.ring.material.opacity = 0.75 * (1 - k * 0.45);
      p.motesAcc += dt;
      while (p.motesAcc > 0.035) { p.motesAcc -= 0.035; this._convergeMotes(p); }
    } else {
      if (!p.launched) {
        p.launched = true;
        // 起手点可随角色推出动作移到掌前（launchFrom），并通知场景播推出动作
        if (p.launchFrom) p.from.copy(p.launchFrom);
        this._onLaunch(p);
        if (p.opts.onLaunch) p.opts.onLaunch();
      }
      const k = Math.min(1, (p.t - p.charge) / p.travel);
      const pos = new THREE.Vector3().lerpVectors(p.from, p.to, k);
      if (p.skillId === 'fire_couplet') {
        pos.y += Math.sin(k * Math.PI) * 0.85 + Math.sin(k * Math.PI * 4) * 0.2;
        pos.z += Math.sin(k * Math.PI * 3) * 0.5;
      } else if (p.skillId === 'water_huiyi') {
        pos.y += Math.sin(k * Math.PI) * 0.6;
        pos.z += Math.sin(k * Math.PI * 2) * 0.1;
      } else {
        pos.y += Math.sin(k * Math.PI) * 0.45;
        pos.z += Math.sin(k * Math.PI * 1.5) * 0.2;
      }
      p.group.position.copy(pos);
      p.core.scale.setScalar(1.05);
      p.halo.scale.setScalar(2.25);
      p.ring.scale.setScalar(1.42 + Math.sin(t * 14) * 0.09);
      p.ring.material.opacity = 0.66;
      p.trailAcc += dt;
      while (p.trailAcc > 0.02) { p.trailAcc -= 0.02; this._trail(p, pos); }
    }

    // 环绕小装饰
    p.orbit.forEach((sp, i) => {
      const a = t * 7 + i * Math.PI;
      const r = 0.42 + (i ? -0.08 : 0);
      sp.position.set(p.group.position.x, p.group.position.y + Math.sin(a) * r * 0.8, p.group.position.z + Math.cos(a) * r);
      if (p.skillId === 'fire_couplet') sp.material.rotation = a * 1.4;
    });

    // 字牌合拢并被法珠吸收
    if (p.glyphs.length) {
      const m = Math.min(1, p.t / 0.34);
      const e = m * m * (3 - 2 * m);
      for (let i = 0; i < p.glyphs.length; i++) {
        const g = p.glyphs[i];
        const a = g.ang + e * 2.3 * g.dir;
        const rad = 1.05 * (1 - e);
        g.sp.position.set(
          p.group.position.x + Math.cos(a) * rad,
          p.group.position.y + Math.sin(a) * rad,
          p.group.position.z + 0.45 * (1 - e * 0.8),
        );
        g.sp.scale.setScalar(0.64 * (1 - e * 0.6));
        g.sp.material.opacity = 0.95 * (1 - e);
      }
    }
  }

  // ---------- 命中 ----------
  _impact(skillId, pos, opts = {}) {
    const pal = PALETTES[skillId] || PALETTES.fire_couplet;
    this.impacts++;
    this.lastSkill = skillId;
    this.lastShieldBreak = !!opts.shieldBroken;
    const at = pos.clone();
    at.z += 0.3;

    // 通用：柔光爆点 + 扩散光环 + 地面涟漪
    this._sprite(glowTex(), at, pal.main, { s0: 1.2, s1: 3.5, life: 0.36, opacity: 0.72 });
    this._sprite(glowTex(), at, pal.core, { s0: 0.55, s1: 1.9, life: 0.22, opacity: 0.85 });
    this._sprite(ringTex(), at, pal.ring, { s0: 0.6, s1: 3.8, life: 0.5, opacity: 0.85 });
    this._sprite(ringTex(), at, pal.soft, { s0: 0.35, s1: 2.7, life: 0.38, opacity: 0.45 });
    this._groundRing(pos, pal.ring, 0.5, 3.1 + (opts.shieldBroken ? 0.5 : 0), 0.6, 0.62);

    // 星屑 / 花瓣
    const n = skillId === 'water_huiyi' ? 16 : skillId === 'fire_couplet' ? 12 : 10;
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2, el = Math.random() * Math.PI - Math.PI / 2;
      const sp = 1.8 + Math.random() * 3.4;
      const v = new THREE.Vector3(Math.cos(a) * Math.cos(el) * sp, Math.sin(el) * sp + 1.2, Math.sin(a) * Math.cos(el) * sp * 0.6);
      if (skillId === 'fire_couplet' && i % 2 === 0) {
        this._sprite(petalTex(), at, pal.leaf, {
          s0: 0.38, s1: 0.12, life: 0.7, vel: v.multiplyScalar(0.8), gravity: 1.6, drag: 1.2,
          opacity: 0.85, additive: false, rot: Math.random() * 6, spin: (Math.random() - 0.5) * 6,
        });
      } else {
        this._sprite(sparkTex(), at, i % 3 === 0 ? pal.core : pal.soft, {
          s0: 0.42, s1: 0.05, life: 0.48 + Math.random() * 0.2, vel: v, gravity: 2.2, drag: 1.1,
          opacity: 0.9, spin: (Math.random() - 0.5) * 8,
        });
      }
    }

    if (skillId === 'fire_couplet') {
      // 风系：双旋环 + 散开的风叶
      this._sprite(ringTex(), at, pal.main, { s0: 0.9, s1: 4.4, life: 0.56, opacity: 0.55, rot: 0.6, spin: 2.2 });
      this._sprite(ringTex(), at, pal.soft, { s0: 0.5, s1: 3.2, life: 0.42, opacity: 0.4, rot: 2.1, spin: -2.6 });
    } else if (skillId === 'water_huiyi') {
      // 光系：晨光十字星 + 第二道金环
      this._sprite(sparkTex(), at, 0xFFE7A0, { s0: 1.5, s1: 3.0, life: 0.4, opacity: 0.78, rot: 0.2, spin: 1.2 });
      this._sprite(ringTex(), at, 0xFFD98A, { s0: 0.4, s1: 4.2, life: 0.6, opacity: 0.55 });
    } else {
      // 星数甘露：命中处小星雨 + 主角脚下回血甘霖
      this._sprite(ringTex(), at, 0xFFE9A8, { s0: 0.5, s1: 3.4, life: 0.5, opacity: 0.5 });
      this.healFx(new THREE.Vector3(-4.1, 0.45, 0));
    }

    if (opts.shielded || opts.shieldBroken) this.shieldHit(at, !!opts.shieldBroken);
  }

  shieldHit(pos, broken = false) {
    const at = pos.clone();
    at.z += 0.5;
    this._sprite(ringTex(), at, 0x8FD0FF, { s0: 1.7, s1: broken ? 4.9 : 3.6, life: broken ? 0.62 : 0.48, opacity: 0.88 });
    this._sprite(ringTex(), at, 0xC7ECFF, { s0: 0.85, s1: broken ? 3.4 : 2.3, life: broken ? 0.46 : 0.36, opacity: 0.5 });
    this._sprite(glowTex(), at, 0x9FD8FF, { s0: 1.2, s1: 2.9, life: 0.32, opacity: 0.5 });
    this._groundRing(pos, 0xBFE6FF, 0.7, broken ? 3.9 : 2.9, 0.55, 0.52);
    const n = broken ? 16 : 8;
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2;
      const from = new THREE.Vector3(at.x + Math.cos(a) * 0.9, at.y + (Math.random() - 0.5) * 2.0, at.z + Math.sin(a) * 0.4);
      const v = new THREE.Vector3(Math.cos(a) * (broken ? 3.6 : 2.0), 0.5 + Math.random() * 1.9, Math.sin(a) * 1.5);
      this._sprite(sparkTex(), from, i % 3 === 0 ? 0xFFFFFF : 0xCDEBFF, {
        s0: 0.38, s1: 0.04, life: 0.55 + Math.random() * 0.24, vel: v, gravity: 1.4, drag: 1.2, opacity: 0.9, spin: 4,
      });
    }
  }

  // 回复体力：脚下柔和草绿金环 + 向上飘的甘露光点
  healFx(pos) {
    this._sprite(ringTex(), new THREE.Vector3(pos.x, 1.5, pos.z), 0xA9E8B4, { s0: 0.5, s1: 2.8, life: 0.6, opacity: 0.65 });
    this._groundRing(pos, 0xA9E8B4, 0.4, 2.2, 0.62, 0.55);
    for (let i = 0; i < 12; i++) {
      const a = Math.random() * Math.PI * 2, r = 0.35 + Math.random() * 0.7;
      const from = new THREE.Vector3(pos.x + Math.cos(a) * r, 0.5 + Math.random() * 0.3, pos.z + Math.sin(a) * r * 0.6);
      const v = new THREE.Vector3((Math.random() - 0.5) * 0.35, 1.0 + Math.random() * 0.9, (Math.random() - 0.5) * 0.35);
      const isStar = i % 2 === 1;
      this._sprite(isStar ? sparkTex() : glowTex(), from, isStar ? 0xFFF0B8 : 0xA9E8B4, {
        s0: isStar ? 0.33 : 0.42, s1: 0.05, life: 0.72 + Math.random() * 0.26,
        vel: v, gravity: -0.5, drag: 0.8, opacity: 0.75, additive: isStar, spin: 2,
      });
    }
  }

  // Boss 重新张盾
  shieldRaise(pos) {
    this._sprite(ringTex(), pos, 0xBFE6FF, { s0: 0.5, s1: 3.2, life: 0.6, opacity: 0.68 });
    this._groundRing(pos, 0xBFE6FF, 0.6, 2.9, 0.64, 0.42);
    for (let i = 0; i < 6; i++) {
      const a = i / 6 * Math.PI * 2;
      this._sprite(sparkTex(), new THREE.Vector3(pos.x + Math.cos(a) * 1.7, pos.y + Math.sin(a) * 0.8, pos.z + Math.sin(a) * 0.5), 0xDDF3FF, {
        s0: 0.26, s1: 0.03, life: 0.5, vel: new THREE.Vector3(-Math.cos(a) * 0.8, 0.3, -Math.sin(a) * 0.3), opacity: 0.68, spin: 2,
      });
    }
  }

  // 收服庆祝
  celebrate(pos) {
    this._sprite(ringTex(), pos, 0xFFE08A, { s0: 0.7, s1: 4.2, life: 0.78, opacity: 0.78 });
    this._sprite(ringTex(), pos, 0xFFF4C8, { s0: 0.4, s1: 2.8, life: 0.55, opacity: 0.5 });
    this._groundRing(pos, 0xFFE08A, 0.5, 3.6, 0.82, 0.55);
    for (let i = 0; i < 18; i++) {
      const a = Math.random() * Math.PI * 2, sp = 1.2 + Math.random() * 2.4;
      this._sprite(sparkTex(), pos, i % 3 === 0 ? 0xFFF4C8 : 0xFFD36A, {
        s0: 0.38, s1: 0.05, life: 0.85 + Math.random() * 0.32,
        vel: new THREE.Vector3(Math.cos(a) * sp, 1.2 + Math.random() * 1.7, Math.sin(a) * sp * 0.5),
        gravity: 1.2, drag: 0.9, opacity: 0.85, spin: 3,
      });
    }
  }

  // ---------- 帧更新 / 清理 ----------
  update(dt, t) {
    for (let i = this.parts.length - 1; i >= 0; i--) {
      const q = this.parts[i];
      q.life += dt;
      const k = q.life / q.maxLife;
      if (k >= 1) { this.scene.remove(q.sp); q.sp.material.dispose(); this.parts.splice(i, 1); continue; }
      q.vel.y -= q.gravity * dt;
      if (q.drag) q.vel.multiplyScalar(Math.max(0, 1 - q.drag * dt));
      q.sp.position.addScaledVector(q.vel, dt);
      const e = 1 - Math.pow(1 - k, 2);
      q.sp.scale.setScalar(q.s0 + (q.s1 - q.s0) * e);
      q.sp.material.opacity = q.baseOpacity * Math.min(1, k * 7) * Math.pow(1 - k, 1.35);
      if (q.spin) q.sp.material.rotation += q.spin * dt;
    }
    for (let i = this.waves.length - 1; i >= 0; i--) {
      const w = this.waves[i];
      w.t += dt;
      const k = w.t / w.life;
      if (k >= 1) { this.scene.remove(w.mesh); w.mesh.material.dispose(); this.waves.splice(i, 1); continue; }
      const e = 1 - Math.pow(1 - k, 3);
      w.mesh.scale.setScalar(w.r0 + (w.r1 - w.r0) * e);
      w.mesh.material.opacity = w.opacity * Math.min(1, k * 8) * Math.pow(1 - k, 1.4);
    }
    for (let i = this.projs.length - 1; i >= 0; i--) {
      const p = this.projs[i];
      p.t += dt;
      if (p.t >= p.charge + p.travel) {
        this._impact(p.skillId, p.to, p.opts);
        this._disposeProj(p);
        this.projs.splice(i, 1);
        if (p.opts.onImpact) p.opts.onImpact();
        continue;
      }
      this._updateProj(p, dt, t);
    }
  }

  _disposeProj(p) {
    this.scene.remove(p.group);
    p.group.traverse(o => { if (o.material) o.material.dispose(); });
    for (const g of p.glyphs) { this.scene.remove(g.sp); g.sp.material.dispose(); }
    p.glyphs.length = 0;
  }

  stats() {
    return {
      projs: this.projs.length, parts: this.parts.length, waves: this.waves.length,
      impacts: this.impacts, lastSkill: this.lastSkill, lastShieldBreak: this.lastShieldBreak, glyphs: this.glyphCount,
    };
  }

  dispose() {
    for (const q of this.parts) { this.scene.remove(q.sp); q.sp.material.dispose(); }
    for (const w of this.waves) { this.scene.remove(w.mesh); w.mesh.material.dispose(); }
    for (const p of this.projs) this._disposeProj(p);
    this.parts = []; this.waves = []; this.projs = [];
    this.ringGeo.dispose();
  }
}
