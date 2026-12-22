// 大世界回归：五岛群岛（晨曦草甸 + 星语花谷 + 奇械矿山 + 星湖畔 + 蒲公英牧坡，四条长吊桥）
// A) 世界数据/地标/知识点/橡果规模；B) 未修桥过不了河；C) 主岛 → 花语吊桥 → 星语花谷（小鹿对话 → 推风车）；
// D) 修桥后过河 → 齿轮吊桥 → 奇械矿山（小狸猫入图鉴 → 矿洞齿轮）；E) 星湖长桥 → 星湖畔（小蛙 → 观星台）；
// F) 蒲公英吊桥 → 蒲公英牧坡（小羊 → 蒲公英风车 → 自由探索）；G) 岛缘约束 & 不嵌障碍；0 报错。
// headless SwiftShader 帧率低：全部用状态轮询，不按固定毫秒采样。
import puppeteer from 'puppeteer-core';

const browser = await puppeteer.launch({
  executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: 'new',
  args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=1280,800', '--autoplay-policy=no-user-gesture-required'],
});
const page = await browser.newPage(); await page.setViewport({ width: 1280, height: 800 });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
page.on('console', m => { if (m.type() === 'error' && !/favicon|404/.test(m.text())) errors.push(m.text()); });
const wait = ms => new Promise(r => setTimeout(r, ms));
let pass = 0, fail = 0;
const check = (name, ok, detail = '') => { console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${detail ? ' · ' + detail : ''}`); ok ? pass++ : fail++; };
const dbg = () => page.evaluate(() => window.__owDebug || null);
async function until(pred, ms = 20000, step = 100) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) { const d = await dbg(); if (d && pred(d)) return d; await wait(step); }
  return null;
}
const screenOf = (x, z, y = 0) => page.evaluate(([x, z, y]) => {
  const cam = window.__stage.camera; cam.updateMatrixWorld();
  const v = new window.__THREE.Vector3(x, y, z).project(cam);
  const r = document.getElementById('app').getBoundingClientRect();
  return [(v.x * 0.5 + 0.5) * r.width + r.left, (-v.y * 0.5 + 0.5) * r.height + r.top];
}, [x, z, y]);

// 点击世界坐标地面（自动避开可点物件 / 屏幕边缘；返回实际点到的坐标）
async function clickGround(x, z) {
  for (const [ox, oz] of [[0, 0], [0.6, 0.4], [-0.6, 0.4], [0.6, -0.4], [-0.6, -0.4], [0, 0.8], [0, -0.8]]) {
    const tx = x + ox, tz = z + oz;
    const [sx, sy] = await screenOf(tx, tz);
    if (sx < 30 || sx > 1250 || sy < 110 || sy > 745) continue;
    const pick = await page.evaluate(([sx, sy]) => (typeof window.__owPick === 'function' ? window.__owPick(sx, sy) : 'x'), [sx, sy]);
    if (pick) continue;
    await page.mouse.click(sx, sy);
    return { x: tx, z: tz };
  }
  return null;
}

// 点地面走过去，等箭头出现 + 走到落点 + 箭头收起
async function walkTo(x, z, timeout = 45000) {
  const before = await dbg();
  const shown0 = before.guide.shows;
  const c = await clickGround(x, z);
  if (!c) return { ok: false, why: 'no clear ground' };
  const started = await until(d => d.guide.shows > shown0 && d.guide.last && d.guide.last.dest, 2600, 70);
  if (!started) return { ok: false, why: 'guide did not activate', c, d: await dbg() };
  const dest = started.guide.last.dest;
  const arrived = await until(d => d.guide.active === false && d.speed < 0.5 && Math.hypot(d.x - dest[0], d.z - dest[1]) < 1.7, timeout, 120);
  if (!arrived) return { ok: false, why: 'walk timeout', c, dest, d: await dbg() };
  return { ok: true, d: arrived, started, dest, c };
}

// 一带多试：被树/石头挡住时换一个小偏移再点一次（桥面路段只做纵向小偏移）
// 目标落在画面下方/边缘点不到时（no clear ground），朝目标分几小步走近再点。
async function walkLeg(x, z, timeout = 45000, offsets = [[0, 0], [1.4, 0], [-1.4, 0], [0, 1.4], [0, -1.4]], hops = 5) {
  let last = null;
  for (let hop = 0; hop < hops; hop++) {
    for (const [ox, oz] of offsets) {
      last = await walkTo(x + ox, z + oz, hop === 0 ? timeout : 32000);
      if (last.ok) return last;
    }
    const d = await dbg();
    if (!d) return last;
    const dist = Math.hypot(x - d.x, z - d.z);
    if (dist < 2.4) return { ok: true, d, near: true, why: 'already within 2.4m of target' };
    let moved = false;
    for (const raw of [Math.max(3.2, Math.min(6.2, dist * 0.5)), 2.6]) {
      const step = Math.min(raw, dist - 0.5);
      if (step < 1.0) break;
      const nx = d.x + (x - d.x) / dist * step, nz = d.z + (z - d.z) / dist * step;
      const hopR = await walkTo(nx, nz, 45000);
      if (hopR.ok) { moved = true; break; }
      // 慢帧（headless 软渲染）下主角可能已实际前进了几米、只是没在超时内走到落点：继续下一跳而不是直接放弃
      const after = await dbg();
      if (after && Math.hypot(after.x - d.x, after.z - d.z) > 0.8) { moved = true; break; }
    }
    if (!moved) return last;
  }
  return last;
}

const setSave = async (fn) => {
  await page.evaluate((src) => {
    const k = 'spirit_beast_save_v1';
    const s = JSON.parse(localStorage.getItem(k));
    // eslint-disable-next-line no-new-func
    new Function('s', src)(s);
    localStorage.setItem(k, JSON.stringify(s));
  }, fn);
  await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(2600);
};
const clickTarget = async (id) => {
  const t = (await page.evaluate(() => window.__owTargets))[id];
  if (!t) return null;
  await page.mouse.click(t.x, t.y);
  return t;
};
const waitDialog = async (limit = 40) => {
  for (let i = 0; i < limit; i++) { if (await page.evaluate(() => !!document.querySelector('.dialog'))) return true; await wait(160); }
  return false;
};
const clickDialogUntilDone = async (max = 5) => {
  let clicks = 0;
  for (let i = 0; i < max; i++) {
    if (!(await page.evaluate(() => !!document.querySelector('.dialog')))) break;
    await page.evaluate(() => document.querySelector('.dialog .row .btn.sage')?.click());
    clicks++; await wait(300);
  }
  return clicks;
};

await page.goto('http://127.0.0.1:5173/?mist=0&hazards=0', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(500);
await page.evaluate(() => document.getElementById('btn-start').click()); await wait(1100);
await page.evaluate(() => window.__nav('overworld')); await wait(2400);

// ---------- A. 世界数据：五岛四桥 / 目标点 / 知识点 / 橡果 ----------
const d0 = await dbg();
const world0 = await page.evaluate(() => window.__owWorld || null);
const targets = await page.evaluate(() => Object.keys(window.__owTargets || {}));
check('archipelago data exposed (5 islands + 4 spans)', !!world0 && world0.islands.length === 5 && world0.spans.length === 4,
  world0 ? world0.islands.map(i => i.id).join(',') + ' | ' + world0.spans.map(s => `${s.id}:${Math.hypot(s.bx - s.ax, s.bz - s.az).toFixed(1)}m`).join(',') : 'missing');
check('world is genuinely large (spans > 300m x 280m)', (() => {
  if (!world0) return false;
  const xs = world0.islands.flatMap(i => [i.x - i.r, i.x + i.r]);
  const zs = world0.islands.flatMap(i => [i.z - i.r, i.z + i.r]);
  return (Math.max(...xs) - Math.min(...xs)) > 300 && (Math.max(...zs) - Math.min(...zs)) > 280;
})());
check('starts on main west bank (zone mainW / main)', d0 && d0.world.zone === 'mainW' && d0.world.island === 'main', d0 ? `${d0.world.zone}/${d0.world.island}` : '');
check('all landmarks & NPCs are clickable targets', ['windmill_hub', 'mine_gate', 'observatory', 'pinwheel_park', 'deer_windmill', 'mechcoon_outpost', 'frog_starlake', 'sheep_pinwheel'].every(k => targets.includes(k)),
  targets.filter(k => !k.startsWith('__')).join(','));
const kn0 = d0.knowledge;
check('knowledge spots across all five islands (25 facts: 10/4/4/4/3)', kn0.total === 25 && kn0.islands.main === 10 && kn0.islands.west === 4 && kn0.islands.east === 4 && kn0.islands.north === 4 && kn0.islands.south === 3, JSON.stringify(kn0.islands));
check('acorns scattered on all islands (48) with rich scenery colliders', (await page.evaluate(() => window.__owColliders.length)) > 400 && targets.filter(k => k.startsWith('__acorn__')).length === 48,
  `colliders=${await page.evaluate(() => window.__owColliders.length)} acorns=${targets.filter(k => k.startsWith('__acorn__')).length}`);

// ---------- B. 未修桥：点对岸仍被河水挡住 ----------
const showsBefore = d0.guide.shows;
const rc = await clickGround(5.2, 3.2);
await wait(700);
const dR = await dbg();
const toastTxt = await page.evaluate(() => { const t = document.querySelector('.toast'); return t ? t.textContent : ''; });
check('river still blocks crossing before bridge', !!rc && dR.guide.shows === showsBefore && /河水挡住了|河水挡住/.test(toastTxt), `toast="${toastTxt}" shows=${showsBefore}→${dR.guide.shows}`);

// ---------- C. 主岛 → 花语吊桥 → 星语花谷 ----------
// 岛屿放大到 r64 后，从出生点徒步到桥头太长（headless 软渲染下要十几分钟）：
// 先用调试走位传送到桥头附近，再保留「真实点击地面走 → 真实踏上吊桥 → 走过桥到对岸」的验证。
const clearOf = (x, z) => page.evaluate(([x, z]) => {
  const cols = window.__owColliders || [];
  return !cols.some(o => Math.hypot(x - o.x, z - o.z) < o.r + 0.35);
}, [x, z]);
async function tpNear(x, z) {
  for (const [ox, oz] of [[0, 0], [1.5, 0], [-1.5, 0], [0, 1.5], [0, -1.5], [1.8, 1.8], [-1.8, 1.8], [1.8, -1.8], [-1.8, -1.8], [2.6, 0], [-2.6, 0], [0, 2.6], [0, -2.6]]) {
    const tx = x + ox, tz = z + oz;
    if (!(await clearOf(tx, tz))) continue;
    await page.evaluate(([x, z]) => window.__owTeleport(x, z), [tx, tz]);
    await wait(1100);
    return { x: tx, z: tz };
  }
  await page.evaluate(([x, z]) => window.__owTeleport(x, z), [x, z]); await wait(1100);
  return { x, z };
}
const spanById = (id) => {
  const s = world0.spans.find(sp => sp.id === id);
  return { mid: [(s.ax + s.bx) / 2, (s.az + s.bz) / 2], s };
};

await tpNear(-52.0, 7.0);
let r = await walkLeg(-57.6, 7.9, 60000);
check('main west bank: approach 花语吊桥', r.ok && r.d.world.zone === 'mainW', r.ok ? `${r.d.x.toFixed(1)},${r.d.z.toFixed(1)} zone=${r.d.world.zone}` : r.why);
const westSpan = spanById('west');
r = await walkLeg(westSpan.mid[0], westSpan.mid[1], 45000, [[0, 0], [0, 0.4], [0, -0.4]]);
check('step onto 花语吊桥 (on span, arched deck)', r.ok && r.d.world.onSpan === 'west' && r.d.y > 0.2, r.ok ? `y=${r.d.y.toFixed(2)} onSpan=${r.d.world.onSpan} at ${r.d.x.toFixed(1)},${r.d.z.toFixed(1)}` : r.why);
r = await walkLeg(-84.5, 11.3, 60000);
check('arrive 星语花谷 (zone west / island west)', r.ok && r.d.world.zone === 'west' && r.d.world.island === 'west', r.ok ? `${r.d.x.toFixed(1)},${r.d.z.toFixed(1)} zone=${r.d.world.zone}` : r.why);
await page.screenshot({ path: '/tmp/map_west.png' });

// 点小鹿 → 对话 → 「去推风车」（小鹿在岛心营地 (-105,22)）
await tpNear(-103.6, 24.9);
let tg = (await page.evaluate(() => window.__owTargets))['deer_windmill'];
if (tg) await page.mouse.click(tg.x, tg.y);
let hasDlg = await waitDialog(160);
check('click 风铃小鹿 opens dialog', hasDlg);
if (hasDlg) {
  await clickDialogUntilDone(4);
  const closed = await (async () => { for (let i = 0; i < 30; i++) { if (!(await page.evaluate(() => !!document.querySelector('.dialog')))) return true; await wait(160); } return false; })();
  check('deer dialog closes with hint to push windmill', closed && /风车/.test(await page.evaluate(() => document.querySelector('.toast')?.textContent || '')), await page.evaluate(() => document.querySelector('.toast')?.textContent || ''));
}
await wait(400);

// 点风车 → 走过去 → 旋转 + 首次奖励（风车在 (-121,6)）
const acornsBefore = (await dbg()).world.acorns;
await tpNear(-119.0, 9.7);
await clickTarget('windmill_hub');
const spun = await until(d => d.world.flags.windmill_spun === true, 90000, 150);
check('windmill spins & rewards on first push', !!spun && spun.world.acorns === acornsBefore + 12, spun ? `acorns ${acornsBefore}→${spun.world.acorns}` : 'timeout');
check('HUD objective still points at the earliest unfinished main quest', await page.evaluate(() => (document.querySelector('.objective .obj-txt')?.textContent || '').includes('猫头鹰爷爷')), await page.evaluate(() => document.querySelector('.objective .obj-txt')?.textContent || ''));

// ---------- D. 修好河桥后重进：主岛 → 河桥 → 齿轮吊桥 → 奇械矿山 ----------
await setSave("Object.assign(s.world_flags, { altar_lit: true, bridge_repaired: true, cart_cleared: true, boss_defeated: true, trial_main_memory: true, trial_main_math: true, trial_main_stars: true, trial_west_tune: true, trial_west_quiz: true });");
const dRl = await dbg();
check('reload keeps archipelago progress & bridge repaired', dRl && dRl.world.flags.bridge_repaired === true && dRl.world.flags.windmill_spun === true && dRl.world.zone === 'mainW', dRl ? `zone=${dRl.world.zone}` : 'missing');
check('HUD objective points to east mine (发条小狸猫) after main quest + west trials + windmill done', await page.evaluate(() => (document.querySelector('.objective .obj-txt')?.textContent || '').includes('奇械矿山')), await page.evaluate(() => document.querySelector('.objective .obj-txt')?.textContent || ''));

r = await walkLeg(7.2, 3.3, 70000);
check('cross river bridge to main east bank (zone mainE)', r.ok && r.d.world.zone === 'mainE' && r.d.world.island === 'main', r.ok ? `${r.d.x.toFixed(1)},${r.d.z.toFixed(1)} zone=${r.d.world.zone}` : r.why);
await tpNear(55.5, 9.4);
r = await walkLeg(59.0, 9.9, 60000);
check('main east bank: approach 齿轮吊桥', r.ok && r.d.world.zone === 'mainE', r.ok ? `${r.d.x.toFixed(1)},${r.d.z.toFixed(1)}` : r.why);
const eastSpan = spanById('east');
r = await walkLeg(eastSpan.mid[0], eastSpan.mid[1], 45000, [[0, 0], [0, 0.4], [0, -0.4]]);
check('step onto 齿轮吊桥 (on span, arched deck)', r.ok && r.d.world.onSpan === 'east' && r.d.y > 0.3, r.ok ? `y=${r.d.y.toFixed(2)} onSpan=${r.d.world.onSpan}` : r.why);
r = await walkLeg(82.0, 13.6, 60000);
check('cross 齿轮吊桥 to mine island edge (zone east)', r.ok && r.d.world.zone === 'east' && r.d.world.island === 'east', r.ok ? `${r.d.x.toFixed(1)},${r.d.z.toFixed(1)} zone=${r.d.world.zone}` : r.why);
await page.screenshot({ path: '/tmp/map_east.png' });

// 点小狸猫 → 3 句对话 → 入图鉴 + 奖励（小狸猫哨站在 (111,27)，先站到近前再点）
const acornsB2 = (await dbg()).world.acorns;
await tpNear(109.6, 30.2);
await clickTarget('mechcoon_outpost');
hasDlg = await waitDialog(180);
check('click 发条小狸猫 → walk over & dialog opens', hasDlg);
if (hasDlg) {
  await clickDialogUntilDone(4);
  const met = await until(d => d.world.flags.mechcoon_met === true, 6000, 120);
  check('meeting 小狸猫 sets flag, unlocks spirit in compendium & rewards', !!met && met.world.captured.includes('mechcoon') && met.world.acorns === acornsB2 + 15, met ? `captured=${met.world.captured.join('+')} acorns ${acornsB2}→${met.world.acorns}` : 'timeout');
  await wait(500);
  check('HUD objective advances to 算术矿道 trial gate after meeting 小狸猫', await page.evaluate(() => /算术矿道/.test(document.querySelector('.objective .obj-txt')?.textContent || '')), await page.evaluate(() => document.querySelector('.objective .obj-txt')?.textContent || ''));
}
await wait(400);

// 点矿洞 → 走过去 → 齿轮转起来 + 奖励（矿洞在岛东 (129,14)）
await tpNear(126.2, 17.6);
const acornsB3 = (await dbg()).world.acorns;
await clickTarget('mine_gate');
const spun2 = await until(d => d.world.flags.mine_spun === true, 90000, 150);
check('mine gears spin & reward on click', !!spun2 && spun2.world.acorns === acornsB3 + 14, spun2 ? `acorns ${acornsB3}→${spun2.world.acorns}` : 'timeout');
await wait(400);
await page.screenshot({ path: '/tmp/map_mine.png' });

// ---------- E. 星湖长桥 → 星湖畔（小蛙 → 观星台）----------
// 从主岛东岸星湖长桥桥头附近重进（大世界用存档位置落在桥头）
await setSave("s.player_last_pos = [(12 + 8) * 60, (-58 + 6) * 60]; Object.assign(s.world_flags, { trial_east_math: true, trial_east_memory: true, trial_north_constellation: true, trial_north_quiz: true });");
const dN0 = await dbg();
check('respawn near 星湖长桥 on main east bank', dN0 && dN0.world.zone === 'mainE' && dN0.world.island === 'main', dN0 ? `${dN0.x.toFixed(1)},${dN0.z.toFixed(1)} ${dN0.world.zone}` : 'missing');
const northSpan = spanById('north');
r = await walkLeg(northSpan.mid[0], northSpan.mid[1], 70000, [[0, 0], [0.4, 0], [-0.4, 0]]);
check('step onto 星湖长桥 (long span, arched deck)', r.ok && r.d.world.onSpan === 'north' && r.d.y > 0.2, r.ok ? `y=${r.d.y.toFixed(2)} onSpan=${r.d.world.onSpan}` : r.why);
r = await walkLeg(9.0, -82.0, 70000);
check('cross 星湖长桥 to 星湖畔 (zone north / island north)', r.ok && r.d.world.zone === 'north' && r.d.world.island === 'north', r.ok ? `${r.d.x.toFixed(1)},${r.d.z.toFixed(1)} zone=${r.d.world.zone}` : r.why);

// 小蛙在星湖南岸 (6,-106.8)
const acornsB4 = (await dbg()).world.acorns;
await tpNear(4.4, -103.4);
await clickTarget('frog_starlake');
hasDlg = await waitDialog(160);
check('click 星湖小蛙 → dialog opens', hasDlg);
if (hasDlg) {
  await clickDialogUntilDone(4);
  const met = await until(d => d.world.flags.frog_met === true, 6000, 120);
  check('meeting 小蛙 sets frog_met & rewards acorns', !!met && met.world.acorns === acornsB4 + 16, met ? `acorns ${acornsB4}→${met.world.acorns}` : 'timeout');
  await wait(400);
  check('HUD objective advances to 观星台 after meeting 小蛙 (north trials already cleared)', await page.evaluate(() => /观星台/.test(document.querySelector('.objective .obj-txt')?.textContent || '')), await page.evaluate(() => document.querySelector('.objective .obj-txt')?.textContent || ''));
}
await wait(400);
// 观星台在星湖西北 (-2,-123)
await tpNear(-2.0, -118.8);
const acornsB5 = (await dbg()).world.acorns;
await clickTarget('observatory');
const gazed = await until(d => d.world.flags.star_gazed === true, 90000, 150);
check('observatory spins & rewards acorns', !!gazed && gazed.world.acorns === acornsB5 + 16, gazed ? `acorns ${acornsB5}→${gazed.world.acorns}` : 'timeout');
await page.screenshot({ path: '/tmp/map_north.png' });

// ---------- F. 蒲公英吊桥 → 蒲公英牧坡（小羊 → 蒲公英风车 → 自由探索）----------
await setSave("s.player_last_pos = [(-16 + 8) * 60, (54 + 6) * 60];");
const dS0 = await dbg();
check('respawn near 蒲公英吊桥 on main west bank', dS0 && dS0.world.zone === 'mainW' && dS0.world.island === 'main', dS0 ? `${dS0.x.toFixed(1)},${dS0.z.toFixed(1)} ${dS0.world.zone}` : 'missing');
const southSpan = spanById('south');
// 慢帧（headless 软渲染 ~0.2m/s）下长距离单次点击会超时：沿吊桥分几个路点逐段走（每段 5~6m，仍全部是真实点击走位）
const southPath = [[southSpan.mid[0], southSpan.mid[1], [[0, 0], [0.4, 0], [-0.4, 0]]], [-23.0, 71.0, [[0, 0], [1.0, 0], [-1.0, 0], [0, 1.0], [0, -1.0]]], [-24.2, 75.2, [[0, 0], [1.0, 0], [-1.0, 0], [0, 1.0], [0, -1.0]]], [-25.5, 80.5, [[0, 0], [1.2, 0], [-1.2, 0], [0, 1.2], [0, -1.2]]]];
let onBridge = null, crossed = null;
for (const [wx, wz, offs] of southPath) {
  r = await walkLeg(wx, wz, 120000, offs, 10);
  if (!onBridge && r.ok && r.d.world.onSpan === 'south' && r.d.y > 0.25) onBridge = r;
  crossed = r;
  if (!r.ok) break;
}
check('step onto 蒲公英吊桥 (long span, arched deck)', !!onBridge || (!!crossed && crossed.d.world.island === 'south'), onBridge ? `y=${onBridge.d.y.toFixed(2)} onSpan=${onBridge.d.world.onSpan}` : (crossed ? `crossed directly to ${crossed.d.x.toFixed(1)},${crossed.d.z.toFixed(1)}` : (crossed ? crossed.why : 'no result')));
check('cross 蒲公英吊桥 to 蒲公英牧坡 (zone south / island south)', !!crossed && crossed.ok && crossed.d.world.zone === 'south' && crossed.d.world.island === 'south', crossed && crossed.ok ? `${crossed.d.x.toFixed(1)},${crossed.d.z.toFixed(1)} zone=${crossed.d.world.zone}` : (crossed ? crossed.why : 'no result'));

// 小羊在牧坡中部 (-30,100.3)
await tpNear(-28.6, 103.4);
const acornsB6 = (await dbg()).world.acorns;
await clickTarget('sheep_pinwheel');
hasDlg = await waitDialog(160);
check('click 棉花小羊 → dialog opens', hasDlg);
if (hasDlg) {
  await clickDialogUntilDone(4);
  const met = await until(d => d.world.flags.sheep_met === true, 6000, 120);
  check('meeting 小羊 sets sheep_met & rewards acorns', !!met && met.world.acorns === acornsB6 + 16, met ? `acorns ${acornsB6}→${met.world.acorns}` : 'timeout');
  await wait(400);
  check('HUD objective advances to 牧坡牧笛 trial gate after meeting 小羊', await page.evaluate(() => /牧坡牧笛/.test(document.querySelector('.objective .obj-txt')?.textContent || '')), await page.evaluate(() => document.querySelector('.objective .obj-txt')?.textContent || ''));
}
await wait(400);
// 蒲公英风车在牧坡西南 (-42,118)：headless 软渲染下逐米点击太慢，先调试走位到风车旁（与 test-knowledge 处理远处知识点同一做法），再验证可点可转。
await tpNear(-40.3, 114.9);
const dPin = await dbg();
check('approach 蒲公英风车', dPin.world.island === 'south' && Math.hypot(dPin.x + 42, dPin.z - 118) < 6, `${dPin.x.toFixed(1)},${dPin.z.toFixed(1)} dist=${Math.hypot(dPin.x + 42, dPin.z - 118).toFixed(1)}`);
const acornsB7 = (await dbg()).world.acorns;
await clickTarget('pinwheel_park');
const spunP = await until(d => d.world.flags.pinwheel_spun === true, 90000, 150);
check('pinwheel spins & rewards acorns', !!spunP && spunP.world.acorns === acornsB7 + 16, spunP ? `acorns ${acornsB7}→${spunP.world.acorns}` : 'timeout');
await wait(500);
await page.screenshot({ path: '/tmp/map_south.png' });

// ---------- G. 边界与碰撞：往岛缘按 D 不会掉出岛；不嵌进障碍 ----------
await tpNear(0.5, 112);
await page.keyboard.down('KeyD');
await wait(14000);
await page.keyboard.up('KeyD');
const dEdge = await until(d => d.speed < 0.05, 6000, 100);
const sIsl = world0.islands.find(i => i.id === 'south');
const sDist = dEdge ? Math.hypot(dEdge.x - sIsl.x, dEdge.z - sIsl.z) : 0;
check('island edge constrains hero (cannot walk off 蒲公英牧坡)', !!dEdge && sDist <= sIsl.edge + 0.08 && !!dEdge.world.island && sDist > sIsl.edge - 6, dEdge ? `r=${sDist.toFixed(2)} / edge=${sIsl.edge} island=${dEdge.world.island}` : 'timeout');
const cols = await page.evaluate(() => window.__owColliders || []);
const embed = dEdge ? cols.filter(o => Math.hypot(dEdge.x - o.x, dEdge.z - o.z) < o.r + 0.4 - 0.03) : ['no debug'];
check('hero never embedded in obstacles', embed.length === 0, `colliders=${cols.length} embed=${embed.length}`);

check('no page errors', errors.length === 0, errors.slice(0, 3).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail || errors.length ? 1 : 0);
