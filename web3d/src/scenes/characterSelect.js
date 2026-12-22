// 创角场景：三只 Q 弹 3D 主角站在晨光展示台上 + 底部卡片/命名栏
// 布局：顶部标题区 → 中部 3D 展示区（三台并列）→ 底部（卡片行 + 命名条），全部走 flex 不溢出。
import { CHAPTERS } from '../chapters/index.js';
import * as THREE from 'three';
import { HERO_CATALOG, SPIRIT_CATALOG } from '../data.js';
import { GameState } from '../state.js';
import { Audio } from '../audio.js';
import { buildCritter, buildSpirit, tree, flower, bush } from '../toon.js';
import { buildBackdrop, toonMat } from '../layout.js';
import { uiRoot, clearUI, escapeHtml } from '../ui.js';

const IDS = ['fox', 'panda', 'bunny'];
const RING = { fox: 0xF7B35C, panda: 0x9AD3A4, bunny: 0xF6A8C0 };

export function CharacterSelectScene(ctx, params = {}) {
  const landing = params.landing && GameState.hero_created;
  const { stage, resume } = ctx;
  const critters = [];
  let selected = IDS.includes(GameState.hero_id) ? GameState.hero_id : 'fox';
  let nameDirty = false;
  let onDown, onMove, onUp;
  let swipe;
  function frameStage() {
    const single = landing || innerWidth / innerHeight < 0.88;
    const distance = single ? Math.max(landing ? 10.8 : 12, (landing ? 6.6 : 5.8) * innerHeight / innerWidth) : Math.max(14.4, 15.8 * innerHeight / innerWidth);
    for (const { id, podium, x } of critters) {
      podium.visible = !single || selected === id;
      podium.position.x = single ? -x : 0;
    }
    stage.camera.position.set(0, 2.8 + distance * 0.10, distance);
    stage.camera.lookAt(0, landing ? 2.1 : single ? 1.85 : innerHeight < 500 ? 1.36 : 1.66, 0);
  }

  function choose(id) {
    if (landing) {
      critters[0].c.cheer();
      critters[0].pet.cheer();
      Audio.chime(3);
      return;
    }
    selected = id;
    Audio.chime(2);
    refresh();
    const meta = HERO_CATALOG[id];
    Audio.speak('我是' + meta.name + '，' + meta.species + '。');
  }
  const raycaster = new THREE.Raycaster();
  const pointer = new THREE.Vector2();

  function build() {
    buildBackdrop(stage, 'select', { hills: true, clouds: true, hillR: 66 });
    stage.camera.fov = 38; stage.camera.updateProjectionMatrix();
    for (const side of [-1, 1]) {
      tree(stage.scene, side * 8.4, -3.5, { scale: 1.9, color: 0x65ab78 });
      tree(stage.scene, side * 6.6, -6, { scale: 1.2, kind: 'pine', color: 0x82bc86 });
      tree(stage.scene, side * 3.7, -8, { scale: 1.1, color: 0x94c477 });
      bush(stage.scene, side * 5.8, -1, { scale: 1.36, flower: 0xffc76e });
      bush(stage.scene, side * 1.9, -3, { scale: .9, flower: 0xfff0b4 });
      for (let j = 0; j < 7; j++) {
        flower(stage.scene, side * (1.7 + j * .83), 1.36 + Math.sin(j * 7 + side) * .48,
          [0xffab96, 0xffde68, 0xfffaf2][j % 3], .95);
      }
    }
    // 彩旗沿弧线从两侧树冠垂下，中间留出标题。
    for (const side of [-1,1]) {
      const arc = u => new THREE.Vector3(side * (2.9 + u * 6), 5.65 - 1.42 * Math.sin(Math.PI * u), -3.8);
      const cord = new THREE.CatmullRomCurve3(Array.from({length:17}, (_,i) => arc(i/16)));
      stage.scene.add(new THREE.Mesh(new THREE.TubeGeometry(cord,32,.023,6,false), toonMat(0x995c40)));
      for (let i=1; i<10; i++) {
        const flag = new THREE.Mesh(new THREE.ConeGeometry(.34,.65,3), toonMat([0xff9469,0xffda64,0x51bfaf][i%3]));
        flag.position.copy(arc(i/10));
        flag.position.y -= .27;
        flag.rotation.z = Math.PI - side * .6 * Math.cos(Math.PI*i/10);
        stage.scene.add(flag);
      }
    }
    addEventListener('resize', frameStage);

    IDS.forEach((id, i) => {
      if (landing && id !== selected) return;
      const podium = new THREE.Group();
      stage.scene.add(podium);
      const x = (i - 1) * 3.65;
      // 展示台：奶油台基 + 角色主题色台面 + 选中光环
      const base = new THREE.Mesh(new THREE.CylinderGeometry(1.52, 1.68, 0.4, 44), toonMat(0xFBF3E3));
      base.position.set(x, 0.2, 0); base.receiveShadow = true; base.castShadow = true; podium.add(base);
      const top = new THREE.Mesh(new THREE.CylinderGeometry(1.32, 1.38, 0.06, 44), toonMat(RING[id]));
      top.position.set(x, 0.42, 0); top.receiveShadow = true; podium.add(top);
      const glow = new THREE.Mesh(new THREE.TorusGeometry(1.43, 0.05, 8, 44), new THREE.MeshBasicMaterial({ color: 0xFFD24A }));
      glow.rotation.x = Math.PI / 2; glow.position.set(x, 0.45, 0); glow.visible = false; podium.add(glow);

      const c = buildCritter(id, { scale: 0.95 });
      if (landing) c.setHat(GameState.data.equipped_hat);
      c.root.position.set(x, 0.44, 0); podium.add(c.root);
      const pet = buildSpirit(GameState.hero_created ? GameState.active_pet_id : HERO_CATALOG[id].starterPet, landing ? .98 : .76);
      pet.root.position.set(x + (landing ? 1.43 : 1.08), landing ? 2.4 : 1.72, 0.36);
      podium.add(pet.root);
      critters.push({ id, c, pet, glow, x, podium });
    });

    buildUI();
    refresh();
    onDown = e => {
      swipe = { id: e.pointerId, x: e.clientX };
      e.currentTarget.setPointerCapture(e.pointerId);
    };
    onUp = e => {
      if (swipe?.id !== e.pointerId) return;
      const dx = e.clientX - swipe.x;
      swipe = null;
      if (Math.abs(dx) < 38) pick3d(e);
      else choose(IDS[(IDS.indexOf(selected) - Math.sign(dx) + IDS.length) % IDS.length]);
    };
    document.getElementById('app').addEventListener('pointerup', onUp);
    onMove = (e) => hover3d(e);
    document.getElementById('app').addEventListener('pointerdown', onDown);
    document.getElementById('app').addEventListener('pointermove', onMove);
    Audio.speak(landing ? '欢迎回来，和伙伴一起继续冒险吧。' : '欢迎来到万象群岛，选一位喜欢的小朋友主角出发吧。');
  }

  function pick3d(e) {
    const r = document.getElementById('app').getBoundingClientRect();
    pointer.x = ((e.clientX - r.left) / r.width) * 2 - 1;
    pointer.y = -((e.clientY - r.top) / r.height) * 2 + 1;
    raycaster.setFromCamera(pointer, stage.camera);
    const hits = raycaster.intersectObjects(critters.filter(c => c.podium.visible).map(c => c.podium), true);
    if (!hits.length) return;
    const hit = hits[0].object;
    const found = critters.find(c => {
      let n = hit; while (n) { if (n === c.podium) return true; n = n.parent; } return false;
    });
    if (found) choose(found.id);
  }
  function hover3d(e) {
    const r = document.getElementById('app').getBoundingClientRect();
    pointer.x = ((e.clientX - r.left) / r.width) * 2 - 1;
    pointer.y = -((e.clientY - r.top) / r.height) * 2 + 1;
    raycaster.setFromCamera(pointer, stage.camera);
    document.getElementById('app').style.cursor = raycaster.intersectObjects(critters.filter(c => c.podium.visible).map(c => c.podium), true).length ? 'pointer' : 'default';
  }

  function buildUI() {
    clearUI();
    const head = document.createElement('div');
    head.className = 'select-head';
    head.innerHTML = `<div class="game-title">灵兽奇境</div><div class="game-sub"></div>`;
    uiRoot().appendChild(head);

    const foot = document.createElement('div'); foot.className = 'select-foot';
    if (landing) {
      const chapter = CHAPTERS.find(ch => ch.id === GameState.active_chapter);
      const flags = GameState.flagsOf(chapter.id);
      const done = chapter.mainline.filter(m => flags[m.flag]).length;
      const next = chapter.mainline.find(m => !flags[m.flag]);
      foot.classList.add('landing-foot');
      foot.innerHTML = `<div class="landing-route">${chapter.name} · ${done} / ${chapter.mainline.length}
        <strong>${escapeHtml(next?.title || '本章主线已完成')}</strong></div>
        <button class="btn big" id="btn-start">继续冒险　›</button>`;
      foot.querySelector('button').onclick = () => { Audio.uiClick(); resume(); };
      uiRoot().appendChild(foot);
      return;
    }
    const cards = document.createElement('div'); cards.className = 'hero-cards';
    IDS.forEach(id => {
      const meta = HERO_CATALOG[id];
      const card = document.createElement('button');
      card.className = 'hero-card'; card.dataset.id = id;
      card.textContent = meta.name;
      card.onclick = () => choose(id);
      cards.appendChild(card);
    });
    const bar = document.createElement('div'); bar.className = 'select-bar';
    bar.innerHTML = `<label for="hero-name">名字</label>
      <input aria-label="名字" id="hero-name" maxlength="8" value="${escapeHtml(GameState.hero_created ? GameState.hero_custom_name : HERO_CATALOG[selected].name)}" />
      ${GameState.hero_created ? '<button class="btn ghost" id="btn-continue">取消</button>' : ''}
      <button class="btn sage big" id="btn-start">${GameState.hero_created ? '确认换人' : '出发登岛'}</button>`;
    foot.append(cards, bar);
    uiRoot().appendChild(foot);

    const input = bar.querySelector('#hero-name');
    input.addEventListener('input', () => { nameDirty = true; });
    bar.querySelector('#btn-start').onclick = () => {
      const name = input.value.trim() || HERO_CATALOG[selected].name;
      Audio.worldUnlock();
      if (GameState.hero_created) GameState.changeHero(selected, name);
      else GameState.createNewHero(selected, name);
      resume();
    };
    const cont = bar.querySelector('#btn-continue');
    if (cont) cont.onclick = () => { Audio.worldUnlock(); resume(); };
  }

  function refresh() {
    frameStage();
    critters.forEach(({ id, c, glow, pet }) => {
      const on = id === selected;
      c.root.scale.setScalar(on ? 1.16 : 0.94);
      c.root.position.y = 0.44;
      glow.visible = on; pet.root.visible = on;
      c.play(null);
      c.setMood('normal');
      if (on && !landing) {
        c.play({ fox:'wave', panda:'cheer', bunny:'hop' }[id], 1.1);
        pet.cheer(.85);
      }
    });
    const meta = HERO_CATALOG[selected];
    const partner = SPIRIT_CATALOG[GameState.hero_created ? GameState.active_pet_id : meta.starterPet];
    uiRoot().querySelector('.game-sub').textContent = (landing ? GameState.hero_custom_name : meta.species + ' · ' + meta.name) + ' 与 ' + (partner?.name || '灵兽伙伴');
    uiRoot().querySelectorAll('.hero-card').forEach(el => el.setAttribute('aria-pressed', String(el.dataset.id === selected)));
    if (!nameDirty) {
      const input = document.getElementById('hero-name');
      if (input && !GameState.hero_created) input.value = HERO_CATALOG[selected].name;
    }
  }

  function update(dt, t) {
    critters.forEach(({ c, pet, glow }, i) => {
      c.update(dt, t);
      if (pet.root.visible) pet.update(dt, t);
      if (glow) { glow.visible = critters[i].id === selected; glow.scale.setScalar(1 + Math.sin(t * 4 + i) * 0.03); }
    });
  }

  function dispose() {
    removeEventListener('resize', frameStage);
    document.getElementById('app').removeEventListener('pointerup', onUp);
    document.getElementById('app').removeEventListener('pointerdown', onDown);
    document.getElementById('app').removeEventListener('pointermove', onMove);
    document.getElementById('app').style.cursor = 'default';
    clearUI();
  }

  return { start: build, update, dispose };
}
