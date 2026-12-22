// 母题模板 · 排序调音（实例：回音音律矿车）
// 三根音柱各有 1~5 级音高（1D 弹簧-阻尼珠）；点击两端升高、中间降低，摆出目标形态即通关。
// 数据包 spec 只需提供 title/success/topic/奖励；目标形态由本模板声明（第三声 V 形：中间低、两头高）。
import * as THREE from 'three';
import { Audio } from '../audio.js';
import { ball, cylinder, textSprite, toon } from '../toon.js';
import { hitBox } from './shared.js';

export const meta = { kind: 'tune', label: '排序调音', theme: 'sonic' };

export function defaultHint() { return '马 mǎ（第三声 · 先降后升）：点中间音柱降低音调，摆出 V 形'; }

export const TUNE_LEVELS = [4, 4, 4];
export const TUNE_LABELS = ['起', '中', '收'];

// 目标形态：第三声先降后升（中间低 <=2，两头高 >=3）
export function isTargetShape(levels) {
  return levels[1] <= 2 && levels[0] >= 3 && levels[2] >= 3;
}

export function create(env) {
  const { stage, spec, addClickable } = env;
  const levels = TUNE_LEVELS.slice();
  const beadV = [0, 0, 0];
  const beads = [], postRoots = [];
  let solvedLocal = false;

  const title = textSprite(stage.scene, '马 mǎ · 第三声', {
    size: 50, pad: 18, scale: 0.74, bg: '#FFF9EC', border: '#C9C0E0', borderW: 6, color: '#5C4938',
  });
  title.position.set(0, 4.15, -1.0);

  const xs = [-2.3, 0, 2.3];
  xs.forEach((x, i) => {
    const root = new THREE.Group();
    root.position.set(x, 0, 0);
    stage.scene.add(root);
    cylinder(root, 0xB08A5E, 0.52, 0.66, 0.3, [0, 0.15, 0], 20);
    cylinder(root, 0xEADFC8, 0.12, 0.16, 2.9, [0, 1.6, 0], 12);
    // 音高刻度珠点（小节线，帮助读数）
    for (let k = 0; k < 5; k++) {
      const m = new THREE.Mesh(new THREE.SphereGeometry(0.055, 8, 6), toon(0xB9AD98));
      m.position.set(0.2, 0.68 + k * 0.52, 0); root.add(m);
    }
    const bead = ball(root, i === 1 ? 0x5B9E73 : 0xE09A4F, [0.48, 0.48, 0.48], [0, 0.68 + (levels[i] - 1) * 0.52, 0]);
    const lbl = textSprite(root, TUNE_LABELS[i], {
      size: 46, pad: 14, scale: 0.62, bg: '#FFF9EC', border: '#D9C7A8', borderW: 5, color: '#5C4938',
    });
    lbl.position.set(0, 3.35, 0);
    hitBox(root, [0, 1.6, 0], 0.68);
    hitBox(root, [0, 0.68, 0], 0.52);
    const pi = i;
    postRoots.push({ idx: i, root });
    beads.push(bead);
    addClickable('post_' + i, root, [0, 1.4, 0], () => onPost(pi), () => solvedLocal);
  });

  const npc = env.spawnNpc('lark', [-3.75, 0, 0.9], 0.68);

  function onPost(i) {
    if (env.isSolved() || solvedLocal) return;
    const before = levels[i];
    if (i === 1) levels[1] = Math.max(1, levels[1] - 1);
    else levels[i] = Math.min(5, levels[i] + 1);
    // 调音冲量（珠子带惯性冲上去再被弹簧-阻尼拉回，产生过冲回弹）
    if (levels[i] !== before) beadV[i] += levels[i] > before ? 1.9 : -1.7;
    Audio.chime(levels[i]);
    if (levels[i] !== before && npc && !env.isSolved()) npc.play('nod', 0.55);
    if (i === 1 && before>2) {
      env.markStep();
      env.hint('中间再降一格，就能拐弯啦！');
    } else if (i !== 1) {
      env.hint('两头已经够高了，点中间的音柱试试');
    }
    checkTarget();
  }

  function checkTarget() {
    if (!isTargetShape(levels) || solvedLocal || env.isSolved()) return;
    solvedLocal = true;
    env.record(true);
    drawV();
    env.complete();
  }

  function drawV() {
    const pts = xs.map((x, i) => new THREE.Vector3(x, 0.68 + (levels[i] - 1) * 0.52, 0.5));
    for (let i = 0; i < 2; i++) {
      const a = pts[i], b = pts[i + 1];
      const dir = new THREE.Vector3().subVectors(b, a);
      const tube = new THREE.Mesh(new THREE.CylinderGeometry(0.075, 0.075, dir.length(), 10), toon(0xFFD24A));
      tube.position.copy(a).add(b).multiplyScalar(0.5);
      tube.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir.clone().normalize());
      stage.scene.add(tube);
    }
  }

  return {
    update(dt) {
      // 音律珠子：1D 弹簧-阻尼物理（带惯性过冲，碰到底座/顶限位回弹）
      for (let i = 0; i < beads.length; i++) {
        const targetY = 0.68 + (levels[i] - 1) * 0.52;
        const y = beads[i].position.y;
        const acc = (targetY - y) * 130 - beadV[i] * 11.5;
        beadV[i] += acc * dt;
        let ny = y + beadV[i] * dt;
        if (ny < 0.54) { ny = 0.54; if (beadV[i] < 0) beadV[i] = -beadV[i] * 0.35; }
        if (ny > 2.95) { ny = 2.95; if (beadV[i] > 0) beadV[i] = -beadV[i] * 0.35; }
        beads[i].position.y = ny;
      }
    },
    getSelectedRoot() { return null; },
    debug() {
      return { beads: beads.map(b => +b.position.y.toFixed(3)) };
    },
  };
}
