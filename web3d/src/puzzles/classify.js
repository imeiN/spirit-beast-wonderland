// 母题模板 · 归类匹配（实例：日月古祭坛）
// 场景里散放「物件」（古画石 + 干扰项），孩子点选物件 → 点入对应「归类槽」（汉字石碗）。
// 数据包 spec 只需提供 bowls（目标槽）、stones（物件与干扰项）、topic、奖励等。
import * as THREE from 'three';
import { Audio } from '../audio.js';
import { ball, cylinder, textSprite, toon } from '../toon.js';
import { sphereShape } from '../rigid.js';
import { hitBox, glyphSprite } from './shared.js';

export const meta = { kind: 'classify', label: '归类匹配', theme: 'altar' };

export function defaultHint() { return '点选一块古画石，再点对应的汉字石碗放进去'; }

export function create(env) {
  const { stage, spec, rigid, addClickable, launchTo } = env;
  const stones = [], bowls = [];
  let selected = -1;

  // 三个汉字石碗（目标）
  spec.bowls.forEach((b, i) => {
    const root = new THREE.Group();
    root.position.set(-2.05 + i * 2.05, 0.04, -1.85);
    stage.scene.add(root);
    cylinder(root, 0xCDB89A, 0.62, 0.44, 0.52, [0, 0.26, 0], 28);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(0.62, 0.08, 8, 28), toon(0xF2E8D6));
    rim.rotation.x = Math.PI / 2; rim.position.y = 0.52; rim.castShadow = true; root.add(rim);
    cylinder(root, 0x6E5A46, 0.48, 0.48, 0.02, [0, 0.52, 0], 24);
    const lbl = textSprite(root, `${b.char} ${b.pinyin}`, {
      size: 54, pad: 16, scale: 0.74, bg: '#FFF9EC', border: '#D9C7A8', borderW: 6, color: '#5C4938',
    });
    lbl.position.set(0, 1.42, 0.1);
    const halo = new THREE.Mesh(new THREE.TorusGeometry(0.68, 0.06, 8, 36), new THREE.MeshBasicMaterial({ color: 0xFFD24A }));
    halo.rotation.x = Math.PI / 2; halo.position.y = 0.68; halo.visible = false; root.add(halo);
    hitBox(root, [0, 0.55, 0], 0.8);
    // 石碗的物理碰撞（不可见）：碗底托面 + 一圈低围壁，让石头真落进碗里弹跳
    const bx = root.position.x, bz = root.position.z;
    rigid.addStaticBox(bx, 0.53, bz, 0.36, 0.04, 0.36); // 顶面 y=0.57
    for (let k = 0; k < 8; k++) {
      const a = (k / 8) * Math.PI * 2;
      rigid.addStaticBox(bx + Math.cos(a) * 0.6, 0.72, bz + Math.sin(a) * 0.6, 0.24, 0.15, 0.055, Math.PI / 2 - a);
    }
    const bi = i;
    bowls.push({ char: b.char, root, filled: false, halo, idx: i });
    addClickable('bowl_' + i, root, [0, 0.55, 0], () => onBowl(bi), () => bowls[bi].filled);
  });

  // 四块古画石（含干扰项「月」）放在前排
  spec.stones.forEach((ch, i) => {
    const root = new THREE.Group();
    const home = new THREE.Vector3(-2.4 + i * 1.6, 0, 2.15);
    root.position.copy(home);
    stage.scene.add(root);
    ball(root, 0xB9A78E, [0.58, 0.44, 0.52], [0, 0.44, 0]);
    ball(root, 0xCFBDA3, [0.36, 0.26, 0.32], [-0.14, 0.6, 0.16], false);
    const glyph = glyphSprite(root, ch, 0.84);
    glyph.position.set(0, 0.96, 0.12);
    hitBox(root, [0, 0.62, 0], 0.74);
    // 真刚体：球体，固定旋转（保持象形字牌朝前），先静态待命
    const rec = rigid.addBody(root, {
      shape: sphereShape(0.42), center: [home.x, 0.44, home.z], offset: [0, 0.44, 0],
      dynamic: false, fixedRotation: true, linearDamping: 0.2,
    });
    const si = i;
    stones.push({ char: ch, root, home, placed: false, idx: i, glyph, rec });
    addClickable('stone_' + i, root, [0, 0.62, 0], () => onStone(si), () => stones[si].placed);
  });

  const npc = env.spawnNpc('owl', [-3.8, 0, 1.0], 0.72);

  let misses = 0;
  let suggested = null;
  function onStone(i) {
    if (suggested) suggested.halo.visible = false;
    suggested = null;
    if (env.isSolved() || stones[i].placed) return;
    if (selected === i) { selected = -1; env.hint(defaultHint()); return; }
    selected = i;
    Audio.chime(2);
    env.hint('已选中这块古画石，点一下上方对应的汉字石碗放进去吧');
  }

  function onBowl(i) {
    if (env.isSolved() || bowls[i].filled) return;
    if (selected < 0) { env.hint('先点选一块古画石，再点石碗哦'); return; }
    const st = stones[selected], b = bowls[i];
    if (st.char === b.char) {
      misses = 0; suggested = null;
      st.placed = true; b.filled = true; selected = -1;
      Audio.chime(i + 2);
      env.record(true);
      env.hint(`「${b.char}」找到自己的石碗啦！`);
      if (npc) npc.play('nod', 0.65); // 老师点头认可
      stage.particles.burst(new THREE.Vector3(b.root.position.x, 1.1, b.root.position.z), 0xFFD24A, 10);
      launchTo(
        st.rec,
        new THREE.Vector3(b.root.position.x, 1.58, b.root.position.z),
        0.95, 0.42, -1.2,
        { center: [b.root.position.x, 0.56 + 0.44 * 0.8, b.root.position.z + 0.02], scale: 0.8 },
        () => {
          st.root.userData.frozen = true;
          st.glyph.visible = false; // 落进碗后以碗上的汉字牌为准，避免与文字牌重叠
          b.halo.visible = true;
          stage.particles.burst(new THREE.Vector3(b.root.position.x, 1.0, b.root.position.z), 0xFFD24A, 8);
        },
      );
      if (bowls.every(x => x.filled)) env.complete();
    } else {
      selected = -1;
      Audio.errorGentle();
      env.record(false);
      rigid.shake(st.rec);
      if (npc) npc.play('sad', 0.95); // 放错啦，老师也替你惋惜
      misses++;
      const match = bowls.find(bowl => bowl.char === st.char);
      const clue = { 日: '像圆圆的太阳', 山: '像三座山峰', 水: '像弯弯的河流' };
      if (!match) env.hint('这是弯弯的月亮，换一块古画石试试。');
      else if (misses === 1) env.hint('这块石头' + clue[st.char] + '，再试一次吧！');
      else {
        selected = st.idx;
        suggested = match;
        match.halo.visible = true;
        env.hint('点一下发光的「' + match.char + '」字石碗吧！');
      }
    }
  }

  return {
    update(dt, t) {
      stones.forEach((st, i) => { st.rec.lift = (selected === i && !st.placed) ? 0.1 + Math.sin(t * 6) * 0.04 : 0; });
    },
    getSelectedRoot() {
      return selected >= 0 && stones[selected] && !stones[selected].placed ? stones[selected].root : null;
    },
    debug() {
      return {
        stones: stones.map(s => ({ phase: s.rec.phase, x: s.root.position.x, y: s.root.position.y, z: s.root.position.z, scale: s.rec.scale })),
      };
    },
  };
}
