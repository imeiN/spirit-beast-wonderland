// 教学谜题场景（壳）：舞台 / 刚体世界 / 指针拾取 / 抛掷落定物理 / UI / 完成奖励。
// 具体玩法的「母题模板」在 src/puzzles/{classify,complete,tune}.js；章节数据包在 src/chapters/ch1.js 的 PUZZLES。
// 场景只做三件事：按 spec.template 选模板、把舞台服务（env）注入模板、驱动共用物理与调试钩子。
import * as THREE from 'three';
import { GameState } from '../state.js';
import { Audio } from '../audio.js';
import { PUZZLES, MASTERY_TOPICS } from '../data.js';
import { buildCritter, tree, bush, rock, flower } from '../toon.js';
import { buildBackdrop, toonMat } from '../layout.js';
import { uiRoot, clearUI } from '../ui.js';
import { RigidWorld } from '../rigid.js';
import { resolveTemplate } from '../puzzles/index.js';

export function PuzzleScene(ctx, params) {
  const { stage, navigate } = ctx;
  const pid = PUZZLES[params.puzzle] ? params.puzzle : 'altar_oracle';
  const spec = PUZZLES[pid];
  const template = resolveTemplate(spec);
  const themeName = template.meta.theme;
  const canvasEl = document.getElementById('app');
  const raycaster = new THREE.Raycaster();
  const pointer = new THREE.Vector2();

  const clickables = []; // { id, root, focus: Vector3(世界偏移), fn, disabled }
  const flights = [];    // 抛掷飞行中 { rec, from, to, arc, t, dur, endVy, target, done }
  const falling = [];    // 自由下落待落定 { rec, target, done, restT }
  const settles = [];    // 落定吸附中 { rec, from, to, scaleFrom, scaleTo, t, dur, done }
  let rigid = null;      // cannon-es 刚体世界（谜题物件专用）
  let selectRing, hintEl, npc;
  let npcPose;
  let templateInst = null;
  let solved = false, disposed = false, returnTimer;
  const total = spec.bowls?.length || spec.slots?.length || 2;
  let progress, done = 0;
  function markStep() {
    if (done >= total || disposed) return;
    progress.children[done++].classList.add('lit');
    progress.setAttribute('aria-valuenow',done);
  }
  let onPointerDown, onPointerMove;

  // ---------- 构建 ----------
  function framePuzzle() {
    if (npc) {
      const narrow = innerWidth / innerHeight < 0.85;
      npc.root.position.set(...(narrow ? [0, 0, -4.6] : npcPose.pos));
      npc.root.rotation.y = narrow ? 0 : npcPose.rotY;
    }
    // 竖屏也要能点到最两侧的石块。
    stage.camera.fov = Math.max(40, 2 * Math.atan(0.31 * innerHeight / innerWidth) * 180 / Math.PI);
    stage.camera.updateProjectionMatrix();
  }

  function build() {
    // 统一构图：主题天空 + 远山/云 → 圆形舞台 → 谜题物件 → 左侧导师 NPC
    buildBackdrop(stage, themeName, { hillR: 60, hillCount: 16, cloudR: 48 });
    buildPlatform(themeName);
    // 物理世界：物理体只服务谜题物件；台面地面 y=0
    rigid = new RigidWorld();
    rigid.addStaticBox(0, -0.5, 0, 30, 0.5, 30);
    framePuzzle();
    addEventListener('resize', framePuzzle);
    stage.camera.position.set(0, 5.25, 12.0);
    stage.camera.lookAt(0, 1.25, -0.35);

    selectRing = new THREE.Mesh(new THREE.TorusGeometry(0.72, 0.06, 10, 40), new THREE.MeshBasicMaterial({ color: 0xFFD24A }));
    selectRing.rotation.x = Math.PI / 2;
    selectRing.visible = false;
    stage.scene.add(selectRing);

    const env = {
      THREE, stage, spec, rigid, particles: stage.particles,
      addClickable, launchTo,
      isSolved: () => solved || disposed,
      markStep,
      hint: (text) => {
        if (hintEl) {
          hintEl.textContent = text;
        }
      },
      record: (correct) => {
        GameState.recordMastery(spec.topic, correct);
        hintEl.dataset.result = correct ? 'good' : 'retry';
        if (correct && spec.template !== 'tune') markStep();
      },
      complete: () => complete(),
      spawnNpc: (kind, pos, rotY, scale = 0.82) => {
        const n = buildCritter(kind, { scale });
        n.root.position.set(pos[0], pos[1], pos[2]);
        n.root.rotation.y = rotY;
        stage.scene.add(n.root);
        n.play('wave', 1.8); // 开场先跟小朋友打招呼
        npc = n;
        npcPose = { pos, rotY };
        framePuzzle();
        return n;
      },
    };
    templateInst = template.create(env);

    buildUI();

    onPointerDown = (e) => handlePointer(e, true);
    onPointerMove = (e) => handlePointer(e, false);
    canvasEl.addEventListener('pointerdown', onPointerDown);
    canvasEl.addEventListener('pointermove', onPointerMove);
    Audio.speak(spec.voice);
  }

  // ---------- 通用舞台 ----------
  // 圆形舞台台地：顶面 y=0，侧壁略深色，上沿描一圈亮边
  function buildPlatform(themeName) {
    const cTop = themeName === 'altar' ? 0xE7D7BA : (themeName === 'bridge' ? 0x93D07F : 0xF0E2C8);
    const cSide = themeName === 'altar' ? 0xCBB794 : (themeName === 'bridge' ? 0x7CB86A : 0xD8C4A6);
    const cRim = themeName === 'altar' ? 0xF3E7D0 : (themeName === 'bridge' ? 0xB6E3A4 : 0xFBF1DE);
    const top = new THREE.Mesh(new THREE.CylinderGeometry(5.0, 5.32, 0.5, 60), toonMat(cTop));
    top.position.y = -0.25; top.receiveShadow = true; stage.scene.add(top);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(5.02, 0.11, 8, 64), toonMat(cRim));
    rim.rotation.x = Math.PI / 2; rim.position.y = 0.01; stage.scene.add(rim);
    if (themeName === 'altar') {
      const inner = new THREE.Mesh(new THREE.CylinderGeometry(3.9, 3.9, 0.04, 56), toonMat(0xDECDAE));
      inner.position.y = 0.01; inner.receiveShadow = true; stage.scene.add(inner);
    }
    // 台地外的中景：几棵树/灌木/石头/小花，让世界不是一块孤零零的圆饼
    const far = themeName === 'altar' ? [0x5C9E6A, 0x6FAE6E] : (themeName === 'bridge' ? [0x5CA85E, 0x73B56A] : [0x639E86, 0x5FA08A]);
    [[-8.6, -5.2, 1.35, 'round'], [8.4, -6.0, 1.5, 'pine'], [-11.4, -9.4, 1.7, 'pine'], [11.2, -10.2, 1.65, 'round'], [10.4, -2.2, 1.15, 'round'], [-10.2, -1.6, 1.2, 'pine']]
      .forEach(([x, z, s, kind], i) => tree(stage.scene, x, z, { scale: s, kind, color: far[i % 2] }));
    [[-6.9, -3.6, 0.9], [6.7, -3.2, 0.85], [9.4, 1.2, 1.0], [-9.2, 2.4, 0.95]].forEach(([x, z, s], i) =>
      bush(stage.scene, x, z, { scale: s, flower: i % 2 ? 0xFFD24A : null, rot: i }));
    [[-8.2, -1.2, 0.8], [7.8, -1.0, 0.7], [12.0, -5.2, 1.0]].forEach(([x, z, s], i) => rock(stage.scene, x, z, { scale: s, rot: i * 1.3 }));
    [[-6.2, -8.2], [6.4, -8.0], [-12.2, -4.2], [12.6, -2.6], [-4.4, -10.6], [3.8, -10.2], [8.6, 2.6], [-8.8, 4.4]]
      .forEach(([x, z], i) => flower(stage.scene, x, z, [0xFF8FA8, 0xFFD24A, 0xFFFFFF, 0xC6A6F0][i % 4], 1.15));
  }

  // ---------- 交互与物理（模板共用）----------
  function addClickable(id, root, focus, fn, disabled) {
    clickables.push({
      id, root, fn,
      focus: new THREE.Vector3(focus[0], focus[1], focus[2]),
      disabled: disabled || (() => false),
    });
    return root;
  }

  function isDescendant(node, root) {
    let n = node;
    while (n) { if (n === root) return true; n = n.parent; }
    return false;
  }

  function handlePointer(e, isDown) {
    const rect = canvasEl.getBoundingClientRect();
    pointer.x = ((e.clientX - rect.left) / rect.width) * 2 - 1;
    pointer.y = -((e.clientY - rect.top) / rect.height) * 2 + 1;
    raycaster.setFromCamera(pointer, stage.camera);
    const active = clickables.filter(c => c.root.visible && !c.disabled());
    const hits = raycaster.intersectObjects(active.map(c => c.root), true);
    const item = hits.length ? active.find(c => isDescendant(hits[0].object, c.root)) : null;
    canvasEl.style.cursor = item ? 'pointer' : 'default';
    if (isDown && item) {
      hintEl.dataset.result = '';
      item.fn();
    }
  }

  // 物理抛掷：kinematic 沿抛物线飞到 to（body 中心）→ 转 dynamic 自由下落 → 落地弹跳 → 吸附落定
  function launchTo(rec, to, arc, dur, endVy, target, done) {
    rec.phase = 'fly';
    rigid.setKinematic(rec);
    const b = rec.body.position;
    flights.push({
      rec, from: new THREE.Vector3(b.x, b.y, b.z), to: to.clone(),
      arc, t: 0, dur, endVy, target, done,
    });
  }

  // ---------- 完成 ----------
  function complete() {
    if (solved || disposed) return;
    solved = true;
    Audio.worldUnlock();
    hintEl.textContent = '🎉 ' + spec.success;
    stage.particles.burst(new THREE.Vector3(0, 2.6, 0), 0xFFD24A, 34);
    const r = spec.reward;
    GameState.setWorldFlag(r.flag, true);
    const newCard = !GameState.unlocked_cards.some(c=>c.id===r.card);
    GameState.addRewards(r.acorns, r.xp, r.card);
    // 解谜也是学习：记入七领域成长，并用「知识口粮」喂养灵兽活力
    const domainByTopic = { oracle_shape: 'chinese', measure_word: 'chinese', tone_3: 'chinese', couplet: 'chinese', compound_char: 'chinese', math20: 'math' };
    GameState.recordLearn(domainByTopic[spec.topic] || 'chinese', 2);
    const fed = GameState.feedVitality(12, 'puzzle');
    hintEl.hidden = true;
    const reward = document.createElement('div');
    reward.className = 'puzzle-reward';
    reward.setAttribute('role', 'status');
    const title = document.createElement('strong');
    title.textContent = spec.success;
    reward.append(title);
    const card = GameState.unlocked_cards.find(c=>c.id===r.card);
    if (card) {
      const stamp = document.createElement('p');
      stamp.textContent = (newCard ? '新印记 · ' : '复习 · ')+card.title;
      reward.append(stamp);
    }
    for (const [label, value] of [['橡果', r.acorns], ['经验', r.xp], ['灵兽活力', fed]]) {
      if (!value) continue;
      const chip = document.createElement('span');
      chip.textContent = label + ' +' + value;
      reward.append(chip);
    }
    uiRoot().append(reward);
    Audio.speak(spec.success);
    npc && npc.cheer(3.2);
    returnTimer = setTimeout(() => navigate('overworld'), 2400);
  }

  // ---------- UI ----------
  function defaultHint() {
    return template.defaultHint ? template.defaultHint(spec) : spec.goal;
  }

  function buildUI() {
    clearUI();
    const top = document.createElement('div');
    top.className = 'pz-top';
    top.innerHTML = `
      <div class="pz-title panel">
        <div class="pz-kicker">小谜题 · ${MASTERY_TOPICS[spec.topic] || ''}</div>
        <div class="modal-title">${spec.title}</div>
        <div class="modal-sub">${spec.goal}</div>
      </div>
      <div class="pz-actions">
        <button class="btn ghost" id="pz-voice">🔊 听题</button>
        <button class="btn ghost" id="pz-back">← 返回森林</button>
      </div>`;
    const hint = document.createElement('div');
    hint.className = 'pz-hint';
    hint.textContent = defaultHint();
    uiRoot().append(top, hint);
    hintEl = hint;
    hint.setAttribute('role','status');
    progress = document.createElement('span');
    progress.className = 'pz-steps';
    progress.setAttribute('role','progressbar');
    progress.setAttribute('aria-label','谜题进度');
    progress.setAttribute('aria-valuenow',0);
    progress.setAttribute('aria-valuemax',total);
    for (let i=0;i<total;i++) {
      const star = document.createElement('i');
      star.textContent = '★';
      progress.append(star);
    }
    top.querySelector('.modal-title').append(progress);
    top.querySelector('#pz-voice').onclick = () => Audio.speak(spec.voice);
    top.querySelector('#pz-back').onclick = () => { Audio.uiClick(); navigate('overworld'); };
  }

  // ---------- 每帧 ----------
  function update(dt, t) {
    if (npc) npc.update(dt, t);
    if (!rigid) return;

    // 0) 物理世界积分（自由落体 + 碰撞弹跳）
    rigid.step(dt);

    // 1) 抛掷阶段：kinematic 沿抛物线飞向目标上方
    for (let i = flights.length - 1; i >= 0; i--) {
      const f = flights[i];
      f.t += dt / f.dur;
      const k = Math.min(1, f.t);
      const p = f.rec.body.position;
      p.set(
        f.from.x + (f.to.x - f.from.x) * k,
        f.from.y + (f.to.y - f.from.y) * k + Math.sin(k * Math.PI) * f.arc,
        f.from.z + (f.to.z - f.from.z) * k,
      );
      rigid.sync(f.rec);
      if (k >= 1) {
        flights.splice(i, 1);
        rigid.makeDynamic(f.rec, 0, f.endVy, 0);
        f.rec.phase = 'fall';
        falling.push({ rec: f.rec, target: f.target, done: f.done, restT: 0 });
      }
    }

    // 2) 自由下落：落地弹跳直到速度足够小并持续片刻 → 进入吸附
    for (let i = falling.length - 1; i >= 0; i--) {
      const q = falling[i], b = q.rec.body;
      const sp = b.velocity.length();
      if (sp < 0.5 && Math.abs(b.velocity.y) < 0.6) q.restT += dt; else q.restT = 0;
      if (q.restT > 0.07) {
        falling.splice(i, 1);
        q.rec.phase = 'settle';
        rigid.setKinematic(q.rec);
        settles.push({
          rec: q.rec,
          from: new THREE.Vector3(b.position.x, b.position.y, b.position.z),
          to: new THREE.Vector3(q.target.center[0], q.target.center[1], q.target.center[2]),
          scaleFrom: q.rec.scale, scaleTo: q.target.scale != null ? q.target.scale : 1,
          t: 0, dur: 0.16, done: q.done,
        });
      }
    }

    // 3) 落定吸附：平滑归位到槽位中心 + 缩放，然后冻结为静态
    for (let i = settles.length - 1; i >= 0; i--) {
      const s = settles[i], b = s.rec.body;
      s.t += dt / s.dur;
      const k = Math.min(1, s.t), e = 1 - (1 - k) * (1 - k);
      b.position.set(
        s.from.x + (s.to.x - s.from.x) * e,
        s.from.y + (s.to.y - s.from.y) * e,
        s.from.z + (s.to.z - s.from.z) * e,
      );
      s.rec.scale = s.scaleFrom + (s.scaleTo - s.scaleFrom) * e;
      rigid.sync(s.rec);
      if (k >= 1) {
        settles.splice(i, 1);
        s.rec.scale = s.scaleTo;
        rigid.freeze(s.rec, s.to.x, s.to.y, s.to.z);
        s.rec.phase = 'done';
        s.done && s.done();
      }
    }

    // 4) 母题模板自己的每帧逻辑（待机轻浮 / 选中轻抬 / 音律珠弹簧-阻尼）
    if (templateInst && templateInst.update) templateInst.update(dt, t);

    // 5) 选中光环
    const sr = templateInst && templateInst.getSelectedRoot ? templateInst.getSelectedRoot() : null;
    if (sr) {
      selectRing.visible = true;
      selectRing.position.set(sr.position.x, 0.12, sr.position.z);
      selectRing.scale.setScalar(1 + Math.sin(t * 5) * 0.07);
    } else selectRing.visible = false;

    // 调试/自动化观测：共用物理阶段 + 模板自己的物件状态
    const extra = (templateInst && templateInst.debug) ? templateInst.debug() : {};
    window.__pzDebug = {
      template: template.meta.kind,
      flights: flights.length, falling: falling.length, settles: settles.length,
      ...extra,
    };
    publishTargets();
  }

  // 供自动化测试做真实点击：把每个可点对象的屏幕坐标暴露出来
  function publishTargets() {
    stage.camera.updateMatrixWorld(); // 首帧渲染前相机矩阵可能是上一场景的，先刷新
    const rect = canvasEl.getBoundingClientRect();
    const out = {};
    for (const c of clickables) {
      if (!c.root.visible || c.disabled()) continue;
      const v = new THREE.Vector3().copy(c.focus).add(c.root.position).project(stage.camera);
      out[c.id] = {
        x: (v.x * 0.5 + 0.5) * rect.width + rect.left,
        y: (-v.y * 0.5 + 0.5) * rect.height + rect.top,
      };
    }
    window.__pzTargets = out;
  }

  function dispose() {
    disposed = true;
    clearTimeout(returnTimer);
    removeEventListener('resize', framePuzzle);
    canvasEl.removeEventListener('pointerdown', onPointerDown);
    canvasEl.removeEventListener('pointermove', onPointerMove);
    canvasEl.style.cursor = 'default';
    window.__pzTargets = null;
    window.__pzDebug = null;
    if (rigid) { rigid.dispose(); rigid = null; }
    clearUI();
  }

  return { start: build, update, dispose };
}
