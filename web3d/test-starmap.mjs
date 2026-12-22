// 星图（M1 / v10）回归：
// 1) 主世界 HUD 有「星图」入口，点开默认落在星图页；
// 2) 第一章星座 6 枚星印初始全灰；5 枚岛屿进度芯片；第二章「四时原野」与第三章「镜海词湾」各以 live 卡展示（✨ 可前往 / 题库 80 条 / 主线 0/22 / 星门 11 座 / 副本 5 个）+ 跨过星图航线按钮；ch4、ch5 两个后续章节蓝图仍是锁定态并带解锁提示；
// 3) 点星节点切换详情；切到「图鉴」页仍是原有伙伴/学习成长/知识印记；
// 4) 注入掌握度与探索旗标后：亮星、小星数、掌握度详情、岛屿进度同步更新，未点亮不泄露题目。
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
const clickSel = (sel) => page.evaluate(s => document.querySelector(s)?.click(), sel);

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(400);
await page.evaluate(() => document.getElementById('btn-start').click()); await wait(900);
await page.evaluate(() => window.__nav('overworld')); await wait(1300);

// ---------- A. HUD 入口 → 星图页 ----------
const hud = await page.evaluate(() => {
  const b = document.getElementById('hud-star');
  return b ? { label: b.textContent.trim(), icon: !!b.querySelector('.ib-ico svg') } : null;
});
check('HUD has 星图 entry', !!hud && hud.label.includes('星图') && hud.icon, hud ? `${hud.icon} ${hud.label}` : 'missing');
await clickSel('#hud-star'); await wait(1400);

const s1 = await page.evaluate(() => {
  const card = document.querySelector('.compendium');
  const topicKeys = ['oracle_shape', 'measure_word', 'tone_3', 'couplet', 'compound_char', 'math20'];
  return {
    tab: card?.dataset.tab,
    title: document.querySelector('.cp-title-main')?.textContent,
    panelStarVisible: !document.querySelector('[data-panel="star"]')?.hidden,
    panelCodexHidden: !!document.querySelector('[data-panel="codex"]')?.hidden,
    stars: [...document.querySelectorAll('.sm-star')].map(g => ({ topic: g.dataset.topic, lit: g.dataset.lit, n: g.dataset.stars })),
    expectedKeys: topicKeys,
    bps: [...document.querySelectorAll('.sm-bp')].map(b => ({ ch: b.dataset.chapter, locked: b.dataset.locked, text: b.textContent.replace(/\s+/g, ' ') })),
    ready: [...document.querySelectorAll('.sm-ready')].map(r => ({ ch: r.dataset.chapter, grade: r.dataset.grade, knowledge: r.dataset.knowledge, status: r.dataset.status, text: r.textContent.replace(/\s+/g, ' ') })),
    readyGo: document.querySelectorAll('.sm-ready .sm-go').length,
    live: [...document.querySelectorAll('.sm-live')].map(r => ({ ch: r.dataset.chapter, grade: r.dataset.grade, knowledge: r.dataset.knowledge, done: r.dataset.done, here: r.classList.contains('here'), go: r.querySelector('.sm-go')?.dataset.go, goTxt: r.querySelector('.sm-go')?.textContent.trim(), text: r.textContent.replace(/\s+/g, ' ') })),
    goBtns: [...document.querySelectorAll('.sm-go')].map(b => ({ go: b.dataset.go, back: b.classList.contains('sm-go-back'), text: b.textContent.trim() })),
    hasReady: !!document.querySelector('.sm-ready'),
    islands: document.querySelectorAll('.sm-island').length,
    islandNames: [...document.querySelectorAll('.sm-island')].map(e => e.dataset.island + ':' + e.textContent.replace(/\s+/g, ' ').trim()),
    legend: document.querySelector('.sm-legend')?.textContent || '',
    detail: document.querySelector('.sm-detail')?.textContent.replace(/\s+/g, ' ') || '',
    tabs: [...document.querySelectorAll('.cp-tab')].map(b => ({ t: b.dataset.tab, on: b.classList.contains('on') })),
    noScrollOverflow: (() => { const w = document.querySelector('.sm-wrap'); return w.scrollHeight <= w.clientHeight + 2; })(),
  };
});
check('HUD 星图 opens compendium on star tab', s1.tab === 'star' && s1.title === '万象星图' && s1.panelStarVisible && s1.panelCodexHidden, `tab=${s1.tab} title=${s1.title}`);
check('star tab active in tabs', s1.tabs.length === 2 && s1.tabs.find(t => t.t === 'star')?.on && !s1.tabs.find(t => t.t === 'codex')?.on);
check('6 star seals rendered in ch1 order, all unlit initially', s1.stars.length === 6 && s1.stars.every(st => st.lit === '0' && st.n === '0') && s1.expectedKeys.every(k => s1.stars.some(st => st.topic === k)), s1.stars.map(st => `${st.topic}:${st.lit}/${st.n}`).join(' '));
check('legend explains lit / gray / pips', /亮起的星/.test(s1.legend) && /灰色虚星/.test(s1.legend) && /3 枚小星/.test(s1.legend));
check('5 island progress chips rendered (晨曦草甸/星语花谷/奇械矿山/星湖畔/蒲公英牧坡)', s1.islands === 5 && s1.islandNames.join('|').includes('main') && s1.islandNames.join('|').includes('west') && s1.islandNames.join('|').includes('east') && s1.islandNames.join('|').includes('north') && s1.islandNames.join('|').includes('south') && /星湖畔/.test(s1.islandNames.join('|')) && /蒲公英牧坡/.test(s1.islandNames.join('|')), s1.islandNames.join(' | '));
check('2 planned chapters shown as locked with unlock hint', s1.bps.length === 2 && s1.bps.every(b => b.locked === '1' && /尚未点亮/.test(b.text) && /完成「.+」的星座后/.test(b.text)), s1.bps.map(b => b.ch + ':' + (b.locked === '1')).join(' '));
check('ch4 blueprint locks behind ch3 (镜海词湾)', s1.bps[0]?.ch === 'ch4' && /云上集市/.test(s1.bps[0].text) && /完成「镜海词湾」/.test(s1.bps[0].text), s1.bps[0]?.text);
const liveCh2 = s1.live.find(l => l.ch === 'ch2'), liveCh3 = s1.live.find(l => l.ch === 'ch3');
check('ch2 shown as live card (二年级 · 四时原野: 题库 80 条 / 主线 0/22 关 / 星门 11 座 / 副本 5 个, ✨ 可前往)', !!liveCh2 && liveCh2.grade === '2' && liveCh2.knowledge === '80' && liveCh2.done === '0' && !liveCh2.here && /四时原野/.test(liveCh2.text) && /可前往/.test(liveCh2.text) && /80 条/.test(liveCh2.text) && /0\/22/.test(liveCh2.text) && /11 座/.test(liveCh2.text) && /5 个/.test(liveCh2.text), liveCh2?.text);
check('ch3 promoted to live card (三年级 · 镜海词湾: 题库 80 条 / 主线 0/22 关 / 星门 11 座 / 副本 5 个, ✨ 可前往 · no stale content-ready stub)',
  s1.live.length === 2 && !!liveCh3 && liveCh3.grade === '3' && liveCh3.knowledge === '80' && liveCh3.done === '0' && !liveCh3.here
  && /镜海词湾/.test(liveCh3.text) && /可前往/.test(liveCh3.text) && /80 条/.test(liveCh3.text) && /0\/22/.test(liveCh3.text) && /11 座/.test(liveCh3.text) && /5 个/.test(liveCh3.text)
  && s1.ready.length === 0 && s1.readyGo === 0 && !s1.hasReady, liveCh3?.text);
check('star map renders 2 go buttons (ch2 + ch3 跨过星图航线 →, no back button on ch1)', liveCh2?.go === 'ch2' && liveCh3?.go === 'ch3' && s1.goBtns.length === 2 && s1.goBtns[0].go === 'ch2' && s1.goBtns[1].go === 'ch3' && s1.goBtns.every(b => !b.back && /跨过星图航线/.test(b.text)), JSON.stringify(s1.goBtns));
check('default detail shows first topic unlit', /象形字/.test(s1.detail) && /还没点亮/.test(s1.detail) && !/答错|题目|opts/.test(s1.detail));
check('star map fits without vertical scroll at 1280x800', s1.noScrollOverflow);
await page.screenshot({ path: 'shots/world10_starmap_ch3_live.png' });

// 点一颗未点亮星 → 详情切换
await page.evaluate(() => document.querySelector('.sm-star[data-topic="math20"]').dispatchEvent(new MouseEvent('click', { bubbles: true })));
await wait(200);
const d2 = await page.evaluate(() => ({ text: document.querySelector('.sm-detail').textContent.replace(/\s+/g, ' '), topic: document.querySelector('.sm-detail').dataset.topic, sel: document.querySelector('.sm-star.sel')?.dataset.topic }));
check('clicking a star switches detail', d2.topic === 'math20' && d2.sel === 'math20' && /20以内加减/.test(d2.text) && /还没点亮/.test(d2.text), d2.text);

// ---------- B. 图鉴页签仍可用 ----------
await clickSel('.cp-tab[data-tab="codex"]'); await wait(300);
const c1 = await page.evaluate(() => ({
  tab: document.querySelector('.compendium').dataset.tab,
  title: document.querySelector('.cp-title-main').textContent,
  starHidden: !!document.querySelector('[data-panel="star"]').hidden,
  codexHidden: !!document.querySelector('[data-panel="codex"]').hidden,
  spirits: document.querySelectorAll('.spirit-card').length,
  mastery: document.querySelectorAll('.mastery-row').length,
  cards: document.querySelectorAll('.cp-cards .ci-empty, .cp-cards .card-item').length,
}));
check('codex tab shows original compendium content', c1.tab === 'codex' && c1.title === '灵兽与知识图鉴' && c1.starHidden && !c1.codexHidden && c1.spirits === 5 && c1.mastery === 6 && c1.cards >= 1, JSON.stringify(c1));
await clickSel('.cp-tab[data-tab="star"]'); await wait(250);
check('can switch back to star tab', await page.evaluate(() => document.querySelector('.compendium').dataset.tab === 'star' && !document.querySelector('[data-panel="star"]').hidden));
// 深链：params.tab 打开指定页
await page.evaluate(() => window.__nav('compendium', { tab: 'codex' })); await wait(700);
check('deep link compendium tab=codex works', await page.evaluate(() => document.querySelector('.compendium').dataset.tab === 'codex'));
await clickSel('#cp-back'); await wait(1300);
check('回到群岛 returns to overworld', await page.evaluate(() => !!window.__owDebug));

// ---------- C. 注入掌握度与探索旗标 → 亮星与进度 ----------
const now = Math.floor(Date.now() / 1000);
await page.evaluate((now) => {
  const k = 'spirit_beast_save_v1';
  const s = JSON.parse(localStorage.getItem(k));
  s.mastery = {
    couplet: { correct: 4, attempts: 4, last: now },
    oracle_shape: { correct: 2, attempts: 3, last: now },
    math20: { correct: 1, attempts: 4, last: now },
  };
  s.world_flags = { altar_lit: true, bridge_repaired: true, cart_cleared: true, boss_defeated: true, windmill_spun: true, mechcoon_met: false, mine_spun: false };
  s.stardust = 7;
  localStorage.setItem(k, JSON.stringify(s));
}, now);
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(2200);
await clickSel('#hud-star'); await wait(1300);
const lit = await page.evaluate(() => ({
  stars: Object.fromEntries([...document.querySelectorAll('.sm-star')].map(g => [g.dataset.topic, { lit: g.dataset.lit, n: g.dataset.stars, cls: g.classList.contains('lit') }])),
  stats: document.querySelector('.sm-ch-stats').textContent.replace(/\s+/g, ' ').trim(),
  islands: [...document.querySelectorAll('.sm-island')].map(e => ({ id: e.dataset.island, done: e.dataset.done, total: e.dataset.total, full: e.classList.contains('done'), text: e.textContent.replace(/\s+/g, ' ').trim() })),
  segmentsLit: document.querySelectorAll('.sm-seg.lit').length,
  detail: document.querySelector('.sm-detail').textContent.replace(/\s+/g, ' ').trim(),
}));
const expectStars = { oracle_shape: ['1', '1'], measure_word: ['0', '0'], tone_3: ['0', '0'], couplet: ['1', '3'], compound_char: ['0', '0'], math20: ['1', '1'] };
check('lit stars reflect mastery buckets', Object.entries(expectStars).every(([k, [l, n]]) => lit.stars[k]?.lit === l && lit.stars[k]?.n === n && lit.stars[k].cls === (l === '1')), JSON.stringify(lit.stars));
check('summary counts 星印 3/6 · 小星 5/18', /星印 3\s*\/6/.test(lit.stats) && /小星 5\s*\/18/.test(lit.stats) && /星尘 ✨ 7/.test(lit.stats), lit.stats);
check('island progress chips match flags (main 4/7, west 1/3, east 0/4, north 0/4, south 0/4)', lit.islands.length === 5 && lit.islands[0]?.id === 'main' && lit.islands[0]?.done === '4' && lit.islands[0]?.total === '7' && !lit.islands[0]?.full && lit.islands[1]?.id === 'west' && lit.islands[1]?.done === '1' && lit.islands[1]?.total === '3' && !lit.islands[1]?.full && lit.islands[2]?.id === 'east' && lit.islands[2]?.done === '0' && lit.islands[2]?.total === '4' && lit.islands[3]?.id === 'north' && lit.islands[3]?.done === '0' && lit.islands[3]?.total === '4' && lit.islands[4]?.id === 'south' && lit.islands[4]?.done === '0' && lit.islands[4]?.total === '4', lit.islands.map(i => i.text).join(' | '));
check('constellation segments light between two lit neighbors', lit.segmentsLit === 0, `litSegs=${lit.segmentsLit}`); // 当前亮星两两不相邻 → 全暗；相邻亮星在下方单独验证
check('default detail picks first lit topic with mastery % & counts', /象形字/.test(lit.detail) && /已点亮 · 掌握度 50%/.test(lit.detail) && /练过 3 次 · 答对 2 次/.test(lit.detail), lit.detail);

// 点击已点亮星（3 星满掌握）→ 详情包含掌握度、练过次数、答对次数
await page.evaluate(() => document.querySelector('.sm-star[data-topic="couplet"]').dispatchEvent(new MouseEvent('click', { bubbles: true })));
await wait(200);
const d3 = await page.evaluate(() => document.querySelector('.sm-detail').textContent.replace(/\s+/g, ' ').trim());
check('clicking lit star shows mastery detail (100% · 4/4 · ★★★)', /对韵歌/.test(d3) && /已点亮 · 掌握度 100%/.test(d3) && /练过 4 次 · 答对 4 次/.test(d3) && /★★★/.test(d3), d3);
// 让相邻两颗星都亮：couplet + compound_char
await page.evaluate((now) => {
  const k = 'spirit_beast_save_v1';
  const s = JSON.parse(localStorage.getItem(k));
  s.mastery.compound_char = { correct: 4, attempts: 4, last: now };
  localStorage.setItem(k, JSON.stringify(s));
}, now);
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(2200);
await clickSel('#hud-star'); await wait(1200);
const seg = await page.evaluate(() => ({ litSegs: document.querySelectorAll('.sm-seg.lit').length, compound: document.querySelector('.sm-star[data-topic="compound_char"]')?.dataset.lit, litCount: document.querySelector('.sm-lit')?.textContent }));
check('constellation segments light only between two lit neighbors', seg.litSegs === 2 && seg.compound === '1' && seg.litCount === '4', JSON.stringify(seg));

check('no console errors', errors.length === 0, errors.slice(0, 3).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
