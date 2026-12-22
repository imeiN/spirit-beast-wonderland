// 主世界散落知识点回归 v3（大世界 · 稀疏安静版）：
// 1) 五岛四区（河面/草地/树上/云朵）随机、稀疏（全图仅 12 条）、尺寸收敛、三学科覆盖；
// 2) 真实点击开「知识小问答」：题干 + 三个打乱顺序的选项，未答对前不泄露讲解；
// 3) 答错：标灰该项 + 给方向提示（去答案化），不扣奖励、不进入冷却，可继续作答；
// 4) 答对：得 1 个星尘结晶（HUD + 存档），原地进入冷却（隐藏、不可再点）；冷却到点后
//    按 respawnChance 概率换一条新知识重新出现（测试用 ?know_respawn=5&know_chance=1 加速并必定长回）；
// 5) 「换一题」只换题不扣奖励；未答对直接关闭保持原题；卡片非模态；
// 6) 默认节奏是「10 分钟 + 50% 概率」；没长回来的点安静休息到下次再来（?know_chance=0 验证）；0 报错。
import puppeteer from 'puppeteer-core';

const RESPAWN_SEC = 5;
const browser = await puppeteer.launch({
  executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: 'new',
  args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=1280,800', '--autoplay-policy=no-user-gesture-required'],
});
const page = await browser.newPage(); await page.setViewport({ width: 1280, height: 800 });
const errors = []; page.on('pageerror', e => errors.push(e.message));
page.on('console', m => { if (m.type() === 'error' && !/favicon/.test(m.text())) errors.push(m.text()); });
const wait = ms => new Promise(r => setTimeout(r, ms));
let pass = 0, fail = 0;
const check = (name, ok, detail = '') => { console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${detail ? ' · ' + detail : ''}`); ok ? pass++ : fail++; };
const dbg = () => page.evaluate(() => {
  const d = window.__owDebug;
  const el = document.querySelector('.know-card');
  return d ? {
    ...d,
    domCard: el ? {
      subject: el.dataset.subject,
      state: el.dataset.state,
      tag: el.querySelector('.kc-tag')?.textContent || '',
      title: el.querySelector('.kc-title')?.textContent || '',
      q: el.querySelector('.kc-q')?.textContent || '',
      opts: [...el.querySelectorAll('.kc-opt')].map(b => ({ text: b.textContent, disabled: b.disabled, cls: b.className })),
      hintShown: !el.querySelector('.kc-hint').hidden,
      hint: el.querySelector('.kc-hint').textContent,
      resShown: !el.querySelector('.kc-res').hidden,
      resLine: el.querySelector('.kc-res-line').textContent,
      textShown: !el.querySelector('.kc-res').hidden ? el.querySelector('.kc-text').textContent : '',
      okShown: !el.querySelector('.kc-ok').hidden,
      nextShown: !el.querySelector('.kc-next').hidden,
    } : null,
    shardHud: document.querySelector('.shard-num')?.textContent ?? null,
    acornHud: document.querySelector('.acorn-num')?.textContent ?? null,
  } : null;
});
async function until(pred, ms = 6000, step = 90) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) { const d = await dbg(); if (d && pred(d)) return d; await wait(step); }
  return null;
}
const SUBJ_LABEL = { math: '数学', chinese: '语文', english: '英语', science: '自然科学', safety: '生活安全', art: '艺术审美', heart: '情绪品格' };

await page.goto(`http://127.0.0.1:5173/?know_respawn=${RESPAWN_SEC}&know_chance=1`, { waitUntil: 'load', timeout: 60000 });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(500);
await page.evaluate(() => document.getElementById('btn-start').click()); await wait(1100);
await page.evaluate(() => window.__nav('overworld')); await wait(1600);

const d0 = await dbg();
const k0 = d0 && d0.knowledge;
check('overworld exposes scattered knowledge', !!k0 && k0.total === 25, k0 ? `total=${k0.total}` : 'missing');
check('respawn timeout & chance honour query overrides', k0 && k0.respawnMs === RESPAWN_SEC * 1000 && k0.respawnChance === 1, k0 ? `respawnMs=${k0.respawnMs} chance=${k0.respawnChance}` : '');
check('starts with 0 stardust in state & HUD', d0 && d0.world.stardust === 0 && d0.shardHud === '0', d0 ? `stardust=${d0.world.stardust} hud=${d0.shardHud}` : '');

// ---- 1. 四区都有、数量稀疏、三学科覆盖 ----
check('all four zones populated (river 2 / grass 12 / tree 6 / sky 5)', k0.zones.river === 2 && k0.zones.grass === 12 && k0.zones.tree === 6 && k0.zones.sky === 5, JSON.stringify(k0.zones));
check('all five islands carry knowledge (main 10 / west 4 / east 4 / north 4 / south 3)', k0.islands.main === 10 && k0.islands.west === 4 && k0.islands.east === 4 && k0.islands.north === 4 && k0.islands.south === 3, JSON.stringify(k0.islands));
check('denser grade-1 spots: 25 spots across the 5-island world, min gap >= 2.6, pool 193', k0.total === 25 && k0.minGap >= 2.6 && k0.pool === 193, `total=${k0.total} minGap=${k0.minGap} pool=${k0.pool}`);
check('seven domains in bank (all-chapter bank: math 80 / chinese 72 / english 66 / science 44 / safety 30 / art 29 / heart 32; ch1 pool 193)', k0.bank && k0.bank.math === 80 && k0.bank.chinese === 72 && k0.bank.english === 66 && k0.bank.science === 44 && k0.bank.safety === 30 && k0.bank.art === 29 && k0.bank.heart === 32, JSON.stringify(k0.bank));
check('spots carry only known domain subjects', k0.items.every(i => k0.bank[i.subject] > 0), JSON.stringify(k0.subjects));
check('each spot has its own short tag', k0.items.every(i => i.tag && i.tag.length <= 18 && i.id), k0.items.map(i => i.tag).join(' / '));

// ---- 2. 标签尺寸合适（草地/树上/河面 <= 0.45，云朵 <= 0.8 世界单位高；宽度随标签字数线性，与排版公式一致）----
const nearH = k0.items.filter(i => i.zone !== 'sky').map(i => i.labelH);
const skyH = k0.items.filter(i => i.zone === 'sky').map(i => i.labelH);
const nearW = k0.items.filter(i => i.zone !== 'sky').map(i => i.labelW);
const skyW = k0.items.filter(i => i.zone === 'sky').map(i => i.labelW);
// 标签宽度 = (文字宽度 + 22) / 58 * 标签高度（textSprite 公式）；按每个点自己的 tag 复核，只约束「高度档位」与「宽度上限」
const labelFit = await page.evaluate((items) => {
  const c = document.createElement('canvas').getContext('2d');
  c.font = '900 36px "PingFang SC", "Microsoft YaHei", -apple-system, sans-serif';
  return items.map(i => {
    const tw = Math.ceil(c.measureText(i.tag).width), expW = +((tw + 22) / 58 * i.labelH).toFixed(2);
    return { key: i.key, zone: i.zone, tag: i.tag, tagLen: i.tag.length, expW, labelW: i.labelW, h: i.labelH, diff: +Math.abs(expW - i.labelW).toFixed(2) };
  });
}, k0.items);
const fitMax = labelFit.reduce((m, i) => Math.max(m, i.diff), 0);
const maxNear = labelFit.filter(i => i.zone !== 'sky').sort((a, b) => b.labelW - a.labelW)[0];
const maxSky = labelFit.filter(i => i.zone === 'sky').sort((a, b) => b.labelW - a.labelW)[0];
// ch1 最长 tag 14 字符（含空格/数字，canvas 实测 ~ 0.36 档 ≤ 3.0、0.64 档 ≤ 5.2）
check('label sizes are modest & quieter than before (heights quiet, width follows tag text at chosen scale)',
  Math.max(...nearH) <= 0.40 && Math.min(...nearH) >= 0.30 && skyH.every(h => h <= 0.72) && Math.max(...nearW) <= 3.0 && Math.max(...skyW) <= 5.2 && fitMax <= 0.06,
  `nearH=${[...new Set(nearH)]} skyH=${[...new Set(skyH)]} maxNear=${maxNear ? maxNear.tag + ' ' + maxNear.labelW : '-'} maxSky=${maxSky ? maxSky.tag + ' ' + maxSky.labelW : '-'} fitMax=${fitMax}`);
const worldSpan = (() => {
  const xs = k0.items.map(i => i.x), zs = k0.items.map(i => i.z);
  return { r: Math.max(...xs.map((x, n) => Math.hypot(x, zs[n]))), minX: Math.min(...xs), maxX: Math.max(...xs) };
})();
check('items are scattered across the whole big archipelago (west<-40 to east>50)', k0.items.filter(i => i.zone === 'tree').length >= 3 && worldSpan.r > 50 && worldSpan.minX < -40 && worldSpan.maxX > 50, `spanR=${worldSpan.r.toFixed(1)} x=[${worldSpan.minX.toFixed(1)}, ${worldSpan.maxX.toFixed(1)}]`);

// ---- 3. 随机性：重新进入主世界后位置与知识内容都会变化 ----
const snapA = Object.fromEntries(k0.items.map(i => [i.key, { id: i.id, x: i.x, z: i.z }]));
await page.evaluate(() => window.__nav('home')); await wait(700);
await page.evaluate(() => window.__nav('overworld')); await wait(1600);
const k1 = (await dbg()).knowledge;
const snapB = Object.fromEntries(k1.items.map(i => [i.key, { id: i.id, x: i.x, z: i.z }]));
const sameKeys = Object.keys(snapA).filter(key => snapB[key]);
const moved = sameKeys.filter(key => Math.hypot(snapA[key].x - snapB[key].x, snapA[key].z - snapB[key].z) > 0.5).length;
const reid = sameKeys.filter(key => snapA[key].id !== snapB[key].id).length;
check('re-enter: spawn positions re-randomized', sameKeys.length >= 8 && moved >= Math.ceil(sameKeys.length * 0.6), `moved=${moved}/${sameKeys.length}`);
check('re-enter: knowledge content re-randomized', reid >= Math.ceil(sameKeys.length * 0.6), `changed=${reid}/${sameKeys.length}`);

// ---- 4. 真实鼠标点击各区域物件，打开知识小问答并完成作答 ----
async function clickKey(key) {
  return page.evaluate((key) => {
    const p = (window.__owTargets || {})[key];
    if (!p) return null;
    const el = document.elementFromPoint(p.x, p.y);
    return {
      x: p.x, y: p.y,
      onCanvas: !!el && el.id === 'app',
      pick: typeof window.__owPick === 'function' ? window.__owPick(p.x, p.y) : null,
    };
  }, key);
}

async function clickZoneItem(zone) {
  await wait(350);
  const items = await page.evaluate(z => {
    const d = window.__owDebug;
    if (!d) return [];
    return d.knowledge.items.filter(i => i.zone === z && !i.cooling)
      .map(i => ({ key: i.key, id: i.id, island: i.island, subject: i.subject, tag: i.tag, x: i.x, z: i.z }))
      .sort((a, b) => ((a.island === 'main') ? 0 : 1) - ((b.island === 'main') ? 0 : 1));
  }, zone);
  const tryOne = async (it) => {
    const t = await clickKey(it.key);
    if (!t || !t.onCanvas || t.pick !== it.key) return null;
    if (t.x < 10 || t.x > 1270 || t.y < 10 || t.y > 790) return null;
    await page.mouse.click(t.x, t.y);
    const hit = await until(dd => dd.knowledge.cardOpen && dd.knowledge.card && dd.knowledge.card.id === it.id, 1600);
    if (hit) return { item: it, d: hit };
    // 没点中（镜头/云飘导致）：若开了别的卡就关掉，继续下一个候选
    const cur = await dbg();
    if (cur && cur.knowledge.cardOpen) { await page.click('.know-card .kc-x').catch(() => {}); await wait(120); }
    return null;
  };
  for (let round = 0; round < 3; round++) {
    for (const it of items) {
      const r = await tryOne(it);
      if (r) return r;
    }
    // 点位在镜头外或被挡住：把主角挪到点位旁边，镜头跟过去再试
    const focus = items.find(i => i.island === 'main') || items[0];
    if (!focus) return null;
    await page.evaluate(([x, z]) => window.__owTeleport && window.__owTeleport(x, z + 2.2), [focus.x, focus.z]);
    await wait(800);
  }
  return null;
}

let expectedShard = 0;
let totalRewards = 0;
for (const zone of ['grass', 'river', 'tree', 'sky']) {
  const res = await clickZoneItem(zone);
  check(`click ${zone}: opens quiz card`, !!res, res ? `key=${res.item.key} tag=${res.item.tag}` : 'no clickable candidate succeeded');
  if (!res) continue;
  const { item } = res;
  const d = res.d, card = d.knowledge.card, dom = d.domCard;
  check(`click ${zone}: quiz matches spot & subject`, !!card && card.id === item.id && card.subject === item.subject && card.tag === item.tag && String(card.id).startsWith(card.subject + '_') && !!card.q && card.opts.length === 3 && card.answer >= 0 && card.answer < 3, card ? `${card.subject}: ${card.q}` : 'no card');
  check(`click ${zone}: ask state hides explanation & reward`, !!dom && dom.state === 'ask' && dom.subject === card.subject && dom.tag === SUBJ_LABEL[card.subject] && dom.title === '知识小问答' && dom.q === card.q && dom.opts.length === 3 && dom.opts.every(o => !o.disabled && !/ok|bad/.test(o.cls)) && !dom.resShown && !dom.textShown && dom.nextShown && !dom.okShown && !dom.hintShown, dom ? `${dom.tag} / ${dom.q} / ${dom.opts.map(o => o.text).join(' | ')}` : 'no .know-card');
  const domOptsSorted = dom.opts.map(o => o.text).slice().sort().join('|');
  check(`click ${zone}: DOM choices match shuffled debug options`, domOptsSorted === card.opts.slice().sort().join('|'), domOptsSorted);

  // 先点一个错误选项：只给方向提示，不奖励、不冷却
  const wrongIdx = (card.answer + 1) % 3;
  let btns = await page.$$('.know-card .kc-opt');
  await btns[wrongIdx].click();
  const wrong = await until(dd => dd.knowledge.cardOpen && dd.domCard && dd.domCard.hintShown && dd.domCard.opts[wrongIdx].disabled, 2500);
  check(`click ${zone}: wrong option gives hint only`, !!wrong && wrong.domCard.state === 'ask' && wrong.domCard.hint === `💡 ${card.hint}` && wrong.domCard.opts[wrongIdx].cls.includes('bad') && !wrong.domCard.resShown && wrong.world.stardust === expectedShard && wrong.knowledge.rewards === totalRewards, wrong ? wrong.domCard.hint : 'no hint state');
  const wrongSpot = wrong && wrong.knowledge.items.find(i => i.key === item.key);
  check(`click ${zone}: wrong answer keeps spot active (no cooldown)`, !!wrongSpot && !wrongSpot.cooling && wrongSpot.id === item.id, wrongSpot ? `cooling=${wrongSpot.cooling}` : '');

  // 再点正确选项：得星尘结晶 + 进入冷却
  btns = await page.$$('.know-card .kc-opt');
  await btns[card.answer].click();
  const done = await until(dd => dd.knowledge.cardOpen && dd.knowledge.cardState === 'done', 3000);
  totalRewards++; expectedShard++;
  check(`click ${zone}: correct answer reveals explanation`, !!done && done.domCard.state === 'done' && done.domCard.title === card.title && done.domCard.textShown === card.text && done.domCard.opts[card.answer].cls.includes('ok') && done.domCard.opts.every(o => o.disabled) && done.domCard.resShown && done.domCard.resLine.includes('星尘结晶') && done.domCard.okShown && !done.domCard.nextShown && !done.domCard.hintShown, done ? `title=${done.domCard.title}` : 'timeout');
  check(`click ${zone}: +1 stardust in state & HUD`, !!done && done.world.stardust === expectedShard && done.shardHud === String(expectedShard) && done.knowledge.rewards === totalRewards, done ? `stardust=${done.world.stardust} hud=${done.shardHud} rewards=${done.knowledge.rewards}` : '');
  const coolItem = done && done.knowledge.items.find(i => i.key === item.key);
  check(`click ${zone}: answered spot enters cooldown`, !!coolItem && coolItem.cooling && coolItem.answered && coolItem.respawnIn > 0 && coolItem.respawnIn <= RESPAWN_SEC + 0.5, coolItem ? `respawnIn=${coolItem.respawnIn}` : '');
  // 冷却中的位置从可点目标里消失（射线不再命中，也不会挡住点击地面）
  let gone = false;
  for (let i = 0; i < 25 && !gone; i++) {
    gone = await page.evaluate(k => !(k in (window.__owTargets || {})), item.key);
    if (!gone) await wait(100);
  }
  check(`click ${zone}: cooling spot hidden from click targets`, gone);

  await page.click('.know-card .kc-ok');
  const closed = await until(dd => dd.knowledge.cardOpen === false, 2500);
  check(`click ${zone}: card closes after reward`, !!closed && !(await page.$('.know-card')), closed ? '' : 'stuck');

  // 等冷却到点：原地换一条新知识重新出现
  const rsp = await until(dd => { const x = dd.knowledge.items.find(i => i.key === item.key); return x && !x.cooling; }, RESPAWN_SEC * 1000 + 5000, 150);
  const rItem = rsp && rsp.knowledge.items.find(i => i.key === item.key);
  check(`click ${zone}: spot refreshes with a new fact after cooldown`, !!rItem && rItem.id !== item.id && rItem.cooling === false && rItem.answered === false && rsp.knowledge.respawns >= totalRewards, rItem ? `${item.id} → ${rItem.id} (respawns=${rsp.knowledge.respawns})` : 'no respawn');
  let back = null;
  for (let i = 0; i < 20 && !back; i++) {
    back = await page.evaluate(k => (window.__owTargets || {})[k] || null, item.key);
    if (!back) await wait(100);
  }
  check(`click ${zone}: refreshed spot is clickable again`, !!back, back ? `(${back.x.toFixed(0)},${back.y.toFixed(0)})` : 'missing target');
}

// ---- 5. 「换一题」只换题；未答对关闭保持原题 ----
const again = await clickZoneItem('grass');
check('re-open a grass spot for reroll test', !!again, again ? `key=${again.item.key} id=${again.d.knowledge.card.id}` : 'failed to open');
if (again) {
  const before = again.d.knowledge.card;
  const beforeStats = again.d.knowledge;
  check('card is non-modal (no dim layer while open)', (await page.$('.know-card')) !== null && (await page.$('.dim')) === null);
  await page.click('.know-card .kc-next');
  const nd = await until(dd => dd.knowledge.cardOpen && dd.knowledge.card && dd.knowledge.card.id !== before.id && dd.domCard && dd.domCard.q === dd.knowledge.card.q, 3000);
  check('next button: swaps to a different question in ask state', !!nd && nd.knowledge.cardState === 'ask' && nd.domCard.state === 'ask' && nd.domCard.title === '知识小问答' && !nd.domCard.resShown && nd.knowledge.rerolls === beforeStats.rerolls + 1 && nd.world.stardust === expectedShard && nd.knowledge.rewards === totalRewards, nd ? `${before.id} → ${nd.knowledge.card.id}` : 'timeout');
  const nextCard = nd && nd.knowledge.card;
  if (nextCard) {
    await page.click('.know-card .kc-x');
    const closed = await until(dd => dd.knowledge.cardOpen === false, 2500);
    const kept = closed && closed.knowledge.items.find(i => i.key === again.item.key);
    check('close unanswered: no reward, no cooldown, question kept', !!closed && closed.world.stardust === expectedShard && closed.knowledge.rewards === totalRewards && !!kept && !kept.cooling && kept.id === nextCard.id, kept ? `id=${kept.id}` : 'missing');
    const t = await clickKey(again.item.key);
    if (t && t.onCanvas && t.pick === again.item.key) {
      await page.mouse.click(t.x, t.y);
      const re = await until(dd => dd.knowledge.cardOpen && dd.knowledge.card && dd.knowledge.card.id === nextCard.id, 2200);
      check('reopen unanswered spot: same question, no extra reroll', !!re && re.knowledge.rerolls === beforeStats.rerolls + 1 && re.domCard.q === nextCard.q, re ? `id=${re.knowledge.card.id}` : 'reopen mismatch');
      if (re) { await page.click('.know-card .kc-x'); await until(dd => dd.knowledge.cardOpen === false, 2000); }
    } else {
      check('reopen unanswered spot: same question, no extra reroll', false, 'spot not clickable after close');
    }
  }
}

// ---- 6. 星尘结晶写入存档，重载后保留 ----
const save = await page.evaluate(() => { try { return JSON.parse(localStorage.getItem('spirit_beast_save_v1')); } catch (e) { return null; } });
check('stardust persisted in save', !!save && save.stardust === expectedShard, save ? `stardust=${save.stardust}` : 'no save');
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(2500);
const rl = await dbg();
check('reload restores stardust & HUD', !!rl && rl.world.stardust === expectedShard && rl.shardHud === String(expectedShard), rl ? `stardust=${rl.world.stardust} hud=${rl.shardHud}` : 'missing');

// ---- 7. 默认节奏（10 分钟 + 50% 概率）与「安静休息」----
await page.goto('http://127.0.0.1:5173/', { waitUntil: 'load', timeout: 60000 }); await wait(2400);
const def = await dbg();
check('default rhythm is calm: 10 min respawn & 50% chance (no query override)', !!def && def.knowledge.respawnMs === 600000 && def.knowledge.respawnChance === 0.5, def ? JSON.stringify({ ms: def.knowledge.respawnMs, p: def.knowledge.respawnChance }) : 'missing');

// chance=0：答对后冷却结束也不长回来，点位安静休息（不占点击热区）
await page.goto('http://127.0.0.1:5173/?know_respawn=1&know_chance=0', { waitUntil: 'load', timeout: 60000 }); await wait(2200);
const rest0 = await dbg();
check('chance override 0 applied', !!rest0 && rest0.knowledge.respawnChance === 0 && rest0.knowledge.resting === 0, rest0 ? `chance=${rest0.knowledge.respawnChance} resting=${rest0.knowledge.resting}` : 'missing');
const restPick = await clickZoneItem('grass');
let restOk = false, restDetail = 'no candidate';
if (restPick) {
  const { item } = restPick;
  const cd = (await dbg()).knowledge.card;
  const btns = await page.$$('.know-card .kc-opt');
  await btns[cd.answer].click();
  const doneR = await until(dd => dd.knowledge.cardOpen && dd.knowledge.cardState === 'done', 3000);
  if (doneR) {
    await page.click('.know-card .kc-ok');
    await until(dd => dd.knowledge.cardOpen === false, 2500);
    const slept = await until(dd => { const x = dd.knowledge.items.find(i => i.key === item.key); return x && x.resting === true && x.cooling === false; }, 6000, 150);
    const after = slept && slept.knowledge.items.find(i => i.key === item.key);
    const visibleAgain = slept ? !!((await page.evaluate(() => window.__owTargets || {}))[item.key]) : false;
    restOk = !!slept && after.resting === true && after.cooling === false && after.answered === true && !visibleAgain && slept.knowledge.respawns === 0 && slept.knowledge.resting >= 1;
    restDetail = after ? `resting=${after.resting} cooling=${after.cooling} visible=${visibleAgain} respawns=${slept.knowledge.respawns} restingCount=${slept.knowledge.resting}` : 'timeout';
  }
}
check('after cooldown with chance=0 the spot quietly rests (stays hidden, no respawn)', restOk, restDetail);

check('no page errors', errors.length === 0, errors.slice(0, 3).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
