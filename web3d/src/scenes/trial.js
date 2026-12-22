// 试炼星门 & 闲逛副本：5 种小游戏母题（记忆星阵 / 算术架桥 / 音律滑梯 / 星图连线 / 知识连击）
// 舞台：主题背景 + 圆形星门台 + 星门拱环 + 主角与灵兽伙伴（3D）；玩法盘面用清晰的 DOM 卡片（好点好读）。
// v6 难度阶梯：星门按主线位置 / 副本按主线进度分为 入门★ / 进阶★★ / 挑战★★★ / 大师★★★★，
//   题量、限时、心数、干扰项随之变难，奖励按倍率提高（tieredReward）。
// 入口：overworld 点星门（trial）或闲逛副本信标（dungeon）；通关即得奖励并喂养灵兽活力。
import { bindStarDrag } from '../ui/starDrag.js';
import * as THREE from 'three';
import { GameState } from '../state.js';
import { Audio } from '../audio.js';
import { TIERS, TIER_CFG, trialTier, tierOfProgress, tieredReward, TONE_BANK } from '../data.js';
import { getChapter } from '../chapters/index.js';
import { SUBJECTS, knowledgePool } from '../knowledge.js';
import { buildCritter, buildSpirit, ball, cylinder, cone } from '../toon.js';
import { buildBackdrop, toonMat } from '../layout.js';
import { uiRoot, clearUI, escapeHtml } from '../ui.js';

const TONE_SHAPES = [
  { tone: 1, name: '一声 ˉ', d: 'M10 26 L70 26', label: '一声 · 平平的' },
  { tone: 2, name: '二声 ˊ', d: 'M10 42 L70 14', label: '二声 · 往上扬' },
  { tone: 3, name: '三声 ˇ', d: 'M8 22 Q26 54 40 42 Q54 30 72 18', label: '三声 · 拐个弯' },
  { tone: 4, name: '四声 ˋ', d: 'M10 12 L70 44', label: '四声 · 往下降' },
];

// 预览秒数倍率（自动化测试用 ?peek_mul=3 延长「先记后翻」/「拼音闪现」时间）
const PEEK_MUL = (() => { try { const v = Number(new URLSearchParams(location.search).get('peek_mul')); return Number.isFinite(v) && v > 0 ? v : 1; } catch (e) { return 1; } })();
function shuffle(a) {
  for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}
function pick(pool, n) { return shuffle(pool.slice()).slice(0, n); }

// 动态生成加减法（算术架桥 / 矿道）：max 数值上限（入门/进阶 20，挑战/大师 30）；close=干扰项贴近正确答案
function makeMathRounds(n = 4, max = 20, close = false) {
  const out = [];
  const used = new Set();
  for (let guard = 0; out.length < n && guard < 200; guard++) {
    const plus = Math.random() < 0.52;
    let a, b, ans;
    if (plus) {
      if (max > 20) { a = 7 + Math.floor(Math.random() * 13); b = 4 + Math.floor(Math.random() * 11); ans = a + b; if (ans > max) continue; }
      else { a = 3 + Math.floor(Math.random() * 8); b = 3 + Math.floor(Math.random() * 8); ans = a + b; if (ans > max) continue; }
    } else {
      if (max > 20) { a = 15 + Math.floor(Math.random() * 16); b = 3 + Math.floor(Math.random() * 13); ans = a - b; if (ans <= 0) continue; }
      else { a = 9 + Math.floor(Math.random() * 10); b = 2 + Math.floor(Math.random() * 8); ans = a - b; if (ans <= 0) continue; }
    }
    const key = `${a}${plus ? '+' : '-'}${b}`;
    if (used.has(key)) continue;
    used.add(key);
    const opts = new Set([ans]);
    const spread = close ? [-1, 1, -2, 2, -3, 3, -10, 10] : [-2, 2, -1, 1, -3, 3];
    for (const d of shuffle(spread.slice())) {
      if (opts.size >= 3) break;
      const v = ans + d;
      if (v >= 0 && v <= max && v !== ans) opts.add(v);
    }
    let pad = 1;
    while (opts.size < 3 && pad < 12) { if (ans + pad <= max) opts.add(ans + pad); else if (ans - pad >= 0) opts.add(ans - pad); pad++; }
    const arr = shuffle([...opts]);
    out.push({
      q: `${a} ${plus ? '+' : '−'} ${b} = ?`,
      opts: arr.map(String),
      a: arr.indexOf(ans),
      hint: max > 20 ? (plus ? '先凑成整十，再加剩下的数。' : '先减到整十，再减剩下的数。') : (plus ? '先凑成 10，再加剩下的数。' : '先算 10 减，再加剩下的数。'),
      answer: String(ans),
    });
  }
  return out;
}

// 星图干扰星：取与星座顺序无关、但看起来合理的标签（字母星座用别的字母，数字星座用别的数）
function decoyLabels(seq = [], n = 0) {
  if (n <= 0) return [];
  const has = new Set(seq.map(String));
  const allLetters = seq.every(s => /^[A-Z]$/.test(String(s)));
  const allNums = seq.every(s => /^\d+$/.test(String(s)));
  let pool;
  if (allLetters) pool = 'GHIJKLMNOPQRSTUVWXYZ'.split('');
  else if (allNums) {
    pool = [];
    const hi = Math.max(...seq.map(Number));
    for (let k = 1; k <= hi + 6; k++) if (!has.has(String(k))) pool.push(String(k));
  } else pool = ['★', '☆', '✦', '✧', '✶', '❖'];
  return shuffle(pool).filter(l => !has.has(l)).slice(0, n);
}

export function TrialScene(ctx, params = {}) {
  const { stage, navigate } = ctx;
  // 章节参数（默认第一章）：星门 / 副本 / 主线 / 题库 / 旗标桶都按章节取，返回场景也回到对应世界
  const CH = getChapter(params.chapter || 'ch1') || getChapter('ch1');
  const chapterId = CH.id;
  const backScene = params.from || (chapterId === 'ch1' ? 'overworld' : chapterId === 'ch2' ? 'seasons' : 'mirror');
  const backLabel = chapterId === 'ch1' ? '回到群岛' : `回到${CH.name}`;
  const chapterTrials = CH.trials || [];
  const chapterDungeons = CH.dungeons || [];
  const chapterMainline = CH.mainline || [];
  const chapterStory = CH.story || { lines: [] };
  const chapterFlags = () => GameState.getChapterState(chapterId).flags;
  const chapterIslandNames = Object.fromEntries(((CH.territory && CH.territory.islands) || (CH.world && CH.world.islands) || []).map(i => [i.id, i.name]));
  const mode = params.mode === 'dungeon' ? 'dungeon' : 'trial';
  const list = mode === 'dungeon' ? chapterDungeons : chapterTrials;
  const spec = list.find(t => t.id === params.trial) || list[0];
  const canvasEl = document.getElementById('app');
  const isDungeon = mode === 'dungeon';
  const mainlineStage = !isDungeon ? chapterMainline.find(m => m.trial === spec.id) : null;
  // 难度阶梯：星门按主线位置；副本按当前主线完成进度
  const mainDoneNow = () => chapterMainline.reduce((n, m) => n + (chapterFlags()[m.flag] ? 1 : 0), 0);
  const tierNo = isDungeon ? tierOfProgress(mainDoneNow()) : (spec.tier || trialTier(spec.id));
  const C = TIER_CFG[tierNo] || TIER_CFG[1];
  const TIER = TIERS[tierNo - 1] || TIERS[0];

  let hero = null, pet = null, gate = null;
  let boardEl = null, hintEl = null, pipsEl = null, heartsEl = null, timerEl = null, shell = null;
  let game = null;            // 每局玩法状态
  let resultShown = false, won = false, disposed = false;
  const timers = new Set();
  const later = (fn, ms) => { const id = setTimeout(() => { timers.delete(id); if (!disposed) fn(); }, ms); timers.add(id); return id; };

  // ---------- 出题（按难度档位生成盘面）----------
  function buildGame() {
    const pool = knowledgePool(chapterId).filter(k => k.subject === spec.subject);
    const safePool = pool.length >= 2 ? pool : knowledgePool(chapterId);
    const g = {
      motif: spec.motif, tier: tierNo, tierName: TIER.name, hearts: C.hearts, maxHearts: C.hearts,
      idx: 0, total: 1, wrong: 0, correct: 0, streak: 0, best: 0, done: false, rounds: [], flipped: [], matched: 0, stars: [], next: 0,
      lines: [], roundEnd: 0, timed: false, lock: false, eats: 0,
      peeked: true, peekUntil: 0, masked: false, pinyinMode: 'always', decoys: [], quizSec: 0,
    };
    if (g.motif === 'memory') {
      const items = pick(safePool, Math.min(C.memPairs, safePool.length));
      const pairs = items.map((k, i) => ({ pair: i, q: k.quiz.q, a: k.quiz.opts[k.quiz.a], title: k.title, topicId: k.topicId }));
      const cards = [];
      pairs.forEach(p => {
        cards.push({ pair: p.pair, role: 'q', text: p.q, sub: '问题' });
        cards.push({ pair: p.pair, role: 'a', text: p.a, sub: '答案' });
      });
      g.pairs = pairs; g.cards = shuffle(cards); g.total = pairs.length;
      if (C.memPeek > 0) { g.peeked = false; g.peekUntil = performance.now() + C.memPeek * PEEK_MUL * 1000; }
    } else if (g.motif === 'bridge') {
      g.rounds = makeMathRounds(C.bridgeRounds, C.bridgeMax, C.bridgeClose); g.total = g.rounds.length;
    } else if (g.motif === 'tune') {
      const base = (spec.tones || [['妈', 'mā', 1], ['麻', 'má', 2], ['马', 'mǎ', 3], ['骂', 'mà', 4]]).map(t => ({ word: t[0], pinyin: t[1], tone: t[2] }));
      const has = new Set(base.map(b => b.word));
      const extra = shuffle(TONE_BANK.filter(t => !has.has(t[0]))).slice(0, Math.max(0, C.tuneRounds - base.length)).map(t => ({ word: t[0], pinyin: t[1], tone: t[2] }));
      g.rounds = shuffle(base.concat(extra).slice(0, C.tuneRounds));
      g.total = g.rounds.length;
      g.pinyinMode = C.tunePinyin;
      if (C.tunePinyin === 'never') g.masked = true;
      if (C.tunePinyin === 'peek') { g.masked = false; g.peekUntil = performance.now() + C.tunePeek * PEEK_MUL * 1000; }
    } else if (g.motif === 'constellation') {
      const seq = (spec.seq || ['1', '2', '3', '4', '5', '6']).slice();
      const decoys = decoyLabels(seq, C.constDecoys);
      const labels = shuffle(seq.concat(decoys));
      const slots = [[70, 220], [140, 90], [225, 170], [300, 62], [335, 205], [215, 258], [105, 160], [270, 255], [44, 124], [356, 132]];
      const decoySet = new Set(decoys);
      g.seq = seq; g.decoys = decoys;
      g.stars = slots.slice(0, labels.length).map(([x, y], i) => ({ i, x, y, label: labels[i], lit: false, decoy: decoySet.has(labels[i]) }));
      g.total = seq.length;
    } else {
      const items = pick(safePool, Math.min(C.quizRounds, safePool.length));
      g.rounds = items.map(k => {
        const opts = k.quiz.opts.map((text, i) => ({ text, ok: i === k.quiz.a }));
        shuffle(opts);
        return { q: k.quiz.q, opts, a: opts.findIndex(o => o.ok), hint: k.quiz.hint, title: k.title, answer: k.quiz.opts[k.quiz.a] };
      });
      g.idx = 0; g.total = g.rounds.length;
      g.quizSec = C.quizSec;
      g.roundEnd = performance.now() + g.quizSec * 1000; g.timed = true;
    }
    return g;
  }

  // ---------- 3D 舞台 ----------
  function build() {
    buildBackdrop(stage, 'select', { hills: true, clouds: true, hillR: 58 });
    stage.camera.fov = 40; stage.camera.updateProjectionMatrix();
    stage.camera.position.set(0, 4.4, 12.2);
    stage.camera.lookAt(0, 1.5, 0);

    // 星门台：奶白圆台 + 一圈星光灯
    const plat = new THREE.Mesh(new THREE.CylinderGeometry(3.3, 3.6, 0.42, 52), toonMat(0xF3E7D2));
    plat.position.y = -0.21; plat.receiveShadow = true; stage.scene.add(plat);
    const platTop = new THREE.Mesh(new THREE.CylinderGeometry(2.86, 2.9, 0.05, 52), toonMat(mode === 'dungeon' ? 0xE9D9F4 : 0xD9E9F7));
    platTop.position.y = 0.01; platTop.receiveShadow = true; stage.scene.add(platTop);

    // 星门拱环（两柱 + 圆环 + 星晶）+ 缓转星光
    gate = new THREE.Group(); gate.position.set(0, 0, -2.2); stage.scene.add(gate);
    [-1, 1].forEach(s => {
      cylinder(gate, 0xD9C7A8, 0.18, 0.24, 2.5, [s * 1.7, 1.25, 0], 14);
      ball(gate, 0xFFE066, [0.2, 0.2, 0.2], [s * 1.7, 2.6, 0], false);
    });
    const ring = new THREE.Mesh(new THREE.TorusGeometry(1.6, 0.16, 12, 48), new THREE.MeshBasicMaterial({ color: mode === 'dungeon' ? 0xC7A6F2 : 0x9FD4FF }));
    ring.position.set(0, 2.65, 0); gate.add(ring);
    const star = ball(gate, 0xFFE066, [0.3, 0.3, 0.14], [0, 4.5, 0], false);
    star.material = new THREE.MeshBasicMaterial({ color: 0xFFE066 });
    const halo = ball(gate, 0xFFF3B0, [0.62, 0.62, 0.3], [0, 4.5, -0.02], false);
    halo.material = new THREE.MeshBasicMaterial({ color: 0xFFF3B0, transparent: true, opacity: 0.35, depthWrite: false });
    gate.userData = { ring, star, halo };

    // 主角 + 灵兽伙伴站在盘面两侧（和场内的小朋友一起闯关；别被中间盘面挡住）
    hero = buildCritter(GameState.hero_id, { hat: GameState.equipped_hat, scale: 0.92 });
    hero.root.position.set(-4.55, 0, 1.15); hero.root.rotation.y = 0.55; stage.scene.add(hero.root);
    pet = buildSpirit(GameState.active_pet_id, 0.86);
    pet.root.position.set(4.55, 1.35, 0.85); stage.scene.add(pet.root);

    game = buildGame();
    buildUI();
    renderBoard();
    publishDebug();
  }

  // ---------- UI 外壳 ----------
  function buildUI() {
    clearUI();
    const top = document.createElement('div'); top.className = 'tr-top';
    shell = document.createElement('div');
    shell.className = 'trial-stage';
    uiRoot().appendChild(shell);
    const origin = isDungeon ? '闲逛副本' : [chapterIslandNames[spec.island], '试炼星门', mainlineStage && `第 ${mainlineStage.no} 关`].filter(Boolean).join(' · ');
    top.innerHTML = `
      <div class="tr-title">
        <div class="tr-kicker">${escapeHtml(origin)}</div>
        <div class="tr-name">${escapeHtml(spec.name)}</div>
      </div>
      <div class="tr-tier" data-tier="${tierNo}" style="--tc:${TIER.color}"><b>${TIER.stars} ${TIER.name}难度</b><span>奖励 ×${C.rewardMul}</span></div>
      <div class="tr-stat"><span class="tr-hearts" title="爱心用完就要重新挑战"></span><span class="tr-pips"></span></div>
      <button class="btn ghost" id="tr-back">← ${backLabel}</button>`;
    shell.appendChild(top);
    top.querySelector('#tr-back').onclick = () => { Audio.uiClick(); navigate(backScene); };
    heartsEl = top.querySelector('.tr-hearts');
    pipsEl = top.querySelector('.tr-pips');

    boardEl = document.createElement('div'); boardEl.className = 'tr-board panel'; shell.appendChild(boardEl);
    const tbar = document.createElement('div'); tbar.className = 'tr-timer'; tbar.innerHTML = '<span class="tr-timer-fill"></span>';
    boardEl.appendChild(tbar); timerEl = tbar;
    if (!game.timed) tbar.style.display = 'none';

    hintEl = document.createElement('div'); hintEl.className = 'tr-hint';
    hintEl.setAttribute('role', 'status');
    boardEl.appendChild(hintEl);
  }

  function setHint(text, tone = '') {
    hintEl.dataset.tone = tone;
    hintEl.textContent = text;
  }
  function refreshStatus() {
    const mh = game.maxHearts || 3;
    if (heartsEl) heartsEl.textContent = '❤️'.repeat(Math.max(0, game.hearts)) + '🖤'.repeat(Math.max(0, mh - game.hearts));
    if (pipsEl) {
      const n = game.total;
      const doneN = game.motif === 'constellation' ? Math.min(game.total, game.next)
        : game.motif === 'memory' ? Math.min(game.total, game.matched) : Math.min(game.total, game.idx);
      const unit = { memory: '配对', constellation: '点亮', bridge: '铺桥', tune: '音符', quiz: '答对' }[game.motif];
      pipsEl.textContent = `${unit} ${game.timed ? game.correct : doneN}/${n}`;
      heartsEl.setAttribute('aria-label', `剩余 ${game.hearts} 颗心`);
    }
  }

  // ---------- 玩法盘面 ----------
  function renderBoard() {
    const g = game;
    if (!boardEl) return;
    boardEl.dataset.motif = g.motif;
    if (g.motif === 'memory') renderMemory();
    else if (g.motif === 'bridge') renderBridge();
    else if (g.motif === 'tune') renderTune();
    else if (g.motif === 'constellation') renderConstellation();
    else renderQuiz();
    refreshStatus();
    publishDebug();
  }

  // —— 记忆星阵：3 对牌（问题 ↔ 答案）——
  function renderMemory() {
    const g = game;
    boardEl.querySelectorAll('.tr-game').forEach(n => n.remove());
    const wrap = document.createElement('div'); wrap.className = 'tr-game tr-memory';
    wrap.innerHTML = `<div class="tr-game-cap">✦ ${g.peeked ? '把问题和答案配成一对' : '记住星牌的位置 <b class="tr-count"></b>'}</div><div class="tr-cards${g.cards.length > 6 ? ' many' : ''}"></div>`;
    const cardsBox = wrap.querySelector('.tr-cards');
    cardsBox.style.setProperty('--pairs', g.total);
    g.cards.forEach((c, i) => {
      const el = document.createElement('button');
      el.className = 'tr-card' + (!g.peeked ? ' open peek' : ''); el.type = 'button'; el.dataset.i = String(i);
      el.setAttribute('aria-label', g.peeked ? `第 ${i+1} 张星牌` : c.sub + c.text);
      el.innerHTML = `<span class="tc-back"><small>${i+1}</small>✦</span><span class="tc-face"><b class="tc-sub">${c.role === 'q' ? '问题' : '答案'}</b><span class="tc-text">${escapeHtml(c.text)}</span></span>`;
      el.onclick = () => flipCard(i);
      cardsBox.appendChild(el);
    });
    boardEl.appendChild(wrap);
    setHint(g.peeked ? '先翻一张星牌，再找它的另一半' : '倒计时结束后，星牌会翻回背面');
  }
  function flipCard(i) {
    const g = game, c = g.cards[i];
    if (g.done || g.lock || !g.peeked || c.matched || g.flipped.includes(i)) return;
    Audio.uiClick();
    g.flipped.push(i);
    const el = boardEl.querySelector(`.tr-card[data-i="${i}"]`);
    el.classList.add('open');
    el.setAttribute('aria-label', c.sub + c.text);
    if (g.flipped.length < 2) { setHint(`${c.sub} · ${c.text}　请找${c.role === 'q' ? '答案' : '问题'}`); return; }
    const [i1, i2] = g.flipped;
    const a = g.cards[i1], b = g.cards[i2];
    g.lock = true;
    if (a.pair === b.pair && a.role !== b.role) {
      a.matched = true; b.matched = true; g.matched++;
      g.flipped = [];
      [i1, i2].forEach(k => {
        const card = boardEl.querySelector(`.tr-card[data-i="${k}"]`);
        card.classList.add('matched');
        card.disabled = true;
      });
      Audio.chime(3); hero && hero.cheer(0.7);
      setHint(`配对成功 · ${g.pairs[a.pair].q} ${g.pairs[a.pair].a}`, 'good');
      g.lock = false;
      refreshStatus();
      if (g.matched >= g.pairs.length) { publishDebug(); later(() => win(), 520); return; }
      publishDebug();
    } else {
      g.wrong++; g.hearts = Math.max(0, g.hearts - 1);
      [i1, i2].forEach(k => boardEl.querySelector(`.tr-card[data-i="${k}"]`)?.classList.add('bad'));
      Audio.errorGentle();
      setHint(a.role === b.role ? '两张都是' + a.sub + '，试试一问一答' : '这两张不匹配，再记一记位置', 'bad');
      refreshStatus(); publishDebug();
      later(() => {
        g.flipped = [];
        [i1, i2].forEach(k => { const el2 = boardEl.querySelector(`.tr-card[data-i="${k}"]`); el2.classList.remove('open', 'bad'); el2.setAttribute('aria-label', `第 ${k+1} 张星牌`); });
        g.lock = false;
        if (g.hearts <= 0 && !g.done) fail();
      }, 820);
    }
  }

  // —— 算术架桥 / 矿道：4 道算式，每答对一块石板 ——
  function renderBridge() {
    const g = game;
    boardEl.querySelectorAll('.tr-game').forEach(n => n.remove());
    const r = g.rounds[g.idx];
    const wrap = document.createElement('div'); wrap.className = 'tr-game tr-bridge';
    const steps = Array.from({ length: g.total + 1 }, (_, i) => {
      const cls = i === 0 ? 'start' : i === g.total ? 'goal' : (i <= g.idx ? 'done' : (i === g.idx + 1 ? 'next' : 'todo'));
      return `<span class="tr-step ${cls}">${i === 0 ? '🏁' : i === g.total ? '🏰' : (i <= g.idx ? '🪨' : '·')}</span>`;
    }).join('<i class="tr-plank"></i>');
    wrap.innerHTML = `
      <div class="tr-game-cap">🌉 ${isDungeon ? '算对一道算式，就补上一块木板' : '算对一道算式，就落下一块数字石板'}</div>
      <div class="tr-bridge-row">${steps}</div>
      <div class="tr-q">${escapeHtml(r.q)}</div>
      <div class="tr-opts">${r.opts.map((o, i) => `<button class="tr-opt" type="button" data-i="${i}">${escapeHtml(o)}</button>`).join('')}</div>`;
    boardEl.appendChild(wrap);
    wrap.querySelectorAll('.tr-opt').forEach(b => { b.onclick = () => pickBridge(Number(b.dataset.i), b); });
    setHint(`选出正确答案，铺好第 ${g.idx+1} 块${isDungeon ? '木板' : '石板'}`);
    Audio.speak(r.q);
  }
  function pickBridge(i, btn) {
    const g = game, r = g.rounds[g.idx];
    if (g.done || g.lock || btn.disabled) return;
    if (i === r.a) {
      Audio.chime(3); hero && hero.cheer(0.6); btn.classList.add('ok');
      g.idx++; g.lock = true;
      setHint(`铺好了！答案是 ${r.opts[i]}`, 'good');
      refreshStatus(); publishDebug();
      if (g.idx >= g.rounds.length) { later(() => win(), 420); return; }
      later(() => { g.lock = false; renderBridge(); }, 520);
    } else {
      g.wrong++; g.hearts = Math.max(0, g.hearts - 1);
      btn.disabled = true; btn.classList.add('bad');
      Audio.errorGentle(); Audio.speak(r.hint);
      setHint(`💡 ${r.hint}`, 'bad');
      refreshStatus(); publishDebug();
      if (g.hearts <= 0) fail();
    }
  }

  // —— 音律滑梯 / 花铃 / 牧笛：4 个声调，点出对应调号 ——
  function renderTune() {
    const g = game;
    boardEl.querySelectorAll('.tr-game').forEach(n => n.remove());
    const r = g.rounds[g.idx];
    if (g.pinyinMode === 'peek') { g.masked = false; g.peekUntil = performance.now() + C.tunePeek * PEEK_MUL * 1000; }
    if (g.pinyinMode === 'never') g.masked = true;
    const wrap = document.createElement('div'); wrap.className = 'tr-game tr-tune';
    wrap.innerHTML = `
      <div class="tr-game-cap">🎵 听一听，选出对应的声调</div>
      <div class="tr-word"><span class="tr-hanzi">${escapeHtml(r.word)}</span><span class="tr-pinyin${g.masked ? ' masked' : ''}">${g.masked ? '? ? ?' : escapeHtml(r.pinyin)}</span><button class="tr-say" type="button" aria-label="再听一次">🔊</button></div>
      <div class="tr-tones">${TONE_SHAPES.map(t => `
        <button class="tr-tone" type="button" data-tone="${t.tone}">
          <svg viewBox="0 0 80 60"><path d="${t.d}" /></svg>
          <span>${t.label}</span>
        </button>`).join('')}</div>`;
    boardEl.appendChild(wrap);
    wrap.querySelectorAll('.tr-tone').forEach(b => { b.onclick = () => pickTune(Number(b.dataset.tone), b); });
    const sayBtn = wrap.querySelector('.tr-say');
    if (sayBtn) sayBtn.onclick = () => { Audio.uiClick(); Audio.speak(g.masked ? r.word : `${r.word}，${r.pinyin}`); };
    if (g.masked) { Audio.speak(r.word); setHint(`听一听「${r.word}」，猜猜它是第几声？（可点 🔊 再听一次）`); }
    else { setHint(g.pinyinMode === 'peek' ? `快看拼音「${r.pinyin}」——只显示 ${Math.round(C.tunePeek * PEEK_MUL * 10) / 10} 秒哦！` : `读一读「${r.word}」${r.pinyin}，它是第几声呢？`); Audio.speak(`${r.word}，${r.pinyin}`); }
  }
  function pickTune(tone, btn) {
    const g = game, r = g.rounds[g.idx];
    if (g.done || g.lock || btn.disabled) return;
    if (tone === r.tone) {
      Audio.chime(3); hero && hero.cheer(0.6); btn.classList.add('ok'); g.idx++; g.lock = true;
      setHint(`答对了！${r.word} · ${r.pinyin} · 第 ${r.tone} 声`, 'good');
      refreshStatus(); publishDebug();
      if (g.idx >= g.rounds.length) { later(() => win(), 420); return; }
      later(() => { g.lock = false; renderTune(); }, 520);
    } else {
      g.wrong++; g.hearts = Math.max(0, g.hearts - 1);
      btn.disabled = true; btn.classList.add('bad');
      Audio.errorGentle();
      setHint(`💡 再听听「${r.word}」${r.pinyin} 的声调，是平、扬、拐弯还是下降？`, 'bad');
      refreshStatus(); publishDebug();
      if (g.hearts <= 0) fail();
    }
  }

  // —— 星图连线：按顺序点亮星星并连线 ——
  function renderConstellation() {
    const g = game;
    boardEl.querySelectorAll('.tr-game').forEach(n => n.remove());
    const wrap = document.createElement('div'); wrap.className = 'tr-game tr-constellation';
    const baseCap = spec.seq && spec.seq.length && /^[A-Z]$/.test(String(spec.seq[0])) ? `按 A → ${spec.seq[spec.seq.length - 1]} 的顺序点亮星星` : (spec.id === 'd_starlight_ruins' ? '按从小到大的顺序连起偶数星星' : '按从小到大的顺序点亮星星');
    const cap = baseCap + (g.decoys && g.decoys.length ? `（小心 ${g.decoys.length} 颗干扰星！）` : '');
    wrap.innerHTML = `
      <div class="tr-game-cap">🌟 ${cap}</div>
      <div class="tr-path">${g.seq.map(x=>`<b>${escapeHtml(x)}</b>`).join('')}</div>
      <svg class="tr-svg"  viewBox="0 0 400 300" role="group" aria-label="星图连线">
        <g class="tr-lines"></g><line class="tr-preview" />
        ${g.stars.map(s => `<g class="tr-star" data-i="${s.i}" data-label="${escapeHtml(s.label)}" transform="translate(${s.x},${s.y})" role="button" tabindex="0">
          <circle class="st-halo" r="24"></circle><circle class="st-core" r="18"></circle><text y="5" text-anchor="middle">${escapeHtml(s.label)}</text>
        </g>`).join('')}
      </svg>`;
    boardEl.appendChild(wrap);
    bindStarDrag(wrap.querySelector('.tr-svg'), pickStar);
    wrap.querySelectorAll('.tr-star').forEach(el => {
      el.onclick = () => pickStar(Number(el.dataset.i));
      el.onkeydown = e => {
        if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          if (!e.repeat) pickStar(Number(el.dataset.i));
        }
      };
    });
    setHint(`先找到「${g.seq[0]}」，再按顺序点亮星星`);
  }
  function pickStar(i) {
    const g = game, s = g.stars[i];
    if (g.done || g.lock || s.lit) return;
    const want = g.seq[g.next];
    const el = boardEl.querySelector(`.tr-star[data-i="${i}"]`);
    if (el.classList.contains('bad') && s.label !== want) return;
    if (s.label === want) {
      s.lit = true; s.order = g.next;
      Audio.chime(2 + Math.min(2, g.next % 2));
      el.classList.remove('bad');
      boardEl.querySelector('.tr-star.current')?.classList.remove('current');
      el.classList.add('lit', 'current');
      el.setAttribute('aria-disabled', 'true');
      boardEl.querySelector('.tr-path').children[g.next].classList.add('lit');
      const prev = g.stars.find(o => o.order === g.next - 1);
      if (prev) {
        const lines = boardEl.querySelector('.tr-lines');
        const ln = document.createElementNS('http://www.w3.org/2000/svg', 'line');
        ln.setAttribute('x1', prev.x); ln.setAttribute('y1', prev.y); ln.setAttribute('x2', s.x); ln.setAttribute('y2', s.y);
        ln.setAttribute('class', 'tr-line'); ln.setAttribute('pathLength','1');
        lines.appendChild(ln);
      }
      g.next++; refreshStatus(); publishDebug();
      if (g.next >= g.seq.length) { g.lock = true; setHint('星座点亮啦！', 'good'); later(() => win(), 460); return; }
      setHint(`从 ${s.label} 拖到「${g.seq[g.next]}」，也可以直接点它`, 'good');
    } else {
      g.wrong++; g.hearts = Math.max(0, g.hearts - 1);
      el.classList.add('bad'); Audio.errorGentle();
      setHint(`💡 这一颗是「${s.label}」，我们要先找「${want}」。`, 'bad');
      refreshStatus(); publishDebug();
      later(() => el.classList.remove('bad'), 420);
      if (g.hearts <= 0) fail();
    }
  }

  // —— 知识连击：4 道限时选择题 ——
  function renderQuiz() {
    const g = game;
    boardEl.querySelectorAll('.tr-game').forEach(n => n.remove());
    const r = g.rounds[g.idx];
    g.lock = false;
    const wrap = document.createElement('div'); wrap.className = 'tr-game tr-quiz';
    wrap.innerHTML = `
      <div class="tr-game-cap"><span>${escapeHtml(SUBJECTS[spec.subject]?.label || '知识')} · 第 ${g.idx + 1}/${g.total} 题</span>
        <b class="tr-chain">${g.streak ? '连对 ' + g.streak + ' 题' : ''}</b><b class="tr-count">${g.quizSec} 秒</b></div>
      <div class="tr-q">${escapeHtml(r.q)}</div>
      <div class="tr-opts">${r.opts.map((o, i) => `<button class="tr-opt" type="button" data-i="${i}"><b>${String.fromCharCode(65+i)}</b>${escapeHtml(o.text)}</button>`).join('')}</div>`;
    boardEl.appendChild(wrap);
    wrap.querySelectorAll('.tr-opt').forEach(b => { b.onclick = () => pickQuiz(Number(b.dataset.i), b); });
    g.roundEnd = performance.now() + g.quizSec * 1000;
    const fill = timerEl.querySelector('.tr-timer-fill');
    fill.style.width = '100%';
    fill.classList.remove('low');
    setHint(C.quizWrongHeart ? '答错或超时会扣 1 颗心' : '答错可以重选，超时扣 1 颗心');
    Audio.speak(r.q);
    refreshStatus(); publishDebug();
  }
  function pickQuiz(i, btn) {
    const g = game, r = g.rounds[g.idx];
    if (g.done || g.lock || btn.disabled) return;
    if (performance.now() >= g.roundEnd) return quizTimeout();
    if (i === r.a) {
      g.correct++;
      g.best = Math.max(g.best, ++g.streak);
      setHint(`答对了 · ${r.answer}`, 'good');
      boardEl.querySelector('.tr-chain').textContent = '连对 ' + g.streak + ' 题';
      g.lock = true; btn.classList.add('ok'); Audio.chime(3); hero && hero.cheer(0.6);
      g.idx++; refreshStatus(); publishDebug();
      if (g.idx >= g.rounds.length) { later(() => win(), 420); return; }
      later(() => { if (!g.done) renderQuiz(); }, 520);
    } else {
      g.streak = 0;
      boardEl.querySelector('.tr-chain').textContent = '';
      g.wrong++; btn.disabled = true; btn.classList.add('bad');
      if (C.quizWrongHeart) g.hearts = Math.max(0, g.hearts - 1);
      Audio.errorGentle(); Audio.speak(r.hint);
      setHint(`💡 ${r.hint}${C.quizWrongHeart ? '（扣 1 颗心）' : ''}`, 'bad');
      refreshStatus(); publishDebug();
      if (g.hearts <= 0) fail();
    }
  }
  function quizTimeout() {
    const g = game;
    if (g.done || g.lock || g.motif !== 'quiz') return;
    g.lock = true; g.hearts = Math.max(0, g.hearts - 1);
    g.streak = 0;
    boardEl.querySelector('.tr-chain').textContent = '';
    Audio.errorGentle(); setHint('时间到 · 正确答案是 ' + g.rounds[g.idx].answer, 'bad');
    const r = g.rounds[g.idx];
    boardEl.querySelectorAll('.tr-opt').forEach((b, i) => { b.disabled = true; if (i === r.a) b.classList.add('ok'); });
    refreshStatus(); publishDebug();
    if (g.hearts <= 0) { later(() => fail(), 450); return; }
    later(() => {
      g.idx++; g.lock = false;
      if (g.idx >= g.rounds.length) { win(); return; }
      if (!g.done) renderQuiz();
    }, 900);
  }

  // ---------- 胜负 ----------
  function win() {
    if (game.done || won) return;
    won = true; game.done = true;
    Audio.magicCast(); Audio.happy();
    hero && hero.play('cheer', 3.2); pet && pet.cheer(2.2);
    stage.particles.burst(new THREE.Vector3(0, 2.4, 0.6), 0xFFD24A, 30);
    stage.particles.burst(new THREE.Vector3(-1.2, 1.6, 1.2), 0xFFE9A6, 18);
    refreshStatus(); publishDebug();
    // 结算：奖励 + 喂养灵兽 + 记录七领域学习
    const rw = tieredReward(spec.reward || { acorns: 16, xp: 22, feed: 18, stardust: 1 }, tierNo);
    const first = isDungeon ? GameState.addDungeonDone(spec.id) : GameState.addTrialClear(spec.id);
    if (!isDungeon) GameState.setWorldFlag(spec.flag, true, chapterId);
    const acorns = first ? rw.acorns : Math.max(5, Math.round(rw.acorns * 0.4));
    const feed = first ? rw.feed : Math.max(8, Math.round(rw.feed * 0.5));
    const xp = first ? rw.xp : Math.max(8, Math.round(rw.xp * 0.4));
    GameState.addRewards(acorns, xp);
    const actual = GameState.feedVitality(feed, isDungeon ? 'dungeon' : 'trial');
    GameState.recordLearn(spec.domain || 'chinese', first ? 2 : 1);
    if (first && rw.stardust) GameState.addStardust(rw.stardust);
    later(() => showResult({ acorns, feed, actual, xp, first, stardust: first ? (rw.stardust || 0) : 0 }), 520);
  }
  function fail() {
    if (game.done) return;
    game.done = true; game.failed = true; publishDebug();
    Audio.errorGentle();
    hero && hero.play('sad', 1.6);
    shell.inert = true;
    const dim = document.createElement('div'); dim.className = 'tr-result';
    dim.setAttribute('role','dialog'); dim.setAttribute('aria-labelledby','trial-end');
    dim.innerHTML = `<div class="tr-result-card panel">
      <div class="tr-medal">✧</div>
      <div class="tr-res-title" id="trial-end">差一点点就成功啦</div>
      <div class="tr-res-line">${escapeHtml(hintEl.textContent)}</div>
      <div class="tr-res-row"><button class="btn sage big" id="tr-retry">再试一次</button><button class="btn ghost" id="tr-quit">${backLabel}</button></div>
    </div>`;
    uiRoot().appendChild(dim);
    dim.querySelector('#tr-retry').focus();
    dim.querySelector('#tr-retry').onclick = () => { Audio.uiClick(); dim.remove(); shell.inert = false; resultShown = false; won = false; game = buildGame(); renderBoard(); };
    dim.querySelector('#tr-quit').onclick = () => { Audio.uiClick(); navigate(backScene); };
  }
  function showResult(res) {
    if (resultShown) return;
    resultShown = true;
    const storyLine = isDungeon ? (spec.lines || [])[1] || '小故事圆满结束！' : (mainlineStage ? mainlineStage.story : (chapterStory.lines[0] || '冒险还在继续！'));
    const dom = SUBJECTS[spec.subject]?.label || '知识';
    shell.inert = true;
    const dim = document.createElement('div'); dim.className = 'tr-result';
    dim.setAttribute('role','dialog'); dim.setAttribute('aria-labelledby','trial-end');
    dim.innerHTML = `<div class="tr-result-card panel">
      <div class="tr-medal">★</div>
      <strong>${res.first ? '首次通关' : '再次通关'} · 剩余 ${game.hearts} 颗心${game.timed ? ' · 最长连对 ' + game.best + ' 题' : ''}</strong>
      <div class="tr-res-title" id="trial-end">${escapeHtml(isDungeon ? '副本完成 · ' : '试炼通过 · ') + escapeHtml(spec.name)}</div>
      <div class="tr-res-line">${escapeHtml(storyLine)}</div>
      <div class="tr-res-rewards">
        <span>🌰 橡果 +${res.acorns}</span>${res.stardust ? `<span>✨ 星尘结晶 +${res.stardust}</span>` : ''}
        <span>💗 灵兽活力 +${res.feed}${res.actual < res.feed ? `（实际 +${res.actual}，已满）` : ''}</span><span>⭐ 经验 +${res.xp}</span><span>📚 ${escapeHtml(dom)}成长 +${res.first ? 2 : 1}</span>
      </div>
      <div class="tr-res-tier" style="--tc:${TIER.color}">${TIER.stars} ${TIER.name}难度 · 奖励 ×${C.rewardMul}${isDungeon ? '（按主线进度）' : ''}</div>
      ${res.first ? '' : '<div class="tr-res-note">重复挑战也有少量奖励，但首次通关的奖励最丰厚～</div>'}
      <div class="tr-res-row"><button class="btn sage big" id="tr-continue">继续冒险</button></div>
    </div>`;
    uiRoot().appendChild(dim);
    dim.querySelector('#tr-continue').focus();
    dim.querySelector('#tr-continue').onclick = () => { Audio.worldUnlock(); navigate(backScene); };
    setHint('通关啦！星图上又多了一点亮光。');
  }

  // ---------- 调试 / 自动化观测 ----------
  function publishDebug() {
    if (!game) return;
    const g = game;
    const r = (g.motif === 'bridge' || g.motif === 'tune' || g.motif === 'quiz') ? g.rounds[g.idx] : null;
    window.__trDebug = {
      id: spec.id, name: spec.name, mode, motif: g.motif, subject: spec.subject, domain: spec.domain,
      idx: g.idx, total: g.total, hearts: g.hearts, wrong: g.wrong, done: g.done, won, failed: !!g.failed,
      tier: g.tier, tierName: g.tierName, tierStars: TIER.stars, maxHearts: g.maxHearts,
      peeked: g.peeked, masked: g.masked, pinyinMode: g.pinyinMode, decoys: (g.decoys || []).slice(), quizSec: g.quizSec || 0,
      matched: g.matched, next: g.next,
      round: r ? {
        q: r.q || '', answer: g.motif === 'tune' ? r.tone : g.motif === 'quiz' ? r.a : r.a,
        answerText: g.motif === 'quiz' ? r.answer : g.motif === 'tune' ? `${r.word} ${r.pinyin}` : (r.answer || r.q),
        opts: r.opts || null, hint: r.hint || '',
      } : null,
      cards: g.cards ? g.cards.map(c => ({ pair: c.pair, role: c.role, text: c.text, matched: !!c.matched })) : null,
      pairs: g.pairs ? g.pairs.map(p => ({ q: p.q, a: p.a })) : null,
      stars: g.stars ? g.stars.map(s => ({ i: s.i, label: s.label, lit: s.lit, decoy: !!s.decoy })) : null,
      seq: g.seq || null,
      pairsDone: g.matched,
    };
  }

  // ---------- 每帧 ----------
  function update(dt, t) {
    if (disposed) return;
    if (hero) hero.update(dt, t, { speed: 0, vy: 0, grounded: true, heading: hero.root.rotation.y });
    if (pet) { pet.update(dt, t); pet.root.position.y = 1.35 + Math.sin(t * 2.4) * 0.12; }
    if (gate) {
      gate.userData.ring.rotation.z = Math.sin(t * 0.8) * 0.16;
      gate.userData.star.rotation.y = t * 1.2;
      const s = 1 + Math.sin(t * 3.1) * 0.12;
      gate.userData.halo.scale.set(0.62 * s, 0.62 * s, 0.3);
    }
    // 难度预览计时：记忆星阵「先记后翻」/ 音律星门「拼音只闪一会儿」
    if (game && !game.done && !resultShown && boardEl) {
      const nowP = performance.now();
      if (game.motif === 'memory' && !game.peeked) {
        boardEl.querySelector('.tr-count').textContent = Math.ceil((game.peekUntil-nowP)/1000) + ' 秒';
      }
      if (game.motif === 'memory' && !game.peeked && nowP >= game.peekUntil) {
        game.peeked = true; Audio.chime(1); renderBoard();
      } else if (game.motif === 'tune' && game.pinyinMode === 'peek' && !game.lock && !game.masked && nowP >= game.peekUntil) {
        game.masked = true;
        const py = boardEl.querySelector('.tr-pinyin');
        if (py) { py.textContent = '? ? ?'; py.classList.add('masked'); }
        setHint('拼音遮住啦！再听一听，凭记忆选声调吧。');
        publishDebug();
      }
    }
    if (game && game.timed && !game.done && timerEl) {
      if (game.motif === 'quiz' && !game.lock) {
        const left = Math.max(0, (game.roundEnd - performance.now()) / 1000);
        const sec = game.quizSec || 12;
        const count = boardEl.querySelector('.tr-count');
        const label = Math.ceil(left) + ' 秒';
        if (count.textContent !== label) count.textContent = label;
        count.classList.toggle('low', left <= 3);
        const fill = timerEl.querySelector('.tr-timer-fill');
        if (fill) { fill.style.width = `${(left / sec) * 100}%`; fill.classList.toggle('low', left <= Math.min(4, sec * 0.4)); }
        if (left <= 0) quizTimeout();
      }
    } else if (game && game.motif === 'quiz' && !game.done && timerEl) {
      const fill = timerEl.querySelector('.tr-timer-fill');
      if (fill) fill.style.width = '100%';
    }
  }

  function dispose() {
    disposed = true;
    for (const id of timers) clearTimeout(id);
    timers.clear();
    window.__trDebug = null;
    canvasEl.style.cursor = 'default';
    clearUI();
  }

  return { start: build, update, dispose };
}
