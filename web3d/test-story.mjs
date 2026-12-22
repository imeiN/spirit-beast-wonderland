// 主线剧情 · 星门试炼 · 闲逛副本 · 活力喂养 · 人类主角回归（v5）· 难关重重：四档难度 + 拦路星雾 + 天降星陨（v6）
// A) 数据层：22 关主线（11 探索 + 11 试炼星门）、11 座星门覆盖 5 母题、5 个闲逛副本、7 领域、6 称号；
// B) 建模层：三娃人类主角（类人四肢骨架）与新灵兽（eat/cheer/play 接口）；
// C) 大世界：主线卷轴 / HUD 活力 / 点星门对话 → 记忆星阵通关 → 旗标·点亮·活力·领域成长·目标推进；
// D) 5 种母题全部通关 + 七领域成长累计 + 喂养活力（40 → 60 → 100 封顶）；
// E) 闲逛副本：信标出现 → 对话 → 副本通关 → 领域成长 + 信标清除；
// F) 活力耗尽：结算卡扣一半星尘结晶与 20% 橡果、活力回到 60、送树屋、存档持久化；
// G) 活力告急 / 偏低 HUD 状态；
// H) 难度阶梯：★★★★ 大师记忆星阵（2 心 / 5 对 / 先记后翻）、★★★ 挑战星图（8 星 + 1 干扰星）、★★★ 问答（答错扣心）、副本随主线进度升到 ★★★；
// I) 探索难关：拦路星雾（触发雾题 → 答对驱散 / 答错扣活力推回冷却重试 / 超时失败）、天降星陨（命中击退扣活力 / 躲开掉星陨核拾取）；0 报错。
import puppeteer from 'puppeteer-core';
import * as THREE from 'three';
import { MAINLINE, STORY, TRIALS, TRIAL_MOTIFS, DUNGEONS, DOMAINS, HERO_RANKS, heroRank, CH1_FLAGS, SPIRIT_CATALOG, TIERS, TIER_CFG, tierOfProgress, tieredReward, TONE_BANK } from './src/data.js';
import { buildCritter, buildKid } from './src/toon.js';

let pass = 0, fail = 0;
const check = (name, ok, detail = '') => { console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${detail ? ' · ' + detail : ''}`); ok ? pass++ : fail++; };

// ================= A. 数据层 =================
const flagsSteps = MAINLINE.filter(m => m.kind === 'flag');
const trialSteps = MAINLINE.filter(m => m.kind === 'trial');
check('mainline: 22 steps = 11 exploration flags + 11 trial gates', MAINLINE.length === 22 && flagsSteps.length === 11 && trialSteps.length === 11 && MAINLINE.every((m, i) => m.no === i + 1 && m.hint && m.story && m.title && m.island));
const flagOk = (f) => Object.prototype.hasOwnProperty.call(CH1_FLAGS, f);
check('every trial step maps to a real gate & every flag exists in CH1_FLAGS', trialSteps.every(m => { const t = TRIALS.find(t => t.id === m.trial); return t && t.flag === m.flag && flagOk(m.flag); }) && flagsSteps.every(m => flagOk(m.flag)), trialSteps.map(m => `${m.trial}→${m.flag}`).join(' '));
check('trials: 11 gates covering 5 motifs, 3/2/2/2/2 per island', TRIALS.length === 11 && new Set(TRIALS.map(t => t.id)).size === 11 && new Set(TRIALS.map(t => t.flag)).size === 11 && TRIAL_MOTIFS.every(mt => TRIALS.some(t => t.motif === mt)) && TRIALS.every(t => TRIAL_MOTIFS.includes(t.motif) && flagOk(t.flag) && DOMAINS.some(d => d.id === t.domain) && t.reward.feed > 0 && t.intro.lines.length >= 2), JSON.stringify(Object.fromEntries(['main', 'west', 'east', 'north', 'south'].map(is => [is, TRIALS.filter(t => t.island === is).length]))));
check('dungeons: 5 side stories, each with own motif/domain/reward & 2-line story', DUNGEONS.length === 5 && new Set(DUNGEONS.map(d => d.id)).size === 5 && DUNGEONS.every(d => TRIAL_MOTIFS.includes(d.motif) && DOMAINS.some(x => x.id === d.domain) && d.subject && d.name && d.speaker && d.lines.length >= 2 && d.reward.feed > 0), DUNGEONS.map(d => `${d.name}:${d.motif}/${d.domain}`).join(' · '));
check('7 domains, 6 hero ranks with thresholds up to 22', DOMAINS.length === 7 && new Set(DOMAINS.map(d => d.id)).size === 7 && DOMAINS.every(d => d.name && d.icon && d.color && d.blurb) && HERO_RANKS.length === 6 && HERO_RANKS[0].n === 0 && HERO_RANKS[5].n === MAINLINE.length && heroRank(0).name === '星光学徒' && heroRank(3).name === '见习星旅人' && heroRank(7).name === '星图探险家' && heroRank(12).name === '群岛守护者' && heroRank(17).name === '星海引路人' && heroRank(22).name === '万象星旅人', HERO_RANKS.map(r => `${r.n}:${r.name}`).join(' '));
check('story prologue mentions star lights, knowledge feeding beasts', !!STORY.title && STORY.lines.length >= 4 && STORY.lines.some(l => /灵兽/.test(l)) && STORY.lines.some(l => /知识/.test(l)), STORY.title);
check('4 difficulty tiers (入门→进阶→挑战→大师), mainline ramp 7/7/5/3 by step no', TIERS.length === 4 && TIERS.map(t => t.name).join('/') === '入门/进阶/挑战/大师' && TIER_CFG[2].rewardMul > TIER_CFG[1].rewardMul && TIER_CFG[3].rewardMul > TIER_CFG[2].rewardMul && TIER_CFG[4].rewardMul > TIER_CFG[3].rewardMul && TIER_CFG[4].hearts === 2 && TIER_CFG[3].quizWrongHeart === true && [1, 2, 3, 4].map(t => MAINLINE.filter(m => m.tier === t).length).join('/') === '7/7/5/3' && MAINLINE.every((m, i) => m.tier === (i < 7 ? 1 : i < 14 ? 2 : i < 19 ? 3 : 4)), MAINLINE.map(m => m.tier).join(''));
check('trial tiers follow mainline position (1,1,1,2,2,2,2,3,3,4,4) & rewards scale with tier', TRIALS.map(t => t.tier).join(',') === '1,1,1,2,2,2,2,3,3,4,4' && TRIALS.every(t => t.tier === MAINLINE.find(m => m.trial === t.id).tier) && tieredReward({ acorns: 20, xp: 28, feed: 20, stardust: 1 }, 1).feed === 20 && tieredReward({ acorns: 20, xp: 28, feed: 20, stardust: 1 }, 2).feed === 24 && tieredReward({ acorns: 20, xp: 28, feed: 20, stardust: 1 }, 3).feed === 29 && tieredReward({ acorns: 20, xp: 28, feed: 20, stardust: 1 }, 4).feed === 35 && tieredReward({ acorns: 18, xp: 26, feed: 20, stardust: 1 }, 3).xp === 38 && tierOfProgress(0) === 1 && tierOfProgress(7) === 2 && tierOfProgress(14) === 3 && tierOfProgress(19) === 4, TRIALS.map(t => t.id + ':' + t.tier).join(' '));
check('tone bank has enough extra words for higher tiers (>= 20, unique, valid tones)', TONE_BANK.length >= 20 && new Set(TONE_BANK.map(t => t[0])).size === TONE_BANK.length && TONE_BANK.every(t => t[0] && t[1] && t[2] >= 1 && t[2] <= 4), `n=${TONE_BANK.length}`);

// ================= B. 建模层（Node 侧：人类主角） =================
const kidSize = (k) => { const kd = buildKid(k); const b = new THREE.Box3().setFromObject(kd.root); const s = b.getSize(new THREE.Vector3()); return { kd, s }; };
{
  const kids = ['fox', 'panda', 'bunny'].map(k => ({ k, ...kidSize(k) }));
  check('3 heroes are humanoid kids (parent-friendly proportions: tall, 2 arms, 2 legs, pivot rig)', kids.every(({ kd, s }) => kd.kind && kd.rig && kd.rig.arms.length === 2 && kd.rig.legs.length === 2 && kd.rig.head && s.y > 2.6 && s.y < 4.0 && s.y / Math.max(s.x, s.z) > 1.15), kids.map(({ k, s }) => `${k} h=${s.y.toFixed(2)} w=${Math.max(s.x, s.z).toFixed(2)}`).join(' · '));
  let animOk = true;
  try { for (const { kd } of kids) { kd.play('nod', 0.6); kd.cheer(1); kd.setMood('happy'); for (let i = 0; i < 20; i++) kd.update(0.016, i * 0.016, { speed: 2.4, vy: 0, grounded: true, heading: 0.4 }); } } catch (e) { animOk = false; }
  check('kid rigs animate (play/cheer/setMood/update 20 frames, walk gait + arm/leg swing)', animOk && kids.every(({ kd }) => kd.rig.arms.length === 2));
  const routed = ['fox', 'panda', 'bunny'].map(k => buildCritter(k));
  check('buildCritter routes fox/panda/bunny to the human kid rig (not animal critters)', routed.every(r => r && r.rig && r.rig.arms && r.rig.arms.length === 2 && r.rig.legs && r.rig.legs.length === 2));
}

// ================= 浏览器 =================
const browser = await puppeteer.launch({
  executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: 'new',
  args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=1280,800', '--autoplay-policy=no-user-gesture-required'],
});
const page = await browser.newPage(); await page.setViewport({ width: 1280, height: 800 });
const errors = []; page.on('pageerror', e => errors.push('PAGEERR ' + e.message));
page.on('console', m => { if (m.type() === 'error' && !/favicon|404/.test(m.text())) errors.push('CONSOLE ' + m.text()); });
const wait = ms => new Promise(r => setTimeout(r, ms));

const baseSave = (over = {}) => ({
  save_version: 5, hero_created: true, hero_id: 'fox', hero_custom_name: '阿墨', hero_level: 2, hero_xp: 12,
  acorns: 80, stardust: 6, equipped_hat: 'straw_hat', owned_hats: ['none', 'straw_hat'], active_pet_id: 'firefly',
  captured_spirits: ['firefly', 'sprout'], unlocked_cards: [], mastery: {},
  chapters: { ch1: { flags: {}, stars: {} } },
  player_last_pos: [480, 360], owned_furniture: ['cushion'], furniture_positions: { cushion: [420, 470] },
  pet_vitality: 100, feed_total: 0, pet_deaths: 0, trials_cleared: [], dungeons_done: [],
  learned: { chinese: 0, math: 0, english: 0, science: 0, safety: 0, art: 0, heart: 0 },
  ...over,
});
async function load(query = '?vit_decay=999&dungeon_every=999', over = {}) {
  await page.goto('http://127.0.0.1:5173/' + query, { waitUntil: 'domcontentloaded', timeout: 60000 });
  await page.evaluate((s) => localStorage.setItem('spirit_beast_save_v1', JSON.stringify(s)), baseSave(over));
  await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 });
  await wait(2400);
}
const dbg = () => page.evaluate(() => window.__owDebug || null);
async function until(fn, ms = 12000, step = 120) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) { const v = await fn(); if (v) return v; await wait(step); }
  return null;
}
const clickThroughDialog = async (maxClicks = 8) => {
  for (let i = 0; i < maxClicks; i++) {
    const hasDialog = await page.evaluate(() => !!document.querySelector('.dialog'));
    if (!hasDialog) return;
    const btn = await page.$('.dialog .btn.sage');
    if (!btn) return;
    await btn.click(); await wait(420);
  }
};
async function solveCurrentTrial() {
  const tr = await until(() => page.evaluate(() => window.__trDebug || null), 9000);
  if (!tr) return { ok: false, why: 'no trial debug', won: false, title: '', rewards: [], line: '', tier: '' };
  for (let guard = 0; guard < 140; guard++) {
    const st = await page.evaluate(() => window.__trDebug);
    if (!st || st.done || st.won) break;
    if (st.motif === 'memory') {
      if (st.peeked === false) { await wait(200); continue; }
      const pairs = {};
      st.cards.forEach((c, i) => { if (!c.matched) (pairs[c.pair] = pairs[c.pair] || []).push(i); });
      const pick = Object.values(pairs).find(a => a.length === 2);
      if (pick) {
        await page.click(`.tr-card[data-i="${pick[0]}"]`); await wait(110);
        await page.click(`.tr-card[data-i="${pick[1]}"]`); await wait(880);
      } else await wait(200);
    } else if (st.motif === 'bridge' || st.motif === 'quiz') {
      const el = await page.$(`.tr-opt[data-i="${st.round.answer}"]`);
      if (el) await el.click(); else await wait(200);
      await wait(660);
    } else if (st.motif === 'tune') {
      const el = await page.$(`.tr-tone[data-tone="${st.round.answer}"]`);
      if (el) await el.click(); else await wait(200);
      await wait(660);
    } else if (st.motif === 'constellation') {
      const want = st.seq[st.next];
      const star = st.stars.find(s => s.label === want && !s.lit);
      if (star) await page.click(`.tr-star[data-i="${star.i}"]`); else await wait(200);
      await wait(620);
    }
  }
  await wait(950);
  const res = await until(() => page.evaluate(() => document.querySelector('.tr-result-card') ? {
    title: document.querySelector('.tr-res-title')?.textContent || '',
    rewards: [...document.querySelectorAll('.tr-res-rewards span')].map(e => e.textContent.trim()),
    line: document.querySelector('.tr-res-line')?.textContent || '',
    tier: document.querySelector('.tr-res-tier')?.textContent || '',
    won: !!window.__trDebug?.won, failed: !!window.__trDebug?.failed,
  } : null), 6000);
  return res || { ok: false, why: 'no result card', won: false, title: '', rewards: [], line: '', tier: '' };
}
const backToOverworld = async () => {
  await page.click('#tr-continue');
  return until(() => page.evaluate(() => window.__owDebug && !window.__trDebug), 12000);
};
const readSave = () => page.evaluate(() => { try { return JSON.parse(localStorage.getItem('spirit_beast_save_v1')); } catch (e) { return null; } });

// ================= C. 主线卷轴 · 星门首通 =================
await load('?vit_decay=999&dungeon_every=999', { pet_vitality: 80, chapters: { ch1: { flags: { altar_lit: true }, stars: {} } } });
let d = await dbg();
check('overworld starts with human hero, pet, vitality 80, 11 trial gates all unlit, m01 already done', !!d && d.world.heroId === 'fox' && d.world.petId === 'firefly' && d.world.vitality === 80 && d.trialGates.length === 11 && d.trialGates.every(g => !g.lit) && d.world.mainDone === 1 && d.world.rank === '星光学徒' && d.world.trialsCleared.length === 0 && Object.values(d.world.learned).every(v => v === 0), d ? `hero=${d.world.heroId} pet=${d.world.petId} vit=${d.world.vitality} gates=${d.trialGates.length} main=${d.world.mainDone}` : 'missing');
const hud = await page.evaluate(() => ({
  vit: !!document.querySelector('.vit-chip'), num: document.querySelector('.vit-num')?.textContent, fill: document.querySelector('.vit-fill')?.style.width,
  btns: [...document.querySelectorAll('.adventure .icon-btn')].map(b => b.id), obj: document.querySelector('.objective .obj-txt')?.textContent || '',
  sub: document.querySelector('.pb-sub')?.textContent || '',
}));
check('HUD shows vitality chip 80%, 4 action buttons incl. story, subtitle rank & hint to next trial gate', hud.vit && hud.num === '80' && hud.fill === '80%' && hud.btns.includes('hud-story') && hud.btns.length === 4 && /星光学徒/.test(hud.sub) && /记忆星阵/.test(hud.obj), `${hud.num} ${hud.fill} · ${hud.btns.join(',')} · ${hud.sub} · ${hud.obj.slice(0, 16)}`);
await page.click('#hud-story'); await wait(350);
const story = await page.evaluate(() => ({
  open: !!document.querySelector('.story-card'), rows: document.querySelectorAll('.ms-row').length,
  cur: document.querySelector('.ms-row.cur .ms-title')?.textContent, done: document.querySelectorAll('.ms-row.done').length,
  locked: document.querySelectorAll('.ms-row.locked').length, rank: document.querySelector('.sr-name')?.textContent,
  prog: document.querySelector('.sr-prog')?.textContent || '', kicker: document.querySelector('.story-kicker')?.textContent || '',
  title: document.querySelector('.story-card .modal-title')?.textContent || '', lore: document.querySelectorAll('.sr-lore p, .story-lore p').length,
  tiers: document.querySelectorAll('.ms-tier').length, t1: [...document.querySelectorAll('.ms-tier')].filter(e => e.textContent === '★').length, t4: [...document.querySelectorAll('.ms-tier')].filter(e => e.textContent === '★★★★').length,
}));
check('story scroll: prologue title + 22 steps, m01 done, current = 记忆星阵 (rest locked), rank 星光学徒 1/22', story.open && story.rows === 22 && /记忆星阵/.test(story.cur) && story.done === 1 && story.locked === 20 && story.rank === '星光学徒' && /1\s*\/\s*22/.test(story.prog) && story.lore >= 4 && story.title === STORY.title, JSON.stringify({ rows: story.rows, cur: story.cur, prog: story.prog, title: story.title, locked: story.locked, done: story.done, lore: story.lore }));
await page.click('#story-close'); await wait(300);
check('story scroll shows difficulty stars on all 22 steps (7×★, 3×★★★★)', story.tiers === 22 && story.t1 === 7 && story.t4 === 3, `tiers=${story.tiers} t1=${story.t1} t4=${story.t4}`);
check('story scroll closes', await page.evaluate(() => !document.querySelector('.story-card') && !window.__owDebug.storyOpen));
await page.click('.objective'); await wait(350);
check('点击目标开始寻路', await page.evaluate(() => !!window.__owDebug.goal && !document.querySelector('.story-card')));
await page.keyboard.down('KeyA'); await wait(180); await page.keyboard.up('KeyA');

// 点主岛记忆星阵 → 对话 → 试炼 → 通关
await page.evaluate(() => window.__owTeleport(24, 44.3)); await wait(1800);
const gt = await page.evaluate(() => window.__owTargets['gate_main_memory']);
if (gt) await page.mouse.click(gt.x, gt.y);
const dlg = await until(() => page.evaluate(() => { const el = document.querySelector('.dialog'); return el && window.__trDebug ? 'skip' : el ? { text: el.textContent.replace(/\s+/g, ' '), btn: el.querySelector('.btn.sage')?.textContent || '' } : null; }), 15000);
check('click 记忆星阵 gate → guide dialog mentions trial gate, domain & feed reward', !!dlg && /试炼星门/.test(dlg.text) && /记忆星阵/.test(dlg.text) && /语文/.test(dlg.text) && /灵兽活力 \+20/.test(dlg.text) && /继续/.test(dlg.btn), dlg ? dlg.text.slice(0, 70) : 'no dialog');
await clickThroughDialog();
const tr0 = await until(() => page.evaluate(() => window.__trDebug || null), 12000);
check('enter gate → trial scene (mode trial, memory motif, 3 hearts)', !!tr0 && tr0.id === 'gate_main_memory' && tr0.mode === 'trial' && tr0.motif === 'memory' && tr0.hearts === 3 && tr0.total > 0, tr0 ? `${tr0.id}/${tr0.mode}/${tr0.motif} hearts=${tr0.hearts}` : 'missing');
const r0 = await solveCurrentTrial();
check('memory trial cleared: result card 试炼通过 · 记忆星阵 with 活力+20 / 语文成长+2 / 星尘结晶+1', !!r0 && r0.won && /试炼通过 · 记忆星阵/.test(r0.title) && r0.rewards.some(t => /灵兽活力 \+20/.test(t)) && r0.rewards.some(t => /语文成长 \+2/.test(t)) && r0.rewards.some(t => /星尘结晶 \+1/.test(t)) && r0.line.length > 0, r0 ? `${r0.title} | ${r0.rewards.join(' ')}` : 'timeout');
await backToOverworld(); await wait(400);
d = await dbg();
check('back in overworld: gate lit, flag set, main progress 2, vitality 80→100, 语文 learned +2, feed_total 20, trial recorded', !!d && d.world.flags.trial_main_memory === true && d.trialGates.find(g => g.id === 'gate_main_memory').lit === true && d.world.mainDone === 2 && d.world.vitality === 100 && d.world.learned.chinese === 2 && d.world.feedTotal === 20 && d.world.trialsCleared.includes('gate_main_memory'), d ? `mainDone=${d.world.mainDone} vit=${d.world.vitality} chinese=${d.world.learned.chinese} feed=${d.world.feedTotal}` : 'missing');
const obj2 = await page.evaluate(() => document.querySelector('.objective .obj-txt')?.textContent || '');
check('objective advances to next mainline step (m03 修好木桥 · 河狸木匠)', /河狸|木桥/.test(obj2), obj2);
await page.click('#hud-story'); await wait(350);
const story2 = await page.evaluate(() => ({ done: document.querySelectorAll('.ms-row.done').length, cur: document.querySelector('.ms-row.cur .ms-title')?.textContent, prog: document.querySelector('.sr-prog')?.textContent || '', doneTags: [...document.querySelectorAll('.ms-row.done .ms-tag')].map(e => e.textContent).join('|') }));
check('story scroll reflects progress: 2 done (含 试炼星门 tag), current = 修好木桥, 2/22', story2.done === 2 && /修好木桥/.test(story2.cur || '') && /2\s*\/\s*22/.test(story2.prog) && /试炼星门/.test(story2.doneTags), JSON.stringify(story2));
await page.click('#story-close'); await wait(250);
const save1 = await readSave();
check('save persisted (v7): trial flag, trials_cleared, learned.chinese=2, feed_total=20, pet_vitality=100', !!save1 && save1.chapters.ch1.flags.trial_main_memory === true && save1.trials_cleared.includes('gate_main_memory') && save1.learned.chinese === 2 && save1.feed_total === 20 && save1.pet_vitality === 100, save1 ? `learned=${JSON.stringify(save1.learned)} feed=${save1.feed_total} vit=${save1.pet_vitality}` : 'no save');

// ================= D. 5 种母题 + 喂养 / 领域成长 =================
await load('?vit_decay=999&dungeon_every=999', { pet_vitality: 40 });
d = await dbg();
check('vitality 40 loads into HUD (40%)', d && d.world.vitality === 40 && await page.evaluate(() => document.querySelector('.vit-num')?.textContent === '40' && document.querySelector('.vit-fill')?.style.width === '40%'), `vit=${d && d.world.vitality}`);
let expectVit = 40, expectFeed = 0;
const motifPlan = [
  ['gate_main_math', 'bridge', 'math', '算术架桥', 20],      // ★ 入门 ×1
  ['gate_west_tune', 'tune', 'art', '音律花铃', 24],          // ★★ 进阶 ×1.2 (20→24)
  ['gate_main_stars', 'constellation', 'science', '星图连线', 20], // ★ 入门
  ['gate_west_quiz', 'quiz', 'english', '星尘问答', 26],      // ★★ 进阶 ×1.2 (22→26.4→26)
];
for (const [tid, motif, domain, name, feed] of motifPlan) {
  await page.evaluate((id) => window.__nav('trial', { trial: id }), tid);
  const st = await until(() => page.evaluate(() => window.__trDebug || null), 9000);
  const res = await solveCurrentTrial();
  const vitBefore = expectVit; expectVit = Math.min(100, expectVit + feed); expectFeed += Math.max(0, expectVit - vitBefore);
  const ok = !!st && st.id === tid && st.mode === 'trial' && st.motif === motif && !!res && res.won && res.title.includes(name) && res.rewards.some(t => new RegExp(`灵兽活力 \\+${feed}`).test(t));
  check(`motif ${motif} (${name}) enters & clears on first try`, ok, st && res ? `${st.motif} | ${res.title}` : JSON.stringify({ st, res }));
  await backToOverworld(); await wait(400);
  d = await dbg();
  check(`after ${motif}: ${domain} learned = 2, vitality ${expectVit}, feed_total ${expectFeed}, HUD ${expectVit}%`, !!d && d.world.learned[domain] === 2 && d.world.vitality === expectVit && d.world.feedTotal === expectFeed && await page.evaluate((v) => document.querySelector('.vit-num')?.textContent === String(v), expectVit), d ? `vit=${d.world.vitality} learned.${domain}=${d.world.learned[domain]} feed=${d.world.feedTotal}` : 'missing');
}
d = await dbg();
check('after 4 motifs: trials_cleared 4, main progress 4 → rank 见习星旅人 (3+ steps)', !!d && d.world.trialsCleared.length === 4 && d.world.mainDone === 4 && d.world.rank === '见习星旅人' && d.world.vitality === 100, d ? `trials=${d.world.trialsCleared.length} mainDone=${d.world.mainDone} rank=${d.world.rank}` : 'missing');
check('vitality capped at 100 (quiz at full gives no real gain): feed_total counts real gains only (60 = 20+24+16+0)', !!d && d.world.feedTotal === 60 && d.world.vitality === 100 && d.world.learned.math === 2 && d.world.learned.art === 2 && d.world.learned.science === 2 && d.world.learned.english === 2, d ? `feed=${d.world.feedTotal} vit=${d.world.vitality}` : '');

// ================= E. 闲逛副本 =================
await load('?vit_decay=999&dungeon_every=999', { pet_vitality: 50, stardust: 3, acorns: 40 });
const b5 = await page.evaluate(() => window.__owTriggerDungeon('d_star_elf', false));
await wait(400);
let d5 = await dbg();
check('dungeon beacon spawns near hero with its own id', !!b5 && b5.id === 'd_star_elf' && !!d5 && d5.dungeon && d5.dungeon.id === 'd_star_elf', JSON.stringify(d5 && d5.dungeon));
await page.evaluate(([x, z]) => window.__owTeleport(x, z), [b5.x + 1.5, b5.z]); await wait(1800);
const beaconT = await page.evaluate(() => window.__owTargets['__dungeon__']);
check('dungeon beacon is clickable', !!beaconT, beaconT ? `(${beaconT.x.toFixed(0)},${beaconT.y.toFixed(0)})` : 'missing');
if (beaconT) {
  await page.mouse.click(beaconT.x, beaconT.y);
  const dlg5 = await until(() => page.evaluate(() => { const el = document.querySelector('.dialog'); return el ? el.textContent.replace(/\s+/g, ' ') : null; }), 15000);
  check('click beacon → side-story dialog from NPC speaker', !!dlg5 && /星尘精灵/.test(dlg5) && /百灵鸟/.test(dlg5), dlg5 ? dlg5.slice(0, 56) : 'no dialog');
  await clickThroughDialog();
  const tr5 = await until(() => page.evaluate(() => window.__trDebug || null), 10000);
  check('side story enters trial scene in dungeon mode (quiz motif)', !!tr5 && tr5.id === 'd_star_elf' && tr5.mode === 'dungeon' && tr5.motif === 'quiz', tr5 ? `${tr5.id}/${tr5.mode}/${tr5.motif}` : 'missing');
  const res5 = await solveCurrentTrial();
  check('side story cleared: 副本完成 · 迷路的星尘精灵 with 英语成长 +2 & 活力 +18', !!res5 && res5.won && /副本完成 · 迷路的星尘精灵/.test(res5.title) && res5.rewards.some(t => /英语成长 \+2/.test(t)) && res5.rewards.some(t => /灵兽活力 \+18/.test(t)), res5 ? `${res5.title} | ${res5.rewards.join(' ')}` : 'timeout');
  await backToOverworld(); await wait(500);
  d5 = await dbg();
  check('after side story: dungeons_done records it, english learned 2, vitality 68, beacon removed', !!d5 && d5.world.dungeonsDone.includes('d_star_elf') && d5.world.learned.english === 2 && d5.world.vitality === 68 && d5.dungeon === null && !(await page.evaluate(() => !!window.__owTargets['__dungeon__'])), d5 ? `vit=${d5.world.vitality} english=${d5.world.learned.english} beacon=${JSON.stringify(d5.dungeon)}` : 'missing');
}

// ================= F. 活力耗尽 → 温和回城 =================
await load('?vit_decay=0.05&dungeon_every=999', { pet_vitality: 1, stardust: 10, acorns: 50 });
const colEl = await until(() => page.evaluate(() => document.querySelector('.collapse-card') ? {
  title: document.querySelector('.collapse-card .modal-title')?.textContent || '',
  emoji: document.querySelector('.cc-emoji')?.textContent || '',
  rows: [...document.querySelectorAll('.collapse-card .cc-row')].map(e => e.textContent.replace(/\s+/g, ' ').trim()),
  losses: document.querySelectorAll('.collapse-card .cc-loss').length,
  note: document.querySelector('.collapse-card .cc-note')?.textContent || '',
  homeBtn: !!document.querySelector('#cc-home'),
} : null), 10000);
check('vitality hitting 0 opens collapse card (3 cost rows: 星尘 / 橡果 / 活力回到 60)', !!colEl && colEl.rows.length === 3 && colEl.losses >= 2 && colEl.rows.join(' ').includes('星尘结晶') && colEl.rows.join(' ').includes('橡果') && colEl.rows.some(t => /\b60\b/.test(t)) && colEl.homeBtn, colEl ? colEl.rows.join(' | ') : 'no card');
d = await dbg();
const saveC = await readSave();
check('collapse applies penalty: stardust −5 (→5), acorns −10 (→40), vitality 60, pet_deaths 1', !!d && d.collapsed === true && !!d.lastCollapse && d.world.stardust === 5 && d.world.acorns === 40 && d.world.vitality === 60 && d.world.petDeaths === 1 && d.lastCollapse.lostDust === 5 && d.lastCollapse.lostAcorns === 10 && d.lastCollapse.vitality === 60, d ? `dust=${d.world.stardust} acorns=${d.world.acorns} vit=${d.world.vitality} deaths=${d.world.petDeaths}` : 'missing');
check('collapse penalty written to save immediately', !!saveC && saveC.stardust === 5 && saveC.acorns === 40 && saveC.pet_vitality === 60 && saveC.pet_deaths === 1, saveC ? `dust=${saveC.stardust} acorns=${saveC.acorns} vit=${saveC.pet_vitality} deaths=${saveC.pet_deaths}` : 'no save');
check('collapse keeps unrelated progress (level/xp/learned/trials keys intact)', !!saveC && saveC.hero_level === 2 && saveC.learned && Object.keys(saveC.learned).length === 7 && Array.isArray(saveC.trials_cleared) && Array.isArray(saveC.dungeons_done), saveC ? `lv=${saveC.hero_level}` : '');
await page.click('#cc-home'); await wait(1400);
check('回树屋 sends hero back to treehouse scene', await page.evaluate(() => !window.__owDebug && !document.querySelector('.collapse-card') && !!document.querySelector('.home-side')));
await page.goto('http://127.0.0.1:5173/?vit_decay=999&dungeon_every=999', { waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(2400);
if (!(await dbg())) { await page.evaluate(() => window.__nav && window.__nav('overworld')); await wait(1600); }
d = await dbg();
check('reload after collapse: vitality 60 restored, penalty not applied twice, HUD 60%', !!d && d.world.vitality === 60 && d.world.petDeaths === 1 && d.world.stardust === 5 && d.world.acorns === 40 && await page.evaluate(() => document.querySelector('.vit-num')?.textContent === '60'), d ? `vit=${d.world.vitality} deaths=${d.world.petDeaths} dust=${d.world.stardust}` : 'missing');

// ================= G. 活力告急 / 偏低 HUD =================
await load('?vit_decay=999&dungeon_every=999', { pet_vitality: 26 });
const warn = await page.evaluate(() => ({ cls: document.querySelector('.vit-chip')?.className || '', num: document.querySelector('.vit-num')?.textContent }));
check('vitality 26 → warn style (pulse), 26%', /warn/.test(warn.cls) && !/low/.test(warn.cls) && warn.num === '26', JSON.stringify(warn));
await load('?vit_decay=999&dungeon_every=999', { pet_vitality: 10 });
const low = await page.evaluate(() => ({ cls: document.querySelector('.vit-chip')?.className || '', num: document.querySelector('.vit-num')?.textContent }));
check('vitality 10 → low style, 10%', /low/.test(low.cls) && low.num === '10', JSON.stringify(low));

// ================= H. 难度阶梯（四档难度实战） =================
const FLAGS_12 = { altar_lit: true, trial_main_memory: true, bridge_repaired: true, cart_cleared: true, trial_main_math: true, boss_defeated: true, trial_main_stars: true, windmill_spun: true, trial_west_tune: true, trial_west_quiz: true, mechcoon_met: true, trial_east_math: true };
const FLAGS_14 = { ...FLAGS_12, mine_spun: true, trial_east_memory: true };
const FLAGS_16 = { ...FLAGS_14, frog_met: true, trial_north_constellation: true };

// H1) ★★★★ 大师 · 牧坡记忆（gate_south_memory，第 22 关）：5 对 / 10 张牌、2 颗心、先记 2 秒（×3 倍测试）再翻回
await load('?vit_decay=999&dungeon_every=999&peek_mul=3', { pet_vitality: 80 });
await page.evaluate(() => window.__nav('trial', { trial: 'gate_south_memory' }));
const t4 = await until(() => page.evaluate(() => window.__trDebug || null), 9000);
check('tier-4 trial (gate_south_memory): ★★★★ 大师, 2 hearts, 5 pairs / 10 cards, starts face-up peek', !!t4 && t4.tier === 4 && t4.tierName === '大师' && t4.tierStars === '★★★★' && t4.hearts === 2 && t4.maxHearts === 2 && t4.motif === 'memory' && t4.total === 5 && t4.cards.length === 10 && t4.peeked === false, t4 ? `tier=${t4.tier} hearts=${t4.hearts}/${t4.maxHearts} pairs=${t4.total} cards=${t4.cards?.length} peeked=${t4.peeked}` : 'missing');
const t4dom = await page.evaluate(() => ({ cards: document.querySelectorAll('.tr-card').length, hearts: document.querySelector('.tr-hearts')?.textContent || '', tier: document.querySelector('.tr-tier')?.textContent?.replace(/\s+/g, ' ') || '', many: !!document.querySelector('.tr-cards.many'), badge: document.querySelector('.tr-tier')?.dataset.tier }));
check('tier-4 DOM: 10 cards in 5-col grid, 2 hearts, 大师难度 badge (tier 4)', t4dom.cards === 10 && t4dom.hearts === '❤️❤️' && /大师难度/.test(t4dom.tier) && /奖励 ×1\.75/.test(t4dom.tier) && t4dom.many && t4dom.badge === '4', JSON.stringify(t4dom));
const r4 = await solveCurrentTrial();
check('tier-4 cleared: 试炼通过 · 牧坡记忆, rewards ×1.75 (活力 +35 / 橡果 +35 / 经验 +49), 情绪品格 +2', !!r4 && r4.won && /试炼通过 · 牧坡记忆/.test(r4.title) && r4.rewards.some(t => /灵兽活力 \+35/.test(t)) && r4.rewards.some(t => /橡果 \+35/.test(t)) && r4.rewards.some(t => /经验 \+49/.test(t)) && r4.rewards.some(t => /情绪品格成长 \+2/.test(t)) && /大师难度 · 奖励 ×1\.75/.test(r4.tier || ''), r4 ? `${r4.title} | ${r4.rewards.join(' ')} | ${r4.tier || ''}` : 'timeout');
await backToOverworld(); await wait(400);
d = await dbg();
check('after tier-4 trial: flag trial_south_memory, gate lit, heart learned 2, vitality 80→100 (real +20), feed_total 20', !!d && d.world.flags.trial_south_memory === true && d.trialGates.find(g => g.id === 'gate_south_memory').lit === true && d.world.learned.heart === 2 && d.trialGates.filter(g => g.lit).length === 1 && d.world.vitality === 100 && d.world.feedTotal === 20 && d.world.trialsCleared.includes('gate_south_memory'), d ? `heart=${d.world.learned.heart} vit=${d.world.vitality} feed=${d.world.feedTotal}` : 'missing');

// H2) ★★★ 挑战 · 湖畔星图（gate_north_constellation，第 16 关）：6 星 + 1 颗干扰星、3 颗心
await load('?vit_decay=999&dungeon_every=999', { pet_vitality: 60 });
await page.evaluate(() => window.__nav('trial', { trial: 'gate_north_constellation' }));
const t3c = await until(() => page.evaluate(() => window.__trDebug || null), 9000);
check('tier-3 constellation (gate_north_constellation): ★★★ 挑战, 6 seq stars + 1 decoy (7 total), 3 hearts', !!t3c && t3c.tier === 3 && t3c.tierName === '挑战' && t3c.tierStars === '★★★' && t3c.motif === 'constellation' && t3c.maxHearts === 3 && t3c.total === 6 && t3c.stars.length === 7 && t3c.decoys.length === 1 && t3c.decoys.every(l => !t3c.seq.includes(l)) && t3c.stars.filter(s => s.decoy).length === 1, t3c ? `tier=${t3c.tier} stars=${t3c.stars?.length} decoys=${JSON.stringify(t3c.decoys)}` : 'missing');
const t3cap = await page.evaluate(() => document.querySelector('.tr-game-cap')?.textContent || '');
check('tier-3 constellation caption warns about the decoy star', /干扰星/.test(t3cap), t3cap);
const r3c = await solveCurrentTrial();
check('tier-3 constellation cleared: 试炼通过 · 湖畔星图, rewards ×1.45 (活力 +29 / 橡果 +29 / 经验 +41)', !!r3c && r3c.won && /试炼通过 · 湖畔星图/.test(r3c.title) && r3c.rewards.some(t => /灵兽活力 \+29/.test(t)) && r3c.rewards.some(t => /橡果 \+29/.test(t)) && r3c.rewards.some(t => /经验 \+41/.test(t)), r3c ? `${r3c.title} | ${r3c.rewards.join(' ')}` : 'timeout');
await backToOverworld(); await wait(400);
d = await dbg();
check('after tier-3 constellation: flag set, english learned 2, vitality 60→89, feed_total 29', !!d && d.world.flags.trial_north_constellation === true && d.world.learned.english === 2 && d.world.vitality === 89 && d.world.feedTotal === 29, d ? `vit=${d.world.vitality} feed=${d.world.feedTotal} en=${d.world.learned.english}` : 'missing');

// H3) ★★★ 挑战 · 星湖问答（gate_north_quiz，第 18 关）：5 题 / 8 秒 / 答错扣心
await load('?vit_decay=999&dungeon_every=999', { pet_vitality: 60 });
await page.evaluate(() => window.__nav('trial', { trial: 'gate_north_quiz' }));
const t3q = await until(() => page.evaluate(() => window.__trDebug || null), 9000);
check('tier-3 quiz (gate_north_quiz): ★★★ 挑战, 5 rounds, 8s timer, 3 hearts', !!t3q && t3q.tier === 3 && t3q.motif === 'quiz' && t3q.total === 5 && t3q.quizSec === 8 && t3q.maxHearts === 3 && t3q.hearts === 3, t3q ? `rounds=${t3q.total} sec=${t3q.quizSec}` : 'missing');
const qWrongIdx = (t3q.round.answer + 1) % t3q.round.opts.length;
await page.click(`.tr-opt[data-i="${qWrongIdx}"]`); await wait(500);
const qAfterWrong = await page.evaluate(() => ({ hearts: window.__trDebug.hearts, wrong: window.__trDebug.wrong, hint: document.querySelector('.tr-hint')?.textContent || '', heartsTxt: document.querySelector('.tr-hearts')?.textContent || '' }));
check('tier-3 quiz wrong answer costs 1 heart immediately (3 → 2) and shows hint', qAfterWrong.hearts === 2 && qAfterWrong.wrong === 1 && qAfterWrong.heartsTxt === '❤️❤️🖤' && /扣 1 颗心/.test(qAfterWrong.hint), JSON.stringify(qAfterWrong));
const r3q = await solveCurrentTrial();
check('tier-3 quiz still cleared after 1 mistake: 试炼通过 · 星湖问答, 活力 +32 / 橡果 +29 / 经验 +41', !!r3q && r3q.won && /试炼通过 · 星湖问答/.test(r3q.title) && r3q.rewards.some(t => /灵兽活力 \+32/.test(t)) && r3q.rewards.some(t => /橡果 \+29/.test(t)) && r3q.rewards.some(t => /经验 \+41/.test(t)), r3q ? `${r3q.title} | ${r3q.rewards.join(' ')}` : 'timeout');
await backToOverworld(); await wait(400);
d = await dbg();
check('after tier-3 quiz: safety learned 2, vitality 60→92, feed_total 32', !!d && d.world.learned.safety === 2 && d.world.vitality === 92 && d.world.feedTotal === 32, d ? `safe=${d.world.learned.safety} vit=${d.world.vitality} feed=${d.world.feedTotal}` : 'missing');

// H4) 副本难度随主线进度：主线 14 关 → 断桥上的木牌（bridge）升到 ★★★：6 题 / 数值到 30 / 3 颗心
await load('?vit_decay=999&dungeon_every=999&mist=0&hazards=0', { pet_vitality: 50, chapters: { ch1: { flags: FLAGS_14, stars: {} } } });
await page.evaluate(() => window.__nav('trial', { trial: 'd_broken_plank', mode: 'dungeon' }));
const d3 = await until(() => page.evaluate(() => window.__trDebug || null), 9000);
check('dungeon difficulty scales with mainline progress (14 done → ★★★ 挑战): bridge 6 rounds / 3 hearts', !!d3 && d3.id === 'd_broken_plank' && d3.mode === 'dungeon' && d3.tier === 3 && d3.tierName === '挑战' && d3.motif === 'bridge' && d3.total === 6 && d3.maxHearts === 3, d3 ? `tier=${d3.tier} mode=${d3.mode} total=${d3.total}` : 'missing');
const r3b = await solveCurrentTrial();
check('tier-3 dungeon cleared: 副本完成 · 断桥上的木牌, rewards ×1.45 (活力 +26 / 橡果 +23 / 经验 +32)', !!r3b && r3b.won && /副本完成 · 断桥上的木牌/.test(r3b.title) && r3b.rewards.some(t => /灵兽活力 \+26/.test(t)) && r3b.rewards.some(t => /橡果 \+23/.test(t)) && r3b.rewards.some(t => /经验 \+32/.test(t)), r3b ? `${r3b.title} | ${r3b.rewards.join(' ')}` : 'timeout');
await backToOverworld(); await wait(400);
d = await dbg();
check('after tier-3 dungeon: dungeons_done has it, math learned 2, vitality 50→76, feed_total 26', !!d && d.world.dungeonsDone.includes('d_broken_plank') && d.world.learned.math === 2 && d.world.vitality === 76 && d.world.feedTotal === 26, d ? `done=${d.world.dungeonsDone} vit=${d.world.vitality} math=${d.world.learned.math}` : 'missing');

// ================= I. 探索难关：拦路星雾 + 天降星陨 =================
// I1) 主线 12 关后桥头起雾（4 处），16 关前还没有星陨
await load('?vit_decay=999&dungeon_every=999&mist_cooldown=3&mist_quiz_sec=30&hazards=0', { pet_vitality: 50, stardust: 6, acorns: 40, chapters: { ch1: { flags: FLAGS_12, stars: {} } } });
let iz = await page.evaluate(() => { const d = window.__owDebug; return { mist: d.mist, on: d.hazards.on, cleared: d.world.mistCleared, dodges: d.world.meteorDodges, hits: d.world.meteorHits }; });
check('12 mainline done: 4 bridge mist guards active & un-cleared, meteors not yet (16+ needed)', iz.mist.length === 4 && iz.mist.every(m => m.active && !m.cleared) && iz.mist.map(m => m.id).join(',') === 'mist_west,mist_east,mist_north,mist_south' && iz.on === false && iz.cleared.length === 0 && iz.dodges === 0 && iz.hits === 0, JSON.stringify(iz.mist.map(m => `${m.id}:${m.active}`)));
// 走到西岛桥头 → 对话 → 解开雾题（艺术审美 · 限时 30 秒）→ 答对驱散
await page.evaluate(() => window.__owTeleport(-78.9, 10.5)); await wait(700);
const md1 = await until(() => page.evaluate(() => { const el = document.querySelector('.dialog'); return el ? { text: el.textContent.replace(/\s+/g, ' '), btn: el.querySelector('.btn.sage')?.textContent || '' } : null; }), 12000);
// 第一行介绍星雾与岛名（按钮「继续」），第二行才点明领域与限时（按钮「解开雾题」）
await page.click('.dialog .btn.sage'); await wait(450);
const md1b = await page.evaluate(() => { const el = document.querySelector('.dialog'); return el ? { text: el.textContent.replace(/\s+/g, ' '), btn: el.querySelector('.btn.sage')?.textContent || '' } : null; });
check('stepping off west bridge hits mist guard dialog (拦路星雾 · 星语花谷 · 艺术审美)', !!md1 && /拦路星雾/.test(md1.text) && /星语花谷/.test(md1.text) && /继续/.test(md1.btn) && !!md1b && /艺术审美/.test(md1b.text) && /30 秒/.test(md1b.text) && /解开雾题/.test(md1b.btn), md1 ? md1.text.slice(0, 40) + ' || ' + (md1b ? md1b.text.slice(-46) : 'no 2nd line') : 'no dialog');
await clickThroughDialog();
const mq = await until(() => page.evaluate(() => { const card = document.querySelector('#mist-card'); const d = window.__owDebug; if (!card || !d.mistQuiz) return null; return { q: card.querySelector('.mist-q')?.textContent || '', opts: [...card.querySelectorAll('.mist-opt')].map(b => b.textContent), timer: !!card.querySelector('.mist-timer-fill'), kicker: card.querySelector('.mist-kicker')?.textContent || '', a: d.mistQuiz.a, answer: d.mistQuiz.answer, domain: d.mistQuiz.domain, sec: d.mistQuiz.sec, optsDbg: d.mistQuiz.opts }; }), 6000);
check('mist question card opens: 艺术审美 timed question with 3 options & countdown bar (30s)', !!mq && mq.q.length > 0 && mq.opts.length === 3 && mq.opts[mq.a] === mq.answer && mq.timer && /拦路星雾 · 星语花谷/.test(mq.kicker) && /艺术审美/.test(mq.kicker) && mq.domain === 'art' && mq.sec === 30, mq ? `${mq.kicker} | ${mq.q}` : 'no card');
await page.click(`.mist-opt[data-i="${mq.a}"]`);
iz = await until(() => page.evaluate(() => { const d = window.__owDebug; if (d.world.mistCleared.includes('mist_west') !== true || d.world.vitality !== 58) return null; const m = d.mist.find(x => x.id === 'mist_west'); return { vit: d.world.vitality, dust: d.world.stardust, art: d.world.learned.art, feed: d.world.feedTotal, cleared: d.world.mistCleared, m, q: d.mistQuiz, card: !!document.querySelector('#mist-card'), dlg: !!document.querySelector('.dialog'), toast: document.querySelector('.toast')?.textContent || '' }; }), 8000) || { m: {}, vit: 0, toast: '' };
check('correct mist answer dispels 西岛星雾: art learned 1, 星尘结晶 6→7, vitality 50→58, feed_total 8, overlays closed', iz.m.cleared === true && iz.m.active === false && iz.cleared.includes('mist_west') && iz.art === 1 && iz.dust === 7 && iz.vit === 58 && iz.feed === 8 && iz.q === null && !iz.card && !iz.dlg && /雾散开了/.test(iz.toast), JSON.stringify({ vit: iz.vit, dust: iz.dust, art: iz.art, feed: iz.feed, toast: iz.toast.slice(0, 24) }));

// I2) 东岛星雾：答错 → 活力 −3、被推回、冷却中不能溜过；冷却结束再来答对 → 驱散
await page.evaluate(() => window.__owTeleport(77.3, 12.9)); await wait(700);
const md2 = await until(() => page.evaluate(() => { const el = document.querySelector('.dialog'); return el ? { text: el.textContent.replace(/\s+/g, ' '), btn: el.querySelector('.btn.sage')?.textContent || '' } : null; }), 12000);
await page.click('.dialog .btn.sage'); await wait(450);
const md2b = await page.evaluate(() => { const el = document.querySelector('.dialog'); return el ? { text: el.textContent.replace(/\s+/g, ' '), btn: el.querySelector('.btn.sage')?.textContent || '' } : null; });
check('east bridge mist guard dialog appears (奇械矿山 · 数学)', !!md2 && /拦路星雾/.test(md2.text) && /奇械矿山/.test(md2.text) && /继续/.test(md2.btn) && !!md2b && /数学/.test(md2b.text) && /解开雾题/.test(md2b.btn), md2 ? md2.text.slice(0, 40) + ' || ' + (md2b ? md2b.text.slice(-46) : 'no 2nd line') : 'no dialog');
await clickThroughDialog();
const mq2 = await until(() => page.evaluate(() => { const d = window.__owDebug; return d.mistQuiz ? { a: d.mistQuiz.a, n: d.mistQuiz.opts.length, domain: d.mistQuiz.domain } : null; }), 6000);
const wrongIdx = (mq2.a + 1) % mq2.n;
await page.click(`.mist-opt[data-i="${wrongIdx}"]`);
// 帧可能较慢：轮询等状态真正落地（活力 55、雾题关闭、主角被推到 2.35m 外）
iz = await until(() => page.evaluate(() => { const d = window.__owDebug; const m = d.mist.find(x => x.id === 'mist_east'); const dist = Math.hypot(d.x - m.x, d.z - m.z); if (d.world.vitality !== 55 || d.mistQuiz || document.querySelector('#mist-card') || document.querySelector('.dialog') || dist <= 2.35) return null; return { vit: d.world.vitality, art: d.world.learned.art, math: d.world.learned.math, dust: d.world.stardust, m, q: d.mistQuiz, card: false, dlg: false, dist: +dist.toFixed(2), x: +d.x.toFixed(2), z: +d.z.toFixed(2), toast: document.querySelector('.toast')?.textContent || '' }; }), 9000) || { m: {}, vit: 0, toast: '', dist: 0 };
check('wrong mist answer: vitality −3 (58→55), no reward, hero pushed out (>2.35m), cooldown starts', iz.vit === 55 && iz.art === 1 && iz.math === 0 && iz.dust === 7 && iz.m.active === true && iz.m.cleared === false && iz.m.cool > 0 && iz.q === null && !iz.card && !iz.dlg && iz.dist > 2.35 && /推了回来/.test(iz.toast), JSON.stringify({ vit: iz.vit, dist: iz.dist, cool: iz.m.cool, toast: (iz.toast || '').slice(0, 20) }));
// 冷却中想硬闯：会被雾团挡在 1.95m 圈外（不弹题、不扣活力）
await page.evaluate(() => window.__owTeleport(77.4, 12.95));
iz = await until(() => page.evaluate(() => { const d = window.__owDebug; const m = d.mist.find(x => x.id === 'mist_east'); const dist = +Math.hypot(d.x - m.x, d.z - m.z).toFixed(2); if (dist < 1.9 || dist > 2.3 || d.world.vitality !== 55) return null; return { dist, dlg: !!document.querySelector('.dialog'), card: !!document.querySelector('#mist-card'), q: d.mistQuiz, vit: d.world.vitality }; }), 5000) || { dist: -1, dlg: true, card: true, q: {}, vit: 0 };
check('during cooldown mist keeps hero outside 1.95m without prompting again', iz.dist >= 1.9 && iz.dist <= 2.3 && !iz.dlg && !iz.card && iz.q === null && iz.vit === 55, JSON.stringify(iz));
// 等冷却结束（mist_cooldown=3）再答对
await wait(2900);
await page.evaluate(() => window.__owTeleport(77.3, 12.9)); await wait(700);
const md3 = await until(() => page.evaluate(() => !!document.querySelector('.dialog')), 9000);
check('after cooldown the mist guard challenges again', md3 === true);
if (md3) {
  await clickThroughDialog();
  const mq3 = await until(() => page.evaluate(() => { const d = window.__owDebug; return d.mistQuiz ? { a: d.mistQuiz.a, domain: d.mistQuiz.domain } : null; }), 6000);
  check('retry mist question is from 数学 domain', !!mq3 && mq3.domain === 'math', JSON.stringify(mq3));
  await page.click(`.mist-opt[data-i="${mq3.a}"]`);
  iz = await until(() => page.evaluate(() => { const d = window.__owDebug; if (!d.world.mistCleared.includes('mist_east') || d.world.vitality !== 63) return null; const m = d.mist.find(x => x.id === 'mist_east'); return { vit: d.world.vitality, math: d.world.learned.math, dust: d.world.stardust, feed: d.world.feedTotal, cleared: d.world.mistCleared, m, toast: document.querySelector('.toast')?.textContent || '' }; }), 8000) || { m: {}, vit: 0, toast: '', cleared: [] };
  check('second try correct: east mist dispelled, math learned 1, vitality 55→63, dust 8, feed_total 16', iz.m.cleared === true && iz.m.active === false && iz.cleared.includes('mist_east') && iz.math === 1 && iz.dust === 8 && iz.vit === 63 && iz.feed === 16 && /雾散开了/.test(iz.toast), JSON.stringify({ vit: iz.vit, math: iz.math, dust: iz.dust, feed: iz.feed }));
}

// I3) 雾题超时：同样算失败（活力 −3、不驱散、推回）
await load('?vit_decay=999&dungeon_every=999&mist_cooldown=1&mist_quiz_sec=2&hazards=0', { pet_vitality: 50, chapters: { ch1: { flags: FLAGS_12, stars: {} } } });
await page.evaluate(() => window.__owTeleport(9.4, -78.2)); await wait(700);
const mdTo = await until(() => page.evaluate(() => !!document.querySelector('.dialog')), 12000);
if (mdTo) await clickThroughDialog();
const toRes = (mdTo && await until(() => page.evaluate(() => { const d = window.__owDebug; const m = d.mist.find(x => x.id === 'mist_north'); const dist = Math.hypot(d.x - m.x, d.z - m.z); if (d.world.vitality !== 47 || d.mistQuiz || document.querySelector('#mist-card') || dist <= 2.35) return null; return { vit: d.world.vitality, cleared: d.world.mistCleared, m, q: d.mistQuiz, card: false, toast: document.querySelector('.toast')?.textContent || '', dist: +dist.toFixed(2) }; }), 10000)) || { m: {}, vit: 0, cleared: [], q: {}, card: true, toast: '', dist: 0 };
check('mist question timeout fails like a wrong answer: vitality −3 (50→47), not dispelled, pushed away', mdTo === true && toRes.vit === 47 && toRes.cleared.length === 0 && toRes.m.cleared === false && toRes.m.active === true && toRes.q === null && !toRes.card && toRes.dist > 2.35 && /时间到/.test(toRes.toast), JSON.stringify({ ok: mdTo, vit: toRes.vit, dist: toRes.dist, toast: toRes.toast.slice(0, 18) }));

// I4) 主线 16 关后：天降星陨（命中 → 扣 4 活力 + 击退；躲开 → 掉星陨核，拾取 +1 星尘结晶 +4 活力）
await load('?vit_decay=999&dungeon_every=999&meteor_every=999&mist=0', { pet_vitality: 70, stardust: 2, chapters: { ch1: { flags: FLAGS_16, stars: {} } } });
iz = await page.evaluate(() => { const d = window.__owDebug; return { on: d.hazards.on, mist: d.mist.map(m => m.active), x: +d.x.toFixed(2), z: +d.z.toFixed(2), meteor: d.hazards.meteor.length }; });
check('16 mainline done: meteor hazards active, mist disabled by ?mist=0 (no active guards)', iz.on === true && iz.mist.every(v => v === false) && iz.meteor === 0, JSON.stringify(iz));
// 命中：落点在主角脚下（预警 0.5s + 下落 0.2s）
await page.evaluate(([x, z]) => window.__owDropMeteor(x, z, { warn: 1.6, fall: 0.3 }), [iz.x, iz.z]);
const dropWarn = await until(() => page.evaluate(() => { const d = window.__owDebug; if (d.hazards.meteor.length !== 1 || d.hazards.meteor[0].phase !== 'warn') return null; return { n: d.hazards.meteor.length, phase: d.hazards.meteor[0].phase, left: d.hazards.meteor[0].left }; }), 4000);
check('dropped meteor shows telegraphed warning ring first (phase warn)', !!dropWarn && dropWarn.n === 1 && dropWarn.phase === 'warn' && dropWarn.left > 0, JSON.stringify(dropWarn));
let hitRes = (await until(() => page.evaluate(([x, z]) => { const d = window.__owDebug; if (d.hazards.hits !== 1 || d.hazards.meteor.length !== 0) return null; return { vit: d.world.vitality, hits: d.hazards.hits, worldHits: d.world.meteorHits, dodged: d.hazards.dodged, meteor: d.hazards.meteor.length, cores: d.hazards.cores.length, dist: +Math.hypot(d.x - x, d.z - z).toFixed(2), toast: document.querySelector('.toast')?.textContent || '', x: +d.x.toFixed(2), z: +d.z.toFixed(2) }; }, [iz.x, iz.z]), 12000)) || { vit: 0, hits: 0, x: 0, z: 0, toast: '' };
check('meteor direct hit: vitality −4 (70→66), hit counted, knockback pushes hero off impact point, no core', hitRes.vit === 66 && hitRes.hits === 1 && hitRes.worldHits === 1 && hitRes.dodged === 0 && hitRes.meteor === 0 && hitRes.cores === 0 && hitRes.dist > 1.8 && /星陨/.test(hitRes.toast), JSON.stringify({ vit: hitRes.vit, hits: hitRes.hits, dist: hitRes.dist, toast: hitRes.toast.slice(0, 20) }));
// 躲开：落点在 4m 外（主角站着不动）→ 躲开 + 星陨核 → 走过去捡起
const hx = hitRes.x, hz = hitRes.z;
await page.evaluate(([x, z]) => window.__owDropMeteor(x, z, { warn: 0.4, fall: 0.2 }), [hx + 4, hz]);
let dodge = (await until(() => page.evaluate(() => { const d = window.__owDebug; if (d.hazards.dodged !== 1 || d.hazards.meteor.length !== 0 || d.hazards.cores.length !== 1) return null; return { dodged: d.hazards.dodged, worldDodged: d.world.meteorDodges, hits: d.hazards.hits, cores: d.hazards.cores, vit: d.world.vitality, meteor: d.hazards.meteor.length, toast: document.querySelector('.toast')?.textContent || '' }; }), 12000)) || { cores: [], dodged: 0, vit: 0, toast: '' };
check('meteor missed: dodge counted, star core spawns at impact, vitality unchanged (66)', dodge.dodged === 1 && dodge.worldDodged === 1 && dodge.hits === 1 && dodge.cores.length === 1 && dodge.vit === 66 && dodge.meteor === 0 && /星陨核/.test(dodge.toast), JSON.stringify(dodge));
if (dodge.cores.length === 1) {
  const core = dodge.cores[0];
  await page.evaluate(([x, z]) => window.__owTeleport(x + 0.4, z), [core.x, core.z]);
  const picked = (await until(() => page.evaluate(() => { const d = window.__owDebug; if (d.hazards.cores.length !== 0 || d.world.stardust !== 3) return null; return { cores: d.hazards.cores.length, dust: d.world.stardust, vit: d.world.vitality, feed: d.world.feedTotal, toast: document.querySelector('.toast')?.textContent || '' }; }), 9000)) || { cores: 1, dust: 0, vit: 0, feed: 0, toast: '' };
  check('collecting star core: stardust +1 (2→3), vitality +4 (66→70), feed_total 4, core removed', picked.cores === 0 && picked.dust === 3 && picked.vit === 70 && picked.feed === 4 && /星陨核/.test(picked.toast), JSON.stringify(picked));
}
const saveI = await readSave();
check('v7 save persists exploration challenge progress (mist_cleared, meteor_dodges/hits + current_chapter)', !!saveI && saveI.save_version === 7 && saveI.current_chapter === 'ch1' && Array.isArray(saveI.mist_cleared) && Array.isArray(saveI.trials_cleared) && saveI.meteor_dodges === 1 && saveI.meteor_hits === 1, saveI ? `v=${saveI.save_version} mist=${JSON.stringify(saveI.mist_cleared)} dodges=${saveI.meteor_dodges} hits=${saveI.meteor_hits}` : 'no save');

// ================= B2. 宠物模型（浏览器内构建，带 canvas 贴图） =================
const pets = await page.evaluate(async () => {
  const m = await import('/src/toon.js');
  const T = await import('/src/data.js');
  const THREE = window.__THREE;
  const out = [];
  for (const id of Object.keys(T.SPIRIT_CATALOG)) {
    try {
      const s = m.buildSpirit(id);
      const box = new THREE.Box3().setFromObject(s.root);
      const sz = box.getSize(new THREE.Vector3());
      let animOk = true;
      try { s.play('eat'); s.update(0.016, 1); s.cheer(1); s.setMood('sad'); s.play('normal'); s.update(0.016, 2); } catch (e) { animOk = false; }
      out.push({ id, ok: true, animOk, api: ['update', 'eat', 'cheer', 'setMood', 'play'].every(f => typeof s[f] === 'function'), dims: [+sz.x.toFixed(2), +sz.y.toFixed(2), +sz.z.toFixed(2)], kids: s.root.children.length, mood: s.state && s.state.mood });
    } catch (e) { out.push({ id, ok: false, err: String(e) }); }
  }
  return out;
});
check('all 5 spirit pets build in browser with eat/cheer/setMood/play API and animate', pets.length === Object.keys(SPIRIT_CATALOG).length && pets.every(p => p.ok && p.api && p.animOk && p.kids >= 1 && p.dims[1] > 0.2 && p.dims[1] < 4.5 && p.dims[0] < 4.5), pets.map(p => `${p.id}:${p.ok ? `${p.dims.join('×')}${p.animOk ? '' : '!anim'}` : p.err}`).join(' '));

check('no page errors', errors.length === 0, errors.slice(0, 3).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
