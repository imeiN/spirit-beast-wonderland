import { landscape } from '../landscape.js';
import { plantBanks } from '../riverbank.js';
import { fieldView } from '../fieldView.js';
// 灵兽奇境 3D · 群岛章节世界场景工厂（多章节：第二章「四时原野」/ 第三章「镜海词湾」）
// 每个章节用一份场景配置（章节配置包 + 印记 / 小伙伴 / 对话 / 橡果 / 景物 / 文案）实例化同一个场景：
//   - 世界几何与寻路来自 src/world.js 的 worldFor(chapter.id)（四岛 + 三条吊桥 + 主岛河桥 + 一处水域）；
//   - 玩法循环：11 枚章节印记（点击 → 对话 → 答对一小道本章题 → 落旗标）
//     ＋ 11 座试炼星门（记忆/石桥/音律/星图/问答五母题，按主线位置分四档难度）
//     ＋ 5 个闲逛副本（闲逛一会儿浮出信标）＋ 15 枚散落知识点（本章 80 条题库）＋ 32 枚橡果；
//   - 主线 22 关，旗标写进 chapters.<chapterId>.flags。
// 第二章「四时原野」（二年级 · 四季与时间）在文件底部实例化为 SeasonsScene；
// 第三章「镜海词湾」（三年级 · 词句与想象）在 mirror.js 里同法实例化为 MirrorScene。
import * as THREE from 'three';
import { GameState } from '../state.js';
import { Audio } from '../audio.js';
import { buildCritter, buildSpirit, ball, cylinder, cone, box, toon, softShadowTexture, textSprite, flower } from '../toon.js';
import { applyTheme, toonMat, cloud } from '../layout.js';
import { clearUI, toast, showDialog, buildTopHud, heroTint, updateHudVitality, escapeHtml } from '../ui.js';
import { CharacterController } from '../physics.js';
import { openStoryMap } from '../ui/storyMap.js';
import { attachExploration } from '../ui/exploration.js';
import { WalkGuide } from '../walkGuide.js';
import { KnowledgeField, knowledgePool } from '../knowledge.js';
import { CH2, CH2_SIGILS, CH2_NPCS, CH2_DIALOGS, CH2_ACORNS, questHint2, heroRank, DOMAINS, TIERS } from '../data.js';
import { worldFor } from '../world.js';

const V = (x, z) => new THREE.Vector3(x, 0, z);
const QS = new URLSearchParams(location.search);
const numQuery = (k) => { const raw = QS.get(k); if (raw == null || raw === '') return null; const v = Number(raw); return Number.isFinite(v) ? v : null; };
const KNOW_RESPAWN_MS = numQuery('know_respawn') != null ? numQuery('know_respawn') * 1000 : undefined;
const KNOW_RESPAWN_CHANCE = numQuery('know_chance') != null ? numQuery('know_chance') : undefined;
const VIT_DECAY_SEC = numQuery('vit_decay') != null ? Math.max(0.05, numQuery('vit_decay')) : 36;
const DUNGEON_EVERY_SEC = numQuery('dungeon_every') != null ? Math.max(0.5, numQuery('dungeon_every')) : 30;
const DOMAIN_MAP = Object.fromEntries(DOMAINS.map(d => [d.id, d]));
const rand = (seed) => { const x = Math.sin(seed * 127.1) * 43758.5453; return x - Math.floor(x); };
function shuffleArr(a) { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }
function disposeGroup(g) { g.traverse(o => { if (o.geometry) o.geometry.dispose(); if (o.material) { if (Array.isArray(o.material)) o.material.forEach(m => m.dispose()); else o.material.dispose(); } }); }

const CH2_SCENERY = {
  main: { trees: [[0x6FBE72, 'round', 22], [0x86C96E, 'round', 16], [0xF2A8BC, 'round', 8]], pine: 0, bush: 0x78BE7A, flowers: [0xFF9DB6, 0xFFE07A, 0xFFFFFF, 0xFFB3C8], nT: 18, nF: 32, nB: 8, nR: 4 },
  west: { trees: [[0x5FB6A8, 'round', 12], [0x7AC7B6, 'round', 8], [0xA8DFC8, 'round', 4]], pine: 0, bush: 0x66B8A8, flowers: [0xB6F0F2, 0xD9C2FF, 0xFFFFFF], nT: 12, nF: 24, nB: 7, nR: 4 },
  east: { trees: [[0xE08A4C, 'round', 16], [0xD9653C, 'round', 12], [0xF2B24E, 'round', 8]], pine: 0, bush: 0xD98A4E, flowers: [0xFFD27A, 0xFF9E6B, 0xFFF0D0], nT: 14, nF: 24, nB: 6, nR: 5 },
  north: { trees: [[0x8DB9A8, 'pine', 10], [0xA8CFD8, 'round', 8]], pine: 4, bush: 0xBFD8D2, flowers: [0xFFFFFF, 0xD6ECFF, 0xBFE4FF], nT: 11, nF: 16, nB: 5, nR: 6 },
};
const CH2_HOUSES = [
  { x: 36, z: 4, rot: -0.35, wall: 0xF6E6C8, roof: 0xE07A5A, island: 'main' },
  { x: -32, z: 4, rot: 0.4, wall: 0xFBF0D8, roof: 0x7FB98A, island: 'main' },
  { x: 8, z: 34, rot: -0.15, wall: 0xF8EAD2, roof: 0xF0A64A, island: 'main' },
  { x: -118, z: 34, rot: 0.2, wall: 0xCBE6DE, roof: 0x5FA89E, island: 'west' },
  { x: 128, z: 34, rot: -0.3, wall: 0xF4E0C2, roof: 0xC9653C, island: 'east' },
  { x: 22, z: -118, rot: 0.25, wall: 0xEEF3F6, roof: 0x8FA6C8, island: 'north' },
];

// 第二章「四时原野」场景配置（v8 接入；与 v8 时 seasons.js 的常量逐项一致）
const CH2_SCENE = {
  chapter: CH2, sigils: CH2_SIGILS, npcs: CH2_NPCS, dialogs: CH2_DIALOGS, acorns: CH2_ACORNS,
  questHint: questHint2, sceneName: 'seasons',
  spawn: { x: -8, z: 26 }, cam: { y: 13.6, z: 25.5, lookY: 2.8, lookZ: -5.2 },
  gradeLabel: '二年级', sigilNoun: '四时印记',
  storyLabel: '四时原野主线星旅', storyKicker: '第二章主线星旅 · 序章',
  hintText: '点击地面走路 · WASD 也能走 · 空格跳跃 · 点亮四时印记和试炼星门，让四季之风重新吹过原野',
  storyNote: '四时原野是二年级的群岛世界：点亮 11 枚四时印记（答对本章小题），通过 11 座试炼星门（记忆 / 石桥 / 音律 / 星图 / 问答，按主线位置分四档难度），中后期还有闲逛副本的四季小故事。答对知识题、通关星门与副本都会喂养灵兽活力并记入七领域成长。',
  lakeMsg: '荷塘里开满了荷花，绕岸边走吧',
  crossedMsg: '小脚丫不踩溪水，走谷雨小桥过河呀',
  collapsePlace: '原野入口',
  skyCloud: 0xFFFFFF,
  ribbonSand: 0xEEDFBC, ribbonWater: 0x63C7E3,
  bridgePalette: { a: 0xD7A05C, b: 0xCE9550, rail: 0x9C6B3B, post: 0x8F5F33 },
  lakeStyle: 'pond',
  guideByIsland: { main: 'deer', west: 'lark', east: 'sheep', north: 'owl' },
  scenery: CH2_SCENERY, houses: CH2_HOUSES,
};

// 由场景配置生成一个章节探索世界场景（ctx, params → { start, update, dispose }）
export function createIslandScene(cfg) {
  const {
    chapter, sigils: SIGILS, npcs: NPCS, dialogs: DIALOGS, acorns: ACORNS, questHint, sceneName,
    spawn: SPAWN, cam: CAM, gradeLabel, sigilNoun, storyKicker, storyNote,
    lakeMsg, crossedMsg, collapsePlace, guideByIsland, scenery: SCENERY, houses: HOUSES,
    bridgePalette, lakeStyle,
  } = cfg;
  // 该章节的世界几何与寻路（按章节缓存；各章节互不影响）
  const W = worldFor(chapter.id);
  const {
    ISLANDS, SPANS, BRIDGE, RIVER_BLOCK, RIVER_HALF_LEN, streamX, LAKE,
    onSpan, spanGroundY, islandAt, walkable, nearestWalkable, zoneOf, planRoute, onMainBridgeRect, BRIDGE_FLAG,
  } = W;
  return function IslandScene(ctx, params = {}) {
    const { stage, navigate } = ctx;
  const raycaster = new THREE.Raycaster();
  const mouse = new THREE.Vector2();
  const clickable = [];
  const npcs = {};
  const acorns = [];
  const floaters = [];
  const colliders = [];
  const trialGates = [];
  const sigils = [];
  const swayFlowers = [];
  const waterRings = [];
  const keys = new Set();
  let hero, pet, ctrl = null, guide = null, marker = null;
  const markerPos = new THREE.Vector3();
  let view = fieldView(stage.camera, CAM);
  let thisBridge = null, thisShadow = null, keyFollow = null, shadowCamSaved = null;
  let knowledge = null, dungeonBeacon = null, sigilQuiz = null;
  let hud = {}, storyEl = null, disposed = false;
  let walkQueue = [], pendingInteract = null, modalOpen = false, collapsed = false, lastCollapse = null;
  let vitAcc = 0, lastVitWarn = 100, dungeonIdle = 0, dungeonWait = DUNGEON_EVERY_SEC;
  let canvasClick, canvasMove, keyDown, keyUp;

  const flags = () => GameState.getChapterState(chapter.id).flags;
  function mainDoneCount() { const f = flags(); return chapter.mainline.reduce((n, m) => n + (f[m.flag] ? 1 : 0), 0); }
  function savePos() { if (hero) GameState.data.player_last_pos = [hero.root.position.x * 60 + 480, hero.root.position.z * 60 + 360]; }

  // ========================================================================
  // 构建
  // ========================================================================
  let clearBanks, art;
  function build() {
    const t = applyTheme(stage, 'island');
    stage.camera.fov = 40; stage.camera.far = 560; stage.camera.updateProjectionMatrix();
    const keyL = stage.lights && stage.lights.key;
    if (keyL) {
      const sc = keyL.shadow.camera;
      shadowCamSaved = { left: sc.left, right: sc.right, top: sc.top, bottom: sc.bottom, target: keyL.target, pos: keyL.position.clone() };
      sc.left = -44; sc.right = 44; sc.top = 44; sc.bottom = -44; sc.updateProjectionMatrix();
      keyFollow = new THREE.Object3D(); stage.scene.add(keyFollow); keyL.target = keyFollow;
    }

    // 出生点：读档位置若在四时原野可行走域内就沿用，否则用默认出生点
    const saved = GameState.data.player_last_pos;
    let sx = SPAWN.x, sz = SPAWN.z;
    if (Array.isArray(saved)) {
      const px = Math.max(-168, Math.min(168, saved[0] / 60 - 8));
      const pz = Math.max(-160, Math.min(158, saved[1] / 60 - 6));
      if (walkable(px, pz)) { sx = px; sz = pz; }
    }
    if (!walkable(sx, sz)) { const [px, pz] = nearestWalkable(sx, sz); sx = px; sz = pz; }
    {
      const onIsl = islandAt(sx, sz, false);
      const onBr = !!flags()[BRIDGE_FLAG] && onMainBridgeRect(sx, sz);
      if (onIsl && onIsl.id === 'main' && !onBr && Math.abs(sx - streamX(sz)) < RIVER_BLOCK + 0.35) {
        sx = streamX(sz) + (sx - streamX(sz) >= 0 ? 1 : -1) * (RIVER_BLOCK + 0.45);
      }
      if (Math.hypot(sx - LAKE.x, sz - LAKE.z) < LAKE.r + 0.9) {
        const a = Math.atan2(sz - LAKE.z, sx - LAKE.x); sx = LAKE.x + Math.cos(a) * (LAKE.r + 1.3); sz = LAKE.z + Math.sin(a) * (LAKE.r + 1.3);
      }
    }

    // ---------- 天空云海 ----------
    const sky = new THREE.Group();
    ISLANDS.forEach(is => {
      const n = is.id === 'main' ? 16 : 10;
      for (let i = 0; i < n; i++) {
        const a = (i / n) * Math.PI * 2 + rand(is.x * 0.17 + i * 3.1) * 0.45;
        const rr = is.r * (1.12 + rand(i + 51 + is.x) * 0.5);
        cloud(sky, t.cloud || 0xFFFFFF, is.x + Math.cos(a) * rr, -4 - rand(i + 7 + is.x) * 6.5, is.z + Math.sin(a) * rr * 0.85, 1.2 + rand(i + 13 + is.x) * 0.9);
      }
    });
    [[-225, -6, -195, 6.2], [90, -8, -230, 6.6], [245, -5, -80, 5.8], [-240, -6, 42, 6.0], [-128, -9, 218, 6.0], [84, -10, 222, 6.4], [0, -13, -208, 6.0], [210, -7, 150, 5.8], [-60, -9, -230, 5.5]]
      .forEach(([x, y, z, s]) => cloud(sky, t.cloud || 0xFFFFFF, x, y, z, s));
    stage.scene.add(sky);

    // ---------- 四座浮空岛 + 远山 ----------
    art = landscape(stage.scene, chapter.id, HOUSES, streamX, BRIDGE, SPANS);
    ISLANDS.forEach(is => stage.scene.add(buildIslandMesh(is)));
    buildPeaks();

    // ---------- 谷雨溪（主岛）+ 沙岸 + 涟漪 + 跌入云海的两道小瀑布 ----------
    clearBanks = plantBanks(stage.scene, streamX, RIVER_HALF_LEN, BRIDGE.z, chapter.id);
    ribbon(3.1, 0.016, cfg.ribbonSand);
    ribbon(2.5, 0.032, cfg.ribbonWater, 0.96);
    for (let i = 0; i < 16; i++) {
      const z = -52 + i * 6.8 + rand(i + 3) * 2.0;
      addRipple(streamX(z) + (rand(i + 8) - 0.5) * 0.8, z, false);
    }
    buildFall(streamX(RIVER_HALF_LEN), RIVER_HALF_LEN + 1.2, 0.04, 9.2, 2.5, 0, 4.2);
    buildFall(streamX(-RIVER_HALF_LEN), -RIVER_HALF_LEN - 1.2, 0.04, 9.2, 2.5, Math.PI, 9.4);

    // ---------- 谷雨小桥（点亮「谷雨小桥」印记后出现）+ 三条连岛吊桥 ----------
    thisBridge = buildBridge();
    thisBridge.visible = !!flags()[BRIDGE_FLAG];
    stage.scene.add(thisBridge);
    SPANS.forEach(s => { s.mesh = buildSpan(s); stage.scene.add(s.mesh); });

    // ---------- 夏至荷塘 ----------
    buildPond();

    // ---------- 岛面景物（小屋 / 树 / 花 / 灌木 / 石头）----------
    const scenery = buildScenery();

    // ---------- 四时印记 / 试炼星门 / 小伙伴 / 橡果 ----------
    SIGILS.forEach(s => buildSigil(s));
    buildTrials();
    buildNpcs();
    buildAcorns();

    // ---------- 散落知识点（本章 80 条题库，15 枚：河面/草地/树上/云朵）----------
    art.finish();
    const allTrees = ISLANDS.flatMap(is => scenery[is.id].trees);
    const avoidByIsland = Object.fromEntries(ISLANDS.map(is => [is.id, scenery[is.id].avoid]));
    knowledge = new KnowledgeField(stage.scene, {
      chapter, groundY, streamX, riverBlock: RIVER_BLOCK, bridge: BRIDGE,
      trees: allTrees, avoidByIsland,
      guards: [
        ...Object.entries(NPCS).map(([, n]) => ({ x: n.x, z: n.z, reach: 5.6, r: 1.9 })),
        ...SIGILS.map(s => ({ x: s.x, z: s.z, reach: 6.2, r: 2.4 })),
        ...chapter.trials.map(tr => ({ x: tr.x, z: tr.z, reach: 7.5, r: 3.0 })),
        { x: LAKE.x, z: LAKE.z, reach: 7.0, r: LAKE.r },
      ],
      respawnMs: KNOW_RESPAWN_MS,
      respawnChance: KNOW_RESPAWN_CHANCE,
      onReward: (k, it) => {
        const n = GameState.addStardust(1);
        const gy = groundY(it.pos.x, it.pos.z);
        stage.particles.burst(new THREE.Vector3(it.pos.x, gy + 0.85, it.pos.z), 0xFFD45C, 12);
        if (hero) hero.cheer(0.8);
        GameState.recordLearn(k.subject, 1);
        GameState.feedVitality(6, 'knowledge');
        refreshHUD();
        toast(`答对啦！获得 ✨ 星尘结晶 ×1，灵兽口粮到手（共 ${n} 个）`);
      },
    });
    knowledge.items.forEach(it => clickable.push({ obj: it.root, id: it.key, pos: it.pos, projY: it.projY, radius: 1.7 }));

    // ---------- 主角 + 宠物 + 物理控制器 ----------
    hero = buildCritter(GameState.hero_id, {
      hat: GameState.equipped_hat, scale: 0.78, maxSpeed: 6.2,
      onStep: (side) => { if (!ctrl) return; Audio.step(side); stage.particles.puff(new THREE.Vector3(ctrl.pos.x, ctrl.y + 0.06, ctrl.pos.z), 0xFFF3D9, 2); },
    });
    hero.root.position.set(sx, 0, sz); stage.scene.add(hero.root);
    pet = buildSpirit(GameState.active_pet_id, 0.58); pet.root.position.set(sx - 0.9, 1.15, sz + 0.5); stage.scene.add(pet.root);
    ctrl = new CharacterController({ x: sx, z: sz, radius: 0.4, heading: 0 });
    ctrl.obstacles = colliders; ctrl.groundFn = groundY; ctrl.constrain = constrain;
    ctrl.setGoal(sx, sz); ctrl.pos.copy(ctrl.goal); ctrl.clearGoal();
    hero.root.position.set(ctrl.pos.x, 0, ctrl.pos.z);
    pet.root.position.set(ctrl.pos.x + 1.25, 1.28, ctrl.pos.z - 0.45);

    const shTex = softShadowTexture();
    thisShadow = new THREE.Mesh(new THREE.PlaneGeometry(2.0, 2.0), new THREE.MeshBasicMaterial({ map: shTex, transparent: true, depthWrite: false, opacity: 0.8 }));
    thisShadow.rotation.x = -Math.PI / 2; thisShadow.position.y = 0.05; stage.scene.add(thisShadow);

    buildMarker();
    guide = new WalkGuide(stage.scene, { groundY });
    view.follow(ctrl, 0, true);

    buildHUD();
    addEventListener('sbw:feed', onFeed);

    // ---------- 调试 / 自动化钩子 ----------
    window.__szTriggerDungeon = (id, openDialog = true) => {
      if (disposed || collapsed) return null;
      const res = spawnDungeonBeacon(id || null);
      if (res && openDialog) triggerDungeonBeacon();
      return res;
    };
    window.__szTeleport = (x, z) => {
      if (ctrl.clearGoal) ctrl.clearGoal();
      ctrl.pos.set(x, ctrl.pos.y, z); ctrl.vel.set(0, 0); ctrl.y = groundY(x, z);
      view.follow(ctrl, 0, true);
      return { x: ctrl.pos.x, z: ctrl.pos.z };
    };
    canvasClick = (e) => onPointer(e);
    canvasMove = (e) => onHover(e);
    document.getElementById('app').addEventListener('pointerdown', canvasClick);
    document.getElementById('app').addEventListener('pointermove', canvasMove);
    keyDown = (e) => {
      const tag = (e.target && e.target.tagName) || '';
      if (tag === 'INPUT' || tag === 'TEXTAREA') return;
      if (storyEl || (e.code === 'Space' && e.target?.matches?.('button:focus-visible'))) return;
      if (e.code === 'Space') { e.preventDefault(); if (!modalOpen && !collapsed && !storyEl && ctrl && ctrl.jump()) Audio.chime(2); return; }
      if (['KeyW', 'KeyA', 'KeyS', 'KeyD', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].includes(e.code)) { e.preventDefault(); keys.add(e.code); }
    };
    keyUp = (e) => keys.delete(e.code);
    addEventListener('keydown', keyDown);
    addEventListener('keyup', keyUp);
  }

  // ---------- 辅助几何 ----------
  function addRipple(x, z, loop, scaleX = 1.9) {
    const mat = new THREE.MeshBasicMaterial({ color: 0xE8F8FD, transparent: true, opacity: 0.55, depthWrite: false, side: THREE.DoubleSide });
    const m = new THREE.Mesh(new THREE.RingGeometry(0.11, 0.17, 16), mat);
    m.position.set(x, 0.055, z); m.rotation.x = -Math.PI / 2; m.scale.set(scaleX, 1, 1);
    stage.scene.add(m);
    waterRings.push({ mesh: m, phase: Math.random(), speed: 0.8 + Math.random() * 0.6, loop, baseX: scaleX, baseOpacity: 0.55 });
    return m;
  }

  function ribbon(w, y, color, opacity = 1) {
    const pos = [], idx = []; let i = 0;
    for (let z = -RIVER_HALF_LEN; z <= RIVER_HALF_LEN; z += 0.5, i++) {
      const cx = streamX(z);
      pos.push(cx - w / 2, y, z, cx + w / 2, y, z);
      if (z + 0.5 <= RIVER_HALF_LEN) { const a = i * 2; idx.push(a, a + 2, a + 1, a + 1, a + 2, a + 3); }
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setIndex(idx); g.computeVertexNormals();
    const m = new THREE.Mesh(g, new THREE.MeshToonMaterial({ color, transparent: opacity < 1, opacity, side: THREE.DoubleSide }));
    m.receiveShadow = true; stage.scene.add(m);
    return m;
  }

  function buildFall(x, z, yTop, height, width, rotY = 0, seed = 1) {
    const cv = document.createElement('canvas'); cv.width = 64; cv.height = 128;
    const c = cv.getContext('2d');
    const gr = c.createLinearGradient(0, 0, 0, 128);
    gr.addColorStop(0, 'rgba(232,248,253,0.95)'); gr.addColorStop(0.55, 'rgba(150,220,240,0.8)'); gr.addColorStop(1, 'rgba(210,240,252,0)');
    c.fillStyle = gr; c.fillRect(0, 0, 64, 128);
    for (let i = 0; i < 12; i++) { c.fillStyle = `rgba(255,255,255,${0.25 + rand(i + seed) * 0.45})`; const w = 2 + rand(i + seed + 5) * 4; c.fillRect(rand(i + seed + 3) * 60, rand(i + seed + 9) * 110, w, 14 + rand(i + seed + 2) * 18); }
    const tex = new THREE.CanvasTexture(cv); tex.wrapS = tex.wrapT = THREE.RepeatWrapping;
    const m = new THREE.Mesh(new THREE.PlaneGeometry(width, height), new THREE.MeshBasicMaterial({ map: tex, transparent: true, opacity: 0.9, depthWrite: false, side: THREE.DoubleSide }));
    m.position.set(x, yTop - height / 2, z); m.rotation.y = rotY;
    stage.scene.add(m);
    return m;
  }

  function buildIslandMesh(is) {
    const g = new THREE.Group(); g.position.set(is.x, 0, is.z);
    const R = is.r, seg = is.id === 'main' ? 72 : 52;
    art.ground(g, is, seg);
    const cliff = new THREE.Mesh(new THREE.CylinderGeometry(R + 0.1, R * 0.727, 2.6, seg), toonMat(is.cliffColor)); cliff.position.y = -1.72; g.add(cliff);
    const cliff2 = new THREE.Mesh(new THREE.CylinderGeometry(R * 0.727, R * 0.558, 1.6, 40), toonMat(is.cliff2Color)); cliff2.position.y = -3.8; g.add(cliff2);
    const rockBase = new THREE.Mesh(new THREE.CylinderGeometry(R * 0.558, R * 0.169, 5.2, 30), toonMat(is.baseColor)); rockBase.position.y = -7.2; g.add(rockBase);
    const tip = new THREE.Mesh(new THREE.ConeGeometry(R * 0.169, 3.4, 16), toonMat(is.tipColor)); tip.rotation.x = Math.PI; tip.position.y = -11.5; g.add(tip);
    const stones = Math.max(8, Math.round(R * 0.75));
    const seed = is.id === 'main' ? 0 : Math.round(is.x * 0.7 + is.z * 0.3);
    for (let i = 0; i < stones; i++) {
      const a = (i / stones) * Math.PI * 2 + rand(i + 4 + seed) * 0.3;
      const r = R - 0.7 - rand(i + 9 + seed) * 0.85;
      const s = 0.5 + rand(i + 14 + seed) * 0.7;
      const m = new THREE.Mesh(new THREE.SphereGeometry(1, 12, 9), toonMat(i % 2 ? is.cliffColor : 0xA9A0A5));
      m.position.set(Math.cos(a) * r, -0.82 - rand(i + 21 + seed) * 0.65, Math.sin(a) * r);
      m.scale.set(s * 1.4, s * 0.8, s); g.add(m);
    }
    return g;
  }

  function buildPeaks() {
    const g = new THREE.Group();
    for (let i = 0; i < 12; i++) {
      const a = (i / 12) * Math.PI * 2 + 0.3 + rand(i + 2) * 0.18;
      const R = 220 + rand(i + 3) * 45, h = 40 + rand(i + 11) * 30, rr = 17 + rand(i + 7) * 9;
      const m = new THREE.Mesh(new THREE.ConeGeometry(rr, h, 7), toon(i % 2 ? 0xB9C3DA : 0xA9B4CE));
      m.position.set(Math.cos(a) * R, h / 2 - 24, Math.sin(a) * R); g.add(m);
      const cap = new THREE.Mesh(new THREE.ConeGeometry(rr * 0.46, h * 0.32, 7), toon(0xF2F7FF));
      cap.position.set(m.position.x, -24 + h - h * 0.16 + 0.06, m.position.z); g.add(cap);
    }
    stage.scene.add(g);
  }

  function buildBridge() {
    const P = bridgePalette || { a: 0xD7A05C, b: 0xCE9550, rail: 0x9C6B3B, post: 0x8F5F33 };
    const g = new THREE.Group();
    g.position.set(streamX(BRIDGE.z), 0, BRIDGE.z);
    for (let i = -2; i <= 2; i++) box(g, i % 2 ? P.a : P.b, [1.02, 0.16, 1.7], [i * 1.0, 0.16, 0]);
    [-0.86, 0.86].forEach(z => {
      box(g, P.rail, [5.4, 0.12, 0.14], [0, 0.36, z]);
      [-2.5, -1.25, 0, 1.25, 2.5].forEach(x => box(g, P.post, [0.14, 0.86, 0.14], [x, 0.62, z]));
    });
    g.userData.isBridge = true;
    return g;
  }
  function strut(parent, color, x1, y1, z1, x2, y2, z2, r = 0.032) {
    const a = new THREE.Vector3(x1, y1, z1), b = new THREE.Vector3(x2, y2, z2);
    const len = a.distanceTo(b);
    const m = new THREE.Mesh(new THREE.CylinderGeometry(r, r, len, 6), toon(color));
    m.position.copy(a).add(b).multiplyScalar(0.5);
    m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), b.clone().sub(a).normalize());
    parent.add(m); return m;
  }
  function buildSpan(s) {
    const g = new THREE.Group(); g.position.set(s.ax, 0, s.az); g.rotation.y = Math.atan2(s.ux, s.uz);
    const L = s.len, Wd = s.half * 2 + 0.26;
    const planks = Math.max(6, Math.round(L / 0.44));
    for (let i = 0; i < planks; i++) {
      const u = (i + 0.5) / planks, z = u * L, deck = s.baseY + s.archY * Math.sin(Math.PI * u);
      box(g, i % 2 ? s.deckA : s.deckB, [Wd, 0.11, 0.39], [0, deck - 0.055, z]);
    }
    const postU = [0.03, 0.26, 0.5, 0.74, 0.97];
    [-1, 1].forEach(side => {
      const lat = side * (s.half + 0.05); let prev = null;
      postU.forEach(u => {
        const z = u * L, deck = s.baseY + s.archY * Math.sin(Math.PI * u);
        cylinder(g, s.post, 0.065, 0.085, 0.8, [lat, deck + 0.34, z], 8);
        const top = [lat, deck + 0.74, z];
        if (prev) strut(g, s.rope, prev[0], prev[1], prev[2], top[0], top[1], top[2], 0.032);
        prev = top;
        strut(g, s.rope, lat * 0.9, deck - 0.02, z, lat, deck + 0.74, z, 0.024);
      });
    });
    [[-0.42, 0], [L + 0.42, 0]].forEach(([z, yy]) => box(g, s.post, [Wd + 0.2, 0.1, 0.42], [0, s.baseY - 0.05 + yy, z]));
    return g;
  }

  function buildPond() {
    const g = new THREE.Group(); g.position.set(LAKE.x, 0, LAKE.z);
    const waterCol = lakeStyle === 'tidepool' ? 0x6FD4E8 : 0x6FCBE4;
    const water = new THREE.Mesh(new THREE.CircleGeometry(LAKE.r, 40), new THREE.MeshToonMaterial({ color: waterCol, transparent: true, opacity: 0.92 }));
    water.rotation.x = -Math.PI / 2; water.position.y = 0.04; g.add(water);
    for (let i = 0; i < 18; i++) {
      const a = (i / 18) * Math.PI * 2, r = LAKE.r + 0.28 + rand(i + 1) * 0.35;
      const st = new THREE.Mesh(new THREE.SphereGeometry(1, 10, 8), toon(i % 2 ? 0xBFC3BC : 0xCFD2CB));
      st.position.set(Math.cos(a) * r, 0.12, Math.sin(a) * r); st.scale.set(0.42 + rand(i + 5) * 0.22, 0.26 + rand(i + 9) * 0.12, 0.42); g.add(st);
    }
    if (lakeStyle === 'tidepool') {
      // 海葵潮池：珊瑚丛 + 小海星 + 海葵
      [[-2.3, 1.4, 0xF28FA0, 1.0], [1.7, -2.1, 0xF2B26A, 0.85], [2.4, 1.9, 0xC9A0E8, 0.8]].forEach(([x, z, c, s], i) => {
        cylinder(g, c, 0.1, 0.16, 0.9 * s, [x, 0.4 * s, z], 8);
        ball(g, c, [0.26 * s, 0.22 * s, 0.26 * s], [x, 0.85 * s, z]);
        ball(g, 0xFFF1D6, [0.09, 0.09, 0.09], [x + 0.2, 0.72 * s, z + 0.12], false);
        if (i === 0) ball(g, 0x8FD8C8, [0.22, 0.18, 0.22], [x + 0.5, 0.5, z - 0.3]);
      });
      [[-0.6, -2.6, 5], [0.9, 2.2, 5]].forEach(([x, z], i) => {
        const sf = new THREE.Group(); sf.position.set(x, 0.12, z);
        for (let k = 0; k < 5; k++) { const a = k * Math.PI * 2 / 5; const arm = ball(sf, i ? 0xF7B6A0 : 0xFFD98A, [0.13, 0.1, 0.32], [Math.sin(a) * 0.24, 0, Math.cos(a) * 0.24]); arm.rotation.y = a; }
        ball(sf, i ? 0xF7B6A0 : 0xFFD98A, [0.22, 0.16, 0.22], [0, 0.04, 0]);
        g.add(sf);
      });
    } else {
      // 荷叶 + 荷花
      [[-2.4, 1.6, 0.9], [1.8, -2.2, 0.8], [2.6, 2.0, 0.7], [-1.2, -3.0, 0.85], [0.6, 0.4, 0.65]].forEach(([x, z, s], i) => {
        const pad = new THREE.Mesh(new THREE.CircleGeometry(s, 20), new THREE.MeshToonMaterial({ color: i % 2 ? 0x5FAE6E : 0x74BE7C }));
        pad.rotation.x = -Math.PI / 2; pad.position.set(x, 0.065, z); g.add(pad);
        if (i < 2) {
          ball(g, i ? 0xFFC2D6 : 0xFFE1EC, [0.24, 0.2, 0.24], [x, 0.25, z]);
          ball(g, 0xFFE27A, [0.08, 0.08, 0.08], [x, 0.4, z], false);
        }
      });
    }
    stage.scene.add(g);
    addRipple(LAKE.x - 1.5, LAKE.z + 1.0, true, 1.3);
    addRipple(LAKE.x + 2.0, LAKE.z - 1.6, true, 1.1);
  }

  function cuteHouse(parent, h) {
    const g = new THREE.Group(); g.position.set(h.x, 0, h.z); g.rotation.y = h.rot || 0;
    box(g, h.wall, [2.6, 2.0, 2.2], [0, 1.0, 0]);
    const r = new THREE.Mesh(new THREE.ConeGeometry(2.05, 1.4, 4), toon(h.roof));
    art.shingles(h, 2.05, 1.92, 1.4, 4, Math.PI / 4);
    r.position.y = 2.62; r.rotation.y = Math.PI / 4; r.castShadow = true; g.add(r);
    box(g, 0x8C5E3C, [0.7, 1.1, 0.12], [0, 0.56, 1.12]);
    box(g, 0x9ED8F2, [0.6, 0.6, 0.1], [-0.75, 1.25, 1.12]);
    box(g, 0x9ED8F2, [0.6, 0.6, 0.1], [0.75, 1.25, 1.12]);
    cylinder(g, 0xC9B79C, 0.16, 0.2, 1.0, [0.7, 3.0, -0.4], 8);
    parent.add(g);
    colliders.push({ x: h.x, z: h.z, r: 1.9 });
    return g;
  }

  // 岛面景物：确定性撒点；避开印记 / 星门 / 小伙伴 / 橡果 / 桥头 / 荷塘 / 溪流
  function buildScenery() {
    const out = {};
    const group = new THREE.Group(); stage.scene.add(group);
    ISLANDS.forEach(is => {
      const th = SCENERY[is.id] || SCENERY.main;
      const avoid = [];
      for (const s of SIGILS) if (s.island === is.id) avoid.push([s.x, s.z, 3.6]);
      for (const tr of chapter.trials) if (tr.island === is.id) avoid.push([tr.x, tr.z, 3.8]);
      for (const [, n] of Object.entries(NPCS)) { const ni = islandAt(n.x, n.z, false); if (ni && ni.id === is.id) avoid.push([n.x, n.z, 3.0]); }
      for (const a of ACORNS) { const ai = islandAt(a.x, a.z, false); if (ai && ai.id === is.id) avoid.push([a.x, a.z, 1.6]); }
      for (const sp of SPANS) for (const [x, z] of [[sp.ax, sp.az], [sp.bx, sp.bz]]) { const si = islandAt(x, z, false); if (si && si.id === is.id) avoid.push([x, z, 4.0]); }
      for (const h of HOUSES) if (h.island === is.id) avoid.push([h.x, h.z, 4.4]);
      if (is.id === 'main') avoid.push([LAKE.x, LAKE.z, LAKE.r + 2.0]);
      if (is.id === 'main') avoid.push([SPAWN.x, SPAWN.z, 2.2]);
      const inWater = (x, z) => (is.id === 'main' && Math.abs(x - streamX(z)) < RIVER_BLOCK + 2.6)
        || (is.id === 'main' && Math.hypot(x - LAKE.x, z - LAKE.z) < LAKE.r + 1.4);
      const clearOf = (x, z, gap) => !avoid.some(([ax, az, ar]) => Math.hypot(x - ax, z - az) < ar + gap);
      const islandR = (x, z) => Math.hypot(x - is.x, z - is.z);
      const trees = [], pts = [];
      const seedBase = is.x * 0.013 + is.z * 0.021 + 10;
      // 小屋
      HOUSES.forEach((h, hi) => { if (h.island === is.id) { cuteHouse(group, h); avoid.push([h.x, h.z, 2.2]); } });
      // 树
      let placed = 0, guard = 0;
      while (placed < th.nT && guard++ < 900) {
        const s = seedBase + guard * 1.37;
        const a = rand(s) * Math.PI * 2, rr = 12 + Math.sqrt(rand(s + 3)) * (is.edge - 17);
        const x = +(is.x + Math.cos(a) * rr).toFixed(1), z = +(is.z + Math.sin(a) * rr).toFixed(1);
        if (inWater(x, z) || !clearOf(x, z, 1.6)) continue;
        if (trees.some(t => Math.hypot(t.x - x, t.z - z) < 4.2)) continue;
        let pick = th.trees[placed % th.trees.length];
        let kind = pick[1], color = pick[0];
        let sc = 0.85 + rand(s + 9) * 0.4;
        if (placed % 7 === 5 && th.trees.length > 1) { pick = th.trees[(placed + 1) % th.trees.length]; kind = pick[1]; color = pick[0]; }
        if (is.id === 'north' && placed < th.pine) { kind = 'pine'; color = 0x7FAEA6; }
        art.tree(x, z, { kind, color, scale: sc, trunk: is.id === 'north' ? 0x8A7A6C : 0x9C6F47 });
        trees.push({ x, z, s: sc, kind, island: is.id });
        colliders.push({ x, z, r: 0.55 * sc });
        pts.push([x, z, 1.2]); placed++;
      }
      // 灌木 + 石头
      let nB = 0; guard = 0;
      while (nB < th.nB && guard++ < 500) {
        const s = seedBase + 100 + guard * 2.11;
        const a = rand(s) * Math.PI * 2, rr = 8 + Math.sqrt(rand(s + 5)) * (is.edge - 13);
        const x = +(is.x + Math.cos(a) * rr).toFixed(1), z = +(is.z + Math.sin(a) * rr).toFixed(1);
        if (inWater(x, z) || !clearOf(x, z, 1.0) || islandR(x, z) > is.edge - 5) continue;
        art.bush(x, z, { color: th.bush, scale: 0.7 + rand(s + 2) * 0.5, flower: th.flowers[nB % th.flowers.length], rot: rand(s + 4) * 6 });
        pts.push([x, z, 0.9]); nB++;
      }
      let nR = 0; guard = 0;
      while (nR < th.nR && guard++ < 500) {
        const s = seedBase + 200 + guard * 1.91;
        const a = rand(s) * Math.PI * 2, rr = 10 + Math.sqrt(rand(s + 5)) * (is.edge - 14);
        const x = +(is.x + Math.cos(a) * rr).toFixed(1), z = +(is.z + Math.sin(a) * rr).toFixed(1);
        if (inWater(x, z) || !clearOf(x, z, 1.2) || islandR(x, z) > is.edge - 5) continue;
        const sc = 0.8 + rand(s + 3) * 0.9;
        art.rock(x, z, { color: is.id === 'north' ? 0xC9D3DE : is.id === 'east' ? 0xC9A98C : 0xBFB6AC, scale: sc, rot: rand(s + 6) * 6 });
        if (sc > 1.05) colliders.push({ x, z, r: 0.6 * sc });
        pts.push([x, z, 0.8]); nR++;
      }
      // 花（随风摇）
      let nF = 0; guard = 0;
      while (nF < th.nF && guard++ < 800) {
        const s = seedBase + 300 + guard * 1.77;
        const a = rand(s) * Math.PI * 2, rr = 3 + Math.sqrt(rand(s + 5)) * (is.edge - 7);
        const x = +(is.x + Math.cos(a) * rr).toFixed(1), z = +(is.z + Math.sin(a) * rr).toFixed(1);
        if (inWater(x, z) || art.onRoad(x,z)) continue;
        const col = th.flowers[nF % th.flowers.length];
        const f = flower(group, x, z, col, 0.8 + rand(s + 3) * 0.55);
        swayFlowers.push({ obj: f, phase: rand(s + 8) * 6.28, amp: 0.16 + rand(s + 4) * 0.14, speed: 1.4 + rand(s + 6) * 0.9 });
        nF++;
      }
      out[is.id] = { trees, pts: [...avoid, ...pts], avoid: [...avoid, ...pts] };
    });
    return out;
  }

  // ========================================================================
  // 四时印记（11 枚）
  // ========================================================================
  function sigilOrnament(body, s) {
    const col = s.color;
    switch (s.kind) {
      case 'bell': {
        cylinder(body, 0x8C5E3C, 0.09, 0.11, 1.05, [-0.62, 0.72, 0], 8);
        cylinder(body, 0x8C5E3C, 0.09, 0.11, 1.05, [0.62, 0.72, 0], 8);
        box(body, 0x9C6B3B, [1.56, 0.12, 0.16], [0, 1.26, 0]);
        ball(body, col, [0.34, 0.36, 0.34], [0, 1.0, 0]);
        ball(body, 0xFFE9A6, [0.09, 0.09, 0.09], [0, 0.62, 0], false);
        box(body, 0xF28FA0, [0.1, 0.3, 0.05], [0, 0.5, 0]);
        break;
      }
      case 'bridge': {
        for (let i = 0; i < 3; i++) box(body, i % 2 ? 0xD7A05C : 0xCE9550, [1.3, 0.12, 0.36], [0, 0.3 + i * 0.16, -0.32 + i * 0.32]);
        cylinder(body, 0x8F5F33, 0.08, 0.1, 0.8, [-0.74, 0.55, 0.28], 8);
        cylinder(body, 0x8F5F33, 0.08, 0.1, 0.8, [0.74, 0.55, 0.28], 8);
        ball(body, col, [0.2, 0.2, 0.2], [0, 0.95, 0.1], false);
        break;
      }
      case 'kite': {
        cylinder(body, 0x9C6F47, 0.045, 0.06, 2.2, [0, 1.3, 0], 6);
        const k = new THREE.Mesh(new THREE.OctahedronGeometry(0.46, 0), toon(col));
        k.scale.set(1, 1.25, 0.38); k.position.set(0.42, 2.42, 0.05); body.add(k);
        for (let i = 0; i < 3; i++) ball(body, [0xFFE07A, 0xF28FA0, 0x9FD8FF][i], [0.09, 0.09, 0.09], [0.2 - i * 0.14, 1.95 - i * 0.24, 0.05], false);
        break;
      }
      case 'clock': {
        cylinder(body, 0x8C5E3C, 0.12, 0.16, 0.7, [0, 0.55, 0], 8);
        const face = new THREE.Mesh(new THREE.CylinderGeometry(0.72, 0.72, 0.16, 28), toon(0xFFF8E6));
        face.rotation.x = Math.PI / 2; face.position.set(0, 1.85, 0); face.castShadow = true; body.add(face);
        const rim = new THREE.Mesh(new THREE.TorusGeometry(0.74, 0.075, 10, 32), toon(col)); rim.position.set(0, 1.85, 0); body.add(rim);
        box(body, 0x4A3A2C, [0.07, 0.46, 0.05], [0, 2.04, 0.12]);
        const mh = box(body, 0x4A3A2C, [0.34, 0.07, 0.05], [0.15, 1.9, 0.12]); mh.rotation.z = 0.25;
        ball(body, 0xFFC83D, [0.07, 0.07, 0.07], [0, 1.85, 0.16], false);
        break;
      }
      case 'song': {
        [[-0.42, 2.0, 0xF28FA0], [0.0, 2.42, 0xFFE07A], [0.44, 2.08, 0x9FD8FF]].forEach(([x, y, c], i) => {
          cylinder(body, c, 0.035, 0.035, 0.7, [x, y + 0.25, 0], 6);
          ball(body, c, [0.16, 0.13, 0.12], [x - 0.1, y - 0.08, 0]);
          box(body, c, [0.22, 0.07, 0.05], [x + 0.11, y + 0.58, 0]);
        });
        ball(body, 0xFFFFFF, [0.85, 0.3, 0.55], [0, 0.42, 0], false);
        break;
      }
      case 'harvest': {
        cylinder(body, 0xC88A4A, 0.62, 0.44, 0.62, [0, 0.6, 0], 14);
        cylinder(body, 0xA96F38, 0.66, 0.66, 0.1, [0, 0.92, 0], 14);
        ball(body, col, [0.26, 0.26, 0.26], [-0.26, 1.05, 0.05]);
        ball(body, 0xF6C05A, [0.26, 0.26, 0.26], [0.2, 1.1, -0.08]);
        ball(body, 0xF0A64A, [0.24, 0.24, 0.24], [0.05, 1.28, 0.14]);
        break;
      }
      case 'postbox': {
        cylinder(body, 0x8A5B3A, 0.1, 0.14, 1.25, [0, 0.82, 0], 8);
        box(body, col, [0.86, 0.58, 0.56], [0, 1.72, 0]);
        const cap = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 0.86, 14, 1, false, 0, Math.PI), toon(col));
        cap.rotation.z = Math.PI / 2; cap.position.set(0, 2.01, 0); body.add(cap);
        box(body, 0x4A2E20, [0.5, 0.06, 0.06], [0, 1.78, 0.29]);
        box(body, 0xFFE07A, [0.08, 0.26, 0.08], [0.5, 1.86, 0.1]);
        break;
      }
      case 'gate': {
        cylinder(body, 0xC8B8A0, 0.22, 0.28, 2.0, [-0.78, 1.2, 0], 12);
        cylinder(body, 0xC8B8A0, 0.22, 0.28, 2.0, [0.78, 1.2, 0], 12);
        box(body, 0xD8C8AE, [2.1, 0.34, 0.46], [0, 2.32, 0]);
        const rune = new THREE.Mesh(new THREE.OctahedronGeometry(0.3, 0), new THREE.MeshBasicMaterial({ color: col }));
        rune.position.set(0, 1.62, 0.25); body.add(rune);
        box(body, 0x9C8C74, [0.7, 0.1, 0.2], [0, 0.56, 0]);
        break;
      }
      case 'ruler': {
        box(body, 0xF2F6FA, [0.56, 2.0, 0.14], [0, 1.36, 0]);
        for (let i = 0; i < 6; i++) box(body, 0x5F7A96, [i % 2 ? 0.24 : 0.34, 0.045, 0.05], [-0.06 + (i % 2 ? 0.05 : 0), 0.62 + i * 0.3, 0.1]);
        cylinder(body, 0x8C9AA8, 0.3, 0.36, 0.2, [0, 0.3, 0], 12);
        ball(body, col, [0.16, 0.16, 0.16], [0, 2.5, 0], false);
        break;
      }
      case 'tree': {
        cylinder(body, 0xC89B6A, 0.44, 0.52, 0.32, [0, 0.36, 0], 16);
        const ring = new THREE.Mesh(new THREE.TorusGeometry(0.3, 0.03, 6, 22), toon(0xA9764A)); ring.rotation.x = Math.PI / 2; ring.position.y = 0.53; body.add(ring);
        cylinder(body, 0x8C6239, 0.07, 0.1, 0.7, [0.62, 0.85, 0.06], 8);
        ball(body, col, [0.44, 0.4, 0.44], [0.62, 1.4, 0.06]);
        ball(body, 0xB6E39E, [0.28, 0.26, 0.28], [0.44, 1.18, 0.2], false);
        ball(body, 0xF28FA0, [0.08, 0.08, 0.08], [-0.2, 0.68, 0.32], false);
        break;
      }
      case 'ferry': {
        // 镜面渡口：小码头 + 扬帆小船
        for (let i = 0; i < 3; i++) box(body, i % 2 ? 0xD7A05C : 0xCE9550, [1.5, 0.12, 0.34], [0, 0.28 + i * 0.14, -0.28 + i * 0.28]);
        cylinder(body, 0x8C5E3C, 0.08, 0.1, 0.86, [-0.72, 0.62, 0.25], 8);
        cylinder(body, 0x8C5E3C, 0.08, 0.1, 0.86, [0.72, 0.62, 0.25], 8);
        ball(body, 0xF2F8FA, [0.62, 0.17, 0.28], [0, 0.78, 0]);
        cylinder(body, 0x9C6B3B, 0.04, 0.05, 0.95, [0, 1.24, 0], 6);
        const sail = new THREE.Mesh(new THREE.ConeGeometry(0.36, 0.62, 3), toon(col)); sail.position.set(0.24, 1.38, 0); body.add(sail);
        ball(body, 0xFFE9A6, [0.08, 0.08, 0.08], [0, 1.78, 0], false);
        break;
      }
      case 'garden': {
        // 珊瑚句花园：三株珊瑚 + 词语卡
        [[-0.42, 0xF28FA0, 1.2], [0.08, 0xF2B26A, 1.7], [0.52, 0xC9A0E8, 1.05]].forEach(([x, c, h], i) => {
          cylinder(body, c, 0.09, 0.14, h, [x, 0.42 + h / 2, 0], 8);
          ball(body, c, [0.23, 0.21, 0.23], [x, 0.48 + h, 0]);
          if (i === 1) {
            box(body, 0xFFF8E6, [0.62, 0.36, 0.08], [0.98, 1.18, 0.1]);
            box(body, 0x69C4B4, [0.42, 0.06, 0.03], [0.98, 1.22, 0.16]);
            box(body, 0x69C4B4, [0.3, 0.06, 0.03], [0.98, 1.1, 0.16]);
          }
        });
        cylinder(body, 0x9FD8C8, 0.42, 0.54, 0.18, [0, 0.22, 0], 16);
        ball(body, 0xFFF1D6, [0.1, 0.1, 0.1], [-0.7, 0.45, 0.3], false);
        break;
      }
      case 'lamp': {
        // 珍珠路灯：细高灯柱 + 灯罩 + 珍珠
        cylinder(body, 0x8FA6B8, 0.16, 0.22, 0.3, [0, 0.3, 0], 12);
        cylinder(body, 0x6E8F9E, 0.07, 0.1, 2.4, [0, 1.5, 0], 8);
        const cap = new THREE.Mesh(new THREE.ConeGeometry(0.46, 0.36, 12), toon(col)); cap.position.set(0, 3.02, 0); body.add(cap);
        ball(body, 0xFFF6D6, [0.32, 0.36, 0.32], [0, 2.68, 0]);
        ball(body, 0xFFE9A6, [0.14, 0.14, 0.14], [0, 2.36, 0], false);
        box(body, 0x8FA6B8, [0.86, 0.08, 0.08], [0.52, 2.8, 0]);
        break;
      }
      case 'chart': {
        // 潮汐图表：木架上的条形统计图
        cylinder(body, 0x8C6B4A, 0.09, 0.12, 0.9, [-0.72, 0.55, 0], 8);
        cylinder(body, 0x8C6B4A, 0.09, 0.12, 0.9, [0.72, 0.55, 0], 8);
        box(body, 0xFFF8E6, [1.72, 1.32, 0.16], [0, 1.56, 0]);
        [0.34, 0.62, 0.88, 0.52].forEach((h, i) => box(body, col, [0.24, h, 0.08], [-0.54 + i * 0.36, 0.96 + h / 2, 0.12]));
        box(body, 0x4A6B7A, [1.5, 0.07, 0.06], [0, 0.92, 0.13]);
        ball(body, 0xFFE9A6, [0.1, 0.1, 0.1], [0, 2.38, 0], false);
        break;
      }
      case 'palette': {
        // 彩虹调色盘：画架 + 调色盘 + 彩虹画板
        cylinder(body, 0x9C6F47, 0.07, 0.1, 1.5, [0, 0.86, 0], 6);
        ball(body, 0xFFF8E6, [0.74, 0.17, 0.56], [0, 1.76, 0]);
        [[-0.44, 0xF26D6D], [-0.14, 0xF7C948], [0.18, 0x6FC98F], [0.46, 0x6FA8E8], [0.04, 0xE08AD8]].forEach(([x, c], i) =>
          ball(body, c, [0.13, 0.08, 0.13], [x, 1.9 + (i % 2) * 0.02, 0.06 + (i % 2 ? 0.14 : -0.02)], false));
        box(body, 0xFFFFFF, [0.72, 0.52, 0.07], [0, 1.22, 0.2]);
        [0xF26D6D, 0xF7C948, 0x6FC98F, 0x6FA8E8].forEach((c, i) => box(body, c, [0.72, 0.06, 0.03], [0, 1.02 + i * 0.09, 0.25]));
        break;
      }
      case 'map': {
        // 折纸海图：支架上的折纸地图 + 方向标
        cylinder(body, 0x8C5E3C, 0.1, 0.14, 0.6, [0, 0.48, 0], 8);
        const m = new THREE.Mesh(new THREE.PlaneGeometry(1.5, 1.0), new THREE.MeshToonMaterial({ color: 0xFFF6DF, side: THREE.DoubleSide }));
        m.position.set(0, 1.5, 0); m.rotation.x = -0.5; body.add(m);
        const n = box(body, col, [0.4, 0.4, 0.06], [-0.42, 1.6, 0.14]); n.rotation.set(-0.5, 0, 0.3);
        ball(body, 0xF28FA0, [0.1, 0.1, 0.1], [0.36, 1.52, 0.18], false);
        ball(body, 0x6FA8E8, [0.08, 0.08, 0.08], [0.1, 1.4, 0.3], false);
        box(body, 0xE0784A, [0.62, 0.06, 0.06], [0, 1.02, 0.18]);
        break;
      }
      case 'guard': {
        // 沙滩小卫士：旗杆 + 安全旗 + 救生圈
        cylinder(body, 0xC9B79C, 0.07, 0.1, 2.3, [0, 1.45, 0], 8);
        const flag = box(body, col, [0.9, 0.58, 0.07], [0.5, 2.1, 0]); flag.rotation.z = -0.06;
        box(body, 0xFFF8E6, [0.3, 0.08, 0.03], [0.5, 2.1, 0.05]);
        box(body, 0xFFF8E6, [0.08, 0.3, 0.03], [0.5, 2.1, 0.05]);
        const ring = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.09, 8, 22), toon(0xF26D6D)); ring.position.set(-0.46, 0.7, 0.1); body.add(ring);
        ball(body, 0xFFFFFF, [0.09, 0.09, 0.09], [-0.46, 1.02, 0.1], false);
        break;
      }
      case 'wish': {
        // 海星心愿：底座上的大海星 + 许愿星
        cylinder(body, 0xBFD8E0, 0.42, 0.54, 0.24, [0, 0.28, 0], 16);
        const sf = new THREE.Group(); sf.position.set(0, 1.02, 0);
        for (let i = 0; i < 5; i++) { const a = i * Math.PI * 2 / 5; const arm = ball(sf, col, [0.17, 0.16, 0.42], [Math.sin(a) * 0.32, 0, Math.cos(a) * 0.32]); arm.rotation.y = a; }
        ball(sf, col, [0.3, 0.22, 0.3], [0, 0.06, 0]);
        sf.rotation.x = -0.35; sf.rotation.z = 0.2; body.add(sf);
        ball(body, 0xFFE9A6, [0.11, 0.11, 0.11], [0, 1.7, 0], false);
        ball(body, 0xFFF2B8, [0.07, 0.07, 0.07], [0.34, 1.92, 0.1], false);
        break;
      }
      case 'spring':
      default: {
        ball(body, 0xFFFFFF, [0.86, 0.34, 0.86], [0, 0.3, 0]);
        ball(body, 0x9BE08A, [0.2, 0.3, 0.2], [0, 0.75, 0]);
        ball(body, 0x7CCB78, [0.28, 0.12, 0.16], [0.2, 0.82, 0]);
        ball(body, 0x7CCB78, [0.28, 0.12, 0.16], [-0.2, 0.8, 0]);
        ball(body, 0xFFE07A, [0.09, 0.09, 0.09], [0.34, 0.4, 0.3], false);
        break;
      }
    }
  }

  function makeSigilLabel(rec, lit) {
    const s = rec.spec;
    const lbl = textSprite(rec.group, lit ? `✓ ${s.title}` : s.title, {
      size: 34, pad: 12, scale: 0.46,
      bg: lit ? 'rgba(255,250,224,0.96)' : 'rgba(255,253,246,0.95)', border: lit ? '#E8B93C' : '#8CB89A', borderW: 6, color: lit ? '#5A4420' : '#3F5A4B',
    });
    lbl.position.set(0, 4.0, 0.15);
    rec.label = lbl;
  }
  // 透明拾取球：给造型较小的点击目标（印记 / 橡果）一个更宽容的点击范围（不渲染、只参与射线拾取）
  const hitProxyMat = new THREE.MeshBasicMaterial({ transparent: true, opacity: 0, depthWrite: false, colorWrite: false });
  function addHitProxy(group, r, y) {
    const m = new THREE.Mesh(new THREE.SphereGeometry(r, 12, 10), hitProxyMat);
    m.position.y = y; group.add(m);
    return m;
  }
  function buildSigil(s) {
    const lit = !!flags()[s.flag];
    const g = new THREE.Group(); g.position.set(s.x, 0, s.z);
    const base = new THREE.Mesh(new THREE.CylinderGeometry(0.95, 1.15, 0.2, 24), toon(0xEBDFC8));
    base.position.y = 0.1; base.receiveShadow = true; g.add(base);
    const body = new THREE.Group(); g.add(body);
    sigilOrnament(body, s);
    addHitProxy(g, 1.2, 1.05);
    const ringMat = new THREE.MeshBasicMaterial({ color: lit ? 0xFFE066 : s.color, transparent: true, opacity: lit ? 0.56 : 0.34, depthWrite: false, side: THREE.DoubleSide });
    const ring = new THREE.Mesh(new THREE.RingGeometry(1.25, 1.62, 30), ringMat); ring.rotation.x = -Math.PI / 2; ring.position.y = 0.06; g.add(ring);
    const halo = new THREE.Mesh(new THREE.CircleGeometry(0.95, 24), new THREE.MeshBasicMaterial({ color: lit ? 0xFFE066 : s.color, transparent: true, opacity: lit ? 0.22 : 0.1, depthWrite: false, side: THREE.DoubleSide }));
    halo.rotation.x = -Math.PI / 2; halo.position.y = 0.05; g.add(halo);
    stage.scene.add(g);
    colliders.push({ x: s.x, z: s.z, r: 1.05 });
    register(g, `sigil_${s.flag}`, { x: s.x, z: s.z }, 2.6);
    clickable[clickable.length - 1].projY = 1.15;
    const rec = { spec: s, group: g, body, ring, halo, label: null, lit };
    makeSigilLabel(rec, lit);
    sigils.push(rec);
    return rec;
  }
  function markSigilLit(rec) {
    rec.lit = true;
    rec.ring.material.color.setHex(0xFFE066); rec.ring.material.opacity = 0.56;
    rec.halo.material.color.setHex(0xFFE066); rec.halo.material.opacity = 0.22;
    if (rec.label) {
      rec.group.remove(rec.label);
      if (rec.label.material) { if (rec.label.material.map) rec.label.material.map.dispose(); rec.label.material.dispose(); }
      rec.label = null;
    }
    makeSigilLabel(rec, true);
  }

  // ========================================================================
  // 试炼星门（11 座）
  // ========================================================================
  function buildTrials() {
    chapter.trials.forEach(t => {
      const dom = DOMAIN_MAP[t.domain] || DOMAINS[0];
      const col = new THREE.Color(dom.color).getHex();
      const lit = !!flags()[t.flag];
      const g = new THREE.Group(); g.position.set(t.x, 0, t.z);
      const base = new THREE.Mesh(new THREE.CylinderGeometry(1.95, 2.2, 0.32, 30), toon(0xEBDFC8)); base.position.y = 0.16; base.castShadow = true; base.receiveShadow = true; g.add(base);
      const baseTop = new THREE.Mesh(new THREE.CylinderGeometry(1.58, 1.72, 0.12, 28), toon(0xF8F1E0)); baseTop.position.y = 0.35; baseTop.receiveShadow = true; g.add(baseTop);
      [-1.18, 1.18].forEach(sx => {
        cylinder(g, 0xD8CBB3, 0.24, 0.34, 2.9, [sx, 1.8, 0], 12);
        cylinder(g, 0xC7B99E, 0.32, 0.36, 0.24, [sx, 0.52, 0], 12);
        cylinder(g, 0xC7B99E, 0.3, 0.32, 0.22, [sx, 3.22, 0], 12);
        const gem = new THREE.Mesh(new THREE.OctahedronGeometry(0.24, 0), new THREE.MeshBasicMaterial({ color: lit ? 0xFFE066 : col }));
        gem.position.set(sx, 3.62, 0); g.add(gem);
        if (lit) ball(g, 0xFFF0A8, [0.09, 0.09, 0.09], [sx, 3.62, 0], false);
      });
      const ringGroup = new THREE.Group(); ringGroup.position.set(0, 2.34, 0); g.add(ringGroup);
      ringGroup.add(new THREE.Mesh(new THREE.TorusGeometry(1.28, 0.15, 12, 44), new THREE.MeshBasicMaterial({ color: lit ? 0xFFD45C : col })));
      [0, 1, 2, 3].forEach(k => {
        const a = k * Math.PI / 2;
        ball(ringGroup, lit ? 0xFFF3B0 : new THREE.Color(col).lerp(new THREE.Color(0xFFFFFF), 0.35).getHex(), [0.1, 0.1, 0.1], [Math.cos(a) * 1.28, Math.sin(a) * 1.28, 0.02], false);
      });
      const halo = new THREE.Mesh(new THREE.CircleGeometry(1.12, 36), new THREE.MeshBasicMaterial({ color: lit ? 0xFFE894 : col, transparent: true, opacity: lit ? 0.34 : 0.2, depthWrite: false, side: THREE.DoubleSide }));
      halo.position.set(0, 2.34, -0.02); g.add(halo);
      const star = new THREE.Mesh(new THREE.OctahedronGeometry(0.3, 0), new THREE.MeshBasicMaterial({ color: lit ? 0xFFE066 : 0xEFF6FF }));
      star.position.set(0, 4.28, 0); g.add(star);
      const glowRing = new THREE.Mesh(new THREE.RingGeometry(1.3, 1.72, 32), new THREE.MeshBasicMaterial({ color: lit ? 0xFFE08A : col, transparent: true, opacity: lit ? 0.5 : 0.34, depthWrite: false, side: THREE.DoubleSide }));
      glowRing.rotation.x = -Math.PI / 2; glowRing.position.y = 0.42; g.add(glowRing);
      const lbl = textSprite(g, lit ? `${t.name} · 已点亮` : t.name, { size: 34, pad: 12, scale: 0.46, bg: 'rgba(255,253,246,0.95)', border: dom.color, borderW: 6, color: '#3F5A4B' });
      lbl.position.set(0, 4.95, 0.15);
      stage.scene.add(g);
      colliders.push({ x: t.x, z: t.z, r: 1.15 });
      register(g, t.id, { x: t.x, z: t.z }, 2.9);
      clickable[clickable.length - 1].projY = 2.34;
      trialGates.push({ spec: t, ringGroup, star, halo, glowRing, lit });
    });
  }

  // ========================================================================
  // 小伙伴 / 橡果
  // ========================================================================
  function buildNpcs() {
    Object.entries(NPCS).forEach(([kind, pos]) => {
      const c = buildCritter(kind, { scale: kind === 'boss' ? 0.82 : 0.9 });
      c.root.position.set(pos.x, 0, pos.z); stage.scene.add(c.root);
      c.root.rotation.y = kind === 'boss' ? -0.3 : kind === 'deer' ? 0.3 : 0.35;
      npcs[kind] = c;
      colliders.push({ x: pos.x, z: pos.z, r: 0.72 });
      const lbl = textSprite(c.root, pos.label, { size: 38, pad: 13, scale: 0.5, bg: 'rgba(255,253,246,0.94)', border: '#E4D6BC', borderW: 6, color: '#3F5A4B' });
      lbl.position.set(0, 3.05, 0);
      register(c.root, kind, { x: pos.x, z: pos.z }, 2.3);
    });
  }

  function buildAcorns() {
    ACORNS.forEach((p, i) => {
      const g = new THREE.Group();
      ball(g, 0xD99A5C, [0.2, 0.29, 0.2], [0, 0.35, 0]);
      ball(g, 0xE8B57A, [0.1, 0.12, 0.06], [0.07, 0.33, 0.16], false);
      ball(g, 0x8C5C36, [0.25, 0.17, 0.25], [0, 0.58, 0]);
      cylinder(g, 0x7A4E2C, 0.028, 0.036, 0.1, [0, 0.74, 0], 6);
      const glow = new THREE.Mesh(new THREE.CircleGeometry(0.5, 20), new THREE.MeshBasicMaterial({ color: 0xFFE9A6, transparent: true, opacity: 0.55, depthWrite: false }));
      glow.rotation.x = -Math.PI / 2; glow.position.y = 0.035; g.add(glow);
      addHitProxy(g, 0.85, 0.5);
      g.position.set(p.x, 0, p.z); stage.scene.add(g);
      const taken = i < (params.acornsTaken || 0);
      g.visible = !taken;
      acorns.push({ group: g, pos: p, taken });
      floaters.push({ obj: g, type: 'spin', amp: 0.07, speed: 2.0, phase: i * 1.7, baseY: 0 });
      register(g, '__acorn__' + i, p, 1.0);
    });
  }

  function collectAcorn(idx) {
    const a = acorns[idx];
    if (!a || a.taken) return;
    a.taken = true; a.group.visible = false;
    stage.particles.burst(a.group.position.clone().setY(0.8), 0xFFD24A, 10);
    Audio.chime(4); GameState.addRewards(10, 10); if (hero) hero.cheer(0.9);
    const fed = GameState.feedVitality(3, 'acorn');
    toast(fed > 0 ? `拾到星光橡果 +10，灵兽活力 +${fed}` : '拾到星光橡果 +10（灵兽伙伴已经吃得饱饱的啦）');
    refreshHUD();
  }

  // ========================================================================
  // 四时印记的答题卡（非模态底部小卡）与小对话
  // ========================================================================
  function closeSigilQuiz() {
    if (sigilQuiz) {
      if (sigilQuiz.timer) clearTimeout(sigilQuiz.timer);
      sigilQuiz.el.remove(); sigilQuiz = null;
    }
  }

  function openSigilQuiz(s) {
    closeSigilQuiz();
    const pool0 = knowledgePool(chapter.id).filter(k => k.subject === s.domain);
    const pool = pool0.length ? pool0 : knowledgePool(chapter.id);
    const item = pool[Math.floor(Math.random() * pool.length)];
    const opts = item.quiz.opts.map((text, i) => ({ text, ok: i === item.quiz.a }));
    shuffleArr(opts);
    const el = document.createElement('div');
    el.className = 'sz-quiz panel'; el.dataset.flag = s.flag; el.dataset.state = 'ask'; el.dataset.id = item.id;
    el.innerHTML = `
      <div class="sz-q-head"><span class="sz-q-kicker">${sigilNoun} · ${escapeHtml(s.title)}</span><span class="sz-q-rule">答对就能点亮</span></div>
      <div class="sz-q-text">${escapeHtml(item.quiz.q)}</div>
      <div class="sz-q-opts">${opts.map((o, i) => `<button class="sz-opt" type="button" data-i="${i}">${escapeHtml(o.text)}</button>`).join('')}</div>
      <div class="sz-q-hint"></div>
      <div class="sz-q-foot"><span class="sz-q-tip">答对还能记入星印与成长</span><button class="sz-q-close btn ghost" type="button">稍后再答</button></div>`;
    document.getElementById('ui').appendChild(el);
    sigilQuiz = { spec: s, item, opts, el, state: 'ask', timer: 0 };
    el.querySelectorAll('.sz-opt').forEach(btn => { btn.onclick = () => answerSigilQuiz(+btn.dataset.i); });
    el.querySelector('.sz-q-close').onclick = () => { Audio.uiClick(); closeSigilQuiz(); };
  }

  function answerSigilQuiz(i) {
    const q = sigilQuiz;
    if (!q || q.state !== 'ask') return;
    const btns = q.el.querySelectorAll('.sz-opt');
    const btn = btns[i], opt = q.opts[i];
    if (!opt || !btn) return;
    if (!opt.ok) {
      btn.classList.add('bad'); btn.disabled = true;
      q.el.querySelector('.sz-q-hint').textContent = `再想一想：${q.item.quiz.hint}`;
      Audio.errorGentle(); return;
    }
    q.state = 'ok'; q.el.dataset.state = 'ok';
    btn.classList.add('ok');
    q.el.querySelectorAll('.sz-opt').forEach(b => { b.disabled = true; });
    q.el.querySelector('.sz-q-hint').textContent = `${q.item.title} · ${q.item.text}`;
    q.el.querySelector('.sz-q-rule').textContent = '点亮成功 ✨';
    Audio.chime(4);
    GameState.recordMastery(q.item.topicId, true);
    completeSigil(q.spec, q.item);
    q.timer = setTimeout(() => { if (sigilQuiz === q) closeSigilQuiz(); }, 1800);
  }

  function completeSigil(s, item) {
    if (flags()[s.flag]) return;
    GameState.setWorldFlag(s.flag, true, chapter.id);
    GameState.addStardust(1);
    GameState.recordLearn(s.domain, 1);
    GameState.feedVitality(8, 'sigil');
    const rec = sigils.find(x => x.spec.flag === s.flag);
    if (rec) markSigilLit(rec);
    if (s.flag === BRIDGE_FLAG && thisBridge) thisBridge.visible = true;
    const step = chapter.mainline.find(m => m.flag === s.flag);
    if (hero) hero.cheer(1.0);
    if (rec) stage.particles.burst(new THREE.Vector3(s.x, 1.7, s.z), s.color, 16);
    toast(`✨ 点亮「${s.title}」！${step ? step.story : ''}（星尘结晶 ×1，活力 +8）`, 3200);
    refreshHUD(); syncMarker();
  }

  function openSigil(s) {
    if (modalOpen) return;
    Audio.uiClick(); if (knowledge) knowledge.closeCard(); closeSigilQuiz();
    const rec = sigils.find(x => x.spec.flag === s.flag);
    const done = !!(rec && rec.lit);
    modalOpen = true;
    if (hero) hero.play('nod', 0.7);
    if (npcs[s.npc]) npcs[s.npc].play('wave', 1.6);
    if (done) {
      const step = chapter.mainline.find(m => m.flag === s.flag);
      showDialog({
        npc: s.npc, speaker: s.speaker,
        lines: [`「${s.title}」的${sigilNoun}已经点亮啦。${step ? step.story : ''}`],
        verse: s.verse, actionLabel: '知道啦', action: '',
      }, () => { modalOpen = false; }, () => {});
      return;
    }
    showDialog({
      npc: s.npc, speaker: s.speaker, lines: s.lines.slice(), verse: s.verse,
      actionLabel: '答对点亮', action: 'quiz',
    }, () => { modalOpen = false; }, (act) => { if (act === 'quiz') openSigilQuiz(s); });
  }

  function talkNpc(kind) {
    if (modalOpen) return;
    Audio.uiClick(); if (knowledge) knowledge.closeCard(); closeSigilQuiz();
    const n = npcs[kind]; if (n && n.play) n.play('wave', 1.8);
    if (hero) hero.play('nod', 0.7);
    modalOpen = true;
    const dlg = DIALOGS[kind](flags());
    showDialog(dlg, () => { modalOpen = false; }, () => {});
  }

  function enterTrial(trialSpec) {
    if (modalOpen) return;
    Audio.uiClick(); if (knowledge) knowledge.closeCard(); closeSigilQuiz();
    modalOpen = true;
    const lit = !!flags()[trialSpec.flag];
    const dom = DOMAIN_MAP[trialSpec.domain] || DOMAINS[0];
    const tTier = trialSpec.tier || 1; const tTierObj = TIERS[tTier - 1] || TIERS[0];
    const gk = guideByIsland[trialSpec.island] || guideByIsland.main;
    if (npcs[gk]) npcs[gk].play('wave', 1.8);
    if (hero) hero.play('nod', 0.7);
    showDialog({
      npc: gk,
      speaker: `${lit ? '已通过 ' : ''}试炼星门 · ${trialSpec.name}`,
      lines: lit ? [`这扇星门已经被你点亮啦，${dom.name}的星光稳稳地亮着。`, '想再挑战一次、多喂灵兽伙伴几口「知识口粮」吗？'] : trialSpec.intro.lines.slice(),
      verse: `七领域成长 · ${dom.icon} ${dom.name} · ${chapter.name} · ${tTierObj.stars} ${tTierObj.name}难度`,
      actionLabel: lit ? '再挑战一次' : '进入星门', action: 'enter_trial',
    }, () => { modalOpen = false; }, (act) => {
      if (act === 'enter_trial') { savePos(); GameState.save(); navigate('trial', { trial: trialSpec.id, chapter: chapter.id, from: sceneName }); }
    });
  }

  // ========================================================================
  // 闲逛副本信标
  // ========================================================================
  function dungeonPool() { return chapter.dungeons.filter(d => !GameState.dungeons_done.includes(d.id)); }
  function removeDungeonBeacon() {
    if (!dungeonBeacon) return;
    const g = dungeonBeacon.group;
    if (g.parent) g.parent.remove(g);
    disposeGroup(g); dungeonBeacon = null;
  }
  function findBeaconSpot() {
    const hereIsl = islandAt(ctrl.pos.x, ctrl.pos.z, false);
    for (let k = 0; k < 48; k++) {
      const a = Math.random() * Math.PI * 2, r = 4.5 + Math.random() * 4.5;
      const x = ctrl.pos.x + Math.cos(a) * r, z = ctrl.pos.z + Math.sin(a) * r;
      if (!walkable(x, z)) continue;
      const is = islandAt(x, z, false);
      if (!is || (hereIsl && is.id !== hereIsl.id)) continue;
      if (is.id === 'main' && Math.abs(x - streamX(z)) < RIVER_BLOCK + 1.2) continue;
      if (Math.hypot(x - LAKE.x, z - LAKE.z) < LAKE.r + 1.6) continue;
      if (colliders.some(c => Math.hypot(x - c.x, z - c.z) < c.r + 0.9)) continue;
      return { x, z };
    }
    const [px, pz] = nearestWalkable(ctrl.pos.x + 1.4, ctrl.pos.z + 1.4);
    return { x: px, z: pz };
  }
  function spawnDungeonBeacon(forceId = null) {
    if (dungeonBeacon) removeDungeonBeacon();
    const spec = (forceId && chapter.dungeons.find(d => d.id === forceId)) || dungeonPool()[0];
    if (!spec) return null;
    const { x, z } = findBeaconSpot();
    const g = new THREE.Group(); g.position.set(x, 0, z);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(1.05, 0.08, 10, 36), new THREE.MeshBasicMaterial({ color: 0xB99AF0, transparent: true, opacity: 0.62, depthWrite: false }));
    ring.rotation.x = Math.PI / 2; ring.position.y = 0.55; g.add(ring);
    const halo = new THREE.Mesh(new THREE.CircleGeometry(1.4, 28), new THREE.MeshBasicMaterial({ color: 0xB99AF0, transparent: true, opacity: 0.26, depthWrite: false, side: THREE.DoubleSide }));
    halo.rotation.x = -Math.PI / 2; halo.position.y = 0.05; g.add(halo);
    const core = new THREE.Mesh(new THREE.OctahedronGeometry(0.36, 0), new THREE.MeshBasicMaterial({ color: 0xFFE9A8 }));
    core.position.y = 1.5; g.add(core);
    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * Math.PI * 2;
      ball(g, 0xD9C6FF, [0.075, 0.075, 0.075], [Math.cos(a) * 1.05, 0.6 + (i % 2) * 0.35, Math.sin(a) * 1.05], false);
    }
    const lbl = textSprite(g, `闲逛副本 · ${spec.name}`, { size: 32, pad: 12, scale: 0.46, bg: 'rgba(250,246,255,0.95)', border: '#B99AF0', borderW: 6, color: '#4C3A6B' });
    lbl.position.set(0, 2.6, 0);
    stage.scene.add(g);
    clickable.push({ obj: g, id: '__dungeon__', pos: V(x, z), radius: 2.2, projY: 1.5 });
    dungeonBeacon = { spec, group: g, ring, halo, core, x, z };
    return { id: spec.id, x, z };
  }
  function triggerDungeonBeacon() {
    if (!dungeonBeacon || modalOpen) return;
    const spec = dungeonBeacon.spec;
    Audio.uiClick(); if (knowledge) knowledge.closeCard(); closeSigilQuiz();
    modalOpen = true;
    if (hero) hero.play('nod', 0.7);
    showDialog({
      npc: spec.npc || 'owl', speaker: spec.speaker, lines: spec.lines.slice(),
      verse: `闲逛副本 · ${spec.name}`, actionLabel: '进入副本', action: 'enter_dungeon',
    }, () => { modalOpen = false; }, (act) => {
      if (act === 'enter_dungeon') { savePos(); GameState.save(); navigate('trial', { mode: 'dungeon', trial: spec.id, chapter: chapter.id, from: sceneName }); }
    });
  }

  // ========================================================================
  // HUD / 主线卷轴 / 目标星标
  // ========================================================================
  function onFeed(e) {
    if (disposed) return;
    const gain = (e && e.detail && e.detail.gain) || 0;
    if (gain > 0) {
      if (pet && pet.eat) pet.eat();
      const pp = pet ? pet.root.position : new THREE.Vector3(SPAWN.x, 1.6, SPAWN.z);
      stage.particles.burst(new THREE.Vector3(pp.x, pp.y + 0.15, pp.z), 0xFFD45C, 8);
      if (hero && hero.cheer) hero.cheer(0.5);
      refreshHUD();
    }
  }

  function buildHUD() {
    clearUI();
    hud = buildTopHud({
      interactive: true,
      hero, pet, hat: GameState.equipped_hat, tint: heroTint(GameState.hero_id),
      friends: () => {
        Audio.uiClick();
        savePos();
        navigate('compendium', { tab: 'codex' });
      },
      name: GameState.hero_custom_name,
      sub: `Lv.${GameState.hero_level} · ${heroRank(mainDoneCount()).name} · ${gradeLabel}`,
      acorns: GameState.acorns, stardust: GameState.stardust, vitality: GameState.pet_vitality,
      objective: questHint(flags()),
      actions: [
        { id: 'hud-star', icon: '🌌', label: '星图', onClick: () => { Audio.uiClick(); savePos(); navigate('compendium', { tab: 'star', from: sceneName }); } },
        { id: 'hud-story', icon: '📜', label: '主线', onClick: () => { Audio.uiClick(); showStoryScroll(); } },
        { id: 'hud-back', icon: '🛤️', label: '回群岛', onClick: () => { Audio.uiClick(); GameState.active_chapter = 'ch1'; navigate('overworld'); } },
      ],
    });
    hud.controls = attachExploration(hud, {
      view, pet, landing: () => { savePos(); GameState.save(); navigate('select', { landing: true }); },
      step: () => chapter.mainline.find(m => !flags()[m.flag]),
      target: currentTarget, items: clickable, ctrl, keys, activate: activateItem,
      blocked: () => modalOpen || collapsed || storyEl || disposed || sigilQuiz,
      story: showStoryScroll,
    });
    lastVitWarn = GameState.pet_vitality;
  }

  function refreshHUD() {
    if (!hud.acornEl) return;
    hud.acornEl.textContent = String(GameState.acorns);
    if (hud.shardEl) hud.shardEl.textContent = String(GameState.stardust);
    hud.nameEl.textContent = GameState.hero_custom_name;
    hud.subEl.textContent = `Lv.${GameState.hero_level} · ${heroRank(mainDoneCount()).name} · ${gradeLabel}`;
    hud.controls.refresh();
    updateHudVitality(hud, GameState.pet_vitality);
  }

  function showStoryScroll() {
    if (disposed || storyEl || modalOpen || collapsed) return;
    storyEl = openStoryMap({
      chapter, flags: flags(), kicker: storyKicker, note: storyNote,
      leave: () => { storyEl = null; },
      go: hud.controls.go,
    });
  }

  function currentTarget() {
    const f = flags();
    const m = chapter.mainline.find(x => !f[x.flag]);
    if (!m) return null;
    if (m.kind === 'trial') { const tr = chapter.trials.find(t => t.id === m.trial); return tr ? [tr.x, tr.z] : null; }
    const sg = SIGILS.find(s => s.flag === m.flag);
    return sg ? [sg.x, sg.z] : null;
  }
  function syncMarker() {
    if (!marker) return;
    const tg = currentTarget();
    if (!tg) { marker.visible = false; return; }
    marker.visible = true;
    const isl = islandAt(tg[0], tg[1], false);
    markerPos.set(tg[0], 3.58 + (isl && isl.id !== 'main' ? 0.4 : 0), tg[1]);
    marker.position.x = tg[0]; marker.position.z = tg[1]; marker.position.y = markerPos.y;
  }
  function buildMarker() {
    marker = new THREE.Group();
    const arrow = new THREE.Mesh(new THREE.ConeGeometry(0.24, 0.52, 4), new THREE.MeshBasicMaterial({ color: 0xFFC83D }));
    arrow.rotation.x = Math.PI;
    const halo = new THREE.Mesh(new THREE.SphereGeometry(0.14, 10, 8), new THREE.MeshBasicMaterial({ color: 0xFFE08A, transparent: true, opacity: 0.85 }));
    halo.position.y = 0.42;
    marker.add(arrow, halo); marker.visible = false; stage.scene.add(marker);
    syncMarker();
  }

  // ========================================================================
  // 交互：点击 / 寻路 / 约束
  // ========================================================================
  function register(obj, id, pos, radius) { clickable.push({ obj, id, pos: V(pos.x, pos.z), radius }); }
  function activeObjs() { return clickable.filter(c => c.obj.visible).map(c => c.obj); }
  function isDescendant(node, root) { let n = node; while (n) { if (n === root) return true; n = n.parent; } return false; }

  function groundY(x, z) {
    let y = 0;
    if (flags()[BRIDGE_FLAG] && onMainBridgeRect(x, z)) y = Math.max(y, 0.24);
    const sy = spanGroundY(x, z);
    if (sy != null) y = Math.max(y, sy);
    return y;
  }

  // 硬约束：谷雨溪（修桥后仅桥面可过）+ 夏至荷塘 + 可行走域（岛圆 ∪ 吊桥矩形）
  function constrain(pos, c, prevX, prevZ) {
    if (!onSpan(pos.x, pos.z)) {
      const repaired = !!flags()[BRIDGE_FLAG];
      const bx = streamX(BRIDGE.z);
      const dxs = Math.abs(pos.x - streamX(pos.z));
      const inSpanLen = Math.abs(pos.x - bx) <= BRIDGE.halfLen;
      const zOff = Math.abs(pos.z - BRIDGE.z);
      const onMainBridge = repaired && inSpanLen && zOff <= BRIDGE.half;
      const inRiverZ = Math.abs(pos.z) <= RIVER_HALF_LEN + 0.35;
      if (!onMainBridge && inRiverZ && dxs < RIVER_BLOCK) {
        const wasOnBridge = repaired && Math.abs(prevX - bx) <= BRIDGE.halfLen && Math.abs(prevZ - BRIDGE.z) <= BRIDGE.half;
        if (wasOnBridge) {
          const side = pos.z >= BRIDGE.z ? 1 : -1;
          pos.z = BRIDGE.z + side * BRIDGE.half;
          if (c.vel.y * side > 0) c.vel.y = 0;
        } else {
          const prevSide = (prevX - streamX(prevZ)) >= 0 ? 1 : -1;
          pos.x = streamX(pos.z) + prevSide * RIVER_BLOCK;
          if (c.vel.x * prevSide < 0) c.vel.x = 0;
        }
      }
      // 夏至荷塘：圆形水面不可进入（沿径向推回岸边）
      const dl = Math.hypot(pos.x - LAKE.x, pos.z - LAKE.z);
      if (dl < LAKE.r + 0.3) {
        const k = (LAKE.r + 0.3) / (dl || 1e-4);
        const nx = LAKE.x + (pos.x - LAKE.x) * k, nz = LAKE.z + (pos.z - LAKE.z) * k;
        if (walkable(nx, nz)) {
          const ux = (pos.x - LAKE.x) / (dl || 1e-4), uz = (pos.z - LAKE.z) / (dl || 1e-4);
          pos.x = nx; pos.z = nz;
          const vn = c.vel.x * ux + c.vel.y * uz;
          if (vn < 0) { c.vel.x -= vn * ux; c.vel.y -= vn * uz; }
        } else { pos.x = prevX; pos.z = prevZ; }
      }
    }
    if (!walkable(pos.x, pos.z)) {
      const [px, pz] = nearestWalkable(pos.x, pos.z);
      const nx = pos.x - px, nz = pos.z - pz, nl = Math.hypot(nx, nz);
      pos.x = px; pos.z = pz;
      if (nl > 1e-5) {
        const ux = nx / nl, uz = nz / nl;
        const vn = c.vel.x * ux + c.vel.y * uz;
        if (vn > 0) { c.vel.x -= vn * ux; c.vel.y -= vn * uz; }
      }
    }
  }

  function planPath(dest) {
    const r = planRoute(ctrl.pos.x, ctrl.pos.z, dest.x, dest.z, flags());
    if (!r.path) { toast(r.blocked || '那边过不去呀'); return null; }
    return r.path;
  }
  function walkTo(dest, done) {
    const path = planPath(dest);
    if (!path) { pendingInteract = null; return; }
    walkQueue = path; pendingInteract = done || null;
    if (ctrl) {
      ctrl.setGoal(walkQueue[0].x, walkQueue[0].z);
      if (guide) guide.show(path, ctrl.pos);
      const end = path[path.length - 1];
      stage.particles.burst(new THREE.Vector3(end.x, groundY(end.x, end.z) + 0.4, end.z), 0xFFD45C, 7);
    }
  }

  function activateItem(item) {
    if (modalOpen || collapsed || storyEl || disposed) return;
    ctrl.clearGoal();
    walkQueue.length = 0;
    pendingInteract = null;
    guide?.arrive();
    const hp = hero.root.position;
    const d = Math.hypot(hp.x - item.pos.x, hp.z - item.pos.z);
    if (item.id.startsWith('__know__')) {
      if (knowledge && knowledge.canOpen(item.id)) { closeSigilQuiz(); knowledge.open(item.id); }
      return;
    }
    if (item.id.startsWith('__acorn__')) {
      const idx = +item.id.split('__')[2];
      if (acorns[idx] && !acorns[idx].taken) { if (d <= item.radius) collectAcorn(idx); else walkTo(item.pos, () => collectAcorn(idx)); }
      return;
    }
    if (item.id === '__dungeon__') {
      if (d <= item.radius) triggerDungeonBeacon(); else walkTo(item.pos, () => triggerDungeonBeacon());
      return;
    }
    if (item.id.startsWith('sigil_')) {
      const flag = item.id.slice(6);
      const s = SIGILS.find(x => x.flag === flag);
      if (!s) return;
      if (d <= item.radius) openSigil(s); else walkTo(item.pos, () => openSigil(s));
      return;
    }
    if (NPCS[item.id]) {
      if (d <= item.radius) talkNpc(item.id); else walkTo(item.pos, () => talkNpc(item.id));
      return;
    }
    const trialSpec = chapter.trials.find(t => t.id === item.id);
    if (trialSpec) {
      if (d <= item.radius) enterTrial(trialSpec); else walkTo(item.pos, () => enterTrial(trialSpec));
      return;
    }
    return;
  }

  function onPointer(e) {
    if (modalOpen) return;
    mouse.x = (e.clientX / innerWidth) * 2 - 1; mouse.y = -(e.clientY / innerHeight) * 2 + 1;
    raycaster.setFromCamera(mouse, stage.camera);
    const hits = raycaster.intersectObjects(activeObjs(), true);
    if (hits.length) {
      const node = hits[0].object;
      const item = clickable.find(c => isDescendant(node, c.obj));
      if (item) return activateItem(item);
    }
    if (raycaster.intersectObject(hero.root, true).length) { hero.cheer(1.2); Audio.chime(3); return; }
    const plane = new THREE.Plane(new THREE.Vector3(0, 1, 0), 0);
    const pt = new THREE.Vector3();
    if (raycaster.ray.intersectPlane(plane, pt) && (islandAt(pt.x, pt.z, true) || onSpan(pt.x, pt.z))) {
      const onBridge = flags()[BRIDGE_FLAG] && onMainBridgeRect(pt.x, pt.z);
      const inRiver = Math.abs(pt.x - streamX(pt.z)) < RIVER_BLOCK && Math.hypot(pt.x, pt.z) < ISLANDS[0].r - 0.25;
      if (inRiver && !onBridge) {
        toast(flags()[BRIDGE_FLAG] ? crossedMsg : W.RIVER_MSG); return;
      }
      if (Math.hypot(pt.x - LAKE.x, pt.z - LAKE.z) < LAKE.r) { toast(lakeMsg); return; }
      closeSigilQuiz();
      walkTo(V(pt.x, pt.z), null);
    }
  }
  function onHover(e) {
    if (modalOpen) return;
    mouse.x = (e.clientX / innerWidth) * 2 - 1; mouse.y = -(e.clientY / innerHeight) * 2 + 1;
    raycaster.setFromCamera(mouse, stage.camera);
    document.getElementById('app').style.cursor = raycaster.intersectObjects(activeObjs(), true).length ? 'pointer' : 'default';
  }

  function triggerCollapse() {
    if (collapsed) return;
    collapsed = true;
    const res = GameState.applyCollapse();
    lastCollapse = { lostDust: res.lostDust, lostAcorns: res.lostAcorns, vitality: 60, deaths: res.deaths };
    Audio.errorGentle();
    toast(`😵 灵兽伙伴饿晕了…星尘 −${res.lostDust}、橡果 −${res.lostAcorns}，回到${collapsePlace}歇了歇（活力 60）`, 4200);
    if (pet) pet.play('sad', 1.6);
    if (ctrl) { ctrl.clearGoal(); ctrl.pos.set(SPAWN.x, ctrl.pos.y, SPAWN.z); ctrl.vel.set(0, 0); ctrl.y = 0; walkQueue.length = 0; }
    refreshHUD();
    setTimeout(() => { collapsed = false; }, 1400);
  }

  // ========================================================================
  // 每帧更新
  // ========================================================================
  function update(dt, t) {
    if (disposed || !ctrl) return;
    Object.values(npcs).forEach(n => n.update(dt, t));

    if (!modalOpen && !collapsed && !storyEl) {
      const ix = hud.controls.input.x + ((keys.has('KeyD') || keys.has('ArrowRight')) ? 1 : 0) - ((keys.has('KeyA') || keys.has('ArrowLeft')) ? 1 : 0);
      const iz = hud.controls.input.z + ((keys.has('KeyS') || keys.has('ArrowDown')) ? 1 : 0) - ((keys.has('KeyW') || keys.has('ArrowUp')) ? 1 : 0);
      if (ix || iz) {
        if (!ctrl.manual) { walkQueue.length = 0; pendingInteract = null; if (guide) guide.arrive(); }
        ctrl.setInput(ix, iz);
      } else if (ctrl.manual) ctrl.setInput(0, 0);
    } else if (ctrl.manual) ctrl.setInput(0, 0);

    if (!storyEl) ctrl.update(dt);
    hud.controls.update();

    if (walkQueue.length && !modalOpen && !storyEl && ctrl.goal) {
      if (ctrl.goalDist < 0.24 || ctrl.stuckTime > 0.4) {
        walkQueue.shift();
        if (walkQueue.length) ctrl.setGoal(walkQueue[0].x, walkQueue[0].z);
        else {
          ctrl.clearGoal();
          if (guide) guide.arrive();
          const fn = pendingInteract; pendingInteract = null;
          if (fn) fn();
          if (disposed) return;
        }
      }
    }

    if (ctrl.justJumped) { ctrl.justJumped = false; hero.squash(-0.55); }
    if (ctrl.landedHard > 0) {
      const imp = ctrl.landedHard; ctrl.landedHard = 0;
      hero.squash(Math.min(0.95, 0.2 + imp * 0.08));
      if (imp > 4.2) stage.particles.burst(new THREE.Vector3(ctrl.pos.x, ctrl.y + 0.12, ctrl.pos.z), 0xFFF3D0, 6);
    }

    const speed = Math.hypot(ctrl.vel.x, ctrl.vel.y);
    hero.state.walk = speed > 0.45 && ctrl.grounded;
    hero.root.position.set(ctrl.pos.x, ctrl.y, ctrl.pos.z);
    hero.root.rotation.y = ctrl.heading;
    hero.update(dt, t, { speed, vy: ctrl.vy, grounded: ctrl.grounded, heading: ctrl.heading });

    view.companion(ctrl, pet, dt, t);

    for (const f of floaters) {
      f.obj.position.y = (f.baseY || 0) + Math.sin(t * f.speed + f.phase) * f.amp + 0.02;
      if (f.type === 'spin') f.obj.rotation.y = t * 0.8 + f.phase;
    }

    // 四时印记：光环呼吸 / 底座缓转
    for (const sg of sigils) {
      sg.ring.rotation.z = t * 0.35 + sg.spec.x * 0.1;
      sg.ring.material.opacity = (sg.lit ? 0.5 : 0.28) + 0.08 * Math.sin(t * 2.3 + sg.spec.z * 0.2);
      sg.halo.material.opacity = (sg.lit ? 0.2 : 0.08) + 0.05 * Math.sin(t * 2.0 + sg.spec.x * 0.3);
      sg.body.position.y = Math.sin(t * 1.7 + sg.spec.x * 0.3) * 0.045;
    }
    // 星门：圆环缓转 / 星标浮动 / 光幕呼吸
    for (const tg of trialGates) {
      tg.ringGroup.rotation.z = t * (tg.lit ? 0.75 : 0.42) + tg.spec.x * 0.11;
      tg.star.rotation.y = t * 1.25;
      tg.star.position.y = 4.28 + Math.sin(t * 2.2 + tg.spec.x * 0.3) * 0.1;
      tg.halo.material.opacity = (tg.lit ? 0.3 : 0.16) + 0.08 * Math.sin(t * 2.6 + tg.spec.z * 0.2);
      tg.glowRing.rotation.z = t * 0.5;
    }
    if (dungeonBeacon) {
      const db = dungeonBeacon;
      db.ring.rotation.z = t * 1.1; db.core.rotation.y = t * 1.6;
      db.core.position.y = 1.55 + Math.sin(t * 2.4) * 0.13;
      db.halo.material.opacity = 0.24 + 0.1 * Math.sin(t * 2.1 + 0.7);
      db.halo.rotation.z = -t * 0.4;
    }

    // 灵兽活力缓慢下降
    if (!modalOpen && !collapsed && GameState.pet_vitality > 0) {
      vitAcc += dt;
      if (vitAcc >= VIT_DECAY_SEC) {
        const steps = Math.floor(vitAcc / VIT_DECAY_SEC);
        vitAcc -= steps * VIT_DECAY_SEC;
        const prev = GameState.pet_vitality;
        const nv = GameState.setVitality(prev - steps);
        refreshHUD();
        if (nv > 0 && prev > 30 && nv <= 30) toast('灵兽伙伴肚子咕咕叫啦…答对知识题喂喂它吧！', 3400);
        else if (nv > 0 && prev > 12 && nv <= 12) toast('⚠️ 灵兽活力快见底了！快去答几道知识题，不然会饿晕的！', 3800);
        if (nv <= 0) triggerCollapse();
      }
    } else if (GameState.pet_vitality >= 60) vitAcc = 0;

    // 闲逛副本信标：悠闲探索一会儿浮出
    if (!modalOpen && !collapsed && !dungeonBeacon) {
      const moving = speed > 0.45 || keys.size > 0;
      dungeonIdle += dt * (moving ? 1 : 0.78);
      if (dungeonIdle >= dungeonWait) {
        dungeonIdle = 0; dungeonWait = DUNGEON_EVERY_SEC;
        if (dungeonPool().length) spawnDungeonBeacon();
      }
    }

    // 水面涟漪 / 花草随风摇
    for (const rg of waterRings) {
      if (rg.loop) {
        const u = ((t * rg.speed * 0.32 + rg.phase) % 1 + 1) % 1;
        const k = (0.55 + u * 1.9) * rg.baseX;
        rg.mesh.scale.set(k, k, 1);
        rg.mesh.material.opacity = (1 - u) * rg.baseOpacity;
      } else {
        const pulse = 0.5 + 0.5 * Math.sin(t * 1.9 + rg.phase * 6.28);
        rg.mesh.scale.set(rg.baseX * (0.86 + pulse * 0.3), 0.86 + pulse * 0.3, 1);
        rg.mesh.material.opacity = rg.baseOpacity * (0.4 + pulse * 0.6);
      }
    }
    for (const f of swayFlowers) {
      const gust = 0.7 + 0.34 * Math.sin(t * 0.42 + f.phase * 0.35);
      f.obj.rotation.z = Math.sin(t * f.speed + f.phase) * 0.82 * f.amp * gust;
      f.obj.rotation.x = Math.cos(t * f.speed * 0.8 + f.phase) * f.amp * 0.42 * gust;
    }

    if (keyFollow && stage.lights && stage.lights.key) {
      const k = stage.lights.key;
      keyFollow.position.set(ctrl.pos.x, 0, ctrl.pos.z);
      k.position.set(ctrl.pos.x - 8, 16, ctrl.pos.z + 9);
    }

    view.follow(ctrl, dt);
    if (thisShadow) {
      const gy = groundY(ctrl.pos.x, ctrl.pos.z), air = Math.max(0, ctrl.y - gy);
      thisShadow.position.set(ctrl.pos.x, gy + 0.05, ctrl.pos.z);
      thisShadow.scale.setScalar(Math.max(0.45, 1 - air * 0.22));
      thisShadow.material.opacity = Math.max(0.25, 0.8 - air * 0.3);
    }
    syncMarker();
    if (marker && marker.visible) marker.position.y = markerPos.y + Math.sin(t * 3.2) * 0.12;
    if (guide) guide.update(dt, t, ctrl.pos);
    if (knowledge) knowledge.update(dt, t);

    const hereIsl = islandAt(ctrl.pos.x, ctrl.pos.z, false);
    const hereSpan = onSpan(ctrl.pos.x, ctrl.pos.z);
    window.__szDebug = {
      chapter: chapter.id, x: ctrl.pos.x, y: ctrl.y, z: ctrl.pos.z, vx: ctrl.vel.x, vz: ctrl.vel.y, vy: ctrl.vy,
      speed, grounded: ctrl.grounded, heading: ctrl.heading,
      goal: ctrl.goal ? [+ctrl.goal.x.toFixed(2), +ctrl.goal.z.toFixed(2)] : null,
      guide: guide ? guide.stats() : null,
      knowledge: knowledge ? knowledge.stats() : null,
      sigils: sigils.map(sg => ({ flag: sg.spec.flag, kind: sg.spec.kind, x: sg.spec.x, z: sg.spec.z, island: sg.spec.island, lit: sg.lit })),
      trialGates: trialGates.map(tg => ({ id: tg.spec.id, motif: tg.spec.motif, tier: tg.spec.tier, x: tg.spec.x, z: tg.spec.z, island: tg.spec.island, lit: tg.lit })),
      quiz: sigilQuiz ? { flag: sigilQuiz.spec.flag, id: sigilQuiz.item.id, q: sigilQuiz.item.quiz.q, opts: sigilQuiz.opts.map(o => ({ text: o.text, ok: o.ok })), state: sigilQuiz.state, hint: sigilQuiz.el.querySelector('.sz-q-hint')?.textContent || '' } : null,
      dungeon: dungeonBeacon ? { id: dungeonBeacon.spec.id, x: +dungeonBeacon.x.toFixed(2), z: +dungeonBeacon.z.toFixed(2), motif: dungeonBeacon.spec.motif } : null,
      dungeonIdle: +dungeonIdle.toFixed(2),
      npcs: Object.fromEntries(Object.entries(npcs).map(([k, n]) => [k, n.state.action ? n.state.action.name : ''])),
      storyOpen: !!storyEl,
      collapsed, lastCollapse,
      world: {
        chapter: chapter.id, zone: zoneOf(ctrl.pos.x, ctrl.pos.z), island: hereIsl ? hereIsl.id : null, onSpan: hereSpan ? hereSpan.id : null,
        flags: { ...flags() },
        activeChapter: GameState.active_chapter,
        acorns: GameState.acorns, stardust: GameState.stardust, vitality: GameState.pet_vitality, feedTotal: GameState.feed_total,
        petDeaths: GameState.pet_deaths, learned: { ...GameState.learned }, rank: heroRank(mainDoneCount()).name,
        mainDone: mainDoneCount(), mainTotal: chapter.mainline.length,
        trialsCleared: GameState.trials_cleared.slice(), trialsTotal: chapter.trials.length,
        dungeonsDone: GameState.dungeons_done.slice(), dungeonsTotal: chapter.dungeons.length,
        masteryCh2: chapter.id === 'ch2' ? (GameState.getChapterState('ch2').stars || {}) : undefined,
        mastery: (GameState.getChapterState(chapter.id).stars || {}),
      },
    };
    publishTargets();
  }

  function publishTargets() {
    stage.camera.updateMatrixWorld();
    const rect = document.getElementById('app').getBoundingClientRect();
    const out = {};
    for (const c of clickable) {
      if (!c.obj.visible) continue;
      const v = c.pos.clone(); v.y = c.projY != null ? c.projY : 1.1; v.project(stage.camera);
      out[c.id] = { x: (v.x * 0.5 + 0.5) * rect.width + rect.left, y: (-v.y * 0.5 + 0.5) * rect.height + rect.top };
    }
    window.__szTargets = out;
  }

  function dispose() {
    art?.dispose();
    clearBanks?.();
    hud.controls?.dispose();
    disposed = true;
    document.getElementById('app').removeEventListener('pointerdown', canvasClick);
    document.getElementById('app').removeEventListener('pointermove', canvasMove);
    if (keyDown) removeEventListener('keydown', keyDown);
    if (keyUp) removeEventListener('keyup', keyUp);
    removeEventListener('sbw:feed', onFeed);
    keys.clear();
    closeSigilQuiz();
    if (storyEl) { storyEl.remove(); storyEl = null; }
    removeDungeonBeacon();
    if (guide) { guide.dispose(); guide = null; }
    if (knowledge) { knowledge.dispose(); knowledge = null; }
    if (shadowCamSaved && stage.lights && stage.lights.key) {
      const sc = stage.lights.key.shadow.camera;
      sc.left = shadowCamSaved.left; sc.right = shadowCamSaved.right; sc.top = shadowCamSaved.top; sc.bottom = shadowCamSaved.bottom;
      sc.updateProjectionMatrix();
      stage.lights.key.target = shadowCamSaved.target; stage.lights.key.position.copy(shadowCamSaved.pos);
      if (keyFollow) { stage.scene.remove(keyFollow); keyFollow = null; }
      shadowCamSaved = null;
    }
    swayFlowers.length = 0; waterRings.length = 0; floaters.length = 0; trialGates.length = 0; sigils.length = 0;
    document.getElementById('app').style.cursor = 'default';
    window.__szDebug = null; window.__szTargets = null; window.__szTeleport = null; window.__szTriggerDungeon = null;
    clearUI();
  }

    return { start: build, update, dispose };
  };
}

export const SeasonsScene = createIslandScene(CH2_SCENE);
