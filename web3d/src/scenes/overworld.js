import { landscape } from '../landscape.js';
import { plantBanks } from '../riverbank.js';
import { fieldView } from '../fieldView.js';
// 探索大地图：漂浮在云海上的万象群岛
//   晨曦草甸（主岛：河流 / 木桥 / 石坛 / 树屋）
//   星语花谷（西岛：花海 / 星语风车 / 风铃小鹿）
//   奇械矿山（东岛：齿轮矿洞 / 矿车轨道 / 发条小狸猫）
// 构图：天空+云海 → 三座浮空岛台地（草面/土崖/岩底）→ 地标与 NPC → 主角；HUD 三区安全布局。
import * as THREE from 'three';
import { GameState } from '../state.js';
import { Audio } from '../audio.js';
import { LANDMARKS, NPCS, ACORN_SPAWNS, DIALOGS, LAKE, TRIALS, DUNGEONS, MAINLINE, CH1, DOMAINS, heroRank, TIERS, tierOfProgress, tieredReward } from '../data.js';
import { buildCritter, buildSpirit, ball, cylinder, cone, box, toon, softShadowTexture, textSprite } from '../toon.js';
import { applyTheme, toonMat, cloud } from '../layout.js';
import { clearUI, toast, showDialog, buildTopHud, heroTint, updateHudVitality, escapeHtml } from '../ui.js';
import { CharacterController } from '../physics.js';
import { openStoryMap } from '../ui/storyMap.js';
import { attachExploration } from '../ui/exploration.js';
import { WalkGuide } from '../walkGuide.js';
import { KnowledgeField, knowledgePool } from '../knowledge.js';
import {
  ISLANDS, ISLAND, SPANS, BRIDGE, RIVER_BLOCK, RIVER_HALF_LEN, streamX,
  onSpan, spanGroundY, islandAt, walkable, nearestWalkable, zoneOf, planRoute, onMainBridgeRect,
} from '../world.js';

const V = (x, z) => new THREE.Vector3(x, 0, z);
const ALTAR_R1 = 2.18, ALTAR_H1 = 0.26, ALTAR_R2 = 1.58, ALTAR_H2 = 0.47;
// 相机跟拍参数（大世界：低一档的 3/4 俯视角 —— 远山能进画面顶部，主角处在屏幕 ~2/3 高度，
// 身前/身后都有足够可点击的草地：南侧约 8m、北侧约 12m 可见）
const CAM = { y: 13.6, z: 25.5, lookY: 2.8, lookZ: -5.2 };
// 散落知识小问答答对后的刷新节奏默认读章节配置（10 分钟 + 50% 概率回来）；
// 自动化测试可用 ?know_respawn=5&know_chance=1 覆盖
const QS = new URLSearchParams(location.search);
const numQuery = (k) => { const raw = QS.get(k); if (raw == null || raw === '') return null; const v = Number(raw); return Number.isFinite(v) ? v : null; };
const KNOW_RESPAWN_MS = numQuery('know_respawn') != null ? numQuery('know_respawn') * 1000 : undefined;
const KNOW_RESPAWN_CHANCE = numQuery('know_chance') != null ? numQuery('know_chance') : undefined;
// 灵兽活力衰减（真实秒 / 1 点；?vit_decay=0.05 可加速测试）与闲逛副本触发节奏（秒；?dungeon_every=2 可加速测试）
const VIT_DECAY_SEC = numQuery('vit_decay') != null ? Math.max(0.05, numQuery('vit_decay')) : 36;
const DUNGEON_EVERY_SEC = numQuery('dungeon_every') != null ? Math.max(0.5, numQuery('dungeon_every')) : 30;
// 探索难关（v6）：主线中后期出现「拦路星雾」（桥头限时雾题）与「天降星陨」（躲开落点、命中扣活力）；测试/调试可用 ?mist=0&hazards=0 关闭
const MIST_ON = numQuery('mist') !== 0;
const HAZARDS_ON = numQuery('hazards') !== 0;
const MIST_FROM = numQuery('mist_from') != null ? numQuery('mist_from') : 12;        // 主线完成 ≥12 关后桥头起雾
const METEOR_FROM = numQuery('meteor_from') != null ? numQuery('meteor_from') : 16;  // 主线完成 ≥16 关后天降星陨
const MIST_COOLDOWN_MS = (numQuery('mist_cooldown') != null ? Math.max(0.3, numQuery('mist_cooldown')) : 8) * 1000;
const MIST_QUIZ_SEC = numQuery('mist_quiz_sec') != null ? Math.max(2, numQuery('mist_quiz_sec')) : 14;
const METEOR_EVERY_SEC = numQuery('meteor_every') != null ? Math.max(0.8, numQuery('meteor_every')) : 7.5;
// 四处桥头的拦路星雾（落在卫星岛一侧的桥尾，走出吊桥就会撞见；领域按岛分配）
const MIST_DEFS = [
  { id: 'mist_west', island: 'west', domain: 'art', name: '星语花谷', x: -80.4, z: 10.8 },
  { id: 'mist_east', island: 'east', domain: 'math', name: '奇械矿山', x: 78.8, z: 13.2 },
  { id: 'mist_north', island: 'north', domain: 'science', name: '星湖畔', x: 8.1, z: -78.4 },
  { id: 'mist_south', island: 'south', domain: 'heart', name: '蒲公英牧坡', x: -25.0, z: 77.9 },
];
function shuffleArr(a) {
  for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}
function disposeGroup(g) { g.traverse(o => { if (o.geometry) o.geometry.dispose(); if (o.material) { if (Array.isArray(o.material)) o.material.forEach(m => m.dispose()); else o.material.dispose(); } }); }
const DOMAIN_MAP = Object.fromEntries(DOMAINS.map(d => [d.id, d]));
const TRIAL_GUIDE = { main: 'owl', west: 'deer', east: 'mechcoon', north: 'frog', south: 'sheep' };
const DOMAIN_BY_SUBJECT = { chinese: 'chinese', math: 'math', english: 'english', science: 'science', safety: 'safety', art: 'art', heart: 'heart' };
const lightenHex = (hex, k) => new THREE.Color(hex).lerp(new THREE.Color(0xFFFFFF), k).getHex();
const rand = (seed) => { const x = Math.sin(seed * 127.1) * 43758.5453; return x - Math.floor(x); };

export function OverworldScene(ctx, params = {}) {
  const { stage, navigate } = ctx;
  const raycaster = new THREE.Raycaster();
  const mouse = new THREE.Vector2();
  const clickable = [];       // {obj, id, pos, radius, projY}
  const npcs = {};
  const acorns = [];
  const floaters = [];        // 轻微漂浮/旋转的小物件
  let hero, pet, view = fieldView(stage.camera, CAM), marker = null, markerPos = new THREE.Vector3();
  let guide = null;           // 点击走步的路径箭头指引
  let knowledge = null;       // 散落在河面/草地/树上/云朵的知识点
  let walkQueue = [], pendingInteract = '', modalOpen = false;
  let hud = {}, thisShadow, canvasClick, canvasMove;
  let ctrl = null, disposed = false;
  let thisBridge = null;
  let windmill = null;        // 西岛风车 { group, hub, boost, lx, lz }
  let mine = null;            // 东岛矿洞 { group, gearA, gearB, boost }
  let observatory = null;     // 北岛观星台 { group, tube, dial, boost }
  let pinwheel = null;        // 南岛大蒲公英风车 { group, hub, boost }
  let keyFollow = null;       // 跟随主角的平行光目标（阴影只覆盖主角周围一圈）
  const spinners = [];        // 会转的小装饰（小风车）{ obj, speed, phase }
  const swayFlowers = [];     // 风里摇啊摇的小花 / 蒲公英 / 星草 { obj, phase, amp, speed }
  const hoppers = [];         // 蹦蹦跳跳的小动物（装饰，不挡路）
  const butterflies = [];     // 花丛上空飞舞的小蝴蝶
  const flows = [];           // 流动水纹 { map, speed }
  const falls = [];           // 小瀑布水帘 { map, speed }
  const waterRings = [];      // 河面 / 湖面涟漪 { mesh, phase, speed, loop, baseX }
  const pondList = [];        // 岛上的小池塘 { x, z, r }（撒点避让 + 小动物不往里跳）
  const waterSpots = [];      // 溪流水面采样点 { x, z, r }（小动物不往里跳）
  const massifs = [];         // 岛内高山 { is, x, z, r, h }
  const streams = [];         // 岛内溪流 { is, path, fallPos, ... }
  const houses = [];          // 高大的多层小屋 { is, x, z, r, floors }
  let ambient = null;         // 环境生命力的调试摘要（window.__owAmbient）
  let crystalCoreMat = null;
  const colliders = [];        // 角色圆形障碍 {x, z, r}
  const keys = new Set();      // 键盘按住状态
  let keyDown, keyUp;
  const spawn = { x: -2, z: 3.4 };
  let shadowCamSaved = null;
  const trialGates = [];      // 试炼星门 { spec, ring, core, halo, star, lit }
  let vitAcc = 0, collapsed = false, lastVitWarn = 100;
  let dungeonBeacon = null, dungeonIdle = 0, dungeonWait = DUNGEON_EVERY_SEC;
  let storyEl = null, lastCollapse = null;
  const mists = [];            // 拦路星雾 { def, dom, group, orbs, eyes, swirl, floor, label, cleared, active, coolUntil }
  let mistQuiz = null;         // 正在作答的雾题 { id, domain, dom, q, opts, a, answer, title, hint, sec, deadline, done }
  const meteors = [];          // 天降星陨 { group, warnRing, inner, shrink, rock, x, z, t0, warn, fall, phase, auto }
  const cores = [];            // 星陨核拾取物 { group, core, glow, halo, x, z, born, until }
  let meteorWait = METEOR_EVERY_SEC;

  let clearBanks, art;
  function build() {
    const t = applyTheme(stage, 'island');
    stage.camera.fov = 40; stage.camera.far = 560; stage.camera.updateProjectionMatrix();

    // 阴影跟着主角走：大世界只给主角周围一圈打实时阴影（离开场景时在 dispose 里还原灯光目标与阴影框）
    const keyL = stage.lights && stage.lights.key;
    if (keyL) {
      const sc = keyL.shadow.camera;
      shadowCamSaved = {
        left: sc.left, right: sc.right, top: sc.top, bottom: sc.bottom,
        target: keyL.target, pos: keyL.position.clone(),
      };
      sc.left = -44; sc.right = 44; sc.top = 44; sc.bottom = -44;
      sc.updateProjectionMatrix();
      keyFollow = new THREE.Object3D();
      stage.scene.add(keyFollow);
      keyL.target = keyFollow;
    }
    crystalCoreMat = new THREE.MeshBasicMaterial({ color: 0xCFFFF5, transparent: true, opacity: 0.58, depthWrite: false });

    // ---------- 出生点（读档 + 安全落点：五座岛 / 吊桥都合法）----------
    const saved = GameState.data.player_last_pos;
    if (Array.isArray(saved)) {
      spawn.x = Math.max(-168, Math.min(172, saved[0] / 60 - 8));
      spawn.z = Math.max(-160, Math.min(158, saved[1] / 60 - 6));
    }
    if (walkable(spawn.x, spawn.z)) {
      // 别落在河里（主岛河面，桥面除外）
      const onIsl = islandAt(spawn.x, spawn.z, false);
      const onRepairedBridge = GameState.world_flags.bridge_repaired && onMainBridgeRect(spawn.x, spawn.z);
      if (onIsl && onIsl.id === 'main' && !onRepairedBridge && Math.abs(spawn.x - streamX(spawn.z)) < RIVER_BLOCK + 0.35) {
        const side = (spawn.x - streamX(spawn.z)) >= 0 ? 1 : -1;
        spawn.x = streamX(spawn.z) + side * (RIVER_BLOCK + 0.45);
      }
    } else {
      const [px, pz] = nearestWalkable(spawn.x, spawn.z);
      spawn.x = px; spawn.z = pz;
    }

    // ---------- 天空云海 ----------
    const sky = new THREE.Group();
    // 每座岛四周绕一圈云海（贴着岛缘外侧、略低于草面），再加远景大云团撑出纵深
    const skyDefs = [];
    ISLANDS.forEach(is => {
      const n = is.id === 'main' ? 16 : 10;
      for (let i = 0; i < n; i++) {
        const a = (i / n) * Math.PI * 2 + rand(is.x * 0.17 + i * 3.1) * 0.45;
        const rr = is.r * (1.12 + rand(i + 51 + is.x) * 0.5);
        skyDefs.push([is.x + Math.cos(a) * rr, -4 - rand(i + 7 + is.x) * 6.5, is.z + Math.sin(a) * rr * 0.85, 1.2 + rand(i + 13 + is.x) * 0.9]);
      }
    });
    skyDefs.push(
      [-230, -6, -200, 6.2], [90, -8, -235, 6.6], [250, -5, -80, 5.8], [-245, -6, 40, 6.0],
      [-130, -9, 220, 6.0], [80, -10, 225, 6.4], [0, -13, -210, 6.0], [215, -7, 150, 5.8],
    );
    skyDefs.forEach(([x, y, z, s]) => cloud(sky, t.cloud, x, y, z, s));
    stage.scene.add(sky);

    // ---------- 五座浮空岛台地 ----------
    art = landscape(stage.scene, 'ch1', HOUSES, streamX, BRIDGE, SPANS);
    ISLANDS.forEach(is => stage.scene.add(buildIslandMesh(is)));

    // ---------- 高山：贴在群岛四周与云海深处的雪峰 / 岩峰 ----------
    buildMountains();

    // ---------- 河流（仅主岛）+ 沙岸 + 流水水纹 + 涟漪 + 跌入云海的小瀑布 ----------
    clearBanks = plantBanks(stage.scene, streamX, RIVER_HALF_LEN, BRIDGE.z, 'ch1');
    ribbon(3.3, 0.016, 0xEEDFBC);
    ribbon(2.7, 0.032, 0x63C7E3, 0.96);
    // 两层顺流漂移的水纹（细长亮条 + 光点，给河面「流动」的方向感）
    flowOverlay(2.52, 0.044, 1.2, 16, 0.55, 0.68, 3.1);
    flowOverlay(2.2, 0.05, 0.85, 11, 0.34, 0.42, 8.7);
    for (let i = 0; i < 24; i++) {
      const z = -54 + i * 4.6 + rand(i + 3) * 1.6;
      const w = new THREE.Mesh(new THREE.RingGeometry(0.11, 0.16, 16), new THREE.MeshBasicMaterial({ color: 0xD8F4FB, transparent: true, opacity: 0.55, depthWrite: false, side: THREE.DoubleSide }));
      w.position.set(streamX(z) + (rand(i + 8) - 0.5) * 0.9, 0.052, z);
      w.rotation.x = -Math.PI / 2; w.scale.set(1.9, 1, 1);
      stage.scene.add(w);
      waterRings.push({ mesh: w, phase: rand(i + 17), speed: 0.8 + rand(i + 23) * 0.6, loop: false, baseX: 1.9, baseOpacity: 0.55 });
    }
    // 河水流到岛的两端，从崖边跌进云海：两道小瀑布（顶部白沫 + 水帘 + 底部水雾由云朵承担）
    buildFall(streamX(RIVER_HALF_LEN), RIVER_HALF_LEN + 1.25, 0.04, 9.8, 2.7, 0, 4.2);
    buildFall(streamX(-RIVER_HALF_LEN), -RIVER_HALF_LEN - 1.25, 0.04, 9.8, 2.7, Math.PI, 9.4);

    // ---------- 主岛河桥（修好后出现）+ 两条连岛吊桥（始终可走）----------
    thisBridge = buildBridge();
    thisBridge.visible = !!GameState.world_flags.bridge_repaired;
    stage.scene.add(thisBridge);
    SPANS.forEach(s => {
      s.mesh = buildSpan(s);
      stage.scene.add(s.mesh);
    });

    // ---------- 岛内山水：每岛高山 + 山腰溪槽 + 崖口瀑布 + 山脚小池，以及高大的多层小屋 ----------
    buildLandscape();

    // ---------- 地标 ----------
    buildAltar();
    buildTreehouse();
    buildWindmill();
    buildMine();
    buildLake();
    buildObservatory();
    buildPinwheel();
    buildTrials();
    buildMists();

    // ---------- 装饰散落（五座岛各自一套植被 / 花色调色板）----------
    const scenery = {};
    ISLANDS.forEach(is => { scenery[is.id] = scatterIsland(is, SCENERY[is.id] || {}); });
    art.finish();
    const allTrees = ISLANDS.flatMap(is => scenery[is.id].trees);
    const avoidByIsland = Object.fromEntries(ISLANDS.map(is => [is.id, scenery[is.id].pts]));

    // ---------- NPC ----------
    const F = GameState.world_flags;
    const npcDefs = [
      [DIALOGS.owl_altar(F.altar_lit, GameState.hero_custom_name), 'owl', NPCS.owl, 'owl_altar', '猫头鹰爷爷'],
      [DIALOGS.beaver_bridge(F.bridge_repaired), 'beaver', NPCS.beaver, 'beaver_bridge', '河狸木匠'],
      [DIALOGS.lark_minecart(F.cart_cleared), 'lark', NPCS.lark, 'lark_minecart', '百灵鸟歌手'],
      [DIALOGS.fog_boss(F.boss_defeated), 'boss', NPCS.boss, 'fog_boss', F.boss_defeated ? '清醒小云兽' : '迷糊小云兽'],
      [DIALOGS.deer_windmill(!!F.windmill_spun), 'deer', NPCS.deer, 'deer_windmill', '风铃小鹿'],
      [DIALOGS.mechcoon_outpost(!!F.mechcoon_met), 'mechcoon', NPCS.mechcoon, 'mechcoon_outpost', '发条小狸猫'],
      [DIALOGS.frog_starlake(!!F.frog_met), 'frog', NPCS.frog, 'frog_starlake', '星湖小蛙'],
      [DIALOGS.sheep_pinwheel(!!F.sheep_met), 'sheep', NPCS.sheep, 'sheep_pinwheel', '棉花小羊'],
    ];
    npcDefs.forEach(([dlg, kind, pos, id, label]) => {
      const c = buildCritter(kind, { scale: kind === 'boss' ? 0.82 : 0.9 });
      c.root.position.set(pos.x, 0, pos.z); stage.scene.add(c.root);
      c.root.rotation.y = kind === 'boss' ? -0.35 : kind === 'mechcoon' ? -0.22 : kind === 'deer' ? 0.28 : 0.35;
      npcs[kind] = c;
      colliders.push({ x: pos.x, z: pos.z, r: 0.75 * (kind === 'boss' ? 0.82 : 0.9) });
      const lbl = textSprite(c.root, label, {
        size: 38, pad: 13, scale: 0.5, bg: 'rgba(255,253,246,0.94)', border: '#E4D6BC', borderW: 6, color: '#3F5A4B',
      });
      lbl.position.set(0, 3.05, 0);
      register(c.root, id, { x: pos.x, z: pos.z }, 2.3);
    });

    // ---------- 橡果（五座岛共 38 枚）----------
    ACORN_SPAWNS.forEach((p, i) => {
      const g = new THREE.Group();
      ball(g, 0xD99A5C, [0.2, 0.29, 0.2], [0, 0.35, 0]);
      ball(g, 0xE8B57A, [0.1, 0.12, 0.06], [0.07, 0.33, 0.16], false); // 高光
      ball(g, 0x8C5C36, [0.25, 0.17, 0.25], [0, 0.58, 0]);            // 橡果帽
      cylinder(g, 0x7A4E2C, 0.028, 0.036, 0.1, [0, 0.74, 0], 6);
      const glow = new THREE.Mesh(new THREE.CircleGeometry(0.5, 20), new THREE.MeshBasicMaterial({ color: 0xFFE9A6, transparent: true, opacity: 0.55, depthWrite: false }));
      glow.rotation.x = -Math.PI / 2; glow.position.y = 0.035; g.add(glow);
      g.position.set(p.x, 0, p.z); stage.scene.add(g);
      const taken = i < (params.acornsTaken || 0);
      g.visible = !taken;
      acorns.push({ group: g, pos: p, taken });
      floaters.push({ obj: g, type: 'spin', amp: 0.07, speed: 2.0, phase: i * 1.7, baseY: 0 });
      register(g, '__acorn__' + i, p, 1.0);
    });

    // ---------- 散落知识点（五岛：河面 / 草地 / 树上 / 云朵，稀疏安静，位置与内容每次随机）----------
    knowledge = new KnowledgeField(stage.scene, {
      groundY,
      trees: allTrees,
      avoidByIsland,
      guards: [
        ...Object.values(NPCS).map(n => ({ x: n.x, z: n.z, reach: 5.6, r: 1.9 })),
        { x: LANDMARKS.treehouse.x, z: LANDMARKS.treehouse.z, reach: 10.5, r: 3.0 },
        { x: LANDMARKS.windmill.x, z: LANDMARKS.windmill.z, reach: 11.0, r: 3.4 },
        { x: LANDMARKS.mine.x, z: LANDMARKS.mine.z, reach: 9.0, r: 3.8 },
        { x: LANDMARKS.altar.x, z: LANDMARKS.altar.z, reach: 7.0, r: 2.8 },
        { x: LANDMARKS.observatory.x, z: LANDMARKS.observatory.z, reach: 10.5, r: 3.2 },
        { x: LANDMARKS.pinwheel.x, z: LANDMARKS.pinwheel.z, reach: 9.2, r: 3.0 },
        { x: LAKE.x, z: LAKE.z, reach: 8.0, r: LAKE.r },
        ...TRIALS.map(t => ({ x: t.x, z: t.z, reach: 7.5, r: 3.0 })),
      ],
      respawnMs: KNOW_RESPAWN_MS,
      respawnChance: KNOW_RESPAWN_CHANCE,
      onReward: (k, it) => {
        const n = GameState.addStardust(1);
        const gy = groundY(it.pos.x, it.pos.z);
        stage.particles.burst(new THREE.Vector3(it.pos.x, gy + 0.85, it.pos.z), 0xFFD45C, 12);
        if (hero) hero.cheer(0.8);
        GameState.recordLearn(DOMAIN_BY_SUBJECT[k.subject] || 'chinese', 1);
        GameState.feedVitality(6, 'knowledge');
        refreshHUD();
        toast(`答对啦！获得 ✨ 星尘结晶 ×1，灵兽口粮到手（共 ${n} 个）`);
      },
    });
    knowledge.items.forEach(it => {
      clickable.push({ obj: it.root, id: it.key, pos: it.pos, projY: it.projY, radius: 1.7 });
    });

    // ---------- 环境小生命：蹦跳的小动物 + 花丛上空的小蝴蝶 ----------
    buildAmbientLife(scenery);

    // ---------- 主角 + 宠物 + 角色物理控制器 ----------
    hero = buildCritter(GameState.hero_id, {
      hat: GameState.equipped_hat, scale: 0.78, maxSpeed: 6.2,
      onStep: (side) => {
        if (!ctrl) return;
        Audio.step(side);
        stage.particles.puff(new THREE.Vector3(ctrl.pos.x, ctrl.y + 0.06, ctrl.pos.z), 0xFFF3D9, 2);
      },
    });
    hero.root.position.set(spawn.x, 0, spawn.z); stage.scene.add(hero.root);
    pet = buildSpirit(GameState.active_pet_id, 0.58);
    pet.root.position.set(spawn.x - 0.9, 1.15, spawn.z + 0.5); stage.scene.add(pet.root);

    ctrl = new CharacterController({ x: spawn.x, z: spawn.z, radius: 0.4, heading: 0 });
    ctrl.obstacles = colliders;
    window.__owColliders = colliders;
    ctrl.groundFn = groundY;
    ctrl.constrain = constrain;
    // 若出生点恰好压到障碍，推出到最近的可站位置
    ctrl.setGoal(spawn.x, spawn.z);
    ctrl.pos.copy(ctrl.goal);
    ctrl.clearGoal();
    hero.root.position.set(ctrl.pos.x, 0, ctrl.pos.z);
    pet.root.position.set(ctrl.pos.x + 1.25, 1.28, ctrl.pos.z - 0.45);

    // 接触阴影
    const shTex = softShadowTexture();
    thisShadow = new THREE.Mesh(new THREE.PlaneGeometry(2.0, 2.0), new THREE.MeshBasicMaterial({ map: shTex, transparent: true, depthWrite: false, opacity: 0.8 }));
    thisShadow.rotation.x = -Math.PI / 2; thisShadow.position.y = 0.05; stage.scene.add(thisShadow);

    // 当前目标头顶星标
    buildMarker();
    // 点击走步箭头指引
    guide = new WalkGuide(stage.scene, { groundY });

    // 相机初始位置（跟着主角所在位置，五座岛通用）
    view.follow(ctrl, 0, true);

    buildHUD();
    // 灵兽进食广播：任何地方喂活力（知识小问答 / 橡果 / 地标 / 试炼 / 谜题 / Boss）都会让伙伴开心吃东西
    addEventListener('sbw:feed', onFeed);
    // 调试 / 自动化：立即在主角附近生成一个闲逛副本信标并（默认）触发对话
    window.__owTriggerDungeon = (id, openDialog = true) => {
      if (disposed || collapsed) return null;
      const res = spawnDungeonBeacon(id || null);
      if (res && openDialog) triggerDungeonBeacon(res.id);
      return res;
    };
    canvasClick = (e) => onPointer(e);
    // 自动化测试：把主角挪到指定位置并让镜头立即跟上（大世界里点位可能在画面外）
    window.__owTeleport = (x, z) => {
      if (ctrl.clearGoal) ctrl.clearGoal();
      ctrl.pos.set(x, ctrl.pos.y, z);
      ctrl.vel.set(0, 0);
      ctrl.y = groundY(x, z);
      view.follow(ctrl, 0, true);
      return { x: ctrl.pos.x, z: ctrl.pos.z };
    };
    // 调试 / 自动化：在指定落点投下一颗星陨（可选 { warn, fall } 秒数）并返回落点
    window.__owDropMeteor = (x, z, opts) => spawnMeteorAt(x, z, opts || {});
    canvasMove = (e) => onHover(e);
    document.getElementById('app').addEventListener('pointerdown', canvasClick);
    document.getElementById('app').addEventListener('pointermove', canvasMove);
    keyDown = (e) => {
      const tag = (e.target && e.target.tagName) || '';
      if (tag === 'INPUT' || tag === 'TEXTAREA') return;
      if (storyEl || (e.code === 'Space' && e.target?.matches?.('button:focus-visible'))) return;
      if (e.code === 'Space') {
        e.preventDefault();
        if (!modalOpen && !collapsed && !storyEl && ctrl && ctrl.jump()) Audio.chime(2);
        return;
      }
      if (['KeyW', 'KeyA', 'KeyS', 'KeyD', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].includes(e.code)) {
        e.preventDefault();
        keys.add(e.code);
      }
    };
    keyUp = (e) => keys.delete(e.code);
    addEventListener('keydown', keyDown);
    addEventListener('keyup', keyUp);
    refreshHUD();
    // 调试/测试：世界地理概览 + 屏幕坐标对应的最前可点对象 id（与点击拾取同一套射线逻辑，避免自动化误点遮挡物）
    window.__owWorld = {
      islands: ISLANDS.map(i => ({ id: i.id, name: i.name, x: i.x, z: i.z, r: i.r, edge: i.edge })),
      spans: SPANS.map(s => ({ id: s.id, island: s.island, mainZone: s.mainZone, a: s.a, b: s.b, ax: s.ax, az: s.az, bx: s.bx, bz: s.bz, half: s.half, baseY: s.baseY, archY: s.archY })),
      npcs: NPCS,
      lake: LAKE,
      colliders: colliders.length,
    };
    window.__owPick = (sx, sy) => {
      mouse.x = (sx / innerWidth) * 2 - 1; mouse.y = -(sy / innerHeight) * 2 + 1;
      raycaster.setFromCamera(mouse, stage.camera);
      const hits = raycaster.intersectObjects(activeObjs(), true);
      if (!hits.length) return null;
      const item = clickable.find(c => isDescendant(hits[0].object, c.obj));
      return item ? item.id : null;
    };
    if (params.victory) { toast(params.victory, 3600); Audio.worldUnlock(); }
  }

  // ---------- 岛屿台地（通用：草顶 + 两层土崖 + 岩底 + 倒锥尖 + 崖边石块）----------
  function buildIslandMesh(is) {
    const g = new THREE.Group();
    g.position.set(is.x, 0, is.z);
    const R = is.r, seg = is.id === 'main' ? 72 : (R >= 20 ? 56 : 44);
    art.ground(g, is, seg);
    const cliff = new THREE.Mesh(new THREE.CylinderGeometry(R + 0.1, R * 0.727, 2.6, seg), toonMat(is.cliffColor));
    cliff.position.y = -1.72; g.add(cliff);
    const cliff2 = new THREE.Mesh(new THREE.CylinderGeometry(R * 0.727, R * 0.558, 1.6, 40), toonMat(is.cliff2Color));
    cliff2.position.y = -3.8; g.add(cliff2);
    const rockBase = new THREE.Mesh(new THREE.CylinderGeometry(R * 0.558, R * 0.169, 5.2, 30), toonMat(is.baseColor));
    rockBase.position.y = -7.2; g.add(rockBase);
    const tip = new THREE.Mesh(new THREE.ConeGeometry(R * 0.169, 3.4, 16), toonMat(is.tipColor));
    tip.rotation.x = Math.PI; tip.position.y = -11.5; g.add(tip);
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

  // ---------- 河流带状网格（主岛）----------
  function ribbon(w, y, color, opacity = 1) {
    const pos = [], idx = [];
    let i = 0;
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

  // ---------- 主岛木桥（横跨河流，沿 x 方向）----------
  function buildBridge() {
    const g = new THREE.Group();
    g.position.set(streamX(BRIDGE.z), 0, BRIDGE.z);
    for (let i = -2; i <= 2; i++) box(g, i % 2 ? 0xD7A05C : 0xCE9550, [1.02, 0.16, 1.7], [i * 1.0, 0.16, 0]);
    [-0.86, 0.86].forEach(z => {
      box(g, 0x9C6B3B, [5.4, 0.12, 0.14], [0, 0.36, z]);
      [-2.5, -1.25, 0, 1.25, 2.5].forEach(x => box(g, 0x8F5F33, [0.14, 0.86, 0.14], [x, 0.62, z]));
    });
    g.userData.isBridge = true;
    return g;
  }

  // 两点之间的细杆（吊桥绳索），几何沿向量对齐
  function strut(parent, color, x1, y1, z1, x2, y2, z2, r = 0.032) {
    const a = new THREE.Vector3(x1, y1, z1), b = new THREE.Vector3(x2, y2, z2);
    const len = a.distanceTo(b);
    const m = new THREE.Mesh(new THREE.CylinderGeometry(r, r, len, 6), toon(color));
    m.position.copy(a).add(b).multiplyScalar(0.5);
    m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), b.clone().sub(a).normalize());
    parent.add(m);
    return m;
  }

  // ---------- 连岛吊桥（木板拱桥 + 两侧立柱绳索；局部 +z 沿桥向，起点在 a 端）----------
  function buildSpan(s) {
    const g = new THREE.Group();
    g.position.set(s.ax, 0, s.az);
    g.rotation.y = Math.atan2(s.ux, s.uz);
    const L = s.len, W = s.half * 2 + 0.26;
    const planks = Math.max(6, Math.round(L / 0.44));
    for (let i = 0; i < planks; i++) {
      const u = (i + 0.5) / planks;
      const z = u * L;
      const deck = s.baseY + s.archY * Math.sin(Math.PI * u);
      box(g, i % 2 ? s.deckA : s.deckB, [W, 0.11, 0.39], [0, deck - 0.055, z]);
    }
    // 两侧立柱 + 绳索（顶部连成弧线）
    const postU = [0.03, 0.26, 0.5, 0.74, 0.97];
    [-1, 1].forEach(side => {
      const lat = side * (s.half + 0.05);
      let prev = null;
      postU.forEach(u => {
        const z = u * L;
        const deck = s.baseY + s.archY * Math.sin(Math.PI * u);
        cylinder(g, s.post, 0.065, 0.085, 0.8, [lat, deck + 0.34, z], 8);
        const top = [lat, deck + 0.74, z];
        if (prev) strut(g, s.rope, prev[0], prev[1], prev[2], top[0], top[1], top[2], 0.032);
        prev = top;
        // 小吊绳（立柱顶到桥面边的短绳）
        strut(g, s.rope, lat * 0.9, deck - 0.02, z, lat, deck + 0.74, z, 0.024);
      });
    });
    // 两端落脚木板（衔接岛面）
    [[-0.42, 0], [L + 0.42, 0]].forEach(([z, yy]) => box(g, s.post, [W + 0.2, 0.1, 0.42], [0, s.baseY - 0.05 + yy, z]));
    return g;
  }

  // ---------- 五座岛的装饰调色板与通用撒点 ----------
  // 岛变大了，树反而更少更疏（留出大片草地与远景视野），把「其它元素」补足：
  // 小池塘 / 蘑菇 / 树桩 / 倒木 / 干草堆 / 矿石堆 / 小长椅 / 灌木 / 石头 / 大片野花 / 特色小风车与蒲公英
  const SCENERY = {
    main: {
      seed: 100, treeN: 40, treeMinR: 6.0, treeMaxR: 61.8, pineRatio: 0.5,
      treeCols: [0x5CA85E, 0x6BB662, 0x4F9A68, 0x7AC16A],
      bushN: 32, rockN: 22, flowerN: 300,
      flowerCols: [0xFF8FA8, 0xFFD24A, 0xFFFFFF, 0xC6A6F0, 0xFFB07A],
      ponds: [{ x: -40, z: 14, r: 3.2 }],
      extras: { pinwheelN: 5, mushroomN: 14, stumpN: 7, logN: 6, benchN: 6 },
    },
    west: {
      seed: 700, treeN: 20, treeMinR: 5.8, treeMaxR: 42.2, pineRatio: 1.25,
      treeCols: [0xFFB3C7, 0xFFC3AE, 0xF7A8C6, 0x9BD68F, 0xFFD2DC],
      bushN: 16, rockN: 12, flowerN: 260,
      flowerCols: [0xFF8FB0, 0xFFD76A, 0xFFFFFF, 0xD9B6FF, 0xFFB38A],
      ponds: [{ x: -104, z: 8, r: 2.8 }],
      extras: { mushroomN: 10, stumpN: 4, benchN: 4 },
    },
    east: {
      seed: 1500, treeN: 22, treeMinR: 5.8, treeMaxR: 44.2, pineRatio: 0.45,
      treeCols: [0x7FAE6B, 0x9BBE72, 0xC7A257, 0x6FA26A, 0xE0B15E],
      bushN: 16, rockN: 32, crystalN: 26, flowerN: 90,
      flowerCols: [0xFFC94A, 0xFFF1D0, 0xFFA45C],
      extras: { oreN: 18, logN: 4, mushroomN: 5, benchN: 3 },
    },
    north: {
      seed: 2300, treeN: 18, treeMinR: 5.8, treeMaxR: 40.2, pineRatio: 0.28,
      treeCols: [0x6FBFAE, 0x86CFC6, 0x5FAFA4, 0x9AD6C0, 0x7FC2A8],
      bushN: 14, rockN: 14, crystalN: 11, flowerN: 120,
      flowerCols: [0xBFEFF2, 0xFFF6C8, 0xFFFFFF, 0xA9C8FF],
      extras: { starN: 32, mushroomN: 10, stumpN: 4, benchN: 4 },
    },
    south: {
      seed: 3100, treeN: 16, treeMinR: 5.8, treeMaxR: 38.2, pineRatio: 1.15,
      treeCols: [0xF2C96B, 0xE8D27A, 0xD9C46A, 0x9BD68F, 0xF7D98A],
      bushN: 14, rockN: 9, flowerN: 200,
      flowerCols: [0xFFF9E8, 0xFFE27A, 0xFFB7D0, 0xFFFFFF, 0xFFD0A0],
      ponds: [{ x: -20, z: 124, r: 2.8 }],
      extras: { pinwheelN: 8, puffN: 32, hayN: 12, mushroomN: 5, benchN: 4 },
    },
  };

  // 小花 / 小道具不投影（影子靠树、石头、地标与角色就够；省掉上千个阴影投射体，低端设备更流畅）
  const noCast = (o) => o.traverse(c => { if (c.isMesh) c.castShadow = false; });
  // 低模小球：草丛里的小花 / 蘑菇 / 荷叶等小东西用 8x6 球，一笔面数省下近九成（大世界花草上百株，合计能少几十万三角面）
  const LOW_SPHERE = new THREE.SphereGeometry(1, 8, 6);
  function lowBall(parent, color, scale, pos, outline = false) {
    const m = new THREE.Mesh(LOW_SPHERE, toon(color));
    m.scale.set(scale[0], scale[1], scale[2]); m.position.set(pos[0], pos[1], pos[2]);
    if (outline) { const o = new THREE.Mesh(LOW_SPHERE, toon(0x2E2A26)); o.scale.set(1.06, 1.06, 1.06); m.add(o); }
    parent.add(m);
    return m;
  }
  // 低模小花（同 flower() 的造型：细茎 + 花盘 + 花心，不用 24x18 球也不描边）
  function lowFlower(parent, x, z, color = 0xFF8FA8, s = 1) {
    const g = new THREE.Group();
    const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.03, 0.22, 5), toon(0x6BB162));
    stem.position.y = 0.11; g.add(stem);
    lowBall(g, color, [0.105, 0.075, 0.105], [0, 0.26, 0]);
    lowBall(g, 0xFFE27A, [0.045, 0.05, 0.045], [0, 0.3, 0]);
    g.position.set(x, 0, z); g.scale.setScalar(s);
    parent.add(g);
    return g;
  }
  // 一座岛上所有要避开的点（地标 / 小伙伴 / 吊桥落脚点 / 橡果 / 星湖 / 出生点）
  function islandAvoid(is) {
    const pts = [];
    const near = (p, extra = 0) => Math.hypot(p.x - is.x, p.z - is.z) <= is.edge + extra;
    for (const lm of Object.values(LANDMARKS)) if (near(lm)) pts.push([lm.x, lm.z, 3.2]);
    for (const n of Object.values(NPCS)) if (near(n)) pts.push([n.x, n.z, 2.4]);
    for (const sp of SPANS) {
      for (const [px, pz] of [[sp.ax, sp.az], [sp.bx, sp.bz]]) {
        if (Math.hypot(px - is.x, pz - is.z) <= is.edge + 0.5) pts.push([px, pz, 2.6]);
      }
    }
    for (const a of ACORN_SPAWNS) if (near(a)) pts.push([a.x, a.z, 1.0]);
    if (is.id === 'north') pts.push([LAKE.x, LAKE.z, LAKE.r + 1.6]);
    if (is.id === 'main') pts.push([spawn.x, spawn.z, 2.2], [NPCS.beaver.x, NPCS.beaver.z, 2.4], [0, 0.5, 3.4]);
    return pts;
  }

  // 通用撒点：树 / 灌木 / 石头 / 晶石 / 花 / 特色小装饰（位置固定种子，保证每次进世界长得一样）
  function scatterIsland(is, cfg) {
    // 避让点 = 地标/NPC/桥头/橡果/星湖/池塘 + 岛内高山/溪流/瀑布/房屋
    const pts = islandAvoid(is).concat(featureAvoidPts(is));
    const trees = [];
    const flowers = [];
    // 小池塘（每岛 0~1 个）：筑在草地上，水面微光流动、岸边一圈石头、荷叶与芦苇，挡路
    const ponds = cfg.ponds || [];
    ponds.forEach(p => pts.push([p.x, p.z, p.r + 1.35]));
    ponds.forEach((p, i) => {
      pond(stage.scene, p.x, p.z, p.r, cfg.seed + i * 17);
      colliders.push({ x: p.x, z: p.z, r: p.r * 0.92 });
      pondList.push({ x: p.x, z: p.z, r: p.r });
    });
    const ok = (x, z, pad) => {
      const dx = x - is.x, dz = z - is.z;
      if (Math.hypot(dx, dz) > is.edge - 0.65 - pad) return false;
      if (is.id === 'main') {
        if (Math.abs(x - streamX(z)) < 3.2 + pad) return false;                 // 河面与河岸留空
        if (Math.abs(x - streamX(BRIDGE.z)) < 4.4 && Math.abs(z - BRIDGE.z) < 1.8) return false; // 河桥两头留空
      }
      if (is.id === 'north' && Math.hypot(x - LAKE.x, z - LAKE.z) < LAKE.r + 1.5 + pad) return false;
      for (const [px, pz, pr] of pts) if (Math.hypot(x - px, z - pz) < pr + pad) return false;
      return true;
    };
    const polar = (seed, i, rMin, rMax) => {
      const a = rand(seed + i * 1.7) * Math.PI * 2;
      const r = rMin + Math.sqrt(rand(seed + i * 2.3 + 31)) * (rMax - rMin);
      return [is.x + Math.cos(a) * r, is.z + Math.sin(a) * r];
    };
    // 树（稀疏：株距 ≥ 3.4m，留出大片空草地给其它元素）
    for (let i = 0, placed = 0; i < 2600 && placed < (cfg.treeN || 0); i++) {
      const [x, z] = polar(cfg.seed, i, cfg.treeMinR || 4, cfg.treeMaxR || (is.edge - 3));
      if (!ok(x, z, 1.3)) continue;
      if (trees.some(t => Math.hypot(t.x - x, t.z - z) < 4.0)) continue;
      const kind = rand(cfg.seed + i + 77) > (cfg.pineRatio != null ? cfg.pineRatio : 0.6) ? 'pine' : 'round';
      const s = 0.92 + rand(cfg.seed + i + 141) * 0.55;
      const color = cfg.treeCols[placed % cfg.treeCols.length];
      art.tree(x, z, { scale: s, kind, color });
      colliders.push({ x, z, r: 0.86 * s });
      trees.push({ x, z, s, kind, island: is.id });
      pts.push([x, z, 2.4]); placed++;
    }
    // 灌木
    for (let i = 0, n = 0; i < 1600 && n < (cfg.bushN || 0); i++) {
      const [x, z] = polar(cfg.seed + 400, i, 1.6, is.edge - 2.2);
      if (!ok(x, z, 0.4)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 1.8)) continue;
      const bs = 0.72 + rand(cfg.seed + i + 631) * 0.42;
      art.bush(x, z, { scale: bs, flower: n % 3 === 0 ? cfg.flowerCols[n % cfg.flowerCols.length] : null, rot: rand(i) * 6 });
      colliders.push({ x, z, r: 0.46 * bs });
      pts.push([x, z, 1.0]); n++;
    }
    // 石头
    for (let i = 0, n = 0; i < 1200 && n < (cfg.rockN || 0); i++) {
      const [x, z] = polar(cfg.seed + 800, i, 1.8, is.edge - 2.4);
      if (!ok(x, z, 0.2)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 1.7)) continue;
      const rs = 0.55 + rand(cfg.seed + i + 1000) * 0.5;
      art.rock(x, z, { scale: rs, rot: rand(i) * 6, color: n % 2 ? 0xC3B9AE : 0xA9A3A6 });
      colliders.push({ x, z, r: 0.58 * rs });
      pts.push([x, z, 1.1]); n++;
    }
    // 晶石簇（东岛矿脉 / 北岛星湖畔）
    for (let i = 0, n = 0; i < 1200 && n < (cfg.crystalN || 0); i++) {
      const [x, z] = polar(cfg.seed + 1300, i, 2.0, is.edge - 3.2);
      if (!ok(x, z, 0.5)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 1.6)) continue;
      const cs = 0.62 + rand(cfg.seed + i + 1500) * 0.55;
      crystal(stage.scene, x, z, cs, n % 3 === 0 ? 0x9FD6F2 : 0x7FE0DC);
      colliders.push({ x, z, r: 0.3 * cs });
      pts.push([x, z, 0.9]); n++;
    }
    // ---------- 其它景观元素：蘑菇 / 树桩 / 倒木 / 干草堆 / 矿石堆（让岛上不只是树）----------
    const ex = cfg.extras || {};
    // 蘑菇（彩色小伞，不挡路）
    const mushCols = [0xE8604C, 0xF29A4B, 0xC77DDA, 0xF2B84B, 0xE8604C];
    for (let i = 0, n = 0; i < 900 && n < (ex.mushroomN || 0); i++) {
      const [x, z] = polar(cfg.seed + 3300, i, 2.4, is.edge - 2.6);
      if (!ok(x, z, 0.1)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 0.9)) continue;
      mushroom(stage.scene, x, z, 0.85 + rand(i + 3360) * 0.55, mushCols[n % mushCols.length]);
      pts.push([x, z, 0.45]); n++;
    }
    // 树桩
    for (let i = 0, n = 0; i < 500 && n < (ex.stumpN || 0); i++) {
      const [x, z] = polar(cfg.seed + 3600, i, 3.4, is.edge - 3.2);
      if (!ok(x, z, 0.5)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 1.4)) continue;
      const ss = 0.85 + rand(i + 3660) * 0.4;
      stump(stage.scene, x, z, ss);
      colliders.push({ x, z, r: 0.4 * ss });
      pts.push([x, z, 1.0]); n++;
    }
    // 倒木
    for (let i = 0, n = 0; i < 400 && n < (ex.logN || 0); i++) {
      const [x, z] = polar(cfg.seed + 3900, i, 4.0, is.edge - 3.6);
      if (!ok(x, z, 0.6)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 1.7)) continue;
      const ls = 0.85 + rand(i + 3960) * 0.35;
      log(stage.scene, x, z, ls, rand(i + 3980) * 3.14);
      colliders.push({ x, z, r: 0.62 * ls });
      pts.push([x, z, 1.3]); n++;
    }
    // 干草堆（牧坡）
    for (let i = 0, n = 0; i < 500 && n < (ex.hayN || 0); i++) {
      const [x, z] = polar(cfg.seed + 4200, i, 3.4, is.edge - 3.4);
      if (!ok(x, z, 0.6)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 1.8)) continue;
      const hs = 0.8 + rand(i + 4260) * 0.32;
      hayPile(stage.scene, x, z, hs);
      colliders.push({ x, z, r: 0.55 * hs });
      pts.push([x, z, 1.3]); n++;
    }
    // 矿石堆（矿山）
    for (let i = 0, n = 0; i < 500 && n < (ex.oreN || 0); i++) {
      const [x, z] = polar(cfg.seed + 4500, i, 3.2, is.edge - 3.2);
      if (!ok(x, z, 0.5)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 1.6)) continue;
      const os = 0.75 + rand(i + 4560) * 0.45;
      orePile(stage.scene, x, z, os, i + 4570);
      colliders.push({ x, z, r: 0.45 * os });
      pts.push([x, z, 1.0]); n++;
    }
    // 花丛（不挡路，允许成片）
    for (let i = 0, n = 0; i < 3000 && n < (cfg.flowerN || 0); i++) {
      const [x, z] = polar(cfg.seed + 1600, i, 1.0, is.edge - 1.0);
      if (!ok(x, z, -0.4) || art.onRoad(x,z)) continue;
      if (pts.some(([px, pz, pr]) => Math.hypot(x - px, z - pz) < pr * 0.75)) continue;
      const fs = 0.8 + rand(cfg.seed + i + 1800) * 0.45;
      const fg = lowFlower(stage.scene, x, z, cfg.flowerCols[n % cfg.flowerCols.length], fs);
      swayFlowers.push({ obj: fg, phase: rand(cfg.seed + i + 1900) * 6.28, amp: 0.1 + rand(cfg.seed + i + 1950) * 0.1, speed: 1.3 + rand(cfg.seed + i + 1990) * 0.9 });
      flowers.push({ x, z });
      n++;
    }
    // 特色小装饰
    // 小长椅（面朝草地，不挡路）
    for (let i = 0, n = 0; i < 300 && n < (ex.benchN || 0); i++) {
      const [x, z] = polar(cfg.seed + 4800, i, 4.5, is.edge - 4.2);
      if (!ok(x, z, 0.9)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 1.5)) continue;
      bench(stage.scene, x, z, rand(i + 4860) * 6.28, i % 2 ? 0xC89B6A : 0xB98F63);
      n++;
    }
    // 小风车（会转，不挡路）
    for (let i = 0, n = 0; i < 400 && n < (ex.pinwheelN || 0); i++) {
      const [x, z] = polar(cfg.seed + 2000, i, 2.6, is.edge - 3.2);
      if (!ok(x, z, 0.4)) continue;
      if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 1.9)) continue;
      const cols = ex.pinwheelCols || [0xFF8FB0, 0xFFD24A, 0x8FD3F2, 0x9EDB8A, 0xC6A6F0];
      const hub = miniPinwheel(stage.scene, x, z, 0.8 + rand(i + 2110) * 0.35, cols[n % cols.length]);
      spinners.push({ obj: hub, speed: 1.3 + rand(i + 2220) * 1.4, phase: rand(i + 2330) * 6.28 });
      pts.push([x, z, 1.0]); n++;
    }
    // 蒲公英绒球（南岛）
    for (let i = 0, n = 0; i < 700 && n < (ex.puffN || 0); i++) {
      const [x, z] = polar(cfg.seed + 2400, i, 1.4, is.edge - 1.4);
      if (!ok(x, z, -0.2)) continue;
      const dg = dandelion(stage.scene, x, z, 0.8 + rand(i + 2510) * 0.4);
      noCast(dg);
      swayFlowers.push({ obj: dg, phase: rand(i + 2550) * 6.28, amp: 0.15 + rand(i + 2570) * 0.07, speed: 1.1 + rand(i + 2590) * 0.6 });
      n++;
    }
    // 星草（北岛：湖边的微光小草）
    for (let i = 0, n = 0; i < 700 && n < (ex.starN || 0); i++) {
      const [x, z] = polar(cfg.seed + 2700, i, 1.4, is.edge - 2.0);
      if (!ok(x, z, -0.2)) continue;
      const sg = starGrass(stage.scene, x, z, 0.8 + rand(i + 2810) * 0.5);
      noCast(sg);
      swayFlowers.push({ obj: sg, phase: rand(i + 2850) * 6.28, amp: 0.13 + rand(i + 2870) * 0.06, speed: 1.2 + rand(i + 2890) * 0.6 });
      n++;
    }
    return { pts, trees, flowers };
  }

  // ---------- 岛上的「其它元素」：小池塘 / 蘑菇 / 树桩 / 倒木 / 干草堆 / 矿石堆 / 小长椅 ----------
  function pond(parent, x, z, r, seed = 1) {
    const g = new THREE.Group(); g.position.set(x, 0, z);
    const map = waterTexture('lake', 40 + seed * 0.017);
    map.repeat.set(1.4, 1.4);
    const water = new THREE.Mesh(new THREE.CircleGeometry(r, 26), new THREE.MeshToonMaterial({ color: 0x7ED3E8, map }));
    water.rotation.x = -Math.PI / 2; water.position.y = 0.035; water.receiveShadow = true; g.add(water);
    flows.push({ map, speed: 0.035 });
    const rim = new THREE.Mesh(new THREE.RingGeometry(r, r + 0.55, 26), toonMat(0xD8C79E));
    rim.rotation.x = -Math.PI / 2; rim.position.y = 0.02; rim.receiveShadow = true; g.add(rim);
    // 岸边一圈圆石
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * Math.PI * 2 + rand(seed + i) * 0.3;
      const rr = r + 0.34 + rand(seed + i + 3) * 0.12;
      const st = lowBall(g, i % 2 ? 0xC3B9AE : 0xADA6A5, [0.32 + rand(seed + i + 5) * 0.12, 0.2, 0.27], [Math.cos(a) * rr, 0.12, Math.sin(a) * rr]);
      st.rotation.y = a + 3.14;
    }
    // 荷叶 + 小荷花
    for (let i = 0; i < 3; i++) {
      const a = rand(seed + i + 11) * 6.28, rr = r * (0.25 + rand(seed + i + 13) * 0.45);
      const pad = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 0.03, 12), toonMat(0x6BBF6A));
      pad.position.set(Math.cos(a) * rr, 0.07, Math.sin(a) * rr); pad.scale.x = 1.15; g.add(pad);
    }
    lowBall(g, 0xFFC1D6, [0.14, 0.08, 0.14], [r * 0.2, 0.14, -r * 0.15]);
    // 芦苇丛
    for (let i = 0; i < 4; i++) {
      const a = 2.2 + i * 0.22 + rand(seed + i + 21) * 0.12;
      const rx = Math.cos(a) * (r - 0.15), rz = Math.sin(a) * (r - 0.15);
      const reed = new THREE.Mesh(new THREE.CylinderGeometry(0.025, 0.035, 0.75 + rand(seed + i + 23) * 0.3, 5), toon(0x8CBF6A));
      reed.position.set(rx, 0.42, rz); g.add(reed);
      lowBall(g, 0x9A6B4A, [0.045, 0.13, 0.045], [rx, 0.82, rz]);
    }
    parent.add(g); noCast(g);
    return g;
  }

  // 彩色小蘑菇（不挡路）
  function mushroom(parent, x, z, s = 1, color = 0xE8604C) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s);
    const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.075, 0.28, 7), toon(0xFBF1DC));
    stem.position.y = 0.14; g.add(stem);
    const cap = lowBall(g, color, [0.2, 0.13, 0.2], [0, 0.32, 0]);
    cap.castShadow = false;
    [[0.09, 0.36, 0.11], [-0.1, 0.35, 0.07], [0.02, 0.42, -0.06]].forEach(([dx, dy, dz]) => lowBall(g, 0xFFF7E6, [0.035, 0.02, 0.035], [dx, dy, dz]));
    g.rotation.y = rand(x * 0.7 + z * 1.3) * 6.28;
    parent.add(g); noCast(g);
    return g;
  }

  // 树桩
  function stump(parent, x, z, s = 1) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s);
    cylinder(g, 0x9A6B45, 0.22, 0.3, 0.38, [0, 0.19, 0], 10);
    const top = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.2, 0.04, 10), toonMat(0xE2C28D));
    top.position.y = 0.39; g.add(top);
    ball(g, 0x7FCF7A, [0.12, 0.05, 0.1], [0.13, 0.4, 0.08], false);
    parent.add(g); noCast(g); return g;
  }

  // 倒木
  function log(parent, x, z, s = 1, rot = 0) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s); g.rotation.y = rot;
    const body = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.22, 1.25, 10), toonMat(0x9A6B45));
    body.rotation.z = Math.PI / 2; body.position.y = 0.21; body.castShadow = true; g.add(body);
    [-0.64, 0.64].forEach(dx => {
      const end = new THREE.Mesh(new THREE.CylinderGeometry(0.165, 0.165, 0.03, 10), toonMat(0xE2C28D));
      end.rotation.z = Math.PI / 2; end.position.set(dx, 0.21, 0); g.add(end);
    });
    ball(g, 0x7FCF7A, [0.12, 0.05, 0.1], [0.1, 0.42, 0.02], false);
    parent.add(g); noCast(g); return g;
  }

  // 干草堆（牧坡）
  function hayPile(parent, x, z, s = 1) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s);
    cylinder(g, 0xEBC85E, 0.42, 0.52, 0.6, [0, 0.3, 0], 12);
    const dome = new THREE.Mesh(new THREE.SphereGeometry(0.5, 12, 8, 0, Math.PI * 2, 0, Math.PI / 2), toonMat(0xF2D77A));
    dome.scale.y = 0.8; dome.position.y = 0.6; g.add(dome);
    ball(g, 0xD9B24E, [0.09, 0.09, 0.09], [0, 1.06, 0], false);
    parent.add(g); noCast(g); return g;
  }

  // 矿石堆（矿山，带几点金砂）
  function orePile(parent, x, z, s = 1, seed = 1) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s);
    [[0, 0.24, 0, 0.36, 0xB58B5A], [0.34, 0.17, 0.12, 0.25, 0xA67C4E], [-0.3, 0.15, -0.1, 0.22, 0x9E8A78]].forEach(([dx, dy, dz, rr, cc], k) => {
      const m = new THREE.Mesh(new THREE.DodecahedronGeometry(rr, 0), toonMat(cc));
      m.position.set(dx, dy, dz); m.rotation.set(rand(seed + k) * 3, rand(seed + k + 2) * 3, 0); m.castShadow = true; g.add(m);
    });
    ball(g, 0xFFD86A, [0.09, 0.09, 0.07], [0.05, 0.42, 0.06], false);
    ball(g, 0xFFE99A, [0.055, 0.055, 0.045], [-0.14, 0.3, 0.16], false);
    parent.add(g); noCast(g); return g;
  }

  // 小长椅（不挡路）
  function bench(parent, x, z, rot = 0, color = 0xC89B6A) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = rot;
    box(g, color, [1.15, 0.09, 0.42], [0, 0.34, 0]);
    box(g, lightenHex(color, 0.18), [1.15, 0.34, 0.07], [0, 0.62, -0.2]);
    [-0.46, 0.46].forEach(dx => { box(g, 0x8F6A45, [0.09, 0.34, 0.36], [dx, 0.17, 0]); box(g, 0x8F6A45, [0.07, 0.42, 0.07], [dx, 0.52, -0.2]); });
    parent.add(g); noCast(g); return g;
  }

  // 小风车（返回可旋转的叶轮 hub）
  function miniPinwheel(parent, x, z, s = 1, color = 0xFF8FB0) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s);
    cylinder(g, 0xF1E7D2, 0.045, 0.06, 1.3, [0, 0.65, 0], 6);
    const hub = new THREE.Group(); hub.position.set(0, 1.32, 0.06); g.add(hub);
    ball(hub, 0xFFF3C4, [0.09, 0.09, 0.07], [0, 0, 0.04], false);
    for (let i = 0; i < 4; i++) {
      const arm = new THREE.Group(); arm.rotation.z = (i / 4) * Math.PI * 2; hub.add(arm);
      const b = box(arm, color, [0.2, 0.52, 0.035], [0.1, 0.28, 0.02]); b.rotation.z = 0.32;
    }
    parent.add(g);
    return hub;
  }

  // 蒲公英绒球（南岛点缀，不挡路；低模球）
  function dandelion(parent, x, z, s = 1) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s);
    const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.02, 0.03, 0.42, 5), toon(0x8FBF6A));
    stem.position.y = 0.21; g.add(stem);
    lowBall(g, 0xFFF9E8, [0.17, 0.17, 0.17], [0, 0.52, 0]);
    lowBall(g, 0xFFFFFF, [0.1, 0.1, 0.1], [0.14, 0.56, 0.06]);
    lowBall(g, 0xFFFFFF, [0.09, 0.09, 0.09], [-0.12, 0.55, -0.05]);
    parent.add(g);
    return g;
  }

  // 星草（北岛点缀，不挡路；低模球）
  function starGrass(parent, x, z, s = 1) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.scale.setScalar(s);
    const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.028, 0.34, 5), toon(0x6FB8A8));
    stem.position.y = 0.17; g.add(stem);
    lowBall(g, 0xD8F6FF, [0.085, 0.085, 0.085], [0, 0.38, 0]);
    lowBall(g, 0xFFF3B0, [0.045, 0.045, 0.045], [0, 0.4, 0.02]);
    parent.add(g);
    return g;
  }

  // ========================================================================
  // 环境生命力：流水（水纹 / 瀑布 / 涟漪）、风里摇的小花、蹦跳的小动物、小蝴蝶、高山
  // ========================================================================

  // 程序化水纹贴图：flow = 斜向细长亮条 + 小光点；fall = 下落水帘条纹；lake = 稀疏闪光
  function waterTexture(kind = 'flow', seed = 1) {
    const cv = document.createElement('canvas'); cv.width = 128; cv.height = 128;
    const g2 = cv.getContext('2d');
    if (kind === 'fall') {
      for (let i = 0; i < 30; i++) {
        const px = 6 + rand(seed + i * 3.1) * 116;
        const w = 2 + rand(seed + i * 5.3 + 4) * 5;
        const h = 26 + rand(seed + i * 7.7 + 9) * 76;
        const py = rand(seed + i * 11.3 + 15) * 128;
        const gr = g2.createLinearGradient(0, py, 0, py + h);
        gr.addColorStop(0, 'rgba(255,255,255,0)');
        gr.addColorStop(0.45, 'rgba(255,255,255,0.9)');
        gr.addColorStop(1, 'rgba(255,255,255,0)');
        g2.fillStyle = gr;
        g2.beginPath();
        if (g2.roundRect) g2.roundRect(px, py, w, h, w / 2); else g2.rect(px, py, w, h);
        g2.fill();
      }
    } else if (kind === 'lake') {
      // 湖 / 池水面贴图（铺在 MeshToonMaterial 的 map 上，颜色会被材质色相乘）：
      // 淡蓝底 + 柔和弧形水波 + 白色闪光点，避免透明底在乘法里变黑
      const bg = g2.createLinearGradient(0, 0, 0, 128);
      bg.addColorStop(0, '#9FDDF0'); bg.addColorStop(1, '#8AD2E8');
      g2.fillStyle = bg; g2.fillRect(0, 0, 128, 128);
      for (let i = 0; i < 16; i++) {
        const px = rand(seed + i * 1.9) * 128, py = rand(seed + i * 2.7 + 3) * 128, rw = 6 + rand(seed + i * 3.7 + 7) * 10;
        g2.strokeStyle = `rgba(255,255,255,${(0.16 + rand(seed + i * 4.9 + 9) * 0.16).toFixed(2)})`;
        g2.lineWidth = 1.4; g2.beginPath(); g2.arc(px, py, rw, 0.15 * Math.PI, 0.85 * Math.PI); g2.stroke();
      }
      for (let i = 0; i < 40; i++) {
        const px = rand(seed + i * 2.3) * 128, py = rand(seed + i * 3.7 + 5) * 128;
        const rx = 2 + rand(seed + i * 5.1 + 11) * 4.5;
        g2.fillStyle = `rgba(255,255,255,${(0.4 + rand(seed + i * 6.9 + 17) * 0.5).toFixed(2)})`;
        g2.beginPath(); g2.ellipse(px, py, rx, rx * 0.32, 0, 0, 6.3); g2.fill();
      }
    } else {
      for (let i = 0; i < 42; i++) {
        const px = rand(seed + i * 2.3) * 128, py = rand(seed + i * 3.7 + 5) * 128;
        const len = 8 + rand(seed + i * 5.1 + 11) * 26, w = 1.2 + rand(seed + i * 6.9 + 17) * 2.4;
        const gr = g2.createLinearGradient(px, py, px + w, py + len);
        gr.addColorStop(0, 'rgba(255,255,255,0)');
        gr.addColorStop(0.5, 'rgba(255,255,255,0.92)');
        gr.addColorStop(1, 'rgba(255,255,255,0)');
        g2.strokeStyle = gr; g2.lineWidth = w; g2.lineCap = 'round';
        g2.beginPath(); g2.moveTo(px, py); g2.lineTo(px + w * 0.6, py + len); g2.stroke();
      }
      for (let i = 0; i < 22; i++) {
        g2.fillStyle = `rgba(255,255,255,${(0.3 + rand(seed + i * 4.3 + 23) * 0.55).toFixed(2)})`;
        g2.beginPath(); g2.arc(rand(seed + i * 6.1 + 29) * 128, rand(seed + i * 8.7 + 31) * 128, 1 + rand(seed + i * 9.9 + 37) * 1.7, 0, 6.3); g2.fill();
      }
    }
    const tex = new THREE.CanvasTexture(cv);
    tex.wrapS = tex.wrapT = THREE.RepeatWrapping;
    return tex;
  }

  // 顺着河道走的第二层水面（带 UV，贴图偏移 = 水在流）
  function flowOverlay(w, y, repeatX, repeatY, speed, opacity, seed) {
    const pos = [], uv = [], idx = [];
    let i = 0;
    for (let z = -RIVER_HALF_LEN; z <= RIVER_HALF_LEN; z += 0.5, i++) {
      const cx = streamX(z);
      pos.push(cx - w / 2, y, z, cx + w / 2, y, z);
      const v = (z + RIVER_HALF_LEN) / (RIVER_HALF_LEN * 2);
      uv.push(0, v, 1, v);
      if (z + 0.5 <= RIVER_HALF_LEN) { const a = i * 2; idx.push(a, a + 2, a + 1, a + 1, a + 2, a + 3); }
    }
    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    geo.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    geo.setIndex(idx); geo.computeVertexNormals();
    const map = waterTexture('flow', seed);
    map.repeat.set(repeatX, repeatY);
    const mesh = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ map, transparent: true, opacity, depthWrite: false }));
    mesh.renderOrder = 2;
    stage.scene.add(mesh);
    flows.push({ map, speed });
    return mesh;
  }

  // 小瀑布：从岛缘淌下云海（顶部翻起的白沫 + 两层下落水帘）
  function buildFall(x, z, yTop, height, width, rotY = 0, seed = 1) {
    const g = new THREE.Group();
    g.position.set(x, yTop, z); g.rotation.y = rotY;
    for (let k = 0; k < 2; k++) {
      const map = waterTexture('fall', seed + k * 13);
      map.repeat.set(1 + k * 0.4, height / 3.0 + k * 0.6);
      const mat = new THREE.MeshBasicMaterial({ map, transparent: true, opacity: k === 0 ? 0.92 : 0.55, depthWrite: false, side: THREE.DoubleSide });
      const plane = new THREE.Mesh(new THREE.PlaneGeometry(width * (k === 0 ? 1 : 0.72), height), mat);
      plane.position.set(0, -height / 2, k === 0 ? 0 : 0.06);
      g.add(plane);
      falls.push({ map, speed: 0.55 + k * 0.22 });
    }
    for (let i = 0; i < 4; i++) {
      ball(g, 0xF4FDFF, [0.34 + rand(seed + i) * 0.22, 0.16, 0.24], [(i - 1.5) * width * 0.26, 0.02 + rand(seed + i + 5) * 0.05, 0.04], false);
    }
    stage.scene.add(g);
    return g;
  }

  // ---------- 高山：贴在五座岛外侧的伴峰 + 云海深处的雪峰群 ----------
  // 近处 10 座伴峰（各自绕着岛外沿 10~20m 的山脚云托起），外圈再围 14 座远景雪峰成天际线
  const PEAKS = [
    // 近处伴峰：贴在大岛外沿之外（主岛 r64、卫星岛 r40~46），做岛后背景雪峰
    { x: -38, z: -84, h: 12.5, r: 8.0, c: 0x7E9DBB, snow: 0xF7FBFF, rot: 1.1 },                      // 主岛西北雪峰
    { x: 40, z: -80, h: 11.5, r: 7.5, c: 0x86B7CC, snow: 0xF2FCFF, rot: 2.3 },                       // 主岛东北雪峰
    { x: -80, z: 46, h: 10.5, r: 7.0, c: 0x8BAF8C, snow: 0xF6FBFF, snowLine: 0.82, rot: 0.6 },       // 主岛西南峰
    { x: 76, z: 56, h: 11.0, r: 7.2, c: 0xA89377, snow: 0xF2F7FB, snowLine: 0.82, rot: 1.4 },        // 主岛东南峰
    { x: -156, z: -30, h: 11.5, r: 7.4, c: 0x8FB0B8, snow: 0xF6FBFD, rot: 0.4 },                     // 花谷北雪峰
    { x: -168, z: 44, h: 10.0, r: 6.8, c: 0x9DB89E, snow: null, rot: 1.2 },                          // 花谷西南峰
    { x: 172, z: -22, h: 12.0, r: 7.6, c: 0x99866E, snow: 0xEBF2F6, snowLine: 0.78, rot: 2.0 },      // 矿山北岩峰
    { x: 176, z: 48, h: 10.5, r: 7.0, c: 0xA89377, snow: null, rot: 0.9 },                           // 矿山东岩峰
    { x: -22, z: -158, h: 11.5, r: 7.2, c: 0x86B7CC, snow: 0xF2FCFF, snowLine: 0.78, rot: 1.6 },     // 星湖西雪峰
    { x: 46, z: -160, h: 10.5, r: 6.8, c: 0x9AB9D0, snow: 0xEFFAFF, snowLine: 0.8, rot: 0.3 },       // 星湖东雪峰
    { x: -82, z: 138, h: 10.0, r: 6.6, c: 0xC0AC6C, snow: null, rot: 0.8 },                          // 牧坡西南峰
    { x: 6, z: 148, h: 9.5, r: 6.4, c: 0xBCA36A, snow: null, rot: 1.9 },                             // 牧坡东峰
    // 中远景雪峰环：半径 ~195 的一圈雪帽群山，做云海尽头的地平线
    ...Array.from({ length: 14 }, (_, k) => {
      const a = (k / 14) * Math.PI * 2 + 0.25;
      const rr = 196 + Math.sin(k * 2.3) * 10;
      const c = [0x6F8CC0, 0x6B88BE, 0x708DC2, 0x7388BA, 0x7482AE, 0x7182AE][k % 6];
      return { x: Math.cos(a) * rr, z: Math.sin(a) * rr, h: 6.6 + (k % 4) * 0.6, r: 9.8 + (k % 3) * 0.7, c, snow: 0xE9F2FF, rot: k * 0.6, far: true };
    }),
  ];

  function mountain(parent, p) {
    const g = new THREE.Group();
    const baseY = p.baseY != null ? p.baseY : -7.5, H = p.h - baseY;
    const seg = p.far ? 7 : 9;
    const ridge = 0.2 + rand(p.x * 0.11 + p.z * 0.13) * 0.35;
    const mat = toonMat(p.c, { flatShading: true });
    const main = new THREE.Mesh(new THREE.ConeGeometry(p.r, H, seg, p.far ? 1 : 2), mat);
    main.position.y = baseY + H / 2; main.scale.z = 0.92; main.rotation.y = ridge;
    main.castShadow = !p.far; main.receiveShadow = !p.far;
    g.add(main);
    // 肩峰：让山体有三四道高低不同的脊（远景只留主峰，省顶点）
    if (!p.far) {
      const matL = toonMat(lightenHex(p.c, 0.13), { flatShading: true });
      const matD = toonMat(new THREE.Color(p.c).multiplyScalar(0.86).getHex(), { flatShading: true });
      [[p.r * 0.88, -p.r * 0.42, H * 0.56, 0.7], [-p.r * 0.76, p.r * 0.32, H * 0.44, 0.62], [p.r * 0.16, p.r * 0.6, H * 0.38, 0.56]].forEach(([sx, sz, shh, sr], k) => {
        const m = new THREE.Mesh(new THREE.ConeGeometry(p.r * 0.6, shh, seg, 1), k === 0 ? matD : matL);
        m.position.set(sx, baseY + shh / 2, sz);
        m.scale.set(sr, 1, sr * 0.9);
        m.rotation.y = ridge + k * 0.55;
        m.castShadow = !p.noCloud; m.receiveShadow = !p.noCloud;
        g.add(m);
      });
    }
    // 雪顶（占山顶一段，边缘几块圆鼓鼓的落雪）
    if (p.snow != null) {
      const lineK = p.snowLine != null ? p.snowLine : 0.64;
      const capH = H * (1 - lineK) + 0.9;
      const capR = p.r * (1 - lineK) * 1.16 + 0.25;
      const snowMat = toonMat(p.snow, { flatShading: true });
      const cap = new THREE.Mesh(new THREE.ConeGeometry(capR, capH, seg, 1), snowMat);
      cap.position.y = baseY + H - capH / 2 + 0.05;
      cap.scale.z = 0.92; cap.rotation.y = ridge;
      g.add(cap);
      if (!p.far) {
        const rimY = baseY + H * lineK + 0.08;
        const rimR = p.r * (1 - lineK) * 1.16;
        for (let k = 0; k < 4; k++) {
          const a = k * 1.57 + ridge;
          const lump = new THREE.Mesh(new THREE.SphereGeometry(Math.max(0.32, rimR * 0.17), 8, 6), snowMat);
          lump.position.set(Math.cos(a) * rimR * 0.88, rimY + (k % 2) * 0.14, Math.sin(a) * rimR * 0.86 * 0.92);
          lump.scale.set(1.25, 0.85, 1.15);
          g.add(lump);
        }
      }
    }
    // 山脚缠着的云（基地一样托着高峰；岛内山不缠云）
    if (!p.noCloud) {
      const cn = p.far ? 2 : 3;
      for (let k = 0; k < cn; k++) {
        const a = k * 2.1 + (p.rot || 0);
        cloud(g, 0xFFFFFF, Math.cos(a) * p.r * 0.82, baseY + 1.1 + k * 0.5, Math.sin(a) * p.r * 0.78, (p.far ? 1.5 : 0.9) + (k % 2) * 0.25);
      }
    }
    g.position.set(p.x, 0, p.z);
    parent.add(g);
    return g;
  }

  function buildMountains() {
    const grp = new THREE.Group(); grp.name = '__mountains__';
    PEAKS.forEach(p => mountain(grp, p));
    stage.scene.add(grp);
  }

  // ========================================================================
  // 岛内山水 + 高大建筑：一座岛就是一片大天地
  //   MASSIFS  岛内高山（雪顶/肩峰，山脚草坡 + 山石，圆形碰撞，不可穿行）
  //   STREAMS  山腰溪槽 → 崖口小瀑布 → 山脚小池 → 蜿蜒小溪 → 岛缘瀑布落入云海
  //   HOUSES   两层 / 三层尖顶小屋（石基、亮窗、腰线木梁、阳台、烟囱、老虎窗、小旗）
  // 坐标由布局脚本校验：全部在岛内、避开地标/NPC/溪流/吊桥/橡果/知识点
  // ========================================================================
  const MASSIFS = [
    { is: 'main', x: -34, z: -46, h: 16, r: 10, c: 0x7E9DBB, snow: 0xF7FBFF, snowLine: 0.64, rot: 1.1 },
    { is: 'main', x: 46, z: -44, h: 13.5, r: 9, c: 0x86B7CC, snow: 0xF2FCFF, snowLine: 0.68, rot: 2.3 },
    { is: 'main', x: -50, z: 30, h: 11, r: 8, c: 0x8BAF8C, snow: 0xF6FBFF, snowLine: 0.82, rot: 0.7 },
    { is: 'main', x: 52, z: 44, h: 10.5, r: 8, c: 0xA89377, snow: 0xF2F7FB, snowLine: 0.84, rot: 1.9 },
    { is: 'west', x: -124, z: -18, h: 13.5, r: 9, c: 0x8FB0B8, snow: 0xF6FBFD, snowLine: 0.68, rot: 1.2 },
    { is: 'west', x: -142, z: 20, h: 10, r: 7.5, c: 0x9DB89E, snow: 0xF6FBFD, snowLine: 0.84, rot: 0.4 },
    { is: 'east', x: 136, z: -12, h: 14, r: 9.5, c: 0x99866E, snow: 0xEBF2F6, snowLine: 0.72, rot: 2.0 },
    { is: 'east', x: 100, z: -16, h: 11.5, r: 8, c: 0xA89377, snow: null, rot: 1.3 },
    { is: 'east', x: 150, z: 34, h: 9.5, r: 7, c: 0x9F8A6E, snow: null, rot: 0.5 },
    { is: 'north', x: -18, z: -130, h: 13, r: 9, c: 0x86B7CC, snow: 0xF2FCFF, snowLine: 0.7, rot: 1.6 },
    { is: 'north', x: -2, z: -144, h: 11, r: 7.5, c: 0x9AB9D0, snow: 0xEFFAFF, snowLine: 0.76, rot: 0.3 },
    { is: 'south', x: -58, z: 104, h: 12, r: 8.5, c: 0xC0AC6C, snow: 0xFFF6E0, snowLine: 0.82, rot: 0.8 },
    { is: 'south', x: -28, z: 132, h: 10, r: 7, c: 0xBCA36A, snow: 0xFFF6E0, snowLine: 0.86, rot: 1.9 },
  ];

  const STREAMS = [
    {
      is: 'main', w: 2.4, srcPond: { x: -34, z: -33.2, r: 2.4 },
      cascade: { x: -34, z: -35.8, top: 6.97, h: 6.97, w: 2.6, chuteTo: [-34, 9.57, -40] },
      pts: [[-34, -33.2], [-39, -30.5], [-45, -27.5], [-51, -24.5], [-59.5, -20.25]],
      fallPos: [-60.02, -20.43], fallRot: -1.9,
    },
    {
      is: 'west', w: 2.2, srcPond: { x: -124, z: -6.4, r: 2.2 },
      cascade: { x: -124, z: -8.82, top: 5.92, h: 5.92, w: 2.3, chuteTo: [-124, 8.52, -12.6] },
      pts: [[-124, -6.4], [-129, -2], [-135, 1], [-142, 1.5], [-150, 1.5], [-156, 2], [-160.73, 2.39]],
      fallPos: [-161.25, 2.22], fallRot: -1.89,
    },
    {
      is: 'east', w: 2.4, srcPond: { x: 136, z: 0.1, r: 2.1 },
      cascade: { x: 136, z: -2.31, top: 6.13, h: 6.13, w: 2.4, chuteTo: [136, 8.73, -6.3] },
      pts: [[136, 0.1], [140, 4.5], [146, 8], [153, 7.5], [158, 4.5], [161.43, 2.44]],
      fallPos: [161.94, 2.23], fallRot: 1.97,
    },
    {
      is: 'north', w: 2.0, fromLake: true,
      pts: [[27.5, -130.2], [31, -137], [33, -143], [34.2, -148.5], [34.52, -149.97]],
      fallPos: [34.82, -150.43], fallRot: 2.56,
    },
    {
      is: 'south', w: 2.2, srcPond: { x: -58, z: 115.0, r: 2.0 },
      cascade: { x: -58, z: 112.67, top: 5.29, h: 5.29, w: 2.2, chuteTo: [-58, 7.89, 109.1] },
      pts: [[-58, 115], [-63, 118], [-68, 122], [-72.49, 125.59]],
      fallPos: [-73.01, 125.78], fallRot: -1.21,
    },
  ];

  const HOUSES = [
    { is: 'main', x: -14, z: 15, floors: 2, rot: 0.15, w: 2.7, d: 2.5, wall: 0xF6E3BE, roof: 0xE08A5A },
    { is: 'main', x: -22, z: 8, floors: 3, rot: 0.42, w: 2.6, d: 2.6, wall: 0xFFF1D6, roof: 0xC96B58 },
    { is: 'main', x: -9, z: 22, floors: 2, rot: -0.3, w: 2.5, d: 2.4, wall: 0xF3DDB4, roof: 0xE39A62 },
    { is: 'main', x: 32, z: 17, floors: 2, rot: -0.5, w: 2.8, d: 2.5, wall: 0xEFE0C2, roof: 0xD98A4E },
    { is: 'west', x: -112, z: 30, floors: 2, rot: 0.3, w: 2.6, d: 2.4, wall: 0xFFE9EC, roof: 0xE88EA0 },
    { is: 'west', x: -106, z: 36, floors: 3, rot: 0.1, w: 2.4, d: 2.4, wall: 0xFFF4F6, roof: 0xD97C90 },
    { is: 'west', x: -104, z: 2, floors: 2, rot: -0.4, w: 2.5, d: 2.4, wall: 0xFFF0E4, roof: 0xE9A07E },
    { is: 'east', x: 108, z: 8, floors: 3, rot: 0.3, w: 2.6, d: 2.6, wall: 0xD9CBAE, roof: 0x8F7A6A },
    { is: 'east', x: 118, z: 36, floors: 2, rot: -0.2, w: 2.7, d: 2.5, wall: 0xC9B492, roof: 0x9C5E4A },
    { is: 'east', x: 100, z: 32, floors: 2, rot: 0.5, w: 2.6, d: 2.4, wall: 0xE2D2B4, roof: 0x7F6A5C },
    { is: 'north', x: -10, z: -108, floors: 2, rot: 0.2, w: 2.5, d: 2.4, wall: 0xE9F1F0, roof: 0x6FB3C4 },
    { is: 'north', x: 2, z: -96, floors: 3, rot: -0.35, w: 2.4, d: 2.4, wall: 0xF4F8F4, roof: 0x5E9CB8 },
    { is: 'north', x: 28, z: -102, floors: 2, rot: 0.4, w: 2.6, d: 2.4, wall: 0xE4EFEF, roof: 0x7DB7B4 },
    { is: 'south', x: -22, z: 106, floors: 2, rot: 0.25, w: 2.7, d: 2.5, wall: 0xF7E8C4, roof: 0xD9A24E },
    { is: 'south', x: -48, z: 96, floors: 2, rot: -0.35, w: 2.6, d: 2.5, wall: 0xF3E0B8, roof: 0xC98E4A },
    { is: 'south', x: -44, z: 130, floors: 3, rot: 0.2, w: 2.5, d: 2.5, wall: 0xFBEFD2, roof: 0xCF7C4E },
  ];

  // 岛内山水/房屋占位（撒景 & 知识点避让用）
  function featureAvoidPts(is) {
    const pts = [];
    MASSIFS.filter(m => m.is === is.id).forEach(m => pts.push([m.x, m.z, m.r * 0.98 + 1.4]));
    HOUSES.filter(h => h.is === is.id).forEach(h => pts.push([h.x, h.z, 3.4]));
    STREAMS.filter(st => st.is === is.id).forEach(st => {
      st.pts.forEach(p => pts.push([p[0], p[1], 2.6]));
      if (st.srcPond) pts.push([st.srcPond.x, st.srcPond.z, st.srcPond.r + 1.8]);
      pts.push([st.fallPos[0], st.fallPos[1], 2.8]);
      if (st.cascade) pts.push([st.cascade.x, st.cascade.z, 3.2]);
    });
    // 试炼星门留出一圈空地（别让树、花、知识星压住星门）
    TRIALS.filter(t => t.island === is.id).forEach(t => pts.push([t.x, t.z, 3.3]));
    return pts;
  }

  // 沿折线的水带（河道 / 溪流共用）：y 抬高避免与草地 z-fighting
  function polyStrip(pts, width, y, color, opts = {}) {
    const pos = [], uv = [], idx = [];
    let dist = 0;
    for (let i = 0; i < pts.length; i++) {
      const p = pts[i], pn = pts[Math.min(pts.length - 1, i + 1)], pp = pts[Math.max(0, i - 1)];
      let tx = pn[0] - pp[0], tz = pn[1] - pp[1];
      const l = Math.hypot(tx, tz) || 1; tx /= l; tz /= l;
      const nx = -tz, nz = tx;
      if (i > 0) dist += Math.hypot(p[0] - pts[i - 1][0], p[1] - pts[i - 1][1]);
      pos.push(p[0] + nx * width / 2, y, p[1] + nz * width / 2, p[0] - nx * width / 2, y, p[1] - nz * width / 2);
      const v = dist / 2.4;
      uv.push(0, v, 1, v);
      if (i > 0) { const a = (i - 1) * 2; idx.push(a, a + 2, a + 1, a + 1, a + 2, a + 3); }
    }
    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    geo.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    geo.setIndex(idx); geo.computeVertexNormals();
    let m;
    if (opts.texture) {
      const map = waterTexture('flow', opts.seed || 5);
      map.repeat.set(opts.rx || 0.8, opts.ry || 1.0);
      m = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ map, transparent: true, opacity: opts.opacity != null ? opts.opacity : 0.55, depthWrite: false, side: THREE.DoubleSide }));
      m.renderOrder = 2;
      flows.push({ map, speed: opts.speed || 0.55 });
    } else {
      m = new THREE.Mesh(geo, new THREE.MeshToonMaterial({ color, transparent: opts.opacity != null && opts.opacity < 1, opacity: opts.opacity != null ? opts.opacity : 1, side: THREE.DoubleSide }));
      m.receiveShadow = true;
    }
    stage.scene.add(m);
    return m;
  }

  function buildMassifs() {
    MASSIFS.forEach((m, i) => {
      mountain(stage.scene, {
        x: m.x, z: m.z, h: m.h, r: m.r, c: m.c, snow: m.snow, snowLine: m.snowLine,
        rot: m.rot || i * 0.7, baseY: -0.7, noCloud: true,
      });
      const is = ISLAND[m.is], seed = 1200 + i * 37;
      // 山脚草坡：让山体从草地自然隆起
      for (let k = 0; k < 4; k++) {
        const a = (k / 4) * Math.PI * 2 + rand(seed + k) * 0.8;
        const rr = m.r * (0.84 + rand(seed + k + 9) * 0.4);
        const hill = new THREE.Mesh(new THREE.SphereGeometry(1, 10, 7), toonMat(k % 2 ? is.topColor : lightenHex(m.c, 0.28)));
        hill.position.set(m.x + Math.cos(a) * rr, -0.35, m.z + Math.sin(a) * rr * 0.92);
        hill.scale.set(m.r * (0.34 + rand(seed + k + 17) * 0.2), 1.25 + rand(seed + k + 23) * 0.7, m.r * (0.3 + rand(seed + k + 29) * 0.16));
        hill.receiveShadow = true;
        stage.scene.add(hill);
      }
      // 山脚山石（压在碰撞圈内，不挡路）
      for (let k = 0; k < 5; k++) {
        const a = (k / 5) * Math.PI * 2 + rand(seed + 50 + k) * 0.7;
        const rr = m.r * (0.64 + rand(seed + 60 + k) * 0.08);
        const rs = 0.7 + rand(seed + 70 + k) * 0.8;
        art.rock(m.x + Math.cos(a) * rr, m.z + Math.sin(a) * rr, { scale: rs, rot: a * 2, color: k % 2 ? 0xB8B0B4 : 0x9E979E });
      }
      colliders.push({ x: m.x, z: m.z, r: m.r * 0.72 });
      massifs.push({ is: m.is, x: m.x, z: m.z, r: m.r, h: m.h });
    });
  }

  function buildStreams() {
    STREAMS.forEach((st, si) => {
      const seed = 700 + si * 31, pts = st.pts;
      // 河床沙岸 + 水面 + 流动水纹
      polyStrip(pts, st.w * 1.6, 0.024, 0xE3D3A6, { opacity: 0.95 });
      polyStrip(pts, st.w, 0.038, 0x63C7E3);
      polyStrip(pts, st.w * 0.8, 0.054, 0xFFFFFF, { texture: true, opacity: 0.58, speed: 0.55, seed, rx: 0.7, ry: 1.0 });
      if (st.srcPond) {
        pond(stage.scene, st.srcPond.x, st.srcPond.z, st.srcPond.r, seed);
        colliders.push({ x: st.srcPond.x, z: st.srcPond.z, r: st.srcPond.r * 0.92 });
        pondList.push({ x: st.srcPond.x, z: st.srcPond.z, r: st.srcPond.r });
      }
      // 溪流碰撞（连成一堵圆链，角色不能踩水） + 小动物避水点
      for (let i = 1; i < pts.length; i++) {
        const [ax, az] = pts[i - 1], [bx, bz] = pts[i];
        const len = Math.hypot(bx - ax, bz - az), n = Math.max(1, Math.ceil(len / 0.8));
        for (let k = 0; k <= n; k++) {
          if (i === 1 && k === 0 && st.srcPond) continue;
          if (i === 1 && k < 2 && st.fromLake) continue;
          const x = ax + (bx - ax) * k / n, z = az + (bz - az) * k / n;
          colliders.push({ x, z, r: 0.8 });
          waterSpots.push({ x, z, r: 1.15 });
        }
      }
      // 岛缘瀑布：落入云海
      buildFall(st.fallPos[0], st.fallPos[1], 0.04, 9.8, st.w + 0.3, st.fallRot, seed + 3);
      // 岛内高山瀑布：山腰溪槽（斜坡水带）+ 崖口直落 + 崖顶蓄水潭 + 崖口山石
      if (st.cascade) {
        const c = st.cascade;
        // 最近的岛内高山：用来决定岩柱颜色、溪槽落点（贴着真实山体坡面走）
        const mf = MASSIFS.reduce((b, m) => { const d = Math.hypot(m.x - c.x, m.z - c.z); return d < b.d ? { d, m } : b; }, { d: 1e9, m: null }).m;
        let ch = c.chuteTo;
        if (mf) {
          const ux = c.x - mf.x, uz = c.z - mf.z, ul = Math.hypot(ux, uz) || 1;
          const Hm = mf.h + 0.7, tgtY = c.top + 1.25;
          const dn = Math.max(0.5, mf.r * (1 - (tgtY + 0.7) / Hm));
          const tt = dn / Math.hypot(ux / ul, (uz / ul) / 0.92);
          ch = [mf.x + ux / ul * tt, tgtY + 0.3, mf.z + uz / ul * tt];
        }
        // 崖口岩柱：把崖顶蓄水潭托在山脚，背靠大山，瀑布从岩柱正面直落
        const cz = c.z - c.w * 0.52;
        const cliffCol = new THREE.Color(mf ? mf.c : 0x8B93A0).multiplyScalar(0.9).getHex();
        const cliff = new THREE.Mesh(new THREE.CylinderGeometry(c.w * 0.74, c.w * 1.06, c.top + 0.1, 8, 2), toonMat(cliffCol, { flatShading: true }));
        cliff.position.set(c.x, (c.top + 0.1) / 2, cz); cliff.scale.z = 0.68; cliff.rotation.y = 0.4;
        cliff.receiveShadow = true;
        stage.scene.add(cliff);
        buildFall(c.x, c.z, c.top, c.h, c.w, 0, seed + 7);
        const dx = ch[0] - c.x, dy = ch[1] - (c.top + 0.12), dz = ch[2] - c.z;
        const L = Math.hypot(dx, dy, dz);
        const chuteMap = waterTexture('flow', seed + 21);
        chuteMap.repeat.set(1, L / 2.2);
        const chute = new THREE.Mesh(new THREE.PlaneGeometry(c.w * 0.95, L, 1, 1), new THREE.MeshBasicMaterial({ map: chuteMap, transparent: true, opacity: 0.92, side: THREE.DoubleSide }));
        chute.position.set((c.x + ch[0]) / 2, (c.top + 0.12 + ch[1]) / 2, (c.z + ch[2]) / 2);
        chute.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(dx, dy, dz).normalize());
        stage.scene.add(chute);
        flows.push({ map: chuteMap, speed: 0.75 });
        // 崖口两侧的山石 + 崖顶蓄水潭 + 池沿碎石（把水面边沿藏进山里）
        [-1, 1].forEach(sd => {
          const rockB = lowBall(stage.scene, sd > 0 ? 0x8E8A93 : 0xA39AA0, [0.56, 0.52, 0.5], [c.x + sd * (c.w * 0.78), 0.36, c.z + 0.16], false);
          rockB.rotation.y = sd * 0.5;
        });
        const basin = new THREE.Mesh(new THREE.CircleGeometry(c.w * 0.72, 16), new THREE.MeshToonMaterial({ color: 0x8FDCF0 }));
        basin.rotation.x = -Math.PI / 2; basin.position.set(c.x, c.top + 0.03, cz); basin.scale.z = 0.74;
        stage.scene.add(basin);
        [[-0.62, -0.1], [0.62, -0.1], [-0.4, 0.42], [0.42, 0.42], [0, -0.44]].forEach(([ox, oz], k) => {
          const st = lowBall(stage.scene, k % 2 ? 0x9A94A0 : 0xACA6B2, [0.34, 0.28, 0.32], [c.x + ox * c.w, c.top + 0.14, cz + oz * c.w * 0.7], false);
          st.rotation.y = k * 1.1;
        });
      }
      streams.push({ is: st.is, n: pts.length, fallX: st.fallPos[0], fallZ: st.fallPos[1], cascade: !!st.cascade });
    });
  }

  // 高大的多层小屋：石基 + 1~3 层墙体（木腰线 / 亮窗 / 门 / 三层阳台）+ 攒尖或六角塔顶 + 老虎窗 + 烟囱小烟 + 小旗
  function tallHouse(h, idx) {
    const g = new THREE.Group();
    g.position.set(h.x, 0, h.z); g.rotation.y = h.rot || 0;
    const floors = h.floors || 2, w = h.w || 2.6, d = h.d || 2.4, fh = 1.62;
    const stone = 0xCEC2AE, trim = 0x8B5A2B, glow = 0xFFE08A;
    box(g, stone, [w + 0.34, 0.4, d + 0.34], [0, 0.2, 0]);                 // 石基
    let y = 0.4, topW = w, topD = d;
    for (let f = 0; f < floors; f++) {
      const sh = 1 - f * 0.06;
      const ww = w * sh, dd = d * sh;
      box(g, h.wall, [ww, fh, dd], [0, y + fh / 2, 0]);
      box(g, trim, [ww + 0.1, 0.11, dd + 0.1], [0, y + 0.02, 0]);          // 腰线木梁
      if (f === 0) {
        // 一层：木门 + 台阶 + 右侧亮窗
        box(g, trim, [0.62, 0.98, 0.12], [-ww * 0.18, y + 0.5, dd / 2 + 0.02]);
        box(g, 0x7A4A26, [0.44, 0.86, 0.14], [-ww * 0.18, y + 0.48, dd / 2 + 0.03]);
        ball(g, 0xFFD45C, [0.045, 0.045, 0.035], [-ww * 0.18 + 0.13, y + 0.46, dd / 2 + 0.11], false);
        box(g, stone, [0.82, 0.1, 0.32], [-ww * 0.18, 0.14, dd / 2 + 0.24]);
        box(g, trim, [0.46, 0.54, 0.1], [ww * 0.24, y + fh * 0.58, dd / 2 + 0.02]);
        box(g, glow, [0.34, 0.42, 0.12], [ww * 0.24, y + fh * 0.58, dd / 2 + 0.03]);
      } else {
        [-ww * 0.22, ww * 0.22].forEach(px => {
          box(g, trim, [0.46, 0.56, 0.1], [px, y + fh * 0.56, dd / 2 + 0.02]);
          box(g, glow, [0.34, 0.44, 0.12], [px, y + fh * 0.56, dd / 2 + 0.03]);
        });
      }
      // 两侧小窗
      [-1, 1].forEach(sx => {
        box(g, trim, [0.1, 0.54, 0.44], [sx * (ww / 2 + 0.02), y + fh * 0.56, 0]);
        box(g, glow, [0.12, 0.42, 0.32], [sx * (ww / 2 + 0.03), y + fh * 0.56, 0]);
      });
      // 三层塔楼在二层正面带一圈小阳台
      if (floors >= 3 && f === 1) {
        box(g, 0xB98B5C, [ww * 0.86, 0.1, 0.52], [0, y + 0.02, dd / 2 + 0.28]);
        [-0.4, 0, 0.4].forEach(px => box(g, trim, [0.07, 0.42, 0.07], [px * ww, y + 0.26, dd / 2 + 0.48]));
        box(g, trim, [ww * 0.86, 0.08, 0.09], [0, y + 0.48, dd / 2 + 0.48]);
      }
      y += fh; topW = ww; topD = dd;
    }
    // 屋檐 + 高尖顶
    box(g, trim, [topW + 0.44, 0.12, topD + 0.44], [0, y + 0.04, 0]);
    const spire = idx % 3 === 2 || floors >= 3;
    const roofR = spire ? (topW + 0.5) * 0.62 : (topW + 0.56) / Math.SQRT2;
    const roofH = (spire ? 2.5 : 1.75) + (floors >= 3 ? 0.35 : 0);
    const roof = cone(g, h.roof, roofR, roofH, [0, y + 0.1 + roofH / 2, 0], spire ? 6 : 4);
    roof.rotation.y = spire ? 0.26 : Math.PI / 4;
    art.shingles(h, roofR, y + .1, roofH, spire ? 6 : 4, roof.rotation.y);
    if (!spire) {
      // 屋顶小老虎窗（暖光）
      const dy = y + 0.1 + roofH * 0.36;
      box(g, h.wall, [0.54, 0.46, 0.44], [0, dy, topD * 0.43]);
      box(g, glow, [0.34, 0.3, 0.46], [0, dy - 0.02, topD * 0.43 + 0.02]);
      const dr = cone(g, h.roof, 0.44, 0.34, [0, dy + 0.38, topD * 0.43], 4);
      dr.rotation.y = Math.PI / 4;
    }
    // 烟囱 + 两缕小烟
    const cx = topW * 0.26, cz = -topD * 0.2;
    box(g, stone, [0.3, 1.0, 0.3], [cx, y + roofH * 0.55 + 0.25, cz]);
    box(g, 0x9C948A, [0.38, 0.1, 0.38], [cx, y + roofH * 0.55 + 0.8, cz]);
    const smokeMat = new THREE.MeshBasicMaterial({ color: 0xFFFFFF, transparent: true, opacity: 0.72 });
    const s1 = ball(g, 0xFFFFFF, [0.17, 0.17, 0.17], [cx + 0.05, y + roofH * 0.55 + 1.02, cz], false); s1.material = smokeMat;
    const s2 = ball(g, 0xFFFFFF, [0.12, 0.12, 0.12], [cx + 0.2, y + roofH * 0.55 + 1.3, cz - 0.04], false); s2.material = smokeMat;
    // 三层塔楼：屋顶金旗
    if (floors >= 3) {
      cylinder(g, 0xB98B4A, 0.025, 0.025, 0.8, [0, y + roofH + 0.5, 0], 5);
      box(g, 0xFFD45C, [0.42, 0.24, 0.04], [0.22, y + roofH + 0.78, 0]);
    }
    stage.scene.add(g);
    return g;
  }

  function buildHouses() {
    HOUSES.forEach((h, i) => {
      tallHouse(h, i);
      const r = 0.5 * Math.hypot(h.w, h.d) + 0.42;
      colliders.push({ x: h.x, z: h.z, r });
      houses.push({ is: h.is, x: h.x, z: h.z, r, floors: h.floors });
    });
  }

  function buildLandscape() {
    buildMassifs();
    buildStreams();
    buildHouses();
  }

  // ---------- 蹦蹦跳跳的小动物（兔子 / 松鼠 / 小青蛙 / 小鸡，纯装饰不挡路）----------
  function buildHopper(kind, x, z) {
    const g = new THREE.Group();
    const eye = (par, ex, ey, ez) => ball(par, 0x3B302B, [0.028, 0.032, 0.024], [ex, ey, ez], false);
    if (kind === 'bunny') {
      ball(g, 0xFBF6EC, [0.2, 0.175, 0.25], [0, 0.2, -0.02]);
      ball(g, 0xFBF6EC, [0.155, 0.145, 0.15], [0, 0.36, 0.15]);
      const earL = ball(g, 0xFBF6EC, [0.052, 0.16, 0.036], [-0.075, 0.535, 0.12], false); earL.rotation.z = 0.16;
      const earR = ball(g, 0xFBF6EC, [0.052, 0.16, 0.036], [0.075, 0.535, 0.12], false); earR.rotation.z = -0.16;
      ball(g, 0xFFC3D2, [0.026, 0.11, 0.02], [-0.07, 0.53, 0.15], false).rotation.z = 0.14;
      ball(g, 0xFFC3D2, [0.026, 0.11, 0.02], [0.07, 0.53, 0.15], false).rotation.z = -0.14;
      ball(g, 0xFFFFFF, [0.075, 0.075, 0.075], [0, 0.21, -0.26], false);
      eye(g, -0.075, 0.385, 0.285); eye(g, 0.075, 0.385, 0.285);
      ball(g, 0xFF9DB4, [0.022, 0.018, 0.014], [0, 0.345, 0.3], false);
    } else if (kind === 'squirrel') {
      ball(g, 0xD98A4E, [0.185, 0.17, 0.23], [0, 0.19, -0.02]);
      ball(g, 0xF6D6B0, [0.11, 0.115, 0.06], [0, 0.17, 0.17], false);
      ball(g, 0xD98A4E, [0.145, 0.14, 0.145], [0, 0.35, 0.15]);
      cone(g, 0xC97B42, 0.045, 0.1, [-0.085, 0.48, 0.12], 5);
      cone(g, 0xC97B42, 0.045, 0.1, [0.085, 0.48, 0.12], 5);
      ball(g, 0xC97B42, [0.13, 0.2, 0.11], [0, 0.28, -0.27], false);
      ball(g, 0xE7A064, [0.085, 0.13, 0.07], [0, 0.44, -0.3], false);
      eye(g, -0.07, 0.37, 0.285); eye(g, 0.07, 0.37, 0.285);
      ball(g, 0x5B3A28, [0.022, 0.018, 0.014], [0, 0.33, 0.3], false);
    } else if (kind === 'froglet') {
      ball(g, 0x8FD36B, [0.19, 0.15, 0.21], [0, 0.15, -0.02]);
      ball(g, 0xB6E89A, [0.13, 0.09, 0.1], [0, 0.1, 0.12], false);
      const eL = ball(g, 0x8FD36B, [0.07, 0.07, 0.07], [-0.09, 0.28, 0.08], false);
      ball(eL, 0xFFFFFF, [0.045, 0.045, 0.04], [0, 0.024, 0.025], false); ball(eL, 0x2F2A24, [0.024, 0.028, 0.02], [0, 0.026, 0.056], false);
      const eR = ball(g, 0x8FD36B, [0.07, 0.07, 0.07], [0.09, 0.28, 0.08], false);
      ball(eR, 0xFFFFFF, [0.045, 0.045, 0.04], [0, 0.024, 0.025], false); ball(eR, 0x2F2A24, [0.024, 0.028, 0.02], [0, 0.026, 0.056], false);
      ball(g, 0x6BB85A, [0.09, 0.05, 0.11], [-0.17, 0.12, -0.07], false);
      ball(g, 0x6BB85A, [0.09, 0.05, 0.11], [0.17, 0.12, -0.07], false);
    } else { // chick
      ball(g, 0xFFD64F, [0.17, 0.16, 0.19], [0, 0.18, -0.01]);
      ball(g, 0xFFE07A, [0.115, 0.11, 0.115], [0, 0.34, 0.1]);
      const beak = cone(g, 0xFF9E4A, 0.045, 0.1, [0, 0.32, 0.23], 6); beak.rotation.x = Math.PI / 2;
      ball(g, 0xFFB84D, [0.075, 0.025, 0.11], [-0.17, 0.18, -0.02], false);
      ball(g, 0xFFB84D, [0.075, 0.025, 0.11], [0.17, 0.18, -0.02], false);
      ball(g, 0xFFB84D, [0.04, 0.06, 0.04], [0, 0.46, 0.09], false);
      eye(g, -0.065, 0.365, 0.2); eye(g, 0.065, 0.365, 0.2);
    }
    g.position.set(x, 0, z);
    stage.scene.add(g);
    const seed = Math.abs(Math.round(x * 37 + z * 91)) + 7;
    const h = {
      kind, group: g, home: { x, z }, x, z, from: { x, z }, to: { x, z },
      state: 'rest', clock: 0.35 + rand(seed) * 1.2, dur: 0.5, hopH: 0.32 + rand(seed + 1) * 0.2,
      r: 1.5 + rand(seed + 2) * 1.3, yaw: rand(seed + 3) * 6.28, seed: seed * 13 + 3,
      phase: rand(seed + 4) * 6.28, scale: 0.95 + rand(seed + 5) * 0.22,
    };
    g.scale.setScalar(h.scale);
    g.rotation.y = h.yaw;
    hoppers.push(h);
    return h;
  }

  function hopRand(h) { h.seed = (h.seed * 16807) % 2147483647; return h.seed / 2147483647; }

  function updateHoppers(dt, t) {
    for (const h of hoppers) {
      h.clock -= dt;
      if (h.state === 'rest') {
        h.group.position.set(h.x, 0, h.z);
        h.group.rotation.x = 0;
        const br = Math.sin(t * 3.4 + h.phase) * 0.035;
        h.group.scale.set(h.scale * (1 - br), h.scale * (1 + br), h.scale * (1 - br));
        if (h.clock <= 0) {
          const a = hopRand(h) * Math.PI * 2, rr = hopRand(h) * h.r;
          let tx = h.home.x + Math.cos(a) * rr, tz = h.home.z + Math.sin(a) * rr;
          const isl = islandAt(tx, tz, false);
          const bad = !isl
            || (isl.id === 'main' && Math.abs(tx - streamX(tz)) < 2.6)
            || (isl.id === 'north' && Math.hypot(tx - LAKE.x, tz - LAKE.z) < LAKE.r + 0.8)
            || pondList.some(p => Math.hypot(tx - p.x, tz - p.z) < p.r + 0.7)
            || waterSpots.some(p => Math.hypot(tx - p.x, tz - p.z) < p.r + 0.5)
            || massifs.some(m => Math.hypot(tx - m.x, tz - m.z) < m.r * 0.72 + 0.8)
            || houses.some(o => Math.hypot(tx - o.x, tz - o.z) < o.r + 0.6);
          if (bad) { tx = h.x; tz = h.z; }
          const dx = tx - h.x, dz = tz - h.z, dist = Math.hypot(dx, dz);
          if (dist < 0.3) { h.clock = 0.3 + hopRand(h) * 0.5; continue; }
          h.from.x = h.x; h.from.z = h.z; h.to.x = tx; h.to.z = tz;
          h.dur = 0.42 + Math.min(0.34, dist * 0.12) + hopRand(h) * 0.1;
          h.clock = h.dur; h.state = 'hop';
          h.yaw = Math.atan2(dx, dz);
        }
      } else {
        const u = Math.min(1, Math.max(0, 1 - h.clock / h.dur));
        h.x = h.from.x + (h.to.x - h.from.x) * u;
        h.z = h.from.z + (h.to.z - h.from.z) * u;
        const y = Math.sin(Math.PI * u) * h.hopH;
        const stretch = 1 + 0.17 * Math.sin(Math.PI * u) - (u > 0.8 ? 0.12 * Math.sin(Math.PI * (u - 0.8) / 0.2) : 0);
        h.group.position.set(h.x, y, h.z);
        h.group.rotation.y = h.yaw;
        h.group.rotation.x = -Math.sin(Math.PI * u) * 0.16;
        h.group.scale.set(h.scale / Math.sqrt(stretch), h.scale * stretch, h.scale / Math.sqrt(stretch));
        if (h.clock <= 0) {
          h.state = 'rest'; h.clock = 0.35 + hopRand(h) * 1.15;
          h.x = h.to.x; h.z = h.to.z;
          h.group.position.set(h.x, 0, h.z); h.group.rotation.x = 0;
          h.group.scale.setScalar(h.scale);
        }
      }
    }
  }

  // ---------- 小蝴蝶：在花丛上方绕着小圈飞，翅膀一开一合 ----------
  function buildButterfly(ax, az, hue, i) {
    const g = new THREE.Group();
    ball(g, 0x5C4A3F, [0.026, 0.026, 0.07], [0, 0, 0], false);
    const wingMat = new THREE.MeshBasicMaterial({ color: hue, side: THREE.DoubleSide });
    const tipMat = new THREE.MeshBasicMaterial({ color: lightenHex(hue, 0.45), side: THREE.DoubleSide });
    const wings = [];
    [-1, 1].forEach(side => {
      const w = new THREE.Group(); w.position.set(side * 0.02, 0, 0);
      const lobe = new THREE.Mesh(new THREE.SphereGeometry(1, 8, 6), wingMat);
      lobe.scale.set(0.15, 0.016, 0.11); lobe.position.set(side * 0.13, 0, 0.02); w.add(lobe);
      const tip = new THREE.Mesh(new THREE.SphereGeometry(1, 7, 5), tipMat);
      tip.scale.set(0.08, 0.014, 0.075); tip.position.set(side * 0.235, 0.004, 0.055); w.add(tip);
      g.add(w); wings.push({ w, side });
    });
    stage.scene.add(g);
    const b = {
      group: g, wings, ax, az,
      p: [rand(i * 3.3 + 1) * 6.28, rand(i * 5.1 + 2) * 6.28, rand(i * 7.7 + 3) * 6.28, rand(i * 9.3 + 4) * 6.28],
      fr: [0.5 + rand(i + 11) * 0.28, 0.4 + rand(i + 12) * 0.28, 0.9 + rand(i + 13) * 0.35],
      rad: [1.2 + rand(i + 14) * 1.3, 0.9 + rand(i + 15) * 1.1],
      y0: 0.85 + rand(i + 16) * 0.35, ay: 0.24 + rand(i + 17) * 0.18,
      flap: 12 + rand(i + 18) * 6, phase: rand(i + 19) * 6.28, scale: 0.85 + rand(i + 20) * 0.35,
      px: null, pz: null,
    };
    g.scale.setScalar(b.scale);
    butterflies.push(b);
    return b;
  }

  const _bfPos = { x: 0, y: 0, z: 0 };
  function updateButterflies(dt, t) {
    for (const b of butterflies) {
      const [p0, p1, p2, p3] = b.p;
      _bfPos.x = b.ax + Math.sin(t * b.fr[0] + p0) * b.rad[0] + Math.sin(t * b.fr[1] * 1.7 + p1) * b.rad[0] * 0.45;
      _bfPos.z = b.az + Math.cos(t * b.fr[1] + p2) * b.rad[1] + Math.cos(t * b.fr[0] * 0.6 + p3) * b.rad[1] * 0.45;
      _bfPos.y = b.y0 + Math.sin(t * b.fr[2] + p0 * 2) * b.ay + Math.sin(t * b.fr[2] * 2.3 + p3) * 0.06;
      if (b.px != null) {
        const dx = _bfPos.x - b.px, dz = _bfPos.z - b.pz;
        if (dx * dx + dz * dz > 1e-7) b.group.rotation.y = Math.atan2(dx, dz);
      }
      b.px = _bfPos.x; b.pz = _bfPos.z;
      b.group.position.set(_bfPos.x, _bfPos.y, _bfPos.z);
      const f = 0.12 + (0.5 + 0.5 * Math.sin(t * b.flap + b.phase)) * 1.0;
      for (const wg of b.wings) wg.w.rotation.z = wg.side * f;
    }
  }

  // 组装环境小生命：小动物 + 花丛上方的蝴蝶；并把摘要挂到 window.__owAmbient 供自动化观测
  function buildAmbientLife(scenery) {
    [
      ['bunny', -12, 34], ['squirrel', 26, -12], ['bunny', -6, 30], ['chick', 10, 36],
      ['squirrel', -30, 12], ['chick', 20, 46], ['bunny', 42, 10], ['squirrel', -14, -12],       // 主岛（8）
      ['bunny', -110, 12], ['squirrel', -128, 10], ['chick', -112, -4],                          // 星语花谷（3）
      ['squirrel', 110, -2], ['chick', 110, 38], ['chick', 96, 20],                               // 奇械矿山（3）
      ['froglet', 0, -98], ['froglet', 14, -96], ['bunny', -6, -112],                           // 星湖畔（3）
      ['chick', -22, 116], ['bunny', -34, 92], ['chick', -50, 126],                              // 蒲公英牧坡（3）
    ].forEach(([k, x, z]) => buildHopper(k, x, z));

    const bfCols = [0xFFB3D1, 0xFFE07A, 0xB8D8FF, 0xD9B6FF, 0xFFC6A0, 0x9FE8D8];
    const plan = [['main', 14], ['west', 7], ['east', 4], ['north', 5], ['south', 6]];
    let bi = 0;
    plan.forEach(([id, n]) => {
      const fl = (scenery[id] && scenery[id].flowers) || [];
      if (!fl.length) return;
      for (let k = 0; k < n; k++) {
        const f = fl[Math.min(fl.length - 1, Math.floor((k + 0.5) / n * fl.length))];
        buildButterfly(f.x, f.z, bfCols[bi % bfCols.length], bi); bi++;
      }
    });

    ambient = {
      mountains: PEAKS.length + massifs.length, hoppers: hoppers.length, butterflies: butterflies.length,
      flowers: swayFlowers.length, falls: falls.length, flows: flows.length, rings: waterRings.length,
      massifs: massifs.length, streams: streams.length, houses: houses.length,
      hopY: [], lean: [], bf: [], flow: 0, fall: 0, ring: 0,
    };
    window.__owAmbient = ambient;
  }

  // ---------- 发光晶石（奇械矿山点缀）----------
  function crystal(parent, x, z, s = 1, color = 0x7FE0DC) {
    const g = new THREE.Group();
    const main = cone(g, color, 0.2 * s, 0.95 * s, [0, 0.46 * s, 0], 5);
    main.rotation.y = rand(x * 3.1 + z * 1.7) * 3;
    const sa = cone(g, color, 0.13 * s, 0.56 * s, [0.24 * s, 0.28 * s, 0.05 * s], 5); sa.rotation.z = -0.38;
    const sb = cone(g, color, 0.11 * s, 0.44 * s, [-0.2 * s, 0.22 * s, -0.08 * s], 5); sb.rotation.z = 0.42;
    const core = new THREE.Mesh(new THREE.OctahedronGeometry(0.5, 0), crystalCoreMat);
    core.scale.set(0.12 * s, 0.46 * s, 0.12 * s); core.position.y = 0.46 * s; g.add(core);
    g.position.set(x, 0, z);
    parent.add(g);
    return g;
  }

  // ---------- 地标：主岛（石坛 + 高大石牌坊）----------
  function buildAltar() {
    const altar = new THREE.Group();
    const step = new THREE.Mesh(new THREE.CylinderGeometry(2.0, 2.15, 0.26, 36), toonMat(0xD8C9AE));
    step.position.y = 0.13; step.receiveShadow = true; step.castShadow = true; altar.add(step);
    const step2 = new THREE.Mesh(new THREE.CylinderGeometry(1.46, 1.56, 0.22, 36), toonMat(0xEFE5D2));
    step2.position.y = 0.36; step2.receiveShadow = true; altar.add(step2);
    const lit = !!GameState.world_flags.altar_lit;
    [0, 1, 2].forEach(i => {
      const px = (i - 1) * 0.82;
      cylinder(altar, 0xD9C9AE, 0.24, 0.3, 0.55, [px, 0.72, 0], 16);
      const orb = ball(altar, lit ? 0xFFD35C : 0xAEB7AB, [0.2, 0.24, 0.2], [px, 1.12, 0], false);
      colliders.push({ x: LANDMARKS.altar.x + px, z: LANDMARKS.altar.z, r: 0.3 });
      if (lit) {
        const halo = new THREE.Mesh(new THREE.SphereGeometry(0.42, 14, 10), new THREE.MeshBasicMaterial({ color: 0xFFE28A, transparent: true, opacity: 0.32 }));
        halo.position.set(px, 1.12, 0); altar.add(halo);
      }
    });
    // 石牌坊：两根雕花石柱 + 额枋 + 小石檐 + 两盏灯笼（立在石坛北侧，像山门一样把仪式感撑起来）
    const pz = -1.9, stone = 0xD9CBB2, stoneD = 0xB9AA90;
    [-1, 1].forEach(sd => {
      box(altar, stoneD, [0.62, 0.34, 0.62], [sd * 2.55, 0.17, pz]);
      cylinder(altar, stone, 0.24, 0.3, 3.6, [sd * 2.55, 2.14, pz], 10);
      box(altar, stoneD, [0.8, 0.16, 0.8], [sd * 2.55, 3.98, pz]);
    });
    box(altar, stoneD, [6.2, 0.34, 0.5], [0, 4.2, pz]);
    box(altar, 0xEFE5D2, [2.9, 0.24, 0.46], [0, 4.5, pz]);
    // 三间小楼顶：中间高、两侧低，像一座真正的三间石牌坊
    const gateRoof = cone(altar, 0xC96B58, 2.0, 0.62, [0, 4.95, pz], 4); gateRoof.rotation.y = Math.PI / 4; gateRoof.scale.z = 0.46;
    [-2.2, 2.2].forEach(px => {
      const side = cone(altar, 0xB85E50, 1.3, 0.5, [px, 4.6, pz], 4); side.rotation.y = Math.PI / 4; side.scale.z = 0.46;
      ball(altar, 0xFFD45C, [0.1, 0.1, 0.1], [px, 4.88, pz], false);
    });
    ball(altar, 0xFFD45C, [0.16, 0.16, 0.16], [0, 5.32, pz], false);
    [-1.55, 1.55].forEach(px => {
      const lantern = ball(altar, lit ? 0xFFE08A : 0xC9B48A, [0.17, 0.22, 0.17], [px, 3.62, pz + 0.32], false);
      lantern.userData.lantern = true;
    });
    if (lit) { const glow = new THREE.PointLight(0xFFD873, 2.2, 11); glow.position.set(0, 2.2, 0); altar.add(glow); }
    altar.position.set(LANDMARKS.altar.x, 0, LANDMARKS.altar.z); stage.scene.add(altar);
    register(altar, 'owl_altar', LANDMARKS.altar, 2.7);
  }

  // 秘密树屋：粗树干 + 一层大树屋 + 二层瞭望小阁楼 + 树冠，高约 9m
  function buildTreehouse() {
    const g = new THREE.Group();
    cylinder(g, 0x9C6F47, 0.58, 0.84, 5.6, [0, 2.8, 0], 14);
    [[0.78, 0.22, 0.5], [-0.78, 0.22, 0.45], [0.1, 0.22, 0.78]].forEach(([dx, dy, dz]) => {
      const root = ball(g, 0x8A5F3C, [0.3, 0.22, 0.42], [dx, dy, dz]);
      root.rotation.y = Math.atan2(dx, dz);
    });
    ball(g, 0x5CA85E, [2.55, 1.65, 2.35], [0, 7.55, -0.2]);
    ball(g, 0x76BC68, [1.4, 1.05, 1.35], [1.25, 6.85, 0.5], false);
    ball(g, 0x6BB662, [1.05, 0.85, 1.05], [-1.35, 8.0, 0.3], false);
    // 一层大木屋
    box(g, 0xC9996B, [2.55, 0.16, 2.25], [0, 2.72, 0.3]);
    box(g, 0xF1DBA8, [2.3, 1.68, 2.0], [0, 3.62, 0.3]);
    box(g, 0x8B5A2B, [2.42, 0.12, 2.12], [0, 2.86, 0.3]);
    const roof1 = cone(g, 0xE08A5A, 2.1, 1.45, [0, 5.15, 0.3], 4); roof1.rotation.y = Math.PI / 4;
    box(g, 0x8B5A2B, [0.74, 1.1, 0.12], [0, 3.28, 1.32]);
    ball(g, 0xFFE08A, [0.17, 0.17, 0.09], [0.78, 3.86, 1.32], false);
    box(g, 0xFFE08A, [0.36, 0.42, 0.1], [-0.72, 3.9, 1.32]);
    // 二层瞭望阁楼
    box(g, 0x8B5A2B, [1.62, 0.1, 1.46], [0, 5.8, 0.15]);
    box(g, 0xF7E7C0, [1.5, 1.15, 1.35], [0, 6.38, 0.15]);
    box(g, 0xFFE08A, [0.52, 0.46, 0.1], [0, 6.5, 0.84]);
    [-0.6, 0.6].forEach(px => box(g, 0xC9996B, [0.09, 0.9, 0.09], [px, 5.4, 0.86]));
    box(g, 0xC9996B, [1.44, 0.08, 0.09], [0, 5.86, 0.86]);
    const roof2 = cone(g, 0xC96B58, 1.28, 1.35, [0, 7.62, 0.15], 6); roof2.rotation.y = 0.3;
    ball(g, 0xFFD45C, [0.13, 0.13, 0.13], [0, 8.38, 0.15], false);
    // 木台阶 + 小平台
    box(g, 0xB9885C, [1.7, 0.16, 0.82], [0, 0.08, 1.86]);
    box(g, 0xB9885C, [1.3, 0.16, 0.5], [0, 0.52, 1.98]);
    g.position.set(LANDMARKS.treehouse.x, 0, LANDMARKS.treehouse.z); stage.scene.add(g);
    colliders.push({ x: LANDMARKS.treehouse.x, z: LANDMARKS.treehouse.z, r: 1.7 });
    const lbl = textSprite(g, '秘密树屋', { size: 36, pad: 12, scale: 0.48, bg: 'rgba(255,253,246,0.94)', border: '#E4D6BC', borderW: 6, color: '#5B6E5E' });
    lbl.position.set(0, 9.15, 1.1);
    register(g, 'treehouse_door', LANDMARKS.treehouse, 2.9);
  }

  // ---------- 地标：星语风车（西岛，高大塔式风车，点击叶轮会转）----------
  function buildWindmill() {
    const lx = LANDMARKS.windmill.x, lz = LANDMARKS.windmill.z;
    const g = new THREE.Group();
    // 石基 + 高塔身 + 木腰线
    const base = new THREE.Mesh(new THREE.CylinderGeometry(1.5, 1.66, 0.5, 24), toonMat(0xEADDC8));
    base.position.y = 0.25; base.receiveShadow = true; g.add(base);
    const tower = new THREE.Mesh(new THREE.CylinderGeometry(0.94, 1.32, 4.9, 24), toonMat(0xFFF3E1));
    tower.position.y = 2.95; tower.castShadow = true; tower.receiveShadow = true; g.add(tower);
    cylinder(g, 0xC9996B, 1.04, 1.1, 0.16, [0, 2.5, 0], 24);
    cylinder(g, 0xC9996B, 0.98, 1.02, 0.12, [0, 4.55, 0], 24);
    // 阳台平台 + 栏杆
    const ring = new THREE.Mesh(new THREE.CylinderGeometry(1.68, 1.68, 0.14, 22), toonMat(0xE2C193));
    ring.position.y = 4.62; ring.castShadow = true; g.add(ring);
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2;
      cylinder(g, 0x9C6B3B, 0.04, 0.04, 0.46, [Math.cos(a) * 1.58, 4.92, Math.sin(a) * 1.58], 5);
    }
    const rail = new THREE.Mesh(new THREE.TorusGeometry(1.58, 0.045, 6, 28), toon(0x9C6B3B));
    rail.rotation.x = Math.PI / 2; rail.position.y = 5.15; g.add(rail);
    // 门窗（暖光）
    box(g, 0x8B5A2B, [0.6, 1.0, 0.14], [0, 0.9, 1.26]);
    [[0, 1.92, 1.2, 0.36, 0.5], [0, 3.72, 1.04, 0.34, 0.46]].forEach(([x, y, z, w2, h2]) => {
      box(g, 0x8B5A2B, [w2 + 0.12, h2 + 0.12, 0.08], [x, y, z]);
      box(g, 0xFFE08A, [w2, h2, 0.1], [x, y, z + 0.01]);
    });
    // 粉色尖顶 + 金顶球
    const roof = cone(g, 0xE88EA0, 1.36, 1.85, [0, 6.32, 0], 18);
    ball(g, 0xFFD45C, [0.18, 0.18, 0.18], [0, 7.35, 0]);
    // 大四叶风车（朝南略朝镜头）
    const hub = new THREE.Group(); hub.position.set(0, 5.05, 1.28); hub.rotation.y = 0.18; g.add(hub);
    const axle = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.2, 0.5, 12), toon(0x8B5A2B));
    axle.rotation.x = Math.PI / 2; hub.add(axle);
    for (let i = 0; i < 4; i++) {
      const arm = new THREE.Group(); arm.rotation.z = i * Math.PI / 2 + 0.35;
      box(arm, 0xC58F5E, [0.14, 2.35, 0.11], [0, 1.22, 0.16]);
      box(arm, 0xFFF7E8, [0.64, 1.72, 0.07], [0.38, 1.42, 0.16]);
      box(arm, 0xFFD98E, [0.64, 0.2, 0.08], [0.38, 2.32, 0.16]);
      hub.add(arm);
    }
    // 塔边风铃花串
    [0.9, 1.2, 1.5].forEach((yy, i) => ball(g, [0xFFD76A, 0xFF9FB8, 0xFFFFFF][i], [0.1, 0.1, 0.1], [-1.26 - i * 0.05, yy + 0.9, 1.02], false));
    g.position.set(lx, 0, lz); stage.scene.add(g);
    colliders.push({ x: lx, z: lz, r: 1.5 });
    const lbl = textSprite(g, '星语风车', { size: 36, pad: 12, scale: 0.48, bg: 'rgba(255,253,246,0.94)', border: '#F0CFD8', borderW: 6, color: '#7A5560' });
    lbl.position.set(0, 8.45, 0.25);
    register(g, 'windmill_hub', LANDMARKS.windmill, 3.6);
    windmill = { group: g, hub, boost: 0, lx, lz };
  }

  function spinWindmill() {
    if (!windmill) return;
    windmill.boost = 1;
    Audio.chime(3);
    const c = new THREE.Vector3(windmill.lx, 4.7, windmill.lz + 1.4);
    stage.particles.burst(c, 0xFFB7C8, 10);
    stage.particles.burst(c, 0xFFF3C4, 6);
    hero.cheer(0.9);
    if (!GameState.world_flags.windmill_spun) {
      GameState.setWorldFlag('windmill_spun', true);
      GameState.addRewards(12, 15);
      GameState.recordLearn('art', 1);
      const fed = GameState.feedVitality(8, 'windmill');
      Audio.chime(4);
      if (npcs.deer) npcs.deer.play('cheer', 1.3);
      toast(fed > 0 ? `风车呼啦啦转起来啦！橡果 +12，灵兽活力 +${fed}` : '风车呼啦啦转起来啦！橡果 +12', 3200);
      refreshHUD();
    }
  }

  // ---------- 地标：齿轮矿洞（东岛，矿井 + 高大井架 + 矿仓烟囱 + 轨道矿车 + 晶石）----------
  function makeGear(color, radius, teeth, thick) {
    const g = new THREE.Group();
    const wheel = new THREE.Mesh(new THREE.CylinderGeometry(radius, radius, thick, 20), toon(color));
    wheel.rotation.x = Math.PI / 2; g.add(wheel);
    for (let i = 0; i < teeth; i++) {
      const a = (i / teeth) * Math.PI * 2;
      const t = box(g, color, [radius * 0.32, radius * 0.32, thick], [Math.cos(a) * radius * 1.08, Math.sin(a) * radius * 1.08, 0]);
      t.rotation.z = a;
    }
    ball(g, 0x6B5638, [radius * 0.3, radius * 0.3, thick * 0.85], [0, 0, 0.03], false);
    return g;
  }

  function buildMine() {
    const mx = LANDMARKS.mine.x, mz = LANDMARKS.mine.z;
    const g = new THREE.Group(); g.position.set(mx, 0, mz);
    const rot = Math.atan2(ISLAND.east.x - mx, ISLAND.east.z - mz); // 洞口朝岛心
    g.rotation.y = rot;
    // 山体（几块大石）
    ball(g, 0x8E8A93, [2.4, 1.9, 1.9], [0, 1.1, -0.9]);
    ball(g, 0xA39AA0, [1.6, 1.45, 1.4], [1.55, 0.95, -0.75], false);
    ball(g, 0x7F7D8A, [1.5, 1.3, 1.3], [-1.55, 0.9, -0.7], false);
    ball(g, 0xA39AA0, [1.3, 0.9, 1.1], [0.2, 2.35, -1.0], false);
    // 洞口（深色半圆拱）
    const mouth = new THREE.Mesh(new THREE.CircleGeometry(0.84, 24, 0, Math.PI), new THREE.MeshBasicMaterial({ color: 0x2A2333 }));
    mouth.position.set(0, 0.06, 0.97); g.add(mouth);
    // 木框：两根立柱 + 横梁 + 小顶棚
    [-0.98, 0.98].forEach(sx => box(g, 0x8B5A2B, [0.22, 1.52, 0.22], [sx, 0.76, 1.0]));
    box(g, 0x9C6B3B, [2.52, 0.26, 0.3], [0, 1.64, 1.0]);
    box(g, 0xC69458, [2.0, 0.14, 0.9], [0, 1.93, 0.88]);
    // 矿灯（暖黄光球）
    [-1.06, 1.06].forEach(sx => {
      ball(g, 0xFFD35C, [0.15, 0.18, 0.15], [sx, 1.42, 1.26], false);
      const halo = new THREE.Mesh(new THREE.SphereGeometry(0.3, 12, 10), new THREE.MeshBasicMaterial({ color: 0xFFE08A, transparent: true, opacity: 0.3 }));
      halo.position.set(sx, 1.42, 1.26); g.add(halo);
    });
    // 高大矿井架：四根斜腿 + 横撑 + 顶台 + 顶棚 + 天轮（会转）
    [[-1.15, 1.02, -0.52, 0.38], [1.15, 1.02, 0.52, 0.38], [-1.15, 0.1, -0.52, -0.42], [1.15, 0.1, 0.52, -0.42]].forEach(([x1, z1, x2, z2]) => {
      strut(g, 0x8B5A2B, x1, 0.08, z1, x2, 4.5, z2, 0.075);
    });
    box(g, 0x9C6B3B, [0.96, 0.12, 0.8], [0, 2.24, 0.22]);
    box(g, 0xB98B4A, [0.82, 0.1, 0.66], [0, 3.44, 0.2]);
    box(g, 0x9C6B3B, [1.5, 0.16, 1.12], [0, 4.56, 0.22]);
    const headRoof = cone(g, 0xC96B58, 1.18, 0.72, [0, 5.0, 0.22], 4); headRoof.rotation.y = Math.PI / 4; headRoof.scale.z = 0.82;
    const wheel = makeGear(0xD9B25C, 0.46, 10, 0.12); wheel.position.set(0, 4.86, 0.72); g.add(wheel);
    // 轨道矿车（洞口右侧）
    for (let i = 0; i < 6; i++) box(g, 0x7A5A3E, [1.05, 0.08, 0.16], [0, 0.06, 1.25 + i * 0.42]);
    [-0.38, 0.38].forEach(sx => box(g, 0xB8C0C8, [0.07, 0.07, 2.7], [sx, 0.12, 2.35]));
    const cart = new THREE.Group(); cart.position.set(0, 0.38, 2.35); g.add(cart);
    box(cart, 0x6F7C8A, [0.72, 0.5, 0.94], [0, 0, 0]);
    box(cart, 0x4E5A66, [0.62, 0.1, 0.84], [0, 0.24, 0]);
    ball(cart, 0xD9B25C, [0.17, 0.16, 0.17], [-0.14, 0.34, 0.16], false);
    ball(cart, 0x7FE0DC, [0.15, 0.15, 0.15], [0.16, 0.33, -0.12], false);
    ball(cart, 0xD9B25C, [0.13, 0.12, 0.13], [0.1, 0.46, 0.22], false);
    [-0.36, 0.36].forEach(sx => [-0.3, 0.3].forEach(sz => {
      const w = new THREE.Mesh(new THREE.CylinderGeometry(0.15, 0.15, 0.08, 14), toon(0x3F4850));
      w.rotation.z = Math.PI / 2; w.position.set(sx, -0.28, sz); cart.add(w);
    }));
    // 高大矿石仓（圆筒塔 + 锥顶 + 木箍）
    bag: {
      const sx = -2.35, szz = -0.9;
      cylinder(g, 0xB9AEA0, 0.62, 0.72, 4.4, [sx, 2.2, szz], 16);
      cylinder(g, 0x8F8578, 0.74, 0.76, 0.2, [sx, 0.3, szz], 16);
      cylinder(g, 0x8B6B4A, 0.68, 0.7, 0.1, [sx, 2.2, szz], 16);
      cylinder(g, 0x8B6B4A, 0.68, 0.7, 0.1, [sx, 3.4, szz], 16);
      const cr = cone(g, 0x9C5E4A, 0.86, 0.72, [sx, 4.76, szz], 12);
      ball(g, 0xFFD45C, [0.12, 0.12, 0.12], [sx, 5.2, szz], false);
    }
    // 洞口晶石
    crystal(g, 1.55, 0.95, 0.72, 0x8FE8E0);
    crystal(g, -1.52, 1.02, 0.62, 0x9FD6F2);
    crystal(g, -1.88, 0.5, 0.42, 0x8FE8E0);
    stage.scene.add(g);
    // 碰撞：山体 + 矿车 + 矿石仓
    colliders.push({ x: mx, z: mz, r: 1.95 });
    colliders.push({ x: mx + Math.sin(rot) * 2.35, z: mz + Math.cos(rot) * 2.35, r: 0.62 });
    const siloX = -2.35, siloZ = -0.9;
    colliders.push({ x: mx + siloX * Math.cos(rot) + siloZ * Math.sin(rot), z: mz - siloX * Math.sin(rot) + siloZ * Math.cos(rot), r: 0.8 });
    const lbl = textSprite(g, '齿轮矿洞', { size: 36, pad: 12, scale: 0.48, bg: 'rgba(255,253,246,0.94)', border: '#E6D6B4', borderW: 6, color: '#6B5A45' });
    lbl.position.set(0, 5.95, 0.3);
    register(g, 'mine_gate', LANDMARKS.mine, 3.6);
    mine = { group: g, gearA: wheel, gearB: null, boost: 0, rot };
  }

  function spinMine() {
    if (!mine) return;
    mine.boost = 1;
    Audio.chime(2);
    const c = new THREE.Vector3(LANDMARKS.mine.x, 3.4, LANDMARKS.mine.z);
    stage.particles.burst(c, 0x7FE0DC, 9);
    stage.particles.burst(c, 0xFFD45C, 7);
    hero.cheer(0.9);
    if (!GameState.world_flags.mine_spun) {
      GameState.setWorldFlag('mine_spun', true);
      GameState.addRewards(14, 18);
      GameState.recordLearn('math', 1);
      const fed = GameState.feedVitality(8, 'mine');
      Audio.chime(4);
      if (npcs.mechcoon) npcs.mechcoon.play('cheer', 1.3);
      toast(fed > 0 ? `矿洞齿轮咔哒咔哒转起来啦！橡果 +14，灵兽活力 +${fed}` : '矿洞齿轮咔哒咔哒转起来啦！橡果 +14', 3200);
      refreshHUD();
    }
  }

  // ---------- 地标：星湖（北岛，湖面 + 荷叶 + 芦苇 + 小码头）----------
  function buildLake() {
    const lx = LAKE.x, lz = LAKE.z, R = LAKE.r;
    const g = new THREE.Group(); g.position.set(lx, 0, lz);
    const lakeTex = waterTexture('lake', 12.5);
    lakeTex.repeat.set(2.6, 2.6);
    const water = new THREE.Mesh(new THREE.CircleGeometry(R, 52), new THREE.MeshToonMaterial({ color: 0x7ED3E8, map: lakeTex }));
    water.rotation.x = -Math.PI / 2; water.position.y = 0.05; water.receiveShadow = true; g.add(water);
    flows.push({ map: lakeTex, speed: 0.045 });
    const deep = new THREE.Mesh(new THREE.CircleGeometry(R * 0.62, 40), new THREE.MeshBasicMaterial({ color: 0x5FBBDD, transparent: true, opacity: 0.5, depthWrite: false }));
    deep.rotation.x = -Math.PI / 2; deep.position.y = 0.06; g.add(deep);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(R, 0.24, 8, 56), toonMat(0xE8D9A8));
    rim.rotation.x = Math.PI / 2; rim.position.y = 0.04; g.add(rim);
    // 荷叶 + 荷花
    for (let i = 0; i < 12; i++) {
      const a = i * 0.9 + 0.4, rad = R * (0.34 + rand(i + 21) * 0.5);
      const px = Math.cos(a) * rad, pz = Math.sin(a) * rad;
      const pad = new THREE.Mesh(new THREE.CylinderGeometry(0.36, 0.4, 0.05, 16), toonMat(0x6DBF7A));
      pad.position.set(px, 0.09, pz); g.add(pad);
      if (i % 2 === 0) ball(g, i % 4 === 0 ? 0xFFB7D0 : 0xFFF3F8, [0.16, 0.12, 0.16], [px + 0.05, 0.18, pz - 0.04], false);
    }
    // 湖面星星倒影（轻轻闪）
    for (let i = 0; i < 8; i++) {
      const a = rand(i + 61) * Math.PI * 2, rad = R * (0.23 + rand(i + 71) * 0.55);
      const st = ball(g, 0xFFF8D2, [0.065, 0.065, 0.065], [Math.cos(a) * rad, 0.085, Math.sin(a) * rad], false);
      floaters.push({ obj: st, type: 'spin', amp: 0.02, speed: 1.6, phase: i * 1.3, baseY: 0.085 });
    }
    // 湖面一圈圈荡开的涟漪（从湖心向外扩，越扩越淡）
    for (let i = 0; i < 6; i++) {
      const a = rand(i + 141) * Math.PI * 2, rad = R * (0.12 + rand(i + 151) * 0.5);
      const ring = new THREE.Mesh(new THREE.RingGeometry(0.1, 0.15, 22), new THREE.MeshBasicMaterial({ color: 0xEFFCFF, transparent: true, opacity: 0.5, depthWrite: false, side: THREE.DoubleSide }));
      ring.rotation.x = -Math.PI / 2; ring.position.set(lx + Math.cos(a) * rad, 0.08, lz + Math.sin(a) * rad);
      stage.scene.add(ring);
      waterRings.push({ mesh: ring, phase: i / 6 + rand(i + 161) * 0.1, speed: 0.5 + rand(i + 171) * 0.2, loop: true, baseX: 1.6 + rand(i + 181) * 0.8, baseOpacity: 0.52 });
    }
    // 芦苇
    for (let i = 0; i < 16; i++) {
      const a = (i / 16) * Math.PI * 2 + rand(i + 81) * 0.4, rad = R + 0.35 + rand(i + 91) * 0.5;
      const h = 0.8 + rand(i + 101) * 0.7;
      cylinder(g, 0x8FB86A, 0.03, 0.045, h, [Math.cos(a) * rad, h / 2, Math.sin(a) * rad], 5);
      ball(g, 0xB98B52, [0.07, 0.2, 0.07], [Math.cos(a) * rad, h + 0.14, Math.sin(a) * rad], false);
    }
    // 小木码头（从南岸伸进湖里）
    const dock = new THREE.Group(); dock.position.set(0, 0.08, 0); g.add(dock);
    for (let i = 0; i < 4; i++) box(dock, i % 2 ? 0xD7A05C : 0xC9954F, [0.9, 0.09, 0.44], [0, 0.03, -R + 0.55 + i * 0.5]);
    [-0.4, 0.4].forEach(sx => [-R + 0.6, -R + 2.5].forEach(sz => cylinder(dock, 0x8F5F33, 0.06, 0.07, 0.5, [sx, 0.2, sz], 6)));
    stage.scene.add(g);
    colliders.push({ x: lx, z: lz, r: R - 0.15 });
  }

  // ---------- 地标：星湖观星台（北岛，石塔 + 穹顶天文台 + 旋转星盘 + 望远镜）----------
  function buildObservatory() {
    const ox = LANDMARKS.observatory.x, oz = LANDMARKS.observatory.z;
    const g = new THREE.Group(); g.position.set(ox, 0, oz);
    const base = new THREE.Mesh(new THREE.CylinderGeometry(2.35, 2.55, 0.4, 28), toonMat(0xE3D7C2));
    base.position.y = 0.2; base.receiveShadow = true; g.add(base);
    const base2 = new THREE.Mesh(new THREE.CylinderGeometry(1.95, 2.1, 0.3, 28), toonMat(0xEFE7D6));
    base2.position.y = 0.55; base2.receiveShadow = true; g.add(base2);
    // 高塔身（三段石鼓 + 腰线）
    const drum = new THREE.Mesh(new THREE.CylinderGeometry(1.35, 1.68, 4.3, 26), toonMat(0xF1E9D8));
    drum.position.y = 2.85; drum.castShadow = true; drum.receiveShadow = true; g.add(drum);
    [1.35, 3.0, 4.5].forEach(yy => cylinder(g, 0xC9BBA2, 1.5 - (yy - 1.35) * 0.06, 1.56 - (yy - 1.35) * 0.06, 0.12, [0, yy, 0], 26));
    // 塔身亮窗（朝南）
    [[0, 1.9, 0.34, 0.46], [0, 3.25, 0.3, 0.42], [0, 4.35, 0.26, 0.34]].forEach(([x, y, w2, h2], i) => {
      const rz = 1.56 - (y - 1.35) * 0.055;
      box(g, 0x8B6B4A, [w2 + 0.12, h2 + 0.12, 0.08], [x, y, rz + 0.01]);
      box(g, 0xFFE08A, [w2, h2, 0.1], [x, y, rz + 0.02]);
    });
    // 观景环廊 + 栏杆
    const balcony = new THREE.Mesh(new THREE.CylinderGeometry(2.05, 2.05, 0.16, 24), toonMat(0xE3D7C2));
    balcony.position.y = 5.15; balcony.castShadow = true; g.add(balcony);
    for (let i = 0; i < 10; i++) {
      const a = (i / 10) * Math.PI * 2;
      cylinder(g, 0xBFA98A, 0.045, 0.045, 0.5, [Math.cos(a) * 1.92, 5.48, Math.sin(a) * 1.92], 5);
    }
    const brail = new THREE.Mesh(new THREE.TorusGeometry(1.92, 0.05, 6, 30), toon(0xBFA98A));
    brail.rotation.x = Math.PI / 2; brail.position.y = 5.74; g.add(brail);
    // 天文穹顶（半圆 + 鼓座）
    cylinder(g, 0xEFE7D6, 1.38, 1.42, 0.3, [0, 5.38, 0], 24);
    const dome = new THREE.Mesh(new THREE.SphereGeometry(1.42, 22, 12, 0, Math.PI * 2, 0, Math.PI / 2), toonMat(0x6E9BC4));
    dome.position.y = 5.52; dome.castShadow = true; g.add(dome);
    box(g, 0x3F5F86, [0.46, 1.08, 0.3], [0, 6.42, 0.92]);
    // 黄铜望远镜（从穹顶斜指天空，会轻轻摆动）
    const tube = new THREE.Group(); tube.position.set(0, 6.42, 0.3); tube.rotation.x = -0.95; g.add(tube);
    cylinder(tube, 0xCFA85A, 0.19, 0.28, 2.0, [0, 0.55, 0], 14);
    cylinder(tube, 0xB98B4A, 0.12, 0.16, 0.5, [0, -0.62, 0], 12);
    const lens = new THREE.Mesh(new THREE.CircleGeometry(0.19, 18), new THREE.MeshBasicMaterial({ color: 0x9FE6F5 }));
    lens.position.y = 1.56; lens.rotation.x = -Math.PI / 2; tube.add(lens);
    ball(tube, 0xFFF2B0, [0.15, 0.15, 0.15], [0, 1.66, 0], false);
    // 星盘圆环（点击后旋转）
    const dial = new THREE.Group(); dial.position.set(0, 0.72, 0); g.add(dial);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(1.55, 0.08, 8, 48), toon(0xE8C25A));
    ring.rotation.x = Math.PI / 2; dial.add(ring);
    for (let i = 0; i < 10; i++) {
      const a = (i / 10) * Math.PI * 2;
      ball(dial, 0xFFF2B0, [0.1, 0.1, 0.1], [Math.cos(a) * 1.55, 0.03, Math.sin(a) * 1.55], false);
    }
    const lbl = textSprite(g, '星湖观星台', { size: 36, pad: 12, scale: 0.48, bg: 'rgba(255,253,246,0.94)', border: '#BFE3EA', borderW: 6, color: '#3F6270' });
    lbl.position.set(0, 9.15, 0.2);
    stage.scene.add(g);
    colliders.push({ x: ox, z: oz, r: 2.15 });
    register(g, 'observatory', LANDMARKS.observatory, 3.6);
    observatory = { group: g, tube, dial, boost: 0 };
  }

  function spinObservatory() {
    if (!observatory) return;
    observatory.boost = 1;
    Audio.chime(3);
    const c = new THREE.Vector3(LANDMARKS.observatory.x, 5.6, LANDMARKS.observatory.z);
    stage.particles.burst(c, 0xFFF2B0, 10);
    stage.particles.burst(c, 0x9FE6F5, 6);
    hero.cheer(0.9);
    if (!GameState.world_flags.star_gazed) {
      GameState.setWorldFlag('star_gazed', true);
      GameState.addRewards(16, 18);
      GameState.recordLearn('science', 1);
      const fed = GameState.feedVitality(8, 'observatory');
      Audio.chime(4);
      if (npcs.frog) npcs.frog.play('cheer', 1.3);
      toast(fed > 0 ? `星湖观星台转起来啦，星星亮晶晶！橡果 +16，灵兽活力 +${fed}` : '星湖观星台转起来啦，星星亮晶晶！橡果 +16', 3200);
      refreshHUD();
    }
  }

  // ---------- 地标：蒲公英风车（南岛，高大木塔 + 六瓣彩色大风车，点击后转起来）----------
  function buildPinwheel() {
    const px = LANDMARKS.pinwheel.x, pz = LANDMARKS.pinwheel.z;
    const g = new THREE.Group(); g.position.set(px, 0, pz);
    const mound = new THREE.Mesh(new THREE.SphereGeometry(2.1, 20, 12, 0, Math.PI * 2, 0, Math.PI / 2), toonMat(0xB6D27E));
    mound.scale.y = 0.24; mound.receiveShadow = true; g.add(mound);
    // 石基 + 木塔（两根立柱夹着斜撑）+ 观景小台
    cylinder(g, 0xD9CDB8, 0.62, 0.78, 0.34, [0, 0.17, 0], 16);
    [-0.3, 0.3].forEach(sx => cylinder(g, 0xF1E7D2, 0.1, 0.14, 5.2, [sx, 2.9, 0], 8));
    for (let i = 0; i < 5; i++) {
      const y0 = 0.6 + i * 0.95;
      strut(g, 0xB98B5C, -0.3, y0, 0, 0.3, y0 + 0.95, 0, 0.05);
      strut(g, 0xB98B5C, 0.3, y0, 0, -0.3, y0 + 0.95, 0, 0.05);
      box(g, 0xC9996B, [0.76, 0.09, 0.74], [0, y0, 0]);
    }
    cylinder(g, 0xEADBC0, 0.66, 0.66, 0.14, [0, 4.9, 0], 16);
    const hub = new THREE.Group(); hub.position.set(0, 5.45, 0.24); g.add(hub);
    ball(hub, 0xFFF3C4, [0.24, 0.24, 0.14], [0, 0, 0.08], false);
    const cols = [0xFF8FB0, 0xFFD24A, 0x8FD3F2, 0x9EDB8A, 0xC6A6F0, 0xFFB07A];
    for (let i = 0; i < 6; i++) {
      const arm = new THREE.Group(); arm.rotation.z = (i / 6) * Math.PI * 2; hub.add(arm);
      const b1 = box(arm, cols[i], [0.42, 1.24, 0.06], [0.25, 0.72, 0.02]); b1.rotation.z = 0.28;
      const b2 = box(arm, lightenHex(cols[i], 0.25), [0.28, 0.76, 0.06], [-0.09, 0.55, 0.03]); b2.rotation.z = -0.35;
    }
    // 土坡上一圈小花
    for (let i = 0; i < 10; i++) {
      const a = (i / 10) * Math.PI * 2;
      ball(g, cols[i % cols.length], [0.12, 0.085, 0.12], [Math.cos(a) * 1.75, 0.3, Math.sin(a) * 1.75], false);
    }
    const lbl = textSprite(g, '蒲公英风车', { size: 36, pad: 12, scale: 0.48, bg: 'rgba(255,253,246,0.94)', border: '#EAD9A8', borderW: 6, color: '#7A6238' });
    lbl.position.set(0, 7.6, 0.2);
    // 拾取代理：一片不可见的圆盘盖住旋转的六瓣叶轮，点叶轮任意位置都稳定命中（不然会从叶片缝隙漏过去、被当成点地面）
    const hit = new THREE.Mesh(
      new THREE.CircleGeometry(1.9, 22),
      new THREE.MeshBasicMaterial({ transparent: true, opacity: 0, depthWrite: false }),
    );
    hit.position.set(0, 5.45, 0.42);
    g.add(hit);
    stage.scene.add(g);
    colliders.push({ x: px, z: pz, r: 1.8 });
    register(g, 'pinwheel_park', LANDMARKS.pinwheel, 3.6);
    clickable[clickable.length - 1].projY = 5.45; // 自动化点击坐标也对准叶轮中心
    pinwheel = { group: g, hub, boost: 0 };
  }

  function spinPinwheel() {
    if (!pinwheel) return;
    pinwheel.boost = 1;
    Audio.chime(3);
    const c = new THREE.Vector3(LANDMARKS.pinwheel.x, 5.5, LANDMARKS.pinwheel.z);
    stage.particles.burst(c, 0xFFD9E2, 10);
    stage.particles.burst(c, 0xFFF3C4, 7);
    hero.cheer(0.9);
    if (!GameState.world_flags.pinwheel_spun) {
      GameState.setWorldFlag('pinwheel_spun', true);
      GameState.addRewards(16, 18);
      GameState.recordLearn('art', 1);
      const fed = GameState.feedVitality(8, 'pinwheel');
      Audio.chime(4);
      if (npcs.sheep) npcs.sheep.play('cheer', 1.3);
      toast(fed > 0 ? `蒲公英风车呼呼转起来啦，小伞兵起飞咯！橡果 +16，灵兽活力 +${fed}` : '蒲公英风车呼呼转起来啦，小伞兵起飞咯！橡果 +16', 3200);
      refreshHUD();
    }
  }

  // 星湖畔小蛙 / 棉花小羊交朋友：一次性旗标 + 奖励
  function meetFriend(kind) {
    const flag = kind === 'frog' ? 'frog_met' : 'sheep_met';
    if (GameState.world_flags[flag]) return;
    GameState.setWorldFlag(flag, true);
    const pos = NPCS[kind];
    GameState.addRewards(16, 20);
    stage.particles.burst(new THREE.Vector3(pos.x, 1.6, pos.z), 0xFFD45C, 12);
    stage.particles.burst(new THREE.Vector3(pos.x, 1.4, pos.z), kind === 'frog' ? 0x8FE8E0 : 0xFFD9E2, 8);
    Audio.chime(4);
    if (npcs[kind]) npcs[kind].play('cheer', 1.4);
    hero.cheer(1.1);
    GameState.recordLearn('heart', 1);
    const fed = GameState.feedVitality(8, 'friend');
    toast((kind === 'frog' ? '星湖小蛙很开心！橡果 +16' : '棉花小羊很开心！橡果 +16') + (fed > 0 ? `，灵兽活力 +${fed}` : ''), 3400);
    refreshHUD();
  }

  function meetMechcoon() {
    if (GameState.world_flags.mechcoon_met) return;
    GameState.setWorldFlag('mechcoon_met', true);
    const isNew = GameState.discoverSpirit('mechcoon');
    GameState.addRewards(15, 20);
    stage.particles.burst(new THREE.Vector3(NPCS.mechcoon.x, 1.6, NPCS.mechcoon.z), 0xFFD45C, 12);
    stage.particles.burst(new THREE.Vector3(NPCS.mechcoon.x, 1.4, NPCS.mechcoon.z), 0x7FE0DC, 8);
    Audio.chime(4);
    if (npcs.mechcoon) npcs.mechcoon.play('cheer', 1.4);
    hero.cheer(1.1);
    GameState.recordLearn('math', 1);
    const fed = GameState.feedVitality(8, 'mechcoon');
    toast((isNew ? '新伙伴「发条小狸猫」加入图鉴啦！橡果 +15' : '发条小狸猫很开心！橡果 +15') + (fed > 0 ? `，灵兽活力 +${fed}` : ''), 3400);
    refreshHUD();
  }

  // ========================================================================
  // 试炼星门（每岛 2~3 座：记忆星阵 / 算术架桥 / 音律滑梯 / 星图连线 / 星尘问答）
  //   点击 → 星门守护者小对话 → 进入 trial 小游戏；通关点亮旗标与金星
  // ========================================================================
  function buildTrials() {
    TRIALS.forEach(t => {
      const dom = DOMAIN_MAP[t.domain] || DOMAINS[0];
      const col = new THREE.Color(dom.color).getHex();
      const lit = !!GameState.world_flags[t.flag];
      const g = new THREE.Group();
      g.position.set(t.x, 0, t.z);
      // 圆形石台（两层）
      const base = new THREE.Mesh(new THREE.CylinderGeometry(1.95, 2.2, 0.32, 30), toon(0xEBDFC8));
      base.position.y = 0.16; base.castShadow = true; base.receiveShadow = true; g.add(base);
      const baseTop = new THREE.Mesh(new THREE.CylinderGeometry(1.58, 1.72, 0.12, 28), toon(0xF8F1E0));
      baseTop.position.y = 0.35; baseTop.receiveShadow = true; g.add(baseTop);
      // 两根石柱 + 柱顶晶石
      [-1.18, 1.18].forEach(sx => {
        cylinder(g, 0xD8CBB3, 0.24, 0.34, 2.9, [sx, 1.8, 0], 12);
        cylinder(g, 0xC7B99E, 0.32, 0.36, 0.24, [sx, 0.52, 0], 12);
        cylinder(g, 0xC7B99E, 0.3, 0.32, 0.22, [sx, 3.22, 0], 12);
        const gem = new THREE.Mesh(new THREE.OctahedronGeometry(0.24, 0), new THREE.MeshBasicMaterial({ color: lit ? 0xFFE066 : col }));
        gem.position.set(sx, 3.62, 0); g.add(gem);
        if (lit) ball(g, 0xFFF0A8, [0.09, 0.09, 0.09], [sx, 3.62, 0], false);
      });
      // 星门圆环（带四颗轨道小星，缓慢自转）+ 内圈光幕
      const ringGroup = new THREE.Group(); ringGroup.position.set(0, 2.34, 0); g.add(ringGroup);
      const ring = new THREE.Mesh(new THREE.TorusGeometry(1.28, 0.15, 12, 44), new THREE.MeshBasicMaterial({ color: lit ? 0xFFD45C : col }));
      ringGroup.add(ring);
      [0, 1, 2, 3].forEach(k => {
        const a = k * Math.PI / 2;
        ball(ringGroup, lit ? 0xFFF3B0 : lightenHex(col, 0.35), [0.1, 0.1, 0.1], [Math.cos(a) * 1.28, Math.sin(a) * 1.28, 0.02], false);
      });
      const halo = new THREE.Mesh(new THREE.CircleGeometry(1.12, 36), new THREE.MeshBasicMaterial({
        color: lit ? 0xFFE894 : col, transparent: true, opacity: lit ? 0.34 : 0.2, depthWrite: false, side: THREE.DoubleSide,
      }));
      halo.position.set(0, 2.34, -0.02); g.add(halo);
      // 门顶星标 + 地面光晕环
      const star = new THREE.Mesh(new THREE.OctahedronGeometry(0.3, 0), new THREE.MeshBasicMaterial({ color: lit ? 0xFFE066 : 0xEFF6FF }));
      star.position.set(0, 4.28, 0); g.add(star);
      const glowRing = new THREE.Mesh(new THREE.RingGeometry(1.3, 1.72, 32), new THREE.MeshBasicMaterial({
        color: lit ? 0xFFE08A : col, transparent: true, opacity: lit ? 0.5 : 0.34, depthWrite: false, side: THREE.DoubleSide,
      }));
      glowRing.rotation.x = -Math.PI / 2; glowRing.position.y = 0.42; g.add(glowRing);
      // 名牌
      const lbl = textSprite(g, lit ? `${t.name} · 已点亮` : t.name, {
        size: 34, pad: 12, scale: 0.46, bg: 'rgba(255,253,246,0.95)', border: dom.color, borderW: 6, color: '#3F5A4B',
      });
      lbl.position.set(0, 4.95, 0.15);
      stage.scene.add(g);
      colliders.push({ x: t.x, z: t.z, r: 1.15 });
      register(g, t.id, { x: t.x, z: t.z }, 2.9);
      clickable[clickable.length - 1].projY = 2.34;
      trialGates.push({ spec: t, ringGroup, star, halo, glowRing, lit });
    });
  }

  // ========================================================================
  // 探索难关 A · 拦路星雾（v6）：主线中后期，每座卫星岛的桥头会飘来一团带眼睛的紫雾
  //   靠近 → 星雾出 1 道本岛领域的限时题 → 答对驱散（星尘结晶 +1 / 活力 +8 / 领域成长 +1）；
  //   答错或超时 → 被推回桥头、活力 −3，等冷却后再来（答对前它一直守在桥头）。
  // ========================================================================
  function buildMists() {
    MIST_DEFS.forEach(def => {
      const dom = DOMAIN_MAP[def.domain] || DOMAINS[0];
      const g = new THREE.Group(); g.position.set(def.x, 0, def.z);
      // 雾团：四颗半透明雾球叠成一朵会呼吸的紫雾
      const orbs = [];
      [[0, 1.0, 0, 1.08], [-0.8, 0.72, 0.22, 0.78], [0.82, 0.76, -0.18, 0.74], [0.05, 1.58, -0.05, 0.68]].forEach(([x, y, z, r], i) => {
        const orb = new THREE.Mesh(new THREE.SphereGeometry(r, 18, 14), new THREE.MeshBasicMaterial({
          color: i === 0 ? 0xD7C4F7 : 0xC6B0EF, transparent: true, opacity: 0.56, depthWrite: false,
        }));
        orb.position.set(x, y, z); g.add(orb); orbs.push(orb);
      });
      // 一双发亮的小眼睛（会左右张望）
      const eyes = new THREE.Group(); eyes.position.set(0, 1.06, 0.96); g.add(eyes);
      const eyeMat = new THREE.MeshBasicMaterial({ color: 0xFFFDF4 });
      const pupilMat = new THREE.MeshBasicMaterial({ color: 0x4A3278 });
      [-0.34, 0.34].forEach(ex => {
        const e = new THREE.Mesh(new THREE.SphereGeometry(0.2, 14, 12), eyeMat); e.position.set(ex, 0, 0); e.scale.z = 0.55; eyes.add(e);
        const pp = new THREE.Mesh(new THREE.SphereGeometry(0.09, 10, 8), pupilMat); pp.position.set(ex * 0.94, 0, 0.12); eyes.add(pp);
      });
      // 旋转的雾环 + 地面阴影圈
      const swirl = new THREE.Mesh(new THREE.TorusGeometry(1.42, 0.07, 8, 44), new THREE.MeshBasicMaterial({ color: 0xE9DCFF, transparent: true, opacity: 0.6, depthWrite: false }));
      swirl.rotation.x = Math.PI / 2; swirl.position.y = 0.3; g.add(swirl);
      const floor = new THREE.Mesh(new THREE.CircleGeometry(1.5, 30), new THREE.MeshBasicMaterial({ color: 0xB79CE8, transparent: true, opacity: 0.26, depthWrite: false }));
      floor.rotation.x = -Math.PI / 2; floor.position.y = 0.09; g.add(floor);
      // 名牌（领域色描边）
      const lbl = textSprite(g, `拦路星雾 · ${def.name}`, {
        size: 28, pad: 10, scale: 0.4, bg: 'rgba(250,246,255,0.95)', border: dom.color || '#9A7FD4', borderW: 6, color: '#4B3A66',
      });
      lbl.position.set(0, 2.72, 0.1);
      g.visible = false;
      stage.scene.add(g);
      mists.push({ def, dom, group: g, orbs, eyes, swirl, floor, label: lbl, cleared: false, active: false, coolUntil: 0 });
    });
  }

  function mistProgressOn() { return MIST_ON && mainDoneCount() >= MIST_FROM; }

  function closeMistCardEl() { const el = document.getElementById('mist-card'); if (el) el.remove(); }

  function renderMistCard() {
    const q = mistQuiz; if (!q) return;
    closeMistCardEl();
    const dim = document.createElement('div'); dim.id = 'mist-card'; dim.className = 'mist-dim dim';
    dim.innerHTML = `
      <div class="mist-card panel" role="dialog" aria-label="拦路星雾 · 雾题">
        <div class="mist-head">
          <div class="mist-emoji">🌫️</div>
          <div>
            <div class="mist-kicker">拦路星雾 · ${escapeHtml(q.mist.def.name)} · ${q.dom.icon} ${escapeHtml(q.dom.name)}</div>
            <div class="modal-title">雾题：答对才能过去！</div>
          </div>
        </div>
        <div class="mist-timer"><span class="mist-timer-fill"></span></div>
        <div class="mist-q">${escapeHtml(q.q)}</div>
        <div class="mist-opts">${q.opts.map((t, i) => `<button class="mist-opt" type="button" data-i="${i}">${escapeHtml(t)}</button>`).join('')}</div>
        <div class="mist-foot">限时 ${q.sec} 秒 · 答对：✨ 星尘结晶 +1 · 灵兽活力 +8 · 领域成长 +1　｜　答错或超时：活力 −3 并被推回桥头</div>
      </div>`;
    document.getElementById('ui').appendChild(dim);
    dim.querySelectorAll('.mist-opt').forEach(b => { b.onclick = () => answerMist(Number(b.dataset.i), b); });
  }

  function openMistChallenge(m) {
    if (modalOpen || collapsed || disposed || mistQuiz) return;
    modalOpen = true;
    walkQueue.length = 0; pendingInteract = null;
    if (ctrl) ctrl.clearGoal();
    if (guide) guide.arrive();
    if (knowledge) knowledge.closeCard();
    Audio.chime(1);
    const guideNpc = TRIAL_GUIDE[m.def.island] || 'owl';
    const gNpc = npcs[guideNpc];
    if (gNpc) gNpc.play('wave', 1.6);
    if (hero) hero.play('nod', 0.7);
    if (pet && pet.play) pet.play('normal');
    const dom = m.dom;
    // 对话关闭（「稍后」或确认）都先给一段冷却，避免站在雾里被连续弹窗；确认后 startMistQuiz 会接管
    showDialog({
      npc: guideNpc,
      speaker: `拦路星雾 · ${m.def.name}`,
      lines: [
        `呼呼——一团紫色的星雾挡住了${m.def.name}的桥头，眨巴着眼睛不肯让路！`,
        `星雾说：在 ${MIST_QUIZ_SEC} 秒内答对一道${dom.icon} ${dom.name}小问题，我就散开让你过去！`,
      ],
      verse: `探索难关 · 拦路星雾（已驱散 ${GameState.mist_cleared.length}/4）· 答对喂灵兽活力 +8 · 答错活力 −3 并被推回`,
      actionLabel: '解开雾题', action: 'mist_quiz',
    }, () => {
      modalOpen = false;
      m.coolUntil = performance.now() + MIST_COOLDOWN_MS;
    }, (action) => {
      if (action === 'mist_quiz') startMistQuiz(m);
    });
  }

  function startMistQuiz(m) {
    if (disposed || mistQuiz) return;
    const dom = m.dom;
    const pool = knowledgePool('ch1').filter(k => k.subject === m.def.domain);
    const list = pool.length ? pool : knowledgePool('ch1');
    const item = list[Math.floor(Math.random() * list.length)];
    const opts = shuffleArr(item.quiz.opts.map((text, i) => ({ text, ok: i === item.quiz.a })));
    const a = opts.findIndex(o => o.ok);
    mistQuiz = {
      mist: m, id: m.def.id, domain: m.def.domain, dom,
      q: item.quiz.q, opts: opts.map(o => o.text), a, answer: item.quiz.opts[item.quiz.a], title: item.title, hint: item.quiz.hint,
      sec: MIST_QUIZ_SEC, deadline: performance.now() + MIST_QUIZ_SEC * 1000, done: false,
    };
    modalOpen = true;
    renderMistCard();
    Audio.speak(item.quiz.q);
  }

  function answerMist(i, btn) {
    const q = mistQuiz; if (!q || q.done) return;
    q.done = true;
    if (i === q.a) {
      btn.classList.add('ok'); Audio.chime(3); if (hero) hero.cheer(0.9);
      closeMistCardEl(); finishMistWin(q);
    } else {
      btn.disabled = true; btn.classList.add('bad'); Audio.errorGentle(); Audio.speak(q.hint);
      failMist(q, '答错啦！');
    }
  }

  function finishMistWin(q) {
    const m = q.mist;
    mistQuiz = null; modalOpen = false;
    GameState.addMistCleared(q.id);
    GameState.recordLearn(q.domain, 1);
    const fed = GameState.feedVitality(8, 'mist');
    const dust = GameState.addStardust(1);
    stage.particles.burst(new THREE.Vector3(m.def.x, 1.2, m.def.z), 0xC7A6F2, 22);
    stage.particles.burst(new THREE.Vector3(m.def.x, 1.8, m.def.z), 0xFFE08A, 14);
    if (hero) hero.cheer(1.1);
    if (pet && pet.cheer) pet.cheer(1.2);
    m.coolUntil = 0;
    refreshHUD();
    toast(`💫 雾散开了！${q.dom.icon} ${q.dom.name}成长 +1 · ✨ 星尘结晶 +1（共 ${dust}）· 灵兽活力 +${fed} · 已驱散星雾 ${GameState.mist_cleared.length}/4`, 3800);
  }

  function failMist(q, reason) {
    const m = q.mist;
    mistQuiz = null;
    closeMistCardEl();
    const nv = GameState.setVitality(GameState.pet_vitality - 3);
    // 被星雾推回：沿远离雾团的方向退到 2.35m 圈外（最多退 ~5m，落点必须可走且不撞障碍）
    const dx = ctrl.pos.x - m.def.x, dz = ctrl.pos.z - m.def.z;
    const L = Math.hypot(dx, dz) || 1;
    for (const k of [2.6, 2.0, 1.2]) {
      const nx = m.def.x + (dx / L) * (2.35 + k), nz = m.def.z + (dz / L) * (2.35 + k);
      if (walkable(nx, nz) && !colliders.some(c => Math.hypot(nx - c.x, nz - c.z) < c.r + 0.55)) {
        ctrl.pos.x = nx; ctrl.pos.z = nz;
        if (ctrl.vel && ctrl.vel.set) ctrl.vel.set((dx / L) * 2.2, (dz / L) * 2.2);
        break;
      }
    }
    m.coolUntil = performance.now() + MIST_COOLDOWN_MS;
    modalOpen = false;
    stage.particles.burst(new THREE.Vector3(m.def.x, 1.2, m.def.z), 0x9A7FD4, 12);
    Audio.errorGentle();
    refreshHUD();
    toast(`🌫️ ${reason}被星雾推了回来——灵兽活力 −3（现在 ${nv}），${(MIST_COOLDOWN_MS / 1000).toFixed(1)} 秒后再来挑战吧！`, 3800);
    if (nv <= 0) triggerCollapse();
  }

  function updateMists(dt, t) {
    const now = performance.now();
    // 雾题倒计时
    if (mistQuiz && !mistQuiz.done) {
      const left = (mistQuiz.deadline - now) / 1000;
      const fill = document.querySelector('#mist-card .mist-timer-fill');
      if (fill) { fill.style.width = `${Math.max(0, Math.min(100, (left / mistQuiz.sec) * 100))}%`; fill.classList.toggle('low', left <= 4); }
      if (left <= 0) { failMist(mistQuiz, '时间到！'); return; }
    }
    const on = mistProgressOn();
    for (const m of mists) {
      m.cleared = GameState.mist_cleared.includes(m.def.id);
      m.active = on && !m.cleared;
      m.group.visible = m.active;
      if (!m.active) continue;
      // 呼吸 / 旋转 / 张望
      m.group.position.y = Math.sin(t * 1.6 + m.def.x * 0.3) * 0.08;
      m.swirl.rotation.z = t * 0.85;
      m.floor.scale.setScalar(1 + Math.sin(t * 2.1 + m.def.z) * 0.06);
      m.orbs.forEach((o, i) => { const sc = 1 + Math.sin(t * 2.3 + i * 1.4) * 0.05; o.scale.set(sc, sc, sc); });
      m.eyes.position.x = Math.sin(t * 0.9 + m.def.z * 0.2) * 0.1;
      if (modalOpen || collapsed || mistQuiz || storyEl || disposed) continue;
      const d = Math.hypot(ctrl.pos.x - m.def.x, ctrl.pos.z - m.def.z);
      if (now < m.coolUntil) {
        // 冷却期间雾团把靠近的主角轻轻挡在圈外（不能趁冷却溜过去）
        if (d < 1.95) {
          const dx = ctrl.pos.x - m.def.x, dz = ctrl.pos.z - m.def.z;
          const L = Math.hypot(dx, dz) || 1;
          const nx = m.def.x + (dx / L) * 1.95, nz = m.def.z + (dz / L) * 1.95;
          if (walkable(nx, nz) && !colliders.some(c => Math.hypot(nx - c.x, nz - c.z) < c.r + 0.45)) { ctrl.pos.x = nx; ctrl.pos.z = nz; }
        }
        continue;
      }
      if (d < 2.35) { openMistChallenge(m); break; }
    }
  }

  // ========================================================================
  // 探索难关 B · 天降星陨（v6）：主线 16 关之后，探索时每 7.5 秒左右会有一颗星陨砸向附近
  //   落点先亮起橙红预警圈（1.5 秒，收缩圈收拢即命中）：站在圈内会被擦到（活力 −4 + 击退），
  //   走出预警圈即躲开，落点会留下一颗「星陨核」（9 秒内拾取：星尘结晶 +1、活力 +4）。
  // ========================================================================
  function meteorOn() { return HAZARDS_ON && mainDoneCount() >= METEOR_FROM; }

  function pickMeteorSpot() {
    for (let i = 0; i < 60; i++) {
      const a = Math.random() * Math.PI * 2, r = 2.6 + Math.random() * 4.2;
      const x = ctrl.pos.x + Math.cos(a) * r, z = ctrl.pos.z + Math.sin(a) * r;
      if (!walkable(x, z)) continue;
      const isl = islandAt(x, z, false);
      if (!isl || Math.hypot(x - isl.x, z - isl.z) > isl.edge - 2.2) continue;
      if (onSpan(x, z)) continue;
      if (isl.id === 'main' && Math.abs(x - streamX(z)) < RIVER_BLOCK + 1.2) continue;
      if (isl.id === 'north' && Math.hypot(x - LAKE.x, z - LAKE.z) < LAKE.r + 1.2) continue;
      if (pondList.some(p => Math.hypot(x - p.x, z - p.z) < p.r + 0.8)) continue;
      if (waterSpots.some(p => Math.hypot(x - p.x, z - p.z) < p.r + 0.6)) continue;
      if (houses.some(o => Math.hypot(x - o.x, z - o.z) < o.r + 1.2)) continue;
      if (massifs.some(mm => Math.hypot(x - mm.x, z - mm.z) < mm.r * 0.72 + 1.0)) continue;
      return { x, z };
    }
    return null;
  }

  function spawnMeteorAt(x, z, opts = {}) {
    if (disposed || !ctrl) return null;
    const g = new THREE.Group(); g.position.set(x, 0, z);
    // 预警圈：橙红外圈 + 危险区 + 收缩圈（收拢到中心即落点时刻）
    const warnRing = new THREE.Mesh(new THREE.RingGeometry(1.55, 1.86, 40), new THREE.MeshBasicMaterial({ color: 0xFF7A4A, transparent: true, opacity: 0.85, depthWrite: false, side: THREE.DoubleSide }));
    warnRing.rotation.x = -Math.PI / 2; warnRing.position.y = 0.11; g.add(warnRing);
    const inner = new THREE.Mesh(new THREE.CircleGeometry(1.55, 36), new THREE.MeshBasicMaterial({ color: 0xFFB347, transparent: true, opacity: 0.22, depthWrite: false }));
    inner.rotation.x = -Math.PI / 2; inner.position.y = 0.1; g.add(inner);
    const shrink = new THREE.Mesh(new THREE.RingGeometry(1.45, 1.6, 36), new THREE.MeshBasicMaterial({ color: 0xFFE08A, transparent: true, opacity: 0.9, depthWrite: false, side: THREE.DoubleSide }));
    shrink.rotation.x = -Math.PI / 2; shrink.position.y = 0.14; g.add(shrink);
    // 星陨本体（下落阶段出现）：橙金色陨石 + 亮核 + 光晕
    const rock = new THREE.Mesh(new THREE.IcosahedronGeometry(0.52, 1), new THREE.MeshBasicMaterial({ color: 0xFFB347 }));
    rock.visible = false; g.add(rock);
    const rockCore = new THREE.Mesh(new THREE.SphereGeometry(0.3, 12, 10), new THREE.MeshBasicMaterial({ color: 0xFFF0B8 }));
    rock.add(rockCore);
    const glow = new THREE.Mesh(new THREE.SphereGeometry(0.86, 14, 12), new THREE.MeshBasicMaterial({ color: 0xFFD98A, transparent: true, opacity: 0.35, depthWrite: false }));
    rock.add(glow);
    stage.scene.add(g);
    const m = { group: g, warnRing, inner, shrink, rock, x, z, t0: performance.now(), warn: opts.warn != null ? opts.warn : 1.5, fall: opts.fall != null ? opts.fall : 0.42, phase: 'warn', auto: !!opts.auto };
    meteors.push(m);
    return { x, z, warn: m.warn, fall: m.fall };
  }

  function spawnCore(x, z) {
    while (cores.length >= 3) removeCore(cores[0]);
    const g = new THREE.Group(); g.position.set(x, 0, z);
    const halo = new THREE.Mesh(new THREE.RingGeometry(0.55, 0.78, 24), new THREE.MeshBasicMaterial({ color: 0xFFE08A, transparent: true, opacity: 0.7, depthWrite: false, side: THREE.DoubleSide }));
    halo.rotation.x = -Math.PI / 2; halo.position.y = 0.1; g.add(halo);
    const core = new THREE.Mesh(new THREE.OctahedronGeometry(0.3, 0), new THREE.MeshBasicMaterial({ color: 0xFFD45C }));
    core.position.y = 0.9; g.add(core);
    const glow = new THREE.Mesh(new THREE.SphereGeometry(0.52, 12, 10), new THREE.MeshBasicMaterial({ color: 0xFFF1BE, transparent: true, opacity: 0.35, depthWrite: false }));
    glow.position.y = 0.9; g.add(glow);
    stage.scene.add(g);
    cores.push({ group: g, core, glow, halo, x, z, born: performance.now(), until: performance.now() + 9000 });
  }

  function removeCore(c) {
    const i = cores.indexOf(c); if (i >= 0) cores.splice(i, 1);
    if (c.group.parent) c.group.parent.remove(c.group);
    disposeGroup(c.group);
  }

  function impactMeteor(m) {
    stage.particles.burst(new THREE.Vector3(m.x, 0.5, m.z), 0xFFB347, 26);
    stage.particles.burst(new THREE.Vector3(m.x, 0.9, m.z), 0xFFE9A6, 16);
    const dist = Math.hypot(ctrl.pos.x - m.x, ctrl.pos.z - m.z);
    if (dist <= 1.75) {
      GameState.addMeteorHit();
      const nv = GameState.setVitality(GameState.pet_vitality - 4);
      // 击退：沿远离落点方向退 2.2m（正中命中时没有方向，给一个确定方向，避免原地不动）
      let dx = ctrl.pos.x - m.x, dz = ctrl.pos.z - m.z;
      let L = Math.hypot(dx, dz);
      if (L < 0.05) { const a = (m.t0 || 0) / 173; dx = Math.cos(a); dz = Math.sin(a); L = 1; }
      for (const k of [2.2, 1.5, 0.9]) {
        const nx = m.x + (dx / L) * (1.75 + k), nz = m.z + (dz / L) * (1.75 + k);
        if (walkable(nx, nz) && !colliders.some(c => Math.hypot(nx - c.x, nz - c.z) < c.r + 0.5)) {
          ctrl.pos.x = nx; ctrl.pos.z = nz;
          if (ctrl.vel && ctrl.vel.set) ctrl.vel.set((dx / L) * 2.4, (dz / L) * 2.4);
          break;
        }
      }
      if (hero && hero.play) hero.play('sad', 1.1);
      Audio.errorGentle();
      refreshHUD();
      toast(`☄️ 被星陨擦到了！灵兽活力 −4（现在 ${nv}）`, 3000);
      if (nv <= 0) triggerCollapse();
    } else {
      GameState.addMeteorDodge();
      Audio.chime(2);
      toast('☄️ 星陨落空啦——快去捡星陨核！', 2200);
      spawnCore(m.x, m.z);
    }
  }

  function updateMeteors(dt, t) {
    const now = performance.now();
    const paused = modalOpen || collapsed || !!storyEl || !!mistQuiz;
    if (paused) {
      // 弹窗 / 剧情 / 结算时把预警与下落计时一起冻结，避免看不见屏幕时被砸
      for (const m of meteors) m.t0 += dt * 1000;
      return;
    }
    if (meteorOn() && !meteors.some(m => m.auto)) {
      meteorWait -= dt;
      if (meteorWait <= 0) {
        meteorWait = METEOR_EVERY_SEC;
        const spot = pickMeteorSpot();
        if (spot) spawnMeteorAt(spot.x, spot.z, { auto: true });
      }
    } else if (!meteorOn()) {
      meteorWait = Math.min(meteorWait + dt, METEOR_EVERY_SEC);
    }
    for (let i = meteors.length - 1; i >= 0; i--) {
      const m = meteors[i];
      const age = (now - m.t0) / 1000;
      const pulse = 1 + Math.sin(age * 14) * 0.05;
      m.warnRing.scale.set(pulse, pulse, 1);
      m.inner.material.opacity = 0.16 + 0.12 * (0.5 + 0.5 * Math.sin(age * 12));
      if (m.phase === 'warn') {
        const k = Math.min(1, age / m.warn);
        const sc = 2.2 + (1.0 - 2.2) * k;
        m.shrink.scale.set(sc, sc, 1);
        m.shrink.material.opacity = 0.35 + 0.55 * k;
        if (age >= m.warn) { m.phase = 'fall'; m.rock.visible = true; Audio.chime(1); }
      } else if (m.phase === 'fall') {
        const p = Math.min(1, (age - m.warn) / m.fall);
        m.rock.position.y = 13 * (1 - p) * (1 - p) + 0.55;
        m.rock.rotation.x = p * 9; m.rock.rotation.z = p * 5;
        if (p >= 1) {
          m.phase = 'done';
          impactMeteor(m);
          if (m.group.parent) m.group.parent.remove(m.group);
          disposeGroup(m.group);
          meteors.splice(i, 1);
        }
      }
    }
  }

  function updateCores(dt, t) {
    const now = performance.now();
    for (let i = cores.length - 1; i >= 0; i--) {
      const c = cores[i];
      c.core.rotation.y = t * 2.4;
      c.core.position.y = 0.9 + Math.sin(t * 3 + c.x) * 0.1;
      c.glow.position.y = c.core.position.y;
      c.glow.material.opacity = 0.28 + 0.12 * Math.sin(t * 4 + c.z);
      c.halo.rotation.z = t * 0.8;
      const left = (c.until - now) / 1000;
      if (left <= 0) { removeCore(c); continue; }
      c.group.visible = left > 2.2 ? true : Math.floor(now / 130) % 2 === 0;
      if (!modalOpen && !collapsed && Math.hypot(ctrl.pos.x - c.x, ctrl.pos.z - c.z) < 1.35) {
        const dust = GameState.addStardust(1);
        const fed = GameState.feedVitality(4, 'meteor');
        Audio.chime(4);
        if (hero && hero.cheer) hero.cheer(0.7);
        stage.particles.burst(new THREE.Vector3(c.x, 0.9, c.z), 0xFFD45C, 14);
        toast(`✨ 捡到星陨核：星尘结晶 +1（共 ${dust}）· 灵兽活力 +${fed}`, 2600);
        refreshHUD();
        removeCore(c);
      }
    }
  }

  // ========================================================================
  // 闲逛副本：悠闲探索片刻，主角附近会浮出一个迷雾副本信标（紫色雾圈 + 漂浮星晶）
  //   点击 → 短篇剧情对话 → 进入 trial(mode dungeon)；同一时间最多一个，完成过的不会再刷
  // ========================================================================
  function dungeonPool() {
    const done = GameState.dungeons_done || [];
    return DUNGEONS.filter(d => !done.includes(d.id));
  }

  function findDungeonSpot() {
    if (!ctrl) return null;
    const px = ctrl.pos.x, pz = ctrl.pos.z;
    for (let i = 0; i < 140; i++) {
      const a = Math.random() * Math.PI * 2;
      const r = 4.2 + Math.random() * 6.2;
      const x = px + Math.cos(a) * r, z = pz + Math.sin(a) * r;
      if (!walkable(x, z)) continue;
      const isl = islandAt(x, z, false);
      if (!isl || Math.hypot(x - isl.x, z - isl.z) > isl.edge - 2.6) continue;
      if (onSpan(x, z)) continue;
      if (isl.id === 'main' && Math.abs(x - streamX(z)) < RIVER_BLOCK + 1.4) continue;
      if (isl.id === 'north' && Math.hypot(x - LAKE.x, z - LAKE.z) < LAKE.r + 1.8) continue;
      if (pondList.some(p => Math.hypot(x - p.x, z - p.z) < p.r + 1.2)) continue;
      if (waterSpots.some(p => Math.hypot(x - p.x, z - p.z) < p.r + 0.8)) continue;
      if (massifs.some(m => Math.hypot(x - m.x, z - m.z) < m.r * 0.72 + 1.8)) continue;
      if (houses.some(o => Math.hypot(x - o.x, z - o.z) < o.r + 1.8)) continue;
      if (TRIALS.some(tr => Math.hypot(x - tr.x, z - tr.z) < 4.4)) continue;
      if (Object.values(NPCS).some(n => Math.hypot(x - n.x, z - n.z) < 2.6)) continue;
      if (colliders.some(c => Math.hypot(x - c.x, z - c.z) < c.r + 1.35)) continue;
      return { x, z };
    }
    return null;
  }

  function removeDungeonBeacon() {
    if (!dungeonBeacon) return;
    const idx = clickable.indexOf(dungeonBeacon.entry);
    if (idx >= 0) clickable.splice(idx, 1);
    if (dungeonBeacon.group.parent) dungeonBeacon.group.parent.remove(dungeonBeacon.group);
    dungeonBeacon = null;
  }

  function spawnDungeonBeacon(forceId = null) {
    if (disposed) return null;
    if (dungeonBeacon) {
      if (!forceId || dungeonBeacon.spec.id === forceId) return { id: dungeonBeacon.spec.id, x: dungeonBeacon.x, z: dungeonBeacon.z };
      removeDungeonBeacon();
    }
    let spec = forceId ? DUNGEONS.find(d => d.id === forceId) : null;
    if (!spec) {
      const pool = dungeonPool();
      if (!pool.length) return null;
      spec = pool[Math.floor(Math.random() * pool.length)];
    }
    const spot = findDungeonSpot();
    if (!spot) return null;
    const dom = DOMAIN_MAP[spec.domain] || DOMAINS[0];
    const g = new THREE.Group(); g.position.set(spot.x, 0, spot.z);
    // 地面光圈 + 迷雾
    const halo = new THREE.Mesh(new THREE.CircleGeometry(1.35, 30), new THREE.MeshBasicMaterial({ color: 0xF1E4FF, transparent: true, opacity: 0.36, depthWrite: false }));
    halo.rotation.x = -Math.PI / 2; halo.position.y = 0.07; g.add(halo);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.95, 0.09, 10, 36), new THREE.MeshBasicMaterial({ color: 0xC7A6F2 }));
    ring.rotation.x = Math.PI / 2; ring.position.y = 0.1; g.add(ring);
    const fog = new THREE.Mesh(new THREE.ConeGeometry(0.92, 1.5, 18, 1, true), new THREE.MeshBasicMaterial({ color: 0xE7D8FF, transparent: true, opacity: 0.26, depthWrite: false, side: THREE.DoubleSide }));
    fog.position.y = 0.88; g.add(fog);
    // 漂浮星晶 + 光晕
    const core = new THREE.Mesh(new THREE.OctahedronGeometry(0.34, 0), new THREE.MeshBasicMaterial({ color: 0xB58CFF }));
    core.position.y = 1.55; g.add(core);
    const coreGlow = new THREE.Mesh(new THREE.SphereGeometry(0.62, 16, 12), new THREE.MeshBasicMaterial({ color: 0xE4D2FF, transparent: true, opacity: 0.3, depthWrite: false }));
    coreGlow.position.y = 1.55; g.add(coreGlow);
    // 一圈小星点
    const sparks = [];
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2;
      const sp = ball(g, 0xFFF0C4, [0.07, 0.07, 0.07], [Math.cos(a) * 1.15, 0.55 + (k % 2) * 0.35, Math.sin(a) * 1.15], false);
      sparks.push(sp);
    }
    const lbl = textSprite(g, `迷雾副本 · ${spec.name}`, {
      size: 30, pad: 11, scale: 0.42, bg: 'rgba(255,253,246,0.95)', border: dom.color || '#C7A6F2', borderW: 6, color: '#4B3A66',
    });
    lbl.position.set(0, 2.55, 0.1);
    stage.scene.add(g);
    register(g, '__dungeon__', { x: spot.x, z: spot.z }, 2.7);
    const entry = clickable[clickable.length - 1];
    entry.projY = 1.5;
    dungeonBeacon = { spec, group: g, x: spot.x, z: spot.z, ring, halo, fog, core, coreGlow, sparks, entry };
    Audio.chime(2);
    toast(`迷雾散开啦…附近浮出了副本「${spec.name}」`, 3000);
    return { id: spec.id, x: spot.x, z: spot.z };
  }

  function triggerDungeonBeacon(forceId = null) {
    if (disposed || collapsed || modalOpen) return;
    let spec = forceId ? DUNGEONS.find(d => d.id === forceId) : (dungeonBeacon ? dungeonBeacon.spec : null);
    if (!spec) return;
    Audio.uiClick();
    if (knowledge) knowledge.closeCard();
    modalOpen = true;
    const dom = DOMAIN_MAP[spec.domain] || DOMAINS[0];
    const dTier = tierOfProgress(mainDoneCount());
    const dTierObj = TIERS[dTier - 1] || TIERS[0];
    const dRw = tieredReward(spec.reward || {}, dTier);
    const guide = npcs[spec.npc];
    if (guide) guide.play('wave', 1.8);
    hero.play('nod', 0.7);
    showDialog({
      npc: spec.npc, speaker: spec.speaker, lines: spec.lines.slice(),
      verse: `闲逛副本 · ${spec.name}（${dom.icon} ${dom.name}）· 通关喂养灵兽活力 +${dRw.feed} · 当前 ${dTierObj.stars} ${dTierObj.name}难度`,
      actionLabel: '一探究竟', action: 'enter_dungeon',
    }, () => { modalOpen = false; }, (action) => {
      if (action === 'enter_dungeon') {
        removeDungeonBeacon();
        savePos(); GameState.save();
        navigate('trial', { trial: spec.id, mode: 'dungeon' });
      }
    });
  }

  // ========================================================================
  // 灵兽活力归零：温和回城（扣一半星尘结晶与 20% 橡果，活力回到 60；主线/星印/伙伴保留）
  // ========================================================================
  function triggerCollapse() {
    if (disposed || collapsed) return;
    collapsed = true; modalOpen = true;
    walkQueue.length = 0; pendingInteract = null;
    if (ctrl) ctrl.clearGoal();
    if (guide) guide.arrive();
    if (knowledge) knowledge.closeCard();
    removeDungeonBeacon();
    const res = GameState.applyCollapse();
    lastCollapse = res;
    Audio.chime(1);
    hero.play('sad', 2.4);
    if (pet) pet.play('sad');
    stage.particles.burst(new THREE.Vector3(ctrl.pos.x, ctrl.y + 1.0, ctrl.pos.z), 0xC7A6F2, 14);
    refreshHUD();
    const dim = document.createElement('div'); dim.className = 'collapse-dim dim';
    dim.innerHTML = `
      <div class="center-card collapse-card" role="dialog" aria-label="灵兽活力耗尽">
        <div class="cc-head">
          <div class="cc-emoji">😵‍💫</div>
          <div>
            <div class="modal-title">活力耗尽 · 灵兽伙伴饿晕啦</div>
            <div class="modal-sub">知识的光是灵兽的食物。别担心，它会好好醒过来的——</div>
          </div>
        </div>
        <div class="cc-rows">
          <div class="cc-row"><span>✨ 星尘结晶</span><b class="cc-loss">−${res.lostDust}</b><small>剩 ${GameState.stardust}</small></div>
          <div class="cc-row"><span>🌰 星光橡果</span><b class="cc-loss">−${res.lostAcorns}</b><small>剩 ${GameState.acorns}</small></div>
          <div class="cc-row"><span>💗 灵兽活力</span><b class="cc-gain">回到 60</b><small>已喂回一半</small></div>
        </div>
        <div class="cc-note">主线星印、学会的知识和灵兽伙伴都还在（第 ${res.deaths} 次饿晕）。回树屋休整一下，再答题喂它吧。</div>
        <div class="cc-btns">
          <button class="btn sage big" id="cc-home">🏠 回树屋休整</button>
        </div>
      </div>`;
    document.getElementById('ui').appendChild(dim);
    dim.querySelector('#cc-home').onclick = () => { Audio.uiClick(); savePos(); GameState.save(); navigate('home'); };
  }

  // ========================================================================
  // 主线卷轴：序章 + 成长称号 + 22 关进度（已完成 / 当前 / 未解锁）
  // ========================================================================
  function showStoryScroll() {
    if (disposed || storyEl || modalOpen || collapsed) return;
    storyEl = openStoryMap({
      chapter: CH1, flags: GameState.world_flags, kicker: '晨曦群岛 · 第一章',
      note: '完成星门挑战，为伙伴补充活力。经过星雾时答对问题就能通行，看见星陨的光圈要快快躲开！',
      leave: () => { storyEl = null; },
      go: hud.controls.go,
    });
  }

  function currentTarget() {
    const f = GameState.world_flags;
    const m = MAINLINE.find(x => !f[x.flag]);
    if (!m) return null;
    if (m.kind === 'trial') {
      const tr = TRIALS.find(t => t.id === m.trial);
      return tr ? [tr.x, tr.z] : null;
    }
    const map = {
      altar_lit: [NPCS.owl.x, NPCS.owl.z],
      bridge_repaired: [NPCS.beaver.x, NPCS.beaver.z],
      cart_cleared: [NPCS.lark.x, NPCS.lark.z],
      boss_defeated: [NPCS.boss.x, NPCS.boss.z],
      windmill_spun: [LANDMARKS.windmill.x, LANDMARKS.windmill.z],
      mechcoon_met: [NPCS.mechcoon.x, NPCS.mechcoon.z],
      mine_spun: [LANDMARKS.mine.x, LANDMARKS.mine.z],
      frog_met: [NPCS.frog.x, NPCS.frog.z],
      star_gazed: [LANDMARKS.observatory.x, LANDMARKS.observatory.z],
      sheep_met: [NPCS.sheep.x, NPCS.sheep.z],
      pinwheel_spun: [LANDMARKS.pinwheel.x, LANDMARKS.pinwheel.z],
    };
    return map[m.flag] || null;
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
    arrow.rotation.x = Math.PI; arrow.position.y = 0;
    const halo = new THREE.Mesh(new THREE.SphereGeometry(0.14, 10, 8), new THREE.MeshBasicMaterial({ color: 0xFFE08A, transparent: true, opacity: 0.85 }));
    halo.position.y = 0.42;
    marker.add(arrow, halo);
    marker.visible = false;
    stage.scene.add(marker);
    syncMarker();
  }

  function register(obj, id, pos, radius) {
    clickable.push({ obj, id, pos: V(pos.x, pos.z), radius });
  }

  function onFeed(e) {
    if (disposed) return;
    const gain = (e && e.detail && e.detail.gain) || 0;
    if (gain > 0) {
      if (pet && pet.eat) pet.eat();
      const pp = pet ? pet.root.position : new THREE.Vector3(LANDMARKS.altar.x, 1.6, LANDMARKS.altar.z);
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
      sub: `Lv.${GameState.hero_level} · ${heroRank(mainDoneCount()).name}`,
      acorns: GameState.acorns,
      stardust: GameState.stardust,
      vitality: GameState.pet_vitality,
      objective: GameState.questHint(),
      actions: [
        { id: 'hud-star', icon: '🌌', label: '星图', onClick: () => { Audio.uiClick(); savePos(); navigate('compendium', { tab: 'star' }); } },
        { id: 'hud-story', icon: '📜', label: '主线', onClick: () => { Audio.uiClick(); showStoryScroll(); } },
        { id: 'hud-home', icon: '🏠', label: '树屋', onClick: () => { Audio.uiClick(); savePos(); navigate('home'); } },
        { id: 'hud-hero', icon: '🔄', label: '换人', onClick: () => { Audio.uiClick(); savePos(); navigate('select'); } },
      ],
    });
    hud.controls = attachExploration(hud, {
      view, pet, landing: () => { savePos(); GameState.save(); navigate('select', { landing: true }); },
      step: () => MAINLINE.find(m => !GameState.world_flags[m.flag]),
      target: currentTarget, items: clickable, ctrl, keys, activate: activateItem,
      blocked: () => modalOpen || collapsed || storyEl || disposed || mistQuiz,
      story: showStoryScroll,
    });
    lastVitWarn = GameState.pet_vitality;
  }

  function mainDoneCount() {
    const f = GameState.world_flags;
    return MAINLINE.reduce((n, m) => n + (f[m.flag] ? 1 : 0), 0);
  }

  function savePos() {
    GameState.data.player_last_pos = [hero.root.position.x * 60 + 480, hero.root.position.z * 60 + 360];
  }

  function refreshHUD() {
    if (!hud.acornEl) return;
    hud.acornEl.textContent = String(GameState.acorns);
    if (hud.shardEl) hud.shardEl.textContent = String(GameState.stardust);
    hud.nameEl.textContent = GameState.hero_custom_name;
    hud.subEl.textContent = `Lv.${GameState.hero_level} · ${heroRank(mainDoneCount()).name}`;
    hud.controls.refresh();
    updateHudVitality(hud, GameState.pet_vitality);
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
      // 散落知识点：河面/树上/云朵都够不着，点开「知识小问答」直接作答；冷却中的位置不响应
      if (knowledge && knowledge.canOpen(item.id)) knowledge.open(item.id);
      return;
    }
    if (item.id.startsWith('__acorn__')) {
      const idx = +item.id.split('__')[2];
      if (!acorns[idx].taken) { walkTo(item.pos, () => collectAcorn(idx)); }
      return;
    }
    const spinAct = { windmill_hub: spinWindmill, mine_gate: spinMine, observatory: spinObservatory, pinwheel_park: spinPinwheel }[item.id];
    if (spinAct) {
      if (d <= item.radius) spinAct(); else walkTo(item.pos, spinAct);
      return;
    }
    if (item.id === '__dungeon__') {
      if (d <= item.radius) triggerDungeonBeacon(); else walkTo(item.pos, () => triggerDungeonBeacon());
      return;
    }
    if (d <= item.radius) triggerSpot(item.id);
    else walkTo(item.pos, () => triggerSpot(item.id));
    return;
  }

  function onPointer(e) {
    if (modalOpen) return;
    mouse.x = (e.clientX / innerWidth) * 2 - 1;
    mouse.y = -(e.clientY / innerHeight) * 2 + 1;
    raycaster.setFromCamera(mouse, stage.camera);
    const hits = raycaster.intersectObjects(activeObjs(), true);
    if (hits.length) {
      const node = hits[0].object;
      const item = clickable.find(c => isDescendant(node, c.obj));
      if (item) return activateItem(item);
    }
    // 点主角 → 开心跳跃
    if (raycaster.intersectObject(hero.root, true).length) { hero.cheer(1.2); Audio.chime(3); return; }
    // 点地面 → 走过去（河水和吊桥交给寻路/物理约束处理）；点在三岛与吊桥之外的空处不响应
    const plane = new THREE.Plane(new THREE.Vector3(0, 1, 0), 0);
    const pt = new THREE.Vector3();
    if (raycaster.ray.intersectPlane(plane, pt) && (islandAt(pt.x, pt.z, true) || onSpan(pt.x, pt.z))) {
      const onBridge = GameState.world_flags.bridge_repaired && onMainBridgeRect(pt.x, pt.z);
      const inRiver = Math.abs(pt.x - streamX(pt.z)) < RIVER_BLOCK
        && Math.hypot(pt.x, pt.z) < ISLAND.main.r - 0.25;
      if (inRiver && !onBridge) {
        toast(GameState.world_flags.bridge_repaired ? '小脚丫不踩河水，走木桥过河呀' : '河水挡住啦，先帮河狸木匠修好木桥吧');
        return;
      }
      walkTo(V(pt.x, pt.z), null);
    }
  }

  function onHover(e) {
    if (modalOpen) return;
    mouse.x = (e.clientX / innerWidth) * 2 - 1; mouse.y = -(e.clientY / innerHeight) * 2 + 1;
    raycaster.setFromCamera(mouse, stage.camera);
    document.getElementById('app').style.cursor = raycaster.intersectObjects(activeObjs(), true).length ? 'pointer' : 'default';
  }

  // 只拾取当前可见的可点对象（答对进入冷却的知识点 / 已拾取的橡果不再挡点击）
  function activeObjs() { return clickable.filter(c => c.obj.visible).map(c => c.obj); }

  function isDescendant(node, root) { let n = node; while (n) { if (n === root) return true; n = n.parent; } return false; }

  // ---------- 地面高度场：主岛石坛台阶 / 主岛木桥 / 两条连岛吊桥拱面 ----------
  function groundY(x, z) {
    let y = 0;
    const dAltar = Math.hypot(x - LANDMARKS.altar.x, z - LANDMARKS.altar.z);
    if (dAltar <= ALTAR_R1) y = Math.max(y, ALTAR_H1);
    if (dAltar <= ALTAR_R2) y = Math.max(y, ALTAR_H2);
    if (GameState.world_flags.bridge_repaired && onMainBridgeRect(x, z)) y = Math.max(y, 0.24);
    const sy = spanGroundY(x, z);
    if (sy != null) y = Math.max(y, sy);
    return y;
  }

  // ---------- 硬约束：河面（不可涉水，修桥后仅桥面可过）+ 可行走域（三岛圆 ∪ 吊桥矩形）----------
  function constrain(pos, c, prevX, prevZ) {
    if (!onSpan(pos.x, pos.z)) {
      const repaired = !!GameState.world_flags.bridge_repaired;
      const bx = streamX(BRIDGE.z);
      const dxs = Math.abs(pos.x - streamX(pos.z));
      const inSpanLen = Math.abs(pos.x - bx) <= BRIDGE.halfLen;
      const zOff = Math.abs(pos.z - BRIDGE.z);
      const onMainBridge = repaired && inSpanLen && zOff <= BRIDGE.half;
      // 河流阻挡只在主岛河段（|z| ≤ RIVER_HALF_LEN）生效：河道中心线 streamX(z) 是一条斜直线，
      // 若不加长度限制，它会在北岛/南岛所在纬度继续「隐形挡路」（修 bug：岛上莫名走不过去）
      const inRiverZ = Math.abs(pos.z) <= RIVER_HALF_LEN + 0.35;
      if (!onMainBridge && inRiverZ && dxs < RIVER_BLOCK) {
        const wasOnBridge = repaired && Math.abs(prevX - bx) <= BRIDGE.halfLen && Math.abs(prevZ - BRIDGE.z) <= BRIDGE.half;
        if (wasOnBridge) {
          // 从桥面侧向偏出：夹回桥面宽度内
          const side = pos.z >= BRIDGE.z ? 1 : -1;
          pos.z = BRIDGE.z + side * BRIDGE.half;
          if (c.vel.y * side > 0) c.vel.y = 0;
        } else {
          // 岸/水面：推回移动前所在的那一侧河岸
          const prevSide = (prevX - streamX(prevZ)) >= 0 ? 1 : -1;
          pos.x = streamX(pos.z) + prevSide * RIVER_BLOCK;
          if (c.vel.x * prevSide < 0) c.vel.x = 0;
        }
      }
    }
    // 可行走域（三岛圆 + 吊桥矩形的并集）：出界就投影回最近边界并去掉向外的速度
    if (!walkable(pos.x, pos.z)) {
      const [px, pz] = nearestWalkable(pos.x, pos.z);
      const nx = pos.x - px, nz = pos.z - pz;
      const nl = Math.hypot(nx, nz);
      pos.x = px; pos.z = pz;
      if (nl > 1e-5) {
        const ux = nx / nl, uz = nz / nl;
        const vn = c.vel.x * ux + c.vel.y * uz;
        if (vn > 0) { c.vel.x -= vn * ux; c.vel.y -= vn * uz; }
      }
    }
  }

  // 路径规划：同区直达；跨区沿 西岛—西岸—东岸—东岛 链式折线（河桥/吊桥桥头）
  function planPath(dest) {
    const r = planRoute(ctrl.pos.x, ctrl.pos.z, dest.x, dest.z, GameState.world_flags);
    if (!r.path) {
      toast(r.blocked || '那边过不去呀');
      return null;
    }
    return r.path;
  }

  function walkTo(dest, done) {
    const path = planPath(dest);
    if (!path) { pendingInteract = null; return; }
    walkQueue = path;
    pendingInteract = done || null;
    if (ctrl) {
      ctrl.setGoal(walkQueue[0].x, walkQueue[0].z);
      // 每次点击走步：落点弹出悬浮大箭头 + 点击爆闪，沿途铺开一串推进箭头
      if (guide) guide.show(path, ctrl.pos);
      const end = path[path.length - 1];
      stage.particles.burst(new THREE.Vector3(end.x, groundY(end.x, end.z) + 0.4, end.z), 0xFFD45C, 7);
    }
  }

  function collectAcorn(idx) {
    const a = acorns[idx];
    if (a.taken) return;
    a.taken = true; a.group.visible = false;
    stage.particles.burst(a.group.position.clone().setY(0.8), 0xFFD24A, 10);
    Audio.chime(4); GameState.addRewards(10, 10); hero.cheer(0.9);
    const fed = GameState.feedVitality(3, 'acorn');
    if (fed > 0) toast(`灵兽活力 +${fed}`);
    refreshHUD();
  }

  function triggerSpot(id) {
    if (modalOpen || id === 'treehouse_door') {
      if (id === 'treehouse_door') { savePos(); GameState.save(); navigate('home'); }
      return;
    }
    Audio.uiClick();
    if (knowledge) knowledge.closeCard();
    modalOpen = true;
    const fl = GameState.world_flags;
    // 试炼星门：先来一段星门守护者的小对话，再进入对应小游戏（记忆星阵 / 算术架桥 / 音律滑梯 / 星图连线 / 星尘问答）
    const trialSpec = TRIALS.find(t => t.id === id);
    if (trialSpec) {
      const lit = !!fl[trialSpec.flag];
      const dom = DOMAIN_MAP[trialSpec.domain] || DOMAINS[0];
      const tTier = trialSpec.tier || 1;
      const tTierObj = TIERS[tTier - 1] || TIERS[0];
      const tRw = tieredReward(trialSpec.reward || {}, tTier);
      const guide = npcs[TRIAL_GUIDE[trialSpec.island]];
      if (guide) guide.play('wave', 1.8);
      hero.play('nod', 0.7);
      showDialog({
        npc: TRIAL_GUIDE[trialSpec.island] || 'owl',
        speaker: `${lit ? '已通过 ' : ''}试炼星门 · ${trialSpec.name}`,
        lines: lit
          ? [`这扇星门已经被你点亮啦，${dom.name}的星光稳稳地亮着。`, '想再挑战一次、多喂灵兽伙伴几口「知识口粮」吗？']
          : trialSpec.intro.lines.slice(),
        verse: `七领域成长 · ${dom.icon} ${dom.name} · 通关喂养灵兽活力 +${tRw.feed} · ${tTierObj.stars} ${tTierObj.name}难度`,
        actionLabel: lit ? '再挑战一次' : '进入星门',
        action: 'enter_trial',
      }, () => { modalOpen = false; }, (action) => {
        if (action === 'enter_trial') { savePos(); GameState.save(); navigate('trial', { trial: trialSpec.id }); }
      });
      return;
    }
    const dlgMap = {
      owl_altar: () => DIALOGS.owl_altar(fl.altar_lit, GameState.hero_custom_name),
      beaver_bridge: () => DIALOGS.beaver_bridge(fl.bridge_repaired),
      lark_minecart: () => DIALOGS.lark_minecart(fl.cart_cleared),
      fog_boss: () => DIALOGS.fog_boss(fl.boss_defeated),
      deer_windmill: () => DIALOGS.deer_windmill(!!fl.windmill_spun),
      mechcoon_outpost: () => DIALOGS.mechcoon_outpost(!!fl.mechcoon_met),
      frog_starlake: () => DIALOGS.frog_starlake(!!fl.frog_met),
      sheep_pinwheel: () => DIALOGS.sheep_pinwheel(!!fl.sheep_met),
    };
    if (!dlgMap[id]) { modalOpen = false; return; }
    // 打招呼：说话的 NPC 挥手，主角点头回应
    const npcBySpot = {
      owl_altar: 'owl', beaver_bridge: 'beaver', lark_minecart: 'lark', fog_boss: 'boss',
      deer_windmill: 'deer', mechcoon_outpost: 'mechcoon', frog_starlake: 'frog', sheep_pinwheel: 'sheep',
    };
    const speaker = npcs[npcBySpot[id]];
    if (speaker) speaker.play('wave', 1.8);
    hero.play('nod', 0.7);
    showDialog(dlgMap[id](), () => { modalOpen = false; }, (action) => {
      if (['open_altar', 'open_bridge', 'open_minecart'].includes(action)) {
        savePos();
        GameState.save();
      }
      if (action === 'open_altar') navigate('puzzle', { puzzle: 'altar_oracle' });
      else if (action === 'open_bridge') navigate('puzzle', { puzzle: 'bridge_balance' });
      else if (action === 'open_minecart') navigate('puzzle', { puzzle: 'sonic_minecart' });
      else if (action === 'start_boss') { savePos(); GameState.save(); navigate('battle'); }
      else if (action === 'go_windmill') { toast('点点西边的星语风车，帮它把叶轮转起来吧'); }
      else if (action === 'meet_mechcoon') meetMechcoon();
      else if (action === 'meet_frog') meetFriend('frog');
      else if (action === 'meet_sheep') meetFriend('sheep');
    });
  }

  function update(dt, t) {
    if (disposed || !ctrl) return;
    Object.values(npcs).forEach(n => n.update(dt, t));

    // 键盘方向输入（WASD / 方向键）覆盖点击寻路
    if (!modalOpen && !collapsed && !storyEl) {
      const ix = hud.controls.input.x + ((keys.has('KeyD') || keys.has('ArrowRight')) ? 1 : 0) - ((keys.has('KeyA') || keys.has('ArrowLeft')) ? 1 : 0);
      const iz = hud.controls.input.z + ((keys.has('KeyS') || keys.has('ArrowDown')) ? 1 : 0) - ((keys.has('KeyW') || keys.has('ArrowUp')) ? 1 : 0);
      if (ix || iz) {
        if (!ctrl.manual) {
          walkQueue.length = 0; pendingInteract = null;
          if (guide) guide.arrive();
        }
        ctrl.setInput(ix, iz);
      } else if (ctrl.manual) ctrl.setInput(0, 0);
    } else if (ctrl.manual) ctrl.setInput(0, 0);

    // 角色物理步进（加减速 / 转向 / 碰撞推挤 / 台阶 / 重力）
    if (!storyEl) ctrl.update(dt);
    hud.controls.update();

    // 到达判定（含被挡死的兜底）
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

    // 起跳 / 落地反馈（挤压拉伸 + 落地星尘）
    if (ctrl.justJumped) { ctrl.justJumped = false; hero.squash(-0.55); }
    if (ctrl.landedHard > 0) {
      const imp = ctrl.landedHard; ctrl.landedHard = 0;
      hero.squash(Math.min(0.95, 0.2 + imp * 0.08));
      if (imp > 4.2) stage.particles.burst(new THREE.Vector3(ctrl.pos.x, ctrl.y + 0.12, ctrl.pos.z), 0xFFF3D0, 6);
    }

    // 同步角色视觉：位置 / 朝向 / 步态（由速度、升降、朝向驱动）
    const speed = Math.hypot(ctrl.vel.x, ctrl.vel.y);
    hero.state.walk = speed > 0.45 && ctrl.grounded;
    hero.root.position.set(ctrl.pos.x, ctrl.y, ctrl.pos.z);
    hero.root.rotation.y = ctrl.heading;
    hero.update(dt, t, { speed, vy: ctrl.vy, grounded: ctrl.grounded, heading: ctrl.heading });

    view.companion(ctrl, pet, dt, t);

    // 漂浮小物件
    for (const f of floaters) {
      f.obj.position.y = (f.baseY || 0) + Math.sin(t * f.speed + f.phase) * f.amp + 0.02;
      if (f.type === 'spin') f.obj.rotation.y = t * 0.8 + f.phase;
    }
    // 风车轮转 / 矿洞齿轮转（点击后加速，随后缓缓回落）
    if (windmill) {
      windmill.boost = Math.max(0, windmill.boost - dt * 0.5);
      windmill.hub.rotation.z += dt * (0.5 + windmill.boost * 9.0);
    }
    if (mine) {
      mine.boost = Math.max(0, mine.boost - dt * 0.5);
      const gs = 0.45 + mine.boost * 5.5;
      mine.gearA.rotation.z -= dt * gs;
      if (mine.gearB) mine.gearB.rotation.z += dt * gs * 1.5;
    }
    if (observatory) {
      observatory.boost = Math.max(0, observatory.boost - dt * 0.5);
      observatory.dial.rotation.y += dt * (0.35 + observatory.boost * 7.0);
      observatory.tube.rotation.x = -0.95 - Math.sin(t * 0.7) * 0.04;
    }
    if (pinwheel) {
      pinwheel.boost = Math.max(0, pinwheel.boost - dt * 0.45);
      pinwheel.hub.rotation.z += dt * (0.55 + pinwheel.boost * 9.0);
    }
    for (const sp of spinners) sp.obj.rotation.z = t * sp.speed + sp.phase;

    // ---------- 试炼星门：圆环缓转、星标浮动、光幕呼吸；已点亮的更亮更快 ----------
    for (const tg of trialGates) {
      tg.ringGroup.rotation.z = t * (tg.lit ? 0.75 : 0.42) + tg.spec.x * 0.11;
      tg.star.rotation.y = t * 1.25;
      tg.star.position.y = 4.28 + Math.sin(t * 2.2 + tg.spec.x * 0.3) * 0.1;
      tg.halo.material.opacity = (tg.lit ? 0.3 : 0.16) + 0.08 * Math.sin(t * 2.6 + tg.spec.z * 0.2);
      tg.glowRing.rotation.z = t * 0.5;
    }
    // ---------- 闲逛副本信标：雾圈旋转、星晶浮动、星点闪烁 ----------
    if (dungeonBeacon) {
      const db = dungeonBeacon;
      db.ring.rotation.z = t * 1.1;
      db.core.rotation.y = t * 1.6;
      db.core.position.y = 1.55 + Math.sin(t * 2.4) * 0.13;
      db.coreGlow.position.y = db.core.position.y;
      db.coreGlow.material.opacity = 0.26 + 0.1 * Math.sin(t * 2.9);
      db.halo.material.opacity = 0.28 + 0.12 * Math.sin(t * 2.1 + 0.7);
      db.fog.rotation.y = -t * 0.5;
      db.sparks.forEach((sp, k) => { sp.position.y = 0.55 + (k % 2) * 0.35 + Math.sin(t * 3 + k * 1.3) * 0.1; });
    }

    // ---------- 探索难关：拦路星雾（桥头雾题）/ 天降星陨（预警圈 + 落点 + 星陨核） ----------
    if (ctrl) { updateMists(dt, t); updateMeteors(dt, t); updateCores(dt, t); }

    // ---------- 灵兽活力：探索时缓慢下降（默认约 36 秒 −1）；答题 / 试炼 / 副本 / 地标喂养回升；归零饿晕回城 ----------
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
    } else if (GameState.pet_vitality >= 60) {
      vitAcc = 0;
    }

    // ---------- 闲逛副本：悠闲探索一会儿，附近就会浮出迷雾副本信标（同时最多一个；通关后不再出现） ----------
    if (!modalOpen && !collapsed && !dungeonBeacon) {
      const moving = speed > 0.45 || keys.size > 0;
      dungeonIdle += dt * (moving ? 1 : 0.78);
      if (dungeonIdle >= dungeonWait) {
        dungeonIdle = 0;
        dungeonWait = DUNGEON_EVERY_SEC;
        if (dungeonPool().length) spawnDungeonBeacon();
      }
    }

    // ---------- 环境生命力：流水 / 花摇 / 小动物蹦跳 / 蝴蝶飞 ----------
    // 水纹顺流漂移、瀑布水帘下落、河面涟漪脉动、湖面涟漪荡开
    for (const fl of flows) fl.map.offset.y = (fl.map.offset.y - dt * fl.speed) % 1;
    for (const fa of falls) fa.map.offset.y = (fa.map.offset.y - dt * fa.speed) % 1;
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
    // 风吹花摇：一阵阵的阵风，越靠边的小花摆得越明显
    for (const f of swayFlowers) {
      const gust = 0.7 + 0.34 * Math.sin(t * 0.42 + f.phase * 0.35);
      const a = Math.sin(t * f.speed + f.phase);
      const b2 = Math.sin(t * f.speed * 1.9 + f.phase * 1.6);
      f.obj.rotation.z = (a * 0.82 + b2 * 0.18) * f.amp * gust;
      f.obj.rotation.x = Math.cos(t * f.speed * 0.8 + f.phase) * f.amp * 0.42 * gust;
    }
    updateHoppers(dt, t);
    updateButterflies(dt, t);
    if (ambient) {
      ambient.hopY = hoppers.map(h => +h.group.position.y.toFixed(3));
      ambient.lean = swayFlowers.slice(0, 8).map(f => +f.obj.rotation.z.toFixed(3));
      ambient.bf = butterflies.slice(0, 4).map(b => [+b.group.position.x.toFixed(2), +b.group.position.y.toFixed(2), +b.group.position.z.toFixed(2), +b.wings[0].w.rotation.z.toFixed(2)]);
      ambient.flow = flows.length ? +flows[0].map.offset.y.toFixed(4) : 0;
      ambient.fall = falls.length ? +falls[0].map.offset.y.toFixed(4) : 0;
      ambient.ring = waterRings.length ? +waterRings[0].mesh.scale.x.toFixed(3) : 0;
    }

    // 平行光跟着主角（让阴影框始终罩住主角周围一圈）
    if (keyFollow && stage.lights && stage.lights.key) {
      const k = stage.lights.key;
      keyFollow.position.set(ctrl.pos.x, 0, ctrl.pos.z);
      k.position.set(ctrl.pos.x - 8, 16, ctrl.pos.z + 9);
    }

    // 相机平滑跟随（带一点速度前瞻；五座岛统一跟随主角）
    view.follow(ctrl, dt);
    // 接触阴影贴地，跳起时缩小变淡
    if (thisShadow) {
      const gy = groundY(ctrl.pos.x, ctrl.pos.z);
      const air = Math.max(0, ctrl.y - gy);
      thisShadow.position.set(ctrl.pos.x, gy + 0.05, ctrl.pos.z);
      thisShadow.scale.setScalar(Math.max(0.45, 1 - air * 0.22));
      thisShadow.material.opacity = Math.max(0.25, 0.8 - air * 0.3);
    }
    syncMarker();
    if (marker && marker.visible) marker.position.y = markerPos.y + Math.sin(t * 3.2) * 0.12;
    if (guide) guide.update(dt, t, ctrl.pos);
    if (knowledge) knowledge.update(dt, t);
    // 调试/自动化观测：角色物理状态 + 动作/步态姿态 + 所在分区/岛屿/吊桥
    const nAct = (n) => (n && n.state.action ? n.state.action.name : '');
    const hereIsl = islandAt(ctrl.pos.x, ctrl.pos.z, false);
    const hereSpan = onSpan(ctrl.pos.x, ctrl.pos.z);
    window.__owDebug = {
      x: ctrl.pos.x, y: ctrl.y, z: ctrl.pos.z,
      vx: ctrl.vel.x, vz: ctrl.vel.y, vy: ctrl.vy,
      speed, grounded: ctrl.grounded, heading: ctrl.heading,
      goal: ctrl.goal ? [+ctrl.goal.x.toFixed(2), +ctrl.goal.z.toFixed(2)] : null,
      pose: hero.pose(),
      guide: guide ? guide.stats() : null,
      knowledge: knowledge ? knowledge.stats() : null,
      trialGates: trialGates.map(tg => ({ id: tg.spec.id, motif: tg.spec.motif, x: tg.spec.x, z: tg.spec.z, lit: tg.lit })),
      dungeon: dungeonBeacon ? { id: dungeonBeacon.spec.id, x: +dungeonBeacon.x.toFixed(2), z: +dungeonBeacon.z.toFixed(2) } : null,
      dungeonIdle: +dungeonIdle.toFixed(2),
      mist: mists.map(m => ({ id: m.def.id, island: m.def.island, domain: m.def.domain, name: m.def.name, x: m.def.x, z: m.def.z, active: m.active, cleared: m.cleared, cool: Math.max(0, Math.round(m.coolUntil - performance.now())) })),
      mistQuiz: mistQuiz ? { id: mistQuiz.id, q: mistQuiz.q, opts: mistQuiz.opts.slice(), a: mistQuiz.a, answer: mistQuiz.answer, domain: mistQuiz.domain, title: mistQuiz.title, sec: mistQuiz.sec, left: Math.max(0, Math.round((mistQuiz.deadline - performance.now()) / 100) / 10) } : null,
      hazards: {
        on: meteorOn(),
        meteor: meteors.map(m => ({ x: +m.x.toFixed(2), z: +m.z.toFixed(2), phase: m.phase, auto: m.auto, left: +Math.max(0, (m.phase === 'warn' ? m.warn : m.warn + m.fall) - (performance.now() - m.t0) / 1000).toFixed(2) })),
        cores: cores.map(c => ({ x: +c.x.toFixed(2), z: +c.z.toFixed(2) })),
        dodged: GameState.meteor_dodges, hits: GameState.meteor_hits,
      },
      storyOpen: !!storyEl,
      collapsed,
      lastCollapse,
      world: {
        zone: zoneOf(ctrl.pos.x, ctrl.pos.z),
        island: hereIsl ? hereIsl.id : null,
        onSpan: hereSpan ? hereSpan.id : null,
        flags: { ...GameState.world_flags },
        acorns: GameState.acorns,
        stardust: GameState.stardust,
        captured: GameState.captured_spirits.slice(),
        heroId: GameState.hero_id,
        petId: GameState.active_pet_id,
        vitality: GameState.pet_vitality,
        feedTotal: GameState.feed_total,
        petDeaths: GameState.pet_deaths,
        learned: { ...GameState.learned },
        rank: heroRank(mainDoneCount()).name,
        mainDone: mainDoneCount(),
        mainTotal: MAINLINE.length,
        trialsCleared: GameState.trials_cleared.slice(),
        trialsTotal: TRIALS.length,
        dungeonsDone: GameState.dungeons_done.slice(),
        dungeonsTotal: DUNGEONS.length,
        mistCleared: GameState.mist_cleared.slice(),
        meteorDodges: GameState.meteor_dodges,
        meteorHits: GameState.meteor_hits,
      },
      npcAct: {
        owl: nAct(npcs.owl), beaver: nAct(npcs.beaver), lark: nAct(npcs.lark),
        boss: nAct(npcs.boss), deer: nAct(npcs.deer), mechcoon: nAct(npcs.mechcoon),
        frog: nAct(npcs.frog), sheep: nAct(npcs.sheep),
      },
    };
    publishTargets();
  }

  // 供自动化测试做真实点击：暴露每个可点对象（NPC/地标/橡果/知识点）的屏幕坐标
  function publishTargets() {
    stage.camera.updateMatrixWorld();
    const rect = document.getElementById('app').getBoundingClientRect();
    const out = {};
    for (const c of clickable) {
      if (!c.obj.visible) continue;
      const v = c.pos.clone(); v.y = c.projY != null ? c.projY : 1.1; v.project(stage.camera);
      out[c.id] = {
        x: (v.x * 0.5 + 0.5) * rect.width + rect.left,
        y: (-v.y * 0.5 + 0.5) * rect.height + rect.top,
      };
    }
    window.__owTargets = out;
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
    if (storyEl) { storyEl.remove(); storyEl = null; }
    removeDungeonBeacon();
    closeMistCardEl(); mistQuiz = null;
    for (const m of mists) { if (m.group.parent) m.group.parent.remove(m.group); disposeGroup(m.group); }
    mists.length = 0;
    for (const m of meteors) { if (m.group.parent) m.group.parent.remove(m.group); disposeGroup(m.group); }
    meteors.length = 0;
    while (cores.length) removeCore(cores[0]);
    window.__owDropMeteor = null;
    trialGates.length = 0;
    if (guide) { guide.dispose(); guide = null; }
    if (knowledge) { knowledge.dispose(); knowledge = null; }
    if (crystalCoreMat) { crystalCoreMat.dispose(); crystalCoreMat = null; }
    if (shadowCamSaved && stage.lights && stage.lights.key) {
      const sc = stage.lights.key.shadow.camera;
      sc.left = shadowCamSaved.left; sc.right = shadowCamSaved.right;
      sc.top = shadowCamSaved.top; sc.bottom = shadowCamSaved.bottom;
      sc.updateProjectionMatrix();
      stage.lights.key.target = shadowCamSaved.target;
      stage.lights.key.position.copy(shadowCamSaved.pos);
      if (keyFollow) { stage.scene.remove(keyFollow); keyFollow = null; }
      shadowCamSaved = null;
    }
    spinners.length = 0;
    swayFlowers.length = 0;
    hoppers.length = 0;
    butterflies.length = 0;
    flows.length = 0;
    falls.length = 0;
    waterRings.length = 0;
    pondList.length = 0;
    waterSpots.length = 0;
    massifs.length = 0;
    streams.length = 0;
    houses.length = 0;
    ambient = null;
    window.__owAmbient = null;
    document.getElementById('app').style.cursor = 'default';
    window.__owTargets = null;
    window.__owDebug = null;
    window.__owPick = null;
    window.__owWorld = null;
    window.__owTeleport = null;
    window.__owTriggerDungeon = null;
    clearUI();
  }

  return { start: build, update, dispose };
}
