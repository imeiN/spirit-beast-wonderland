// 谜题物件物理回归：真刚体抛掷 → 落地弹跳 → 吸附落定；答错抖动不位移；音律珠弹簧过冲
// 注意：headless ~5fps，物理按 dt 推进，用状态轮询等待落定
import puppeteer from 'puppeteer-core';

const browser = await puppeteer.launch({
  executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  headless: 'new',
  args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=1280,800'],
});
const page = await browser.newPage();
await page.setViewport({ width: 1280, height: 800 });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
page.on('console', m => { if (m.type() === 'error' && !/favicon|404/.test(m.text())) errors.push(m.text()); });
const wait = ms => new Promise(r => setTimeout(r, ms));
const fails = [];
const check = (name, ok, extra = '') => { console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${extra ? ' · ' + extra : ''}`); if (!ok) fails.push(name); };
const pz = () => page.evaluate(() => window.__pzDebug);
const state = () => page.evaluate(() => JSON.parse(localStorage.getItem('spirit_beast_save_v1') || '{}'));

async function clickTarget(id) {
  const t = await page.evaluate(i => (window.__pzTargets || {})[i], id);
  if (!t) throw new Error('no 3D target: ' + id);
  await page.mouse.click(t.x, t.y);
  await wait(160);
}
async function waitPhase(kind, idx, phase, timeout = 20000) {
  const t0 = Date.now();
  let last = null;
  while (Date.now() - t0 < timeout) {
    const d = await pz();
    if (d && d[kind][idx]) {
      last = d[kind][idx];
      if (last.phase === phase) return last;
    }
    await wait(90);
  }
  return last;
}

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 });
await wait(450);
await page.evaluate(() => document.getElementById('btn-start').click());
await wait(700);

// ================= 祭坛：古画石 =================
await page.evaluate(() => window.__nav('puzzle', { puzzle: 'altar_oracle' }));
await wait(900);
const a0 = await pz();
check('altar stones start idle & static', a0 && a0.stones.length === 4 && a0.stones.every(s => s.phase === 'idle'), JSON.stringify(a0.stones.map(s => s.phase)));

// 答错：干扰项「月」(stone_1) → bowl_0 日碗：刚体不移动，只做视觉左右抖动后归位
const negBefore = a0.stones[1];
await clickTarget('stone_1'); await clickTarget('bowl_0');
let drift = 0, negBack = null;
for (let i = 0; i < 70; i++) {
  const s = (await pz()).stones[1];
  drift = Math.max(drift, Math.abs(s.x - negBefore.x));
  if (i > 4 && Math.abs(s.x - negBefore.x) < 0.012 && Math.abs(s.z - negBefore.z) < 0.012) { negBack = s; break; }
  await wait(60);
}
check('wrong answer shakes visually but body stays & returns', drift > 0.015 && !!negBack && negBack.phase === 'idle', `maxDrift=${drift.toFixed(3)} returned=${!!negBack}`);

// 正确：日(stone_2)→bowl_0，记录飞行/下落/吸附阶段
await clickTarget('stone_2'); await clickTarget('bowl_0');
const seen = new Set();
let st2 = null;
for (let i = 0; i < 90; i++) {
  const s = (await pz()).stones[2];
  seen.add(s.phase);
  st2 = s;
  if (s.phase === 'done') break;
  await wait(80);
}
check('stone passes fly→fall→settle→done phases', ['fly', 'fall', 'done'].every(p => seen.has(p)), [...seen].join('→'));
check('stone rests exactly in bowl (日→bowl_0)', st2 && st2.phase === 'done' && Math.abs(st2.x - (-2.05)) < 0.03 && Math.abs(st2.y - 0.56) < 0.03 && Math.abs(st2.z - (-1.83)) < 0.03 && Math.abs(st2.scale - 0.8) < 0.02,
  st2 ? `pos=(${st2.x.toFixed(2)},${st2.y.toFixed(2)},${st2.z.toFixed(2)}) scale=${st2.scale.toFixed(2)}` : 'no data');

// 山(stone_0)→bowl_1，水(stone_3)→bowl_2
await clickTarget('stone_0'); await clickTarget('bowl_1');
await clickTarget('stone_3'); await clickTarget('bowl_2');
const st0 = await waitPhase('stones', 0, 'done');
const st3 = await waitPhase('stones', 3, 'done');
check('山 lands in bowl_1', st0 && st0.phase === 'done' && Math.abs(st0.x - 0.0) < 0.03 && Math.abs(st0.y - 0.56) < 0.03 && Math.abs(st0.z - (-1.83)) < 0.03, st0 ? `(${st0.x.toFixed(2)},${st0.y.toFixed(2)},${st0.z.toFixed(2)})` : '');
check('水 lands in bowl_2', st3 && st3.phase === 'done' && Math.abs(st3.x - 2.05) < 0.03 && Math.abs(st3.y - 0.56) < 0.03 && Math.abs(st3.z - (-1.83)) < 0.03, st3 ? `(${st3.x.toFixed(2)},${st3.y.toFixed(2)},${st3.z.toFixed(2)})` : '');
check('altar flag set after solve', !!(await state()).world_flags?.altar_lit);
await page.screenshot({ path: '/tmp/pp_altar_done.png' });
// 等谜题完成后的自动回主世界计时器触发，避免它干扰下一场景
async function waitAutoReturn(timeout = 8000) {
  const t0 = Date.now();
  while (Date.now() - t0 < timeout) {
    if (await page.evaluate(() => !!window.__owDebug)) return true;
    await wait(100);
  }
  return false;
}
check('auto-return to overworld after altar', await waitAutoReturn());

// ================= 木桥：量词木块 =================
await page.evaluate(() => window.__nav('puzzle', { puzzle: 'bridge_balance' }));
await wait(900);
const b0 = await pz();
check('bridge blocks start idle', b0 && b0.blocks.length === 4 && b0.blocks.every(b => b.phase === 'idle'));
// 条(block_1)→slot_0，座(block_3)→slot_1
await clickTarget('block_1'); await clickTarget('slot_0');
await clickTarget('block_3'); await clickTarget('slot_1');
const bl1 = await waitPhase('blocks', 1, 'done');
const bl3 = await waitPhase('blocks', 3, 'done');
check('木块 lands on gap & hides (条→slot_0)', bl1 && bl1.phase === 'done' && bl1.visible === false && Math.abs(bl1.x) < 0.03 && Math.abs(bl1.y - 0.26) < 0.03 && Math.abs(bl1.z - (-0.8)) < 0.03, bl1 ? `(${bl1.x.toFixed(2)},${bl1.y.toFixed(2)},${bl1.z.toFixed(2)}) vis=${bl1.visible}` : 'no data');
check('木块 lands on gap & hides (座→slot_1)', bl3 && bl3.phase === 'done' && bl3.visible === false && Math.abs(bl3.x) < 0.03 && Math.abs(bl3.y - 0.26) < 0.03 && Math.abs(bl3.z - 0.8) < 0.03, bl3 ? `(${bl3.x.toFixed(2)},${bl3.y.toFixed(2)},${bl3.z.toFixed(2)}) vis=${bl3.visible}` : 'no data');
check('bridge flag set after solve', !!(await state()).world_flags?.bridge_repaired);
await page.screenshot({ path: '/tmp/pp_bridge_done.png' });
check('auto-return to overworld after bridge', await waitAutoReturn());

// ================= 音律：1D 弹簧-阻尼 =================
await page.evaluate(() => window.__nav('puzzle', { puzzle: 'sonic_minecart' }));
await wait(900);
const s0 = (await pz()).beads;
// 点一下「起」(post_0)：4→5 级，目标 0.68+4*0.52=2.76；应冲过头再回落
await clickTarget('post_0');
let maxBead0 = -1;
const traj = [];
for (let i = 0; i < 80; i++) {
  const b = (await pz()).beads;
  traj.push(b[0]);
  maxBead0 = Math.max(maxBead0, b[0]);
  if (i > 6 && Math.abs(b[0] - 2.76) < 0.012) { if (traj.length > 0 && Math.abs(traj[traj.length - 1] - 2.76) < 0.05) { /* settling */ } }
  await wait(60);
  if (i > 10 && Math.abs(b[0] - 2.76) < 0.02) break;
}
const finalBead0 = (await pz()).beads[0];
check('bead overshoots (spring-damper inertia)', maxBead0 > 2.78, `start=${s0[0]} peak=${maxBead0.toFixed(3)} target=2.76`);
check('bead settles back to target level', Math.abs(finalBead0 - 2.76) < 0.04, `final=${finalBead0}`);
check('other beads unaffected (still at 2.24)', (await pz()).beads.slice(1).every(y => Math.abs(y - 2.24) < 0.04), JSON.stringify((await pz()).beads));

console.log('ERRORS:', errors.length);
errors.slice(0, 8).forEach(e => console.log('  -', e));
console.log(fails.length ? `FAILED: ${fails.join(', ')}` : 'ALL PUZZLE PHYSICS CHECKS PASSED');
await browser.close();
process.exit(fails.length || errors.length ? 1 : 0);
