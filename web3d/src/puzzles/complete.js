// 母题模板 · 补全配平（实例：东岸断木桥）
// 场景里有若干「空位」（桥面缺板）与「候选件」（量词木块，含干扰项）；
// 孩子点选候选件 → 放进空位；全部补对即通关。
// 数据包 spec 只需提供 slots（空位文案与正确答案）、blocks（候选件）、topic、奖励等。
import * as THREE from 'three';
import { Audio } from '../audio.js';
import { box, cylinder, textSprite } from '../toon.js';
import { boxShape } from '../rigid.js';
import { hitBox } from './shared.js';

export const meta = { kind: 'complete', label: '补全配平', theme: 'bridge' };

export function defaultHint() { return '点选一块量词木块，再点桥面的空位，修好木桥'; }

export function create(env) {
  const { stage, spec, rigid, addClickable, launchTo } = env;
  const slots = [], blocks = [];
  let selected = -1;

  // 横贯舞台的河：浅沙岸 + 河水 + 波光
  box(stage.scene, 0xEEDFBA, [8.9, 0.06, 4.0], [0, 0.035, 0]);
  box(stage.scene, 0x63C7E3, [8.9, 0.08, 2.9], [0, 0.05, 0]);
  for (let i = -2; i <= 2; i++) {
    const wave = new THREE.Mesh(new THREE.RingGeometry(0.14, 0.2, 18), new THREE.MeshBasicMaterial({ color: 0xD8F4FB, transparent: true, opacity: 0.62, side: THREE.DoubleSide }));
    wave.position.set(i * 1.75, 0.1, (i % 2 ? 0.74 : -0.68));
    wave.rotation.x = -Math.PI / 2; wave.scale.set(2.0, 1, 1);
    stage.scene.add(wave);
  }

  // 桥面 5 块位置，其中第 2、4 块缺失 → 对应 slots[0]、slots[1]
  const boardZ = [-1.6, -0.8, 0, 0.8, 1.6];
  const gap = { 1: 0, 3: 1 };
  boardZ.forEach((z, i) => {
    if (i in gap) {
      const si = gap[i];
      const root = new THREE.Group();
      root.position.set(0, 0.26, z);
      stage.scene.add(root);
      const ghost = new THREE.Mesh(new THREE.BoxGeometry(1.62, 0.16, 0.72),
        new THREE.MeshBasicMaterial({ color: 0xFFE59A, transparent: true, opacity: 0.62 }));
      root.add(ghost);
      // 槽位外侧放一块提示牌（左/右分列），把桥面让出来看得清
      const lbl = textSprite(root, `${spec.slots[si].left} □ ${spec.slots[si].right}`, {
        size: 40, pad: 14, scale: 0.5, bg: '#FFF9EC', border: '#E0C27A', borderW: 6, color: '#5C4938',
      });
      lbl.position.set(si === 0 ? -2.2 : 2.2, 1.12, 0);
      hitBox(root, [0, 0.15, 0], 0.48); // 半径要小于相邻空位间距的一半，避免命中球重叠互相遮挡
      // 空位的物理支撑（不可见，顶面 y=0.34 与桥板齐平），量词木块会真落在这上面弹跳
      rigid.addStaticBox(0, 0.26, z, 0.81, 0.08, 0.36);
      const sIdx = si;
      slots.push({ root, ghost, lbl, filled: false, idx: si });
      addClickable('slot_' + si, root, [0, 0.2, 0], () => onSlot(sIdx), () => slots[sIdx].filled);
    } else {
      box(stage.scene, 0xC98F52, [1.62, 0.16, 0.72], [0, 0.26, z]);
      rigid.addStaticBox(0, 0.26, z, 0.81, 0.08, 0.36); // 已有桥板的物理碰撞
    }
  });
  [-0.86, 0.86].forEach(x => boardZ.forEach(z => {
    cylinder(stage.scene, 0x9E6832, 0.06, 0.07, 0.58, [x, 0.6, z], 8);
  }));

  // 四块量词木块（颗/条/张/座）
  spec.blocks.forEach((w, i) => {
    const root = new THREE.Group();
    const home = new THREE.Vector3(-1.95 + i * 1.3, 0, 2.9);
    root.position.copy(home);
    stage.scene.add(root);
    box(root, 0xD0904F, [0.98, 0.64, 0.46], [0, 0.42, 0]);
    const lbl = textSprite(root, w, { size: 54, pad: 14, scale: 0.56, color: '#FFF9EC', stroke: '#7A4E23', strokeW: 7 });
    lbl.position.set(0, 0.5, 0.27);
    hitBox(root, [0, 0.42, 0], 0.58);
    // 真刚体：长方体（固定旋转，保持字面朝前），先静态待命
    const rec = rigid.addBody(root, {
      shape: boxShape(0.49, 0.32, 0.23), center: [home.x, 0.42, home.z], offset: [0, 0.42, 0],
      dynamic: false, fixedRotation: true, linearDamping: 0.2,
    });
    const bi = i;
    blocks.push({ char: w, root, home, placed: false, idx: i, rec });
    addClickable('block_' + i, root, [0, 0.42, 0], () => onBlock(bi), () => blocks[bi].placed);
  });

  const npc = env.spawnNpc('beaver', [-4.05, 0, 1.9], 0.78);

  function onBlock(i) {
    if (env.isSolved() || blocks[i].placed) return;
    if (selected === i) { selected = -1; env.hint(defaultHint()); return; }
    selected = i;
    Audio.chime(2);
    env.hint(`已选中「${blocks[i].char}」，点一下桥面的空位放进去吧`);
  }

  function onSlot(si) {
    if (env.isSolved() || slots[si].filled) return;
    if (selected < 0) { env.hint('先点选一块量词木块，再点桥上的空位哦'); return; }
    const b = blocks[selected], slot = slots[si];
    if (b.char === spec.slots[si].ans) {
      b.placed = true; slot.filled = true; selected = -1;
      Audio.chime(si + 2);
      env.record(true);
      env.hint(`「${spec.slots[si].ans}」放对啦！`);
      if (npc) npc.play('nod', 0.65);
      const slotZ = slot.root.position.z;
      launchTo(
        b.rec,
        new THREE.Vector3(0, 1.22, slotZ),
        0.85, 0.36, -2.2,
        { center: [0, 0.66, slotZ], scale: 1 },
        () => {
          b.root.visible = false;
          b.root.userData.frozen = true;
          slot.ghost.visible = false;
          slot.lbl.visible = false;
          box(slot.root, 0xC98F52, [1.62, 0.16, 0.72], [0, 0, 0]);
          const lbl = textSprite(slot.root, `${spec.slots[si].left} ${spec.slots[si].ans} ${spec.slots[si].right}`, {
            size: 40, pad: 14, scale: 0.5, bg: '#FFF9EC', border: '#A6C99B', borderW: 6, color: '#3e6b52',
          });
          lbl.position.set(si === 0 ? -2.2 : 2.2, 1.12, 0);
          stage.particles.burst(new THREE.Vector3(0, 0.8, slotZ), 0xFFD24A, 12);
        },
      );
      if (slots.every(x => x.filled)) setTimeout(() => env.complete(), 560);
    } else {
      selected = -1;
      Audio.errorGentle();
      env.record(false);
      rigid.shake(b.rec);
      if (npc) npc.play('sad', 0.95);
      env.hint(spec.wrongHint);
    }
  }

  return {
    update(dt, t) {
      blocks.forEach((b, i) => { b.rec.lift = (selected === i && !b.placed) ? 0.1 + Math.sin(t * 6) * 0.04 : 0; });
    },
    getSelectedRoot() {
      return selected >= 0 && blocks[selected] && !blocks[selected].placed ? blocks[selected].root : null;
    },
    debug() {
      return {
        blocks: blocks.map(b => ({ phase: b.rec.phase, x: b.root.position.x, y: b.root.position.y, z: b.root.position.z, visible: b.root.visible })),
      };
    },
  };
}
