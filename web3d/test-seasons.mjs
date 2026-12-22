// 第二章「四时原野」世界接入（v8）回归：
// A) 星图 → 第二章 live 卡（✨ 可前往 / 80 条 / 0/22 / 11 座 / 5 个）→ 跨过星图航线进入 seasons 世界；存档 v7 current_chapter='ch2' 重载直达；
// B) 四时原野世界数据：11 枚四时印记 / 11 座星门（四档难度）/ 32 枚橡果 / 15 枚知识槽（river1 grass7 tree4 sky3，四岛 7/3/3/2）/ 7 位小伙伴 / 4 岛 3 吊桥 5 分区；
// C) 印记点击 → 对话 → 底部答题卡（错答标灰 + 提示；答对点亮印记、写 chapters.ch2.flags、记掌握度 / 领域成长 / 星尘）；已亮再点只叙旧；
// D) 知识点：真实点击真知识点打开知识卡并答对（ch2 题库），记奖励；
// E) 雨桥：未修桥时点溪水被挡（提示谷雨小桥）；点亮 rain_bridge_fixed 后木桥出现、寻路可过河、点水提示走桥、主角真实走过谷雨小桥到 mainE；
// F) 试炼星门 gate_ch2_memory：对话进入 trial（chapter=ch2）、解谜通关、回 seasons、写 trial 旗标 / trials_cleared / 星门点亮；
// G) 闲逛副本信标：__szTriggerDungeon → 对话「进入副本」→ trial mode=dungeon（ch2 副本池）；副本计时递增；
// H) 寻路跨吊桥（数据层）与西岛实地：zone/island 正确、西岛 3 枚知识点；主线卷轴 22 行 / 当前关 / 进度 3/22；
// I) HUD 回群岛 → overworld 且 active_chapter=ch1；星图 ch2 卡显示「✨ 可前往 / 主线 3/22」；从 seasons 打开星图显示「当前所在 / 回到四时原野 → / ← 回晨曦群岛」，#cp-back 回 seasons，.sm-go-back 回 ch1。
import puppeteer from 'puppeteer-core';

const browser = await puppeteer.launch({
  executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: 'new',
  args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=1280,800', '--autoplay-policy=no-user-gesture-required'],
});
const page = await browser.newPage();
await page.setViewport({ width: 1280, height: 800 });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
page.on('console', m => { if (m.type() === 'error' && !/favicon|404/.test(m.text())) errors.push(m.text()); });
const wait = ms => new Promise(r => setTimeout(r, ms));
let pass = 0, fail = 0;
const check = (name, ok, detail = '') => { console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${detail ? ' · ' + detail : ''}`); ok ? pass++ : fail++; };
async function until(fn, ms = 8000, step = 110) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) { try { const v = await fn(); if (v) return v; } catch {} await wait(step); }
  return null;
}
const sz = () => page.evaluate(() => window.__szDebug || null);
const readSave = () => page.evaluate(() => { try { return JSON.parse(localStorage.getItem('spirit_beast_save_v1')); } catch (e) { return null; } });
const targetOf = id => page.evaluate(id => (window.__szTargets || {})[id] || null, id);
const teleport = (x, z) => page.evaluate(([x, z]) => window.__szTeleport(x, z), [x, z]);
const proj = (x, z, y = 0.2) => page.evaluate(([x, z, y]) => {
  const v = new window.__THREE.Vector3(x, y, z).project(window.__stage.camera);
  return { x: (v.x * 0.5 + 0.5) * innerWidth, y: (-v.y * 0.5 + 0.5) * innerHeight };
}, [x, z, y]);
const toastText = () => page.evaluate(() => { const t = document.querySelector('.toast'); return t && t.classList.contains('show') ? t.textContent : ''; });
// 推进当前对话直到目标按钮文案（或对话关闭）
async function advanceDialogTo(label) {
  for (let k = 0; k < 14; k++) {
    const st = await page.evaluate(() => {
      const c = document.querySelector('.dialog');
      if (!c) return { closed: true };
      const b = [...c.querySelectorAll('.row .btn.sage')].pop();
      return { label: b?.textContent || '', speaker: c.querySelector('.speaker')?.textContent || '', line: c.querySelector('.line')?.textContent || '', verse: c.querySelector('.verse')?.textContent || '' };
    });
    if (st.closed) return { closed: true };
    if (label && st.label === label) return st;
    await page.evaluate(() => { const b = [...document.querySelectorAll('.dialog .row .btn.sage')].pop(); b && b.click(); });
    await wait(210);
  }
  return { timeout: true };
}
const closeDialogByLater = () => page.evaluate(() => document.querySelector('.dialog .row .btn.ghost')?.click());
async function clickSigil(flag, hx, hz) {
  await teleport(hx, hz); await wait(820);
  const t = await targetOf('sigil_' + flag);
  if (!t) return { ok: false, why: 'no target' };
  const pos0 = await page.evaluate(() => { const d = window.__szDebug; return { x: +d.x.toFixed(2), z: +d.z.toFixed(2), goal: d.goal, manual: d.speed > 0.1 }; });
  await page.mouse.click(t.x, t.y);
  const d = await until(() => page.evaluate(() => { const c = document.querySelector('.dialog'); return c ? { speaker: c.querySelector('.speaker')?.textContent || '', verse: c.querySelector('.verse')?.textContent || '' } : null; }), 7000);
  if (!d) console.log('  [dbg sigil]', flag, JSON.stringify({ hx, hz, t: { x: Math.round(t.x), y: Math.round(t.y) }, pos0 }));
  return d ? { ok: true, ...d, t } : { ok: false, why: 'no dialog', t };
}
const quizInfo = () => page.evaluate(() => {
  const d = window.__szDebug; const q = d && d.quiz;
  const el = document.querySelector('.sz-quiz');
  return q ? {
    flag: q.flag, id: q.id, q: q.q, state: q.state, hint: q.hint,
    opts: q.opts.map(o => ({ ...o })),
    dom: el ? { flag: el.dataset.flag, state: el.dataset.state, kicker: el.querySelector('.sz-q-kicker')?.textContent || '', rule: el.querySelector('.sz-q-rule')?.textContent || '', text: el.querySelector('.sz-q-text')?.textContent || '', nOpts: el.querySelectorAll('.sz-opt').length, bad: el.querySelectorAll('.sz-opt.bad').length, ok: el.querySelectorAll('.sz-opt.ok').length, disabled: el.querySelectorAll('.sz-opt:disabled').length, hint: el.querySelector('.sz-q-hint')?.textContent || '' } : null,
  } : null;
});
const pickOpt = i => page.evaluate(i => { const b = document.querySelectorAll('.sz-quiz .sz-opt')[i]; if (b) b.click(); }, i);

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(400);
await page.evaluate(() => document.getElementById('btn-start').click()); await wait(900);
await page.evaluate(() => window.__nav('overworld')); await wait(1300);

// ======================= A. 星图 → 第二章 =======================
await page.evaluate(() => document.getElementById('hud-star').click()); await wait(1300);
await page.screenshot({ path: 'shots/world8_starmap_ch2.png' });
const sm0 = await page.evaluate(() => {
  const l = document.querySelector('.sm-live');
  const w = document.querySelector('.sm-wrap');
  return {
    live: l ? { ch: l.dataset.chapter, grade: l.dataset.grade, knowledge: l.dataset.knowledge, done: l.dataset.done, here: l.classList.contains('here'), text: l.textContent.replace(/\s+/g, ' ').trim(), btn: l.querySelector('.sm-go')?.textContent.trim() || '' } : null,
    backBtns: document.querySelectorAll('.sm-go-back').length,
    goBtns: document.querySelectorAll('.sm-go').length,
    fits: w ? w.scrollHeight <= w.clientHeight + 2 : false,
    bps: document.querySelectorAll('.sm-bp').length,
    ready: document.querySelectorAll('.sm-ready').length,
  };
});
check('star map: ch2 live card (✨ 可前往 · 四时原野 · 80 条 / 0/22 / 11 座 / 5 个) on ch1', sm0.live && sm0.live.ch === 'ch2' && sm0.live.grade === '2' && sm0.live.knowledge === '80' && sm0.live.done === '0' && !sm0.live.here && /可前往/.test(sm0.live.text) && /跨过星图航线/.test(sm0.live.btn), sm0.live?.text);
check('star map keeps 2 locked blueprints (ch4/ch5) + 2 live cards (ch2/ch3), 2 go buttons, no back button, fits 1280x800', sm0.bps === 2 && sm0.ready === 0 && sm0.goBtns === 2 && sm0.backBtns === 0 && sm0.fits, JSON.stringify({ bps: sm0.bps, ready: sm0.ready, go: sm0.goBtns, back: sm0.backBtns, fits: sm0.fits }));

await page.evaluate(() => document.querySelector('.sm-go[data-go="ch2"]').click());
const up0 = await until(() => page.evaluate(() => (window.__szDebug && window.__szDebug.world.chapter === 'ch2') ? window.__szDebug : null), 9000);
check('clicking 跨过星图航线 boots seasons world (ch2)', !!up0 && !(await page.evaluate(() => !!window.__owDebug)));
await wait(900);
await page.screenshot({ path: 'shots/world8_seasons_main.png' });
const w0 = await sz();
check('seasons world initial state: 22 mainline / 11 sigils (all unlit) / 11 trial gates / 15 knowledge / 32 acorns',
  w0.world.chapter === 'ch2' && w0.world.activeChapter === 'ch2' && w0.world.mainDone === 0 && w0.world.mainTotal === 22
  && w0.sigils.length === 11 && w0.sigils.every(s => s.lit === false) && w0.trialGates.length === 11 && w0.trialGates.every(g => g.lit === false)
  && w0.world.acorns >= 30 && w0.world.trialsCleared.length === 0 && w0.world.dungeonsDone.length === 0, JSON.stringify({ ch: w0.world.chapter, active: w0.world.activeChapter, sigils: w0.sigils.length, gates: w0.trialGates.length, acorns: w0.world.acorns }));
const acornTargets = await page.evaluate(() => Object.keys(window.__szTargets || {}).filter(k => k.startsWith('__acorn__')).length);
check('32 star acorns scattered & clickable on the four islands', acornTargets === 32, String(acornTargets));
check('ch2 trial gates carry 4-tier ladder (1,1,1,2,2,2,3,3,3,4,4) & valid islands',
  w0.trialGates.map(g => g.tier).join(',') === '1,1,1,2,2,2,3,3,3,4,4' && w0.trialGates.every(g => ['main', 'west', 'east', 'north'].includes(g.island)), w0.trialGates.map(g => g.id + ':' + g.tier).join(' '));
check('ch2 knowledge field: 15 items (river 1 / grass 7 / tree 4 / sky 3) across islands main 7 · west 3 · east 3 · north 2, pool 80',
  w0.knowledge.total === 15 && JSON.stringify(w0.knowledge.zones) === JSON.stringify({ river: 1, grass: 7, tree: 4, sky: 3 })
  && JSON.stringify(w0.knowledge.islands) === JSON.stringify({ main: 7, west: 3, east: 3, north: 2 })
  && w0.knowledge.chapter === 'ch2' && w0.knowledge.pool === 80 && w0.knowledge.items.every(i => i.id && i.topicId), JSON.stringify({ zones: w0.knowledge.zones, islands: w0.knowledge.islands, pool: w0.knowledge.pool }));
check('seasons HUD: 二年级 subtitle / 星图·主线·回群岛 buttons / ch2 objective (春分风铃)', await page.evaluate(() => {
  const sub = document.querySelector('.pb-sub')?.textContent || '';
  const obj = document.querySelector('.objective .obj-txt')?.textContent || '';
  return /二年级/.test(sub) && /Lv\.1/.test(sub) && !!document.getElementById('hud-star') && !!document.getElementById('hud-story') && !!document.getElementById('hud-back') && /春分风铃/.test(obj);
}));
const saved0 = await readSave();
check('save v7 pins current_chapter=ch2 and keeps chapters.ch1 / ch2 separate', saved0.save_version === 7 && saved0.current_chapter === 'ch2' && saved0.chapters.ch1.flags.altar_lit === false && saved0.chapters.ch2.flags.spring_bell_rung === false && Object.keys(saved0.chapters.ch2.flags).length === 22, `v=${saved0.save_version} cur=${saved0.current_chapter}`);

// 重载直达
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 });
const re0 = await until(() => page.evaluate(() => window.__szDebug ? { ch: window.__szDebug.world.chapter, active: window.__szDebug.world.activeChapter, ow: !!window.__owDebug } : null), 9000);
check('reload lands straight in 四时原野 (current_chapter=ch2)', !!re0 && re0.ch === 'ch2' && re0.active === 'ch2' && !re0.ow, JSON.stringify(re0));
await wait(900);

// ======================= B. 知识点点击 → 知识卡作答 =======================
const kItems = await page.evaluate(() => window.__szDebug.knowledge.items.filter(i => i.island === 'main' && i.zone === 'grass' && !i.resting).map(i => ({ key: i.key, id: i.id, x: i.x, z: i.z, subject: i.subject, tag: i.tag })));
let knowRes = null;
for (const it of kItems.slice(0, 4)) {
  await teleport(it.x + 1.25, it.z + 1.15); await wait(900);
  const t = await targetOf(it.key);
  if (!t || t.x < 8 || t.x > 1272 || t.y < 8 || t.y > 792) continue;
  await page.mouse.click(t.x, t.y);
  const hit = await until(() => page.evaluate(([key, id]) => { const k = window.__szDebug && window.__szDebug.knowledge; return k && k.cardOpen && k.card && k.card.id === id ? { card: k.card, key } : null; }, [it.key, it.id]), 2200);
  if (hit) { knowRes = { it, ...hit }; break; }
  // 点偏开了别的卡就关掉
  const cur = await sz();
  if (cur && cur.knowledge.cardOpen) { await page.evaluate(() => document.querySelector('.know-card .kc-x')?.click()); await wait(150); }
}
check('ch2 real knowledge node click opens knowledge card (ch2 bank item)', !!knowRes && knowRes.card.q && knowRes.card.opts.length >= 2 && knowRes.card.answer >= 0, knowRes ? `key=${knowRes.it.key} q=${knowRes.card.q}` : 'none opened');
if (knowRes) {
  const cardDom = await page.evaluate(() => ({ open: !!document.querySelector('.know-card'), opts: document.querySelectorAll('.know-card .kc-opt').length, tag: document.querySelector('.know-card .kc-tag')?.textContent || '', q: document.querySelector('.know-card .kc-q')?.textContent || '' }));
  check('knowledge card DOM matches debug (opts count / question text)', cardDom.open && cardDom.opts === knowRes.card.opts.length && cardDom.q.trim() === knowRes.card.q.trim(), JSON.stringify({ opts: cardDom.opts, tag: cardDom.tag }));
  const before = await readSave();
  await page.evaluate(i => document.querySelector(`.know-card .kc-opt[data-i="${i}"]`)?.click(), knowRes.card.answer);
  const afterK = await until(() => page.evaluate(() => { const k = window.__szDebug.knowledge; return k.cardState === 'done' && k.rewards >= 1 ? { d: window.__szDebug, k } : null; }), 2500);
  check('answering ch2 knowledge card correctly grants rewards (stardust +1, subject learned +1, knowledge.rewards=1)',
    !!afterK && afterK.k.rewards === 1 && afterK.d.world.stardust === (before.stardust + 1)
    && afterK.d.world.learned[knowRes.card.subject] === ((before.learned && before.learned[knowRes.card.subject]) || 0) + 1,
    afterK ? `dust ${before.stardust}→${afterK.d.world.stardust} learned.${knowRes.card.subject}=${afterK.d.world.learned[knowRes.card.subject]} feed=${afterK.d.world.feedTotal}` : 'no done state');
  await page.evaluate(() => { document.querySelector('.know-card .kc-opt')?.scrollIntoView({ block: 'nearest' }); });
  await page.screenshot({ path: 'shots/world8_knowledge_card.png' });
  await page.evaluate(() => document.querySelector('.know-card .kc-x')?.click()); await wait(320);
  check('knowledge card closes with ✕', await page.evaluate(() => !document.querySelector('.know-card') && window.__szDebug.knowledge.cardOpen === false));
}

// ======================= C. 四时印记：春分风铃 =======================
const openBell = await clickSigil('spring_bell_rung', -16.2, 16.8);
check('clicking 春分风铃 opens its dialog (风铃小鹿 · 春晓 verse · 答对点亮)', openBell.ok && /风铃/.test(openBell.speaker) && /春晓|啼鸟/.test(openBell.verse), JSON.stringify({ speaker: openBell.speaker, verse: openBell.verse }));
const dlg1 = await advanceDialogTo('答对点亮');
check('dialog advances to 答对点亮 action', dlg1.label === '答对点亮', JSON.stringify(dlg1));
await page.evaluate(() => { const b = [...document.querySelectorAll('.dialog .row .btn.sage')].pop(); b && b.click(); });
const q1 = await until(async () => { const q = await quizInfo(); return q ? q : null; }, 2500);
check('答对点亮 opens non-modal bottom quiz card (.sz-quiz) from ch2 bank', !!q1 && q1.dom && q1.flag === 'spring_bell_rung' && q1.dom.flag === 'spring_bell_rung' && q1.state === 'ask' && q1.dom.state === 'ask' && q1.opts.some(o => o.ok) && q1.dom.nOpts === q1.opts.length && q1.dom.text === q1.q, q1 ? JSON.stringify({ q: q1.q, opts: q1.opts.map(o => o.text), kicker: q1.dom.kicker, rule: q1.dom.rule }) : 'missing');
check('quiz card header says 四时印记 · 春分风铃 / 答对就能点亮', !!q1 && /四时印记 · 春分风铃/.test(q1.dom.kicker) && /答对就能点亮/.test(q1.dom.rule));
const wrongIdx = q1.opts.findIndex(o => !o.ok);
await pickOpt(wrongIdx); await wait(240);
const qBad = await quizInfo();
check('wrong option turns gray/disabled + shows hint, sigil stays unlit', qBad.state === 'ask' && qBad.dom.bad === 1 && qBad.dom.disabled === 1 && /再想一想：.+/.test(qBad.dom.hint) && (await page.evaluate(() => window.__szDebug.sigils.find(s => s.flag === 'spring_bell_rung').lit)) === false && (await page.evaluate(() => window.__szDebug.world.flags.spring_bell_rung)) === false, qBad.dom.hint);
await page.screenshot({ path: 'shots/world8_sigil_quiz.png' });
const preBell = await readSave();
const rightIdx = q1.opts.findIndex(o => o.ok);
await pickOpt(rightIdx); await wait(330);
const qOk = await quizInfo();
const postBell = await sz();
check('correct option marks ok + 点亮成功, card disables all options', qOk && qOk.state === 'ok' && qOk.dom.ok === 1 && qOk.dom.disabled === qOk.opts.length && /点亮成功/.test(qOk.dom.rule), qOk ? qOk.dom.rule : 'missing');
check('lighting 春分风铃: flag in chapters.ch2.flags, sigil lit, stardust +1, mastery recorded, learned.chinese +1, mainDone 1',
  postBell.world.flags.spring_bell_rung === true && postBell.sigils.find(s => s.flag === 'spring_bell_rung').lit === true
  && postBell.world.stardust === (preBell.stardust + 1) && Object.keys(postBell.world.masteryCh2).length >= 1
  && postBell.world.learned.chinese === (preBell.learned.chinese + 1) && postBell.world.mainDone === 1,
  JSON.stringify({ stardust: postBell.world.stardust, mastery: Object.keys(postBell.world.masteryCh2), learned: postBell.world.learned, mainDone: postBell.world.mainDone }));
const toast1 = await toastText();
check('lighting toast quotes the mainline story (春分风铃)', /点亮「春分风铃」/.test(toast1), toast1.slice(0, 50));
const saveBell = await readSave();
check('save persists ch2 flag + stars in chapters.ch2 (not ch1)', saveBell.chapters.ch2.flags.spring_bell_rung === true && Object.keys(saveBell.chapters.ch2.stars).length >= 1 && saveBell.chapters.ch1.flags.spring_bell_rung === undefined && Object.keys(saveBell.chapters.ch1.stars || {}).every(t => ['oracle_shape', 'measure_word', 'tone_3', 'couplet', 'compound_char', 'math20'].includes(t)), JSON.stringify({ ch2Stars: Object.keys(saveBell.chapters.ch2.stars), ch1Stars: Object.keys(saveBell.chapters.ch1.stars || {}) }));
await wait(2400); // 等答题卡自动收起
check('quiz card auto-dismisses after ~1.8s', await page.evaluate(() => !document.querySelector('.sz-quiz') && window.__szDebug.quiz === null));
const bellLit = await clickSigil('spring_bell_rung', -16.2, 16.8);
const litDlg = await until(() => page.evaluate(() => { const c = document.querySelector('.dialog'); return c ? { line: c.querySelector('.line')?.textContent || '', btn: [...c.querySelectorAll('.row .btn.sage')].pop()?.textContent || '' } : null; }), 2500);
check('re-clicking lit sigil only recollects (已经点亮 / 知道啦), no quiz', !!bellLit.ok && !!litDlg && /已经点亮/.test(litDlg.line) && litDlg.btn === '知道啦' && await page.evaluate(() => !document.querySelector('.sz-quiz')), JSON.stringify(litDlg));
await advanceDialogTo('知道啦'); await page.evaluate(() => { const b = [...document.querySelectorAll('.dialog .row .btn.sage')].pop(); b && b.click(); }); await wait(260);

// ======================= D. 雨桥：阻挡 → 修桥 → 过桥 =======================
const routeBefore = await page.evaluate(async () => {
  const w = await import('/src/world.js'); const W = w.worldFor('ch2');
  const r = W.planRoute(-6, 1.2, 6, 1.2, {});
  return { path: !!r.path, blocked: r.blocked || '', msg: W.RIVER_MSG, flag: W.BRIDGE_FLAG };
});
check('without rain_bridge_fixed the river blocks mainW→mainE routing (msg mentions 谷雨小桥)', !routeBefore.path && /谷雨小桥/.test(routeBefore.blocked || '') && routeBefore.flag === 'rain_bridge_fixed', routeBefore.blocked);
// 真实点击溪水（桥位）
await teleport(-5.2, 1.2); await wait(820);
const riverPt = await proj(0.02, 1.2, 0.15);
await page.mouse.click(riverPt.x, riverPt.y); await wait(260);
const riverToast1 = await toastText();
check('clicking the river before repair shows blocked toast (溪水挡住啦…谷雨小桥)', /溪水挡住啦/.test(riverToast1) && /谷雨小桥/.test(riverToast1), riverToast1);
const goalBefore = await page.evaluate(() => window.__szDebug.goal);
check('blocked river click does not start walking', goalBefore === null, JSON.stringify(goalBefore));

const openBridge = await clickSigil('rain_bridge_fixed', -5.3, -2.6);
check('clicking 谷雨小桥 sigil opens dialog (河狸木匠)', openBridge.ok && /河狸/.test(openBridge.speaker), JSON.stringify(openBridge));
await advanceDialogTo('答对点亮');
await page.evaluate(() => { const b = [...document.querySelectorAll('.dialog .row .btn.sage')].pop(); b && b.click(); });
const q2 = await until(async () => (await quizInfo()) || null, 2500);
check('rain_bridge_fixed quiz card opens (flag=rain_bridge_fixed)', !!q2 && q2.flag === 'rain_bridge_fixed' && q2.state === 'ask' && q2.opts.some(o => o.ok), q2 ? q2.q : 'missing');
if (q2) { await pickOpt(q2.opts.findIndex(o => o.ok)); await wait(340); }
const afterBridge = await sz();
check('lighting rain_bridge_fixed: flag set, sigil lit, mainDone 2', afterBridge.world.flags.rain_bridge_fixed === true && afterBridge.sigils.find(s => s.flag === 'rain_bridge_fixed').lit === true && afterBridge.world.mainDone === 2, JSON.stringify({ flags: afterBridge.world.flags.rain_bridge_fixed, mainDone: afterBridge.world.mainDone }));
await wait(2400);
const routeAfter = await page.evaluate(async () => {
  const w = await import('/src/world.js'); const W = w.worldFor('ch2');
  const r = W.planRoute(-6, 1.2, 6, 1.2, { rain_bridge_fixed: true });
  return r.path ? r.path.map(p => [+p.x.toFixed(1), +p.z.toFixed(1)]) : null;
});
check('after repair, routing mainW→mainE crosses 谷雨小桥 (path via both bridge heads)', Array.isArray(routeAfter) && routeAfter.length >= 3 && Math.abs(routeAfter[0][1] - 1.2) < 0.05 && Math.abs(routeAfter[routeAfter.length - 1][0] - 6) < 0.05, JSON.stringify(routeAfter));
// 点溪水（桥南边）→ 提示走桥
await teleport(-5.3, -2.6); await wait(820);
const riverSouth = await proj(1.0, -10, 0.15);
await page.mouse.click(riverSouth.x, riverSouth.y); await wait(320);
const riverToast2 = await toastText();
check('after repair clicking river off-bridge still blocks with 走谷雨小桥 hint', /小脚丫不踩溪水/.test(riverToast2) && /谷雨小桥/.test(riverToast2), riverToast2);

// 真实过桥：站在西桥头附近，点东岸地面，主角沿谷雨小桥走到 mainE
await teleport(-4.6, 1.2); await wait(820);
const eastPt = await proj(4.6, 1.2, 0.15);
await page.mouse.click(eastPt.x, eastPt.y);
const crossed = await until(() => page.evaluate(() => { const d = window.__szDebug; return d.x > 2.5 ? { x: +d.x.toFixed(2), z: +d.z.toFixed(2), zone: d.world.zone, island: d.world.island } : null; }), 12000);
check('hero actually walks across the repaired 谷雨小桥 onto mainE', !!crossed && crossed.zone === 'mainE' && crossed.island === 'main', JSON.stringify(crossed));
if (crossed) await page.screenshot({ path: 'shots/world8_bridge_crossed.png' });

// ======================= E. 试炼星门 gate_ch2_memory =======================
await teleport(27.9, 31.9); await wait(820);
const gt = await targetOf('gate_ch2_memory');
check('gate_ch2_memory target published on screen', !!gt && gt.x > 8 && gt.x < 1272 && gt.y > 8 && gt.y < 792);
if (gt) {
  await page.mouse.click(gt.x, gt.y);
  const gd = await until(() => page.evaluate(() => { const c = document.querySelector('.dialog'); return c ? { speaker: c.querySelector('.speaker')?.textContent || '', line: c.querySelector('.line')?.textContent || '', verse: c.querySelector('.verse')?.textContent || '' } : null; }), 3000);
  check('gate dialog: 试炼星门 · name + 四时原野/难度 verse', !!gd && /试炼星门/.test(gd.speaker) && /四时原野/.test(gd.verse) && /★/.test(gd.verse), JSON.stringify(gd));
  const d2 = await advanceDialogTo('进入星门');
  check('gate dialog reaches 进入星门 action', d2.label === '进入星门', JSON.stringify(d2));
  await page.evaluate(() => { const b = [...document.querySelectorAll('.dialog .row .btn.sage')].pop(); b && b.click(); });
  const tr0 = await until(() => page.evaluate(() => window.__trDebug || null), 9000);
  const trBack = await page.evaluate(() => document.getElementById('tr-back')?.textContent.trim() || '');
  check('trial scene starts with ch2 gate spec (memory motif, tier 1 ★, ch2 subject chinese pool) + back button says 回到四时原野',
    !!tr0 && tr0.id === 'gate_ch2_memory' && tr0.motif === 'memory' && tr0.tier === 1 && tr0.tierName === '入门' && tr0.tierStars === '★' && tr0.maxHearts >= 3 && tr0.total >= 3 && trBack === '← 回到四时原野', tr0 ? JSON.stringify({ id: tr0.id, motif: tr0.motif, tier: tr0.tier, hearts: tr0.maxHearts, total: tr0.total, subj: tr0.subject, back: trBack }) : 'missing');
  await wait(700);
  await page.screenshot({ path: 'shots/world8_trial_ch2.png' });
  // 解谜：memory 翻牌配对
  let solvedOk = false;
  for (let guard = 0; guard < 160; guard++) {
    const st = await page.evaluate(() => window.__trDebug ? { done: window.__trDebug.done, won: window.__trDebug.won, peeked: window.__trDebug.peeked, cards: window.__trDebug.cards, motif: window.__trDebug.motif } : null);
    if (!st || st.done || st.won) { solvedOk = true; break; }
    if (st.motif === 'memory') {
      if (st.peeked === false) { await wait(200); continue; }
      const pairs = {};
      st.cards.forEach((c, i) => { if (!c.matched) (pairs[c.pair] = pairs[c.pair] || []).push(i); });
      const pick = Object.values(pairs).find(a => a.length === 2);
      if (pick) {
        await page.click(`.tr-card[data-i="${pick[0]}"]`); await wait(110);
        await page.click(`.tr-card[data-i="${pick[1]}"]`); await wait(880);
      } else await wait(220);
    } else { await wait(250); }
  }
  const res = await until(() => page.evaluate(() => document.querySelector('.tr-result-card') ? { title: document.querySelector('.tr-res-title')?.textContent || '', won: !!window.__trDebug?.won, failed: !!window.__trDebug?.failed, rewards: [...document.querySelectorAll('.tr-res-rewards span')].map(e => e.textContent.trim()) } : null), 7000);
  check('solving gate_ch2_memory yields victory result card', !!res && res.won === true && !res.failed && solvedOk, JSON.stringify(res));
  await page.evaluate(() => document.getElementById('tr-continue').click());
  const back1 = await until(() => page.evaluate(() => (window.__szDebug && !window.__trDebug) ? { flags: window.__szDebug.world.flags, gates: window.__szDebug.trialGates.filter(g => g.lit).map(g => g.id), trials: window.__szDebug.world.trialsCleared, mainDone: window.__szDebug.world.mainDone } : null), 12000);
  check('continuing after ch2 trial returns to seasons (from=seasons), writes trial_gate_ch2_memory & lights gate',
    !!back1 && back1.flags.trial_gate_ch2_memory === true && back1.gates.includes('gate_ch2_memory') && back1.trials.includes('gate_ch2_memory') && back1.mainDone === 3, back1 ? JSON.stringify({ gates: back1.gates, trials: back1.trials, mainDone: back1.mainDone }) : 'not back');
}

// ======================= F. 闲逛副本信标 → 副本 trial =======================
const idleA = (await sz()).dungeonIdle; await wait(700); const idleB = (await sz()).dungeonIdle;
check('dungeon idle timer counts up while wandering (auto-spawn clock)', idleB > idleA, `${idleA} → ${idleB}`);
const dg = await page.evaluate(() => window.__szTriggerDungeon(null, true));
const dgOpen = await until(() => page.evaluate(() => { const c = document.querySelector('.dialog'); const d = window.__szDebug; return c && d.dungeon ? { speaker: c.querySelector('.speaker')?.textContent || '', verse: c.querySelector('.verse')?.textContent || '', btn: [...c.querySelectorAll('.row .btn.sage')].pop()?.textContent || '', beacon: d.dungeon } : null; }), 3500);
check('dungeon beacon spawns near hero + dialog opens (闲逛副本 · name, 进入副本 action)', !!dgOpen && /闲逛副本/.test(dgOpen.verse) && ['继续', '进入副本'].includes(dgOpen.btn) && !!dg && dg.id === dgOpen.beacon.id && Math.abs(dg.x - dgOpen.beacon.x) < 0.02 && Math.abs(dg.z - dgOpen.beacon.z) < 0.02, JSON.stringify(dgOpen ? { verse: dgOpen.verse, beacon: dgOpen.beacon, speaker: dgOpen.speaker, btn: dgOpen.btn } : null));
await page.screenshot({ path: 'shots/world8_dungeon_dialog.png' });
if (dgOpen) {
  await advanceDialogTo('进入副本');
  await page.evaluate(() => { const b = [...document.querySelectorAll('.dialog .row .btn.sage')].pop(); b && b.click(); });
  const trD = await until(() => page.evaluate(() => window.__trDebug ? { id: window.__trDebug.id, mode: window.__trDebug.mode, motif: window.__trDebug.motif, subject: window.__trDebug.subject, tier: window.__trDebug.tier, total: window.__trDebug.total } : null), 9000);
  check('副本 beacon enters trial scene in dungeon mode with a ch2 dungeon spec', !!trD && trD.mode === 'dungeon' && /^d2_/.test(trD.id) && !!trD.motif && trD.tier >= 1, JSON.stringify(trD));
  await page.evaluate(() => window.__nav('seasons'));
  const back2 = await until(() => page.evaluate(() => window.__szDebug ? { ch: window.__szDebug.world.chapter, beacon: window.__szDebug.dungeon } : null), 9000);
  check('returning to seasons from dungeon mode reloads ch2 world cleanly (no beacon left)', !!back2 && back2.ch === 'ch2' && back2.beacon === null, JSON.stringify(back2));
}

// ======================= G. 吊桥寻路 / 西岛实地 / 主线卷轴 =======================
const spanRoute = await page.evaluate(async () => {
  const w = await import('/src/world.js'); const W = w.worldFor('ch2');
  const r = W.planRoute(-55, 7, -90, 10, {});
  return r.path ? { pts: r.path.map(p => [+p.x.toFixed(1), +p.z.toFixed(1)]), spanIds: W.SPANS.map(s => s.id + ':' + s.mainZone).join(',') } : null;
});
check('west span routing works without any flag (吊桥 always walkable, mainW↔west)', !!spanRoute && spanRoute.pts.some(p => Math.abs(p[0] + 62.16) < 0.1 && Math.abs(p[1] - 7.38) < 0.1) && spanRoute.pts.some(p => Math.abs(p[0] + 75.1) < 0.1 && Math.abs(p[1] - 8.9) < 0.1) && spanRoute.spanIds === 'west:mainW,east:mainE,north:mainW', JSON.stringify(spanRoute));
await teleport(-106, 12); await wait(900);
const westD = await sz();
check('standing on 谷雨溪畔: zone=west, island=west (3 knowledge items on west island)', westD.world.zone === 'west' && westD.world.island === 'west' && westD.world.onSpan === null && westD.knowledge.islands.west === 3, JSON.stringify({ zone: westD.world.zone, island: westD.world.island, know: westD.knowledge.islands }));
const lakeToast = await (async () => {
  await teleport(20, -20); await wait(850);
  const p = await proj(27, -26, 0.15); await page.mouse.click(p.x, p.y); await wait(300);
  return toastText();
})();
check('clicking 夏至荷塘 water is rejected with pond hint (walk around the bank)', /荷塘/.test(lakeToast) && /绕/.test(lakeToast), lakeToast);

await page.evaluate(() => document.getElementById('hud-story').click()); await wait(450);
const story = await page.evaluate(() => {
  const c = document.querySelector('.story-card');
  if (!c) return null;
  return {
    ch: c.dataset.chapter, rows: c.querySelectorAll('.ms-row').length, done: c.querySelectorAll('.ms-row.done').length, cur: c.querySelectorAll('.ms-row.cur').length,
    curTitle: c.querySelector('.ms-row.cur .ms-title')?.textContent || '', prog: c.querySelector('.sr-prog')?.textContent || '',
    tags: [...new Set([...c.querySelectorAll('.ms-tag')].map(e => e.textContent.split(' · ')[0]))].sort().join(','),
    kicker: c.querySelector('.story-kicker')?.textContent || '', lore: c.querySelectorAll('.story-lore p').length,
    doneFlags: [...c.querySelectorAll('.ms-row.done')].map(r => r.dataset.flag).join(','),
  };
});
check('ch2 mainline scroll: 22 rows, 3 done (春分风铃 + 谷雨小桥 + 晨光记忆星门), current 第 4 关, 3/22, tags 四时印记+试炼星门',
  !!story && story.ch === 'ch2' && story.rows === 22 && story.done === 3 && story.cur === 1 && /3\s*\/\s*22/.test(story.prog) && /第二章/.test(story.kicker) && story.lore === 4
  && story.doneFlags.split(',').sort().join(',') === 'rain_bridge_fixed,spring_bell_rung,trial_gate_ch2_memory' && /清明纸鸢/.test(story.curTitle), JSON.stringify(story));
await wait(250);
await page.screenshot({ path: 'shots/world8_story_ch2.png' });
await page.evaluate(() => document.getElementById('story-close').click()); await wait(250);
check('story scroll closes with 出发！', await page.evaluate(() => !document.querySelector('.story-card')));

// ======================= H. 回群岛 / 星图往返 =======================
await page.evaluate(() => document.getElementById('hud-back').click());
const owBack = await until(() => page.evaluate(() => (window.__owDebug && !window.__szDebug) ? { ch: window.__owDebug.world.chapter || 'ch1', active: window.__owDebug.world.activeChapter } : null), 9000);
const saveBack = await readSave();
check('HUD 回群岛 returns to ch1 overworld, active_chapter=ch1 saved', !!owBack && saveBack.current_chapter === 'ch1' && saveBack.chapters.ch2.flags.spring_bell_rung === true, JSON.stringify({ owBack, cur: saveBack.current_chapter }));
await wait(700);
await page.evaluate(() => document.getElementById('hud-star').click()); await wait(1200);
const sm1 = await page.evaluate(() => {
  const l = document.querySelector('.sm-live');
  return l ? { here: l.classList.contains('here'), text: l.textContent.replace(/\s+/g, ' ').trim(), done: l.dataset.done, btn: l.querySelector('.sm-go')?.textContent.trim() || '', back: document.querySelectorAll('.sm-go-back').length } : null;
});
check('star map from ch1 shows ch2 progress 主线 3/22 and ✨ 可前往 (not here, no back button)', !!sm1 && sm1.done === '3' && /主线 3\/22/.test(sm1.text) && /可前往/.test(sm1.text) && sm1.btn === '跨过星图航线 →' && sm1.back === 0, JSON.stringify(sm1));
await page.evaluate(() => document.querySelector('.sm-go[data-go="ch2"]').click());
await until(() => page.evaluate(() => window.__szDebug && window.__szDebug.world.chapter === 'ch2'), 9000);
await wait(800);
const cb = await sz();
check('re-entering ch2 keeps previously lit sigils & cleared gate (春分风铃/谷雨小桥 lit, gate lit)', cb.world.flags.spring_bell_rung === true && cb.world.flags.rain_bridge_fixed === true && cb.sigils.filter(s => s.lit).length === 2 && cb.trialGates.find(g => g.id === 'gate_ch2_memory').lit === true && cb.world.dungeonsDone.length === 0, JSON.stringify({ lit: cb.sigils.filter(s => s.lit).map(s => s.flag), gates: cb.trialGates.filter(g => g.lit).map(g => g.id) }));

await page.evaluate(() => document.getElementById('hud-star').click()); await wait(1200);
const sm2 = await page.evaluate(() => {
  const l = document.querySelector('.sm-live');
  return {
    here: l?.classList.contains('here'), tag: l?.querySelector('.sm-live-tag')?.textContent || '', btn: l?.querySelector('.sm-go')?.textContent.trim() || '',
    back: document.querySelector('.sm-go-back')?.textContent.trim() || '', backGo: document.querySelector('.sm-go-back')?.dataset.go || '',
    hdrBtn: document.getElementById('cp-back')?.textContent || '',
  };
});
check('star map opened from ch2: live card is 当前所在 + 回到四时原野 →, plus ← 回晨曦群岛 ghost button', sm2.here && sm2.tag === '当前所在' && sm2.btn === '回到四时原野 →' && sm2.back === '← 回晨曦群岛' && sm2.backGo === 'ch1', JSON.stringify(sm2));
await page.screenshot({ path: 'shots/world8_starmap_here.png' });
await page.evaluate(() => document.getElementById('cp-back').click());
const backSeasons = await until(() => page.evaluate(() => (window.__szDebug && !window.__owDebug) ? window.__szDebug.world.chapter : null), 9000);
check('#cp-back from star map returns to 四时原野 (active_chapter=ch2)', backSeasons === 'ch2');
await wait(500);
await page.evaluate(() => document.getElementById('hud-star').click()); await wait(1100);
await page.evaluate(() => document.querySelector('.sm-go-back[data-go="ch1"]').click());
const backCh1 = await until(() => page.evaluate(() => (window.__owDebug && !window.__szDebug) ? (JSON.parse(localStorage.getItem('spirit_beast_save_v1')).current_chapter) : null), 9000);
check('.sm-go-back jumps back to 晨曦群岛 and saves current_chapter=ch1', backCh1 === 'ch1', String(backCh1));

check('no console errors', errors.length === 0, errors.slice(0, 4).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
