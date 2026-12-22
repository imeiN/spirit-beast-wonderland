// 树屋家园：暖木房间（地板/墙裙/窗/地毯/书架） + 可收起的底部工具栏（家具 / 帽子 / 灵兽）
import * as THREE from 'three';
import { GameState } from '../state.js';
import { Audio } from '../audio.js';
import { HAT_CATALOG, FURNITURE_CATALOG, SPIRIT_CATALOG } from '../data.js';
import { buildCritter, buildSpirit, buildFurniture, ball, box, cylinder } from '../toon.js';
import { toonMat } from '../layout.js';
import { uiRoot, clearUI, toast } from '../ui.js';

const F_ICON = { bookshelf: '📚', lantern: '🏮', cushion: '🧸', telescope: '🔭', bonsai: '🌲', globe: '🌍' };
const PET_ICON = { firefly: '✨', sprout: '🌱', cloud: '☁️', sunbird: '🐦', mechcoon: '🦝' };
const HAT_ICON = { none: '🐾', straw_hat: '👒', scholar_cap: '🎓', wizard_hat: '🧙' };
const HAT_SWATCH = { none: '#EFE6D2', straw_hat: '#FBBF24', scholar_cap: '#DC2626', wizard_hat: '#6D28D9' };

// 房间范围与存档坐标互转
const ROOM = { minX: -6.8, maxX: 6.8, minZ: -4.2, maxZ: 3.7 };
// 存档坐标沿用旧格式：(worldX + 4) * 100，(worldZ + 2.2) * 100（与 GDScript 版兼容）
const toWorld = ([px, pz]) => [
  Math.max(ROOM.minX, Math.min(ROOM.maxX, px / 100 - 4)),
  Math.max(ROOM.minZ, Math.min(ROOM.maxZ, pz / 100 - 2.2)),
];
const fromWorld = (x, z) => [(x + 4) * 100, (z + 2.2) * 100];

export function HomeScene(ctx) {
  const { stage, navigate } = ctx;
  let hero, pets = [], furniture = new Map();
  let selectedItem = '', heroTgt = new THREE.Vector3(-2.4, 0, 1.6), cheer = 0;
  const raycaster = new THREE.Raycaster(), mouse = new THREE.Vector2();
  let side, sideTab = '', hud, canvasClick, canvasMove, editBar, cursorRing;
  let drag = null;
  const history = [];

  function frameRoom() {
    const aspect = innerWidth / innerHeight;
    stage.camera.fov = 40;
    stage.camera.position.set(0, 8.6, 14.4);
    stage.camera.lookAt(0, 1.42, 0);
    // 窄屏拉远相机，以保留整个可摆放地面。
    const zoom = Math.max(1, 1.54 / aspect);
    stage.camera.position.sub(new THREE.Vector3(0,1.42,0)).multiplyScalar(zoom).add(new THREE.Vector3(0,1.42,0));
    stage.camera.updateProjectionMatrix();
  }

  function build() {
    stage.scene.background = new THREE.Color(0xF6E7CF);
    stage.scene.fog = null;
    // 室内暖光：环境光抬高，避免左墙/角落发黑
    if (stage.lights) {
      stage.lights.ambient.intensity = 0.78;
      stage.lights.key.intensity = 1.3; stage.lights.key.color.setHex(0xFFF1DC);
      stage.lights.key.position.set(-4, 19, 8); // 更陡的太阳角，室内投影更短更干净
      stage.lights.fill.intensity = 0.55;
    }
    frameRoom();
    addEventListener('resize', frameRoom);

    const room = new THREE.Group();
    // 地板（木色 + 木板缝）
    const floor = new THREE.Mesh(new THREE.BoxGeometry(15, 0.4, 9.2), toonMat(0xE3B278));
    floor.position.set(0, -0.2, -0.2); floor.receiveShadow = true; room.add(floor);
    for (let i = 0; i <= 9; i++) {
      const seam = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.02, 9.05), toonMat(0xCE9C62));
      seam.position.set(-6.75 + i * 1.5, 0.012, -0.2); room.add(seam);
    }
    // 后墙 + 墙裙 + 腰线
    box(room, 0xF8ECDA, [15, 7.4, 0.4], [0, 3.7, -4.85]);
    box(room, 0xE9D4B2, [15, 1.45, 0.1], [0, 0.73, -4.62]);
    box(room, 0xD7B98E, [15, 0.12, 0.16], [0, 1.52, -4.62]);
    // 左右侧墙
    box(room, 0xF3E4CD, [0.4, 7.4, 9.2], [-7.45, 3.7, -0.2]);
    box(room, 0xEBD8B8, [0.1, 1.45, 9.1], [-7.2, 0.73, -0.2]);
    box(room, 0xF3E4CD, [0.4, 7.4, 9.2], [7.45, 3.7, -0.2]);
    box(room, 0xEBD8B8, [0.1, 1.45, 9.1], [7.2, 0.73, -0.2]);

    // 两扇窗（窗框 + 蓝天玻璃 + 十字窗棂 + 窗台 + 珊瑚窗帘）
    [[-4.3, 3.55], [3.3, 3.65]].forEach(([wx, wy], wi) => {
      box(room, 0xFDF8EE, [2.75, 2.8, 0.16], [wx, wy, -4.62]);
      box(room, 0x9FD9F2, [2.25, 2.3, 0.12], [wx, wy, -4.58]);
      ball(room, 0xFFFFFF, [0.5, 0.28, 0.05], [wx - 0.45, wy + 0.5, -4.5], false);
      ball(room, 0xFFFFFF, [0.36, 0.22, 0.05], [wx + 0.5, wy - 0.2, -4.5], false);
      box(room, 0xFDF8EE, [0.11, 2.3, 0.14], [wx, wy, -4.54]);
      box(room, 0xFDF8EE, [2.25, 0.11, 0.14], [wx, wy, -4.54]);
      box(room, 0xE9CCA2, [3.05, 0.18, 0.42], [wx, wy - 1.42, -4.46]);
      box(room, 0xC9A15E, [3.5, 0.09, 0.09], [wx, wy + 1.58, -4.4]);
      [-1, 1].forEach(s => {
        box(room, wi === 0 ? 0xF59A85 : 0xF7B38F, [0.62, 2.85, 0.14], [wx + s * 1.46, wy + 0.1, -4.44]);
        box(room, wi === 0 ? 0xE98672 : 0xEB9E78, [0.14, 2.85, 0.16], [wx + s * 1.12, wy + 0.1, -4.42]);
      });
    });

    // 后墙书架
    box(room, 0xC89A62, [2.7, 0.14, 0.42], [0.1, 4.35, -4.5]);
    [[0xC8553F, 0xF2B84B, 0x4F9A7A, 0x6E8FD0, 0xE0859A, 0x8E6BB8], [0xF2B84B, 0x4F9A7A, 0xE0859A]].forEach((cols, row) => {
      cols.forEach((c, i) => box(room, c, [0.2, 0.46, 0.3], [-0.86 + i * 0.3 + row * 0.7, 4.66 + row * 0.01, -4.48]));
    });

    // 同心圆地毯
    [[2.95, 0.05, 0xF0A58E], [2.25, 0.06, 0xFAD3BC], [1.45, 0.07, 0xF0A58E]].forEach(([r, h, c], i) => {
      const m = new THREE.Mesh(new THREE.CylinderGeometry(r, r, h, 48), toonMat(c));
      m.position.set(0.2, 0.03 + i * 0.005, 1.0); m.receiveShadow = true; room.add(m);
    });
    stage.scene.add(room);

    hero = buildCritter(GameState.hero_id, { hat: GameState.equipped_hat, scale: 0.95 });
    hero.root.position.copy(heroTgt); stage.scene.add(hero.root);
    refreshPets();
    GameState.owned_furniture.forEach(fid => placeFurniture(fid));
    cursorRing = new THREE.Mesh(new THREE.RingGeometry(.8, .89, 48), new THREE.MeshBasicMaterial({ color:0xffda48, side:THREE.DoubleSide }));
    cursorRing.rotation.x = -Math.PI / 2;
    cursorRing.visible = false;
    stage.scene.add(cursorRing);
    buildUI();
    canvasClick = e => onClick(e);
    canvasMove = e => onMove(e);
    document.getElementById('app').addEventListener('pointerdown', canvasClick);
    document.getElementById('app').addEventListener('pointermove', canvasMove);
    document.getElementById('app').addEventListener('lostpointercapture', stopDrag);
    addEventListener('keydown', onKey);
  }

  function refreshPets() {
    pets.forEach(p => stage.scene.remove(p.root));
    pets = [];
    GameState.captured_spirits.forEach((sid, i) => {
      const p = buildSpirit(sid, 0.72);
      p.root.position.set(hero.root.position.x + 1.2, 1.2, hero.root.position.z + 0.4);
      stage.scene.add(p.root); pets.push(p);
    });
  }

  function placeFurniture(fid) {
    if (!FURNITURE_CATALOG[fid]) return;
    let f = furniture.get(fid);
    if (!f) { f = buildFurniture(fid); stage.scene.add(f); furniture.set(fid, f); }
    const arr = GameState.furniture_positions[fid];
    const defaults = { bookshelf: [-6.1, -3.9], lantern: [-1.3, -3.95], cushion: [-2.5, 1.7], telescope: [6.1, -3.5], bonsai: [5.3, 0.9], globe: [1.2, -3.9] };
    const pos = Array.isArray(arr) ? toWorld(arr) : defaults[fid];
    f.position.set(pos[0], 0, pos[1]);
    // 旧记录只有坐标；新增的可选值为四分之一圈数和收纳标记。
    f.rotation.y = (arr?.[2] || 0) * Math.PI / 2;
    f.visible = !arr?.[3];
    f.userData.fid = fid;
    return f;
  }

  function buildUI() {
    clearUI();
    const bar = document.createElement('div');
    bar.className = 'house-top';
    bar.innerHTML = `<strong>秘密树屋　<span>橡果 <b></b></span></strong>
      <button class="btn ghost" id="hm-back">回到群岛</button>`;
    hud = { acornEl:bar.querySelector('b') };
    hud.acornEl.textContent = GameState.acorns;
    bar.querySelector('#hm-back').onclick = () => { Audio.uiClick(); navigate('overworld'); };
    side = document.createElement('div');
    side.className = 'house-dock';
    side.innerHTML = `<div class="side-body" hidden></div><div class="side-tabs">
        <button class="side-tab" data-tab="furn">家具</button>
        <button class="side-tab" data-tab="hats">帽子</button>
        <button class="side-tab" data-tab="pets">灵兽</button>
        <button class="side-tab" id="hm-undo" disabled>撤销</button>
      </div>`;
    editBar = document.createElement('div');
    editBar.className = 'house-edit';
    editBar.hidden = true;
    editBar.innerHTML = `<strong></strong><div><button id="hm-cancel">取消</button><button id="hm-rotate">旋转</button>
      <button id="hm-store">收起</button><button id="hm-save">放好</button></div>`;
    uiRoot().append(bar,side,editBar);
    side.querySelectorAll('[data-tab]').forEach(t => {
      t.onclick = () => { Audio.uiClick(); sideTab = sideTab === t.dataset.tab ? '' : t.dataset.tab; refreshSide(); };
    });
    editBar.querySelector('#hm-cancel').onclick = cancelPlacement;
    editBar.querySelector('#hm-rotate').onclick = () => {
      furniture.get(selectedItem).rotation.y += Math.PI / 2;
      Audio.uiClick();
    };
    editBar.querySelector('#hm-save').onclick = () => commitPlacement(false);
    editBar.querySelector('#hm-store').onclick = () => commitPlacement(true);
    side.querySelector('#hm-undo').onclick = undo;
    refreshSide();
  }

  function onKey(e) {
    if (e.key !== 'Escape') return;
    if (selectedItem) cancelPlacement();
    else { sideTab = ''; refreshSide(); }
  }

  function refreshSide() {
    if (!side) return;
    side.querySelectorAll('.side-tab').forEach(t => t.classList.toggle('on', t.dataset.tab === sideTab));
    const body = side.querySelector('.side-body');
    body.innerHTML = '';
    body.hidden = !sideTab;
    if (!sideTab) return;
    if (sideTab === 'furn') {
      const note = document.createElement('div'); note.className = 'side-note';
      note.textContent = '选家具预览，放好后扣橡果。';
      body.appendChild(note);
      Object.values(FURNITURE_CATALOG).forEach(f => {
        const owned = GameState.owned_furniture.includes(f.id);
        const row = document.createElement('button'); row.className = 'side-row';
        row.innerHTML = `<span class="sw" style="background:${f.color}33">${F_ICON[f.id] || '🪑'}</span>
          <span class="sname">${f.name}</span>
          <span class="${owned ? 'stag ok' : 'sact'}">${owned ? (GameState.furniture_positions[f.id]?.[3] ? '取出' : '移动') : f.cost + ' 🌰'}</span>`;
        row.dataset.furniture = f.id;
        row.onclick = () => onFurniture(f);
        body.appendChild(row);
      });
    } else if (sideTab === 'hats') {
      const note = document.createElement('div'); note.className = 'side-note';
      note.textContent = '戴上小帽子，伙伴立刻变个新造型。';
      body.appendChild(note);
      Object.values(HAT_CATALOG).forEach(h => {
        const owned = GameState.owned_hats.includes(h.id);
        const worn = GameState.equipped_hat === h.id;
        const row = document.createElement('button'); row.className = 'side-row' + (worn ? ' on' : '');
        row.innerHTML = `<span class="sw" style="background:${(HAT_SWATCH[h.id] || '#EFE6D2')}44">${HAT_ICON[h.id] || '🎩'}</span>
          <span class="sname">${h.name}</span>
          <span class="${worn || owned ? 'stag ok' : 'sact'}">${worn ? '佩戴中' : owned ? '戴上' : h.cost + ' 🌰'}</span>`;
        row.onclick = () => onHat(h);
        body.appendChild(row);
      });
    } else {
      const note = document.createElement('div'); note.className = 'side-note';
      note.textContent = '点一只灵兽，让它成为跟在身边的小跟班。';
      body.appendChild(note);
      const wrap = document.createElement('div'); wrap.className = 'pet-row';
      GameState.captured_spirits.forEach(sid => {
        const meta = SPIRIT_CATALOG[sid];
        const b = document.createElement('button');
        b.className = 'pet-chip' + (GameState.active_pet_id === sid ? ' on' : '');
        b.textContent = (PET_ICON[sid] || '✨') + ' ' + (meta?.name || '灵兽');
        b.onclick = () => { Audio.chime(3); GameState.active_pet_id = sid; GameState.save(); refreshPets(); refreshSide(); toast('换上了' + (meta ? meta.name : '新伙伴')); };
        wrap.appendChild(b);
      });
      body.appendChild(wrap);
    }
  }

  function onHat(h) {
    if (GameState.owned_hats.includes(h.id)) {
      Audio.chime(2); GameState.equipped_hat = h.id; GameState.save();
      hero.setHat(h.id); cheer = 1.4; hero.play('hop', 0.7); toast('换上了' + h.name); refreshSide(); return;
    }
    if (GameState.acorns < h.cost) { Audio.errorGentle(); toast(`还差 ${h.cost - GameState.acorns} 颗橡果，去森林里逛逛吧`); return; }
    Audio.worldUnlock(); GameState.acorns -= h.cost;
    GameState.owned_hats.push(h.id); GameState.equipped_hat = h.id; GameState.save();
    hero.setHat(h.id); cheer = 1.5; hero.play('hop', 0.8); toast('换上了新帽子：' + h.name);
    if (hud && hud.acornEl) hud.acornEl.textContent = String(GameState.acorns);
    refreshSide();
  }

  function onFurniture(f) {
    const owned = GameState.owned_furniture.includes(f.id);
    if (!owned && GameState.acorns < f.cost) {
      Audio.errorGentle();
      toast(`还差 ${f.cost - GameState.acorns} 颗橡果`);
      return;
    }
    selectedItem = f.id;
    const item = placeFurniture(f.id);
    item.visible = true;
    cursorRing.visible = true;
    cursorRing.position.set(item.position.x, .11, item.position.z);
    side.hidden = true;
    editBar.hidden = false;
    editBar.querySelector('strong').textContent = f.name + ' · 点地板或拖动摆放';
    editBar.querySelector('#hm-save').textContent = owned ? '放好' : '购买 ' + f.cost;
    editBar.querySelector('#hm-store').hidden = !owned || !!GameState.furniture_positions[f.id]?.[3];
    Audio.uiClick();
  }

  function restore(id) {
    if (GameState.owned_furniture.includes(id)) placeFurniture(id);
    else furniture.get(id).visible = false;
  }

  function resetEditor() {
    selectedItem = '';
    drag = null;
    cursorRing.visible = false;
    side.hidden = false;
    editBar.hidden = true;
    sideTab = '';
    hud.acornEl.textContent = GameState.acorns;
    side.querySelector('#hm-undo').disabled = !history.length;
    refreshSide();
  }

  function cancelPlacement() {
    restore(selectedItem);
    resetEditor();
  }

  function commitPlacement(store) {
    const id = selectedItem;
    if (!id) return;
    const item = furniture.get(id);
    const bought = !GameState.owned_furniture.includes(id);
    const cost = bought ? FURNITURE_CATALOG[id].cost : 0;
    if (cost > GameState.acorns || (store && bought)) return;
    history.push({ id, previous: GameState.furniture_positions[id], bought, cost });
    if (bought) GameState.owned_furniture.push(id);
    GameState.acorns -= cost;
    const pos = fromWorld(item.position.x,item.position.z);
    GameState.furniture_positions[id] = [...pos, Math.round(item.rotation.y / (Math.PI/2)) % 4, store];
    GameState.save();
    placeFurniture(id);
    resetEditor();
    Audio.chime(3);
    hero.play('hop', .7);
    toast(store ? '已收进家具栏' : '放好啦！');
  }

  function undo() {
    const last = history.pop();
    if (!last) return;
    const { id, previous, bought, cost } = last;
    if (bought) {
      GameState.data.owned_furniture = GameState.owned_furniture.filter(v => v !== id);
      GameState.acorns += cost;
    }
    if (previous) GameState.furniture_positions[id] = previous;
    else delete GameState.furniture_positions[id];
    GameState.save();
    restore(id);
    resetEditor();
    toast(bought ? '已撤销购买，退回 ' + cost + ' 颗橡果' : '已撤销上一次摆放');
  }

  function floorPoint(e) {
    mouse.x = (e.clientX / innerWidth) * 2 - 1;
    mouse.y = -(e.clientY / innerHeight) * 2 + 1;
    raycaster.setFromCamera(mouse, stage.camera);
    const plane = new THREE.Plane(new THREE.Vector3(0, 1, 0), 0);
    const pt = new THREE.Vector3();
    return raycaster.ray.intersectPlane(plane, pt) ? pt : null;
  }

  function onClick(e) {
    const p = floorPoint(e); if (!p) return;
    if (drag !== null || !e.isPrimary || e.button !== 0) return;
    if (!selectedItem) {
      const hits = raycaster.intersectObjects([...furniture.values()].filter(f => f.visible), true);
      let n = hits[0]?.object;
      while (n && !n.userData.fid) n = n.parent;
      if (n) onFurniture(FURNITURE_CATALOG[n.userData.fid]);
    } else movePreview(p);
    if (selectedItem) {
      drag = e.pointerId;
      e.currentTarget.setPointerCapture(drag);
      return;
    }
    sideTab = '';
    refreshSide();
    heroTgt.set(Math.max(ROOM.minX, Math.min(ROOM.maxX, p.x)), 0, Math.max(ROOM.minZ, Math.min(ROOM.maxZ, p.z)));
    cheer = 0;
  }
  function movePreview(p) {
    if (!p || p.x < -7.5 || p.x > 7.5 || p.z < -4.8 || p.z > 4.4) return;
    const x = THREE.MathUtils.clamp(p.x, ROOM.minX, ROOM.maxX);
    const z = THREE.MathUtils.clamp(p.z, ROOM.minZ, ROOM.maxZ);
    furniture.get(selectedItem).position.set(x,0,z);
    cursorRing.position.set(x,.11,z);
  }
  function stopDrag(e) { if (drag === e.pointerId) drag = null; }
  function onMove(e) {
    if (selectedItem && e.pointerId === drag) movePreview(floorPoint(e));
    e.currentTarget.style.cursor = selectedItem ? 'grabbing' : 'default';
  }

  function update(dt, t) {
    let moving = false;
    if (cheer > 0) { cheer -= dt; hero.state.walk = false; }
    else {
      const diff = heroTgt.clone().sub(hero.root.position);
      if (diff.length() > 0.15) {
        moving = true;
        hero.state.walk = true;
        if (Math.abs(diff.x) > 0.05) hero.root.rotation.y = diff.x > 0 ? 0 : Math.PI;
        hero.root.position.addScaledVector(diff.normalize(), Math.min(diff.length(), dt * 4.5));
      } else hero.state.walk = false;
    }
    hero.update(dt, t, { speed: moving ? 4.5 : 0, grounded: true, heading: hero.root.rotation.y });
    pets.forEach((p, i) => {
      const a = t * 0.7 + i * 2;
      p.root.position.set(hero.root.position.x + Math.cos(a) * 1.35, 1.15 + Math.sin(t * 2 + i) * 0.15, hero.root.position.z + Math.sin(a) * 0.8);
      p.update(dt, t);
    });
  }
  function dispose() {
    removeEventListener('resize', frameRoom);
    removeEventListener('keydown', onKey);
    document.getElementById('app').removeEventListener('lostpointercapture', stopDrag);
    document.getElementById('app').removeEventListener('pointerdown', canvasClick);
    document.getElementById('app').removeEventListener('pointermove', canvasMove);
    document.getElementById('app').style.cursor = 'default';
    clearUI();
  }
  return { start: build, update, dispose };
}
