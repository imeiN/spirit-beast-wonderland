// 角色动作系统回归：待机/走跑步态（对角摆臂+起伏+前倾）/停步回站姿/跳跃收腿举臂/NPC 挥手+主角点头/战斗思考→施法→Boss 受击
// headless SwiftShader ~5fps，全部用状态轮询（__owDebug.pose / npcAct / __battleDebug）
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
const dbg = () => page.evaluate(() => window.__owDebug || null);
const bdbg = () => page.evaluate(() => window.__battleDebug || null);
async function waitFor(fn, pred, ms = 12000, step = 200) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) {
    const d = await fn();
    if (d && pred(d)) return d;
    await wait(step);
  }
  return null;
}
async function sample(fn, ms, step = 200) {
  const arr = [];
  const t0 = Date.now();
  while (Date.now() - t0 < ms) {
    const d = await fn();
    if (d) arr.push(d);
    await wait(step);
  }
  return arr;
}

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 });
await wait(450);
await page.evaluate(() => document.getElementById('btn-start').click());
await wait(1100);

// 1. 待机：无动作、速度权重≈0、四肢在站姿附近
const idle = await waitFor(dbg, d => d.pose && d.pose.speedN < 0.05, 4000);
check('debug exposes pose/action', !!idle && !!idle.pose, idle ? `armL=${idle.pose.armL}` : '');
const p0 = idle.pose;
check('idle: no action, standing pose', p0.action === '' && Math.abs(p0.armL) < 0.22 && Math.abs(p0.legL) < 0.16 && Math.abs(p0.armZL) < 0.35,
  `armL=${p0.armL} legL=${p0.legL} armZL=${p0.armZL}`);

// 2. 行走：W 按住 → 对角摆臂（左臂与左腿反相）、左右臂反相、身体前倾、上下起伏
await page.keyboard.down('KeyW');
const walkRaw = await sample(dbg, 4200, 200);
await page.keyboard.up('KeyW');
const wk = walkRaw.map(d => d.pose).filter(p => p.speedN > 0.6);
const armL = wk.map(p => p.armL), armR = wk.map(p => p.armR), legL = wk.map(p => p.legL);
const span = (a) => Math.max(...a) - Math.min(...a);
check('walk: limbs swing (armL amplitude)', wk.length >= 3 && span(armL) > 0.4, `samples=${wk.length} armL range=${span(armL).toFixed(2)}`);
const diag = wk.filter(p => Math.abs(p.armL) > 0.1);
const diagOk = diag.length > 0 && diag.every(p => p.armL * p.legL < 0);
check('walk: diagonal gait (left arm opposite left leg)', diagOk, diag.slice(0, 4).map(p => `${p.armL}/${p.legL}`).join(' '));
const opp = diag.every(p => p.armL * p.armR < 0);
check('walk: left/right arms counter-swing', opp, diag.slice(0, 3).map(p => `${p.armL}/${p.armR}`).join(' '));
const leanAvg = wk.reduce((s, p) => s + p.lean, 0) / Math.max(1, wk.length);
check('walk: body leans forward', leanAvg > 0.035, `avg lean=${leanAvg.toFixed(3)}`);
check('walk: vertical bounce', span(wk.map(p => p.hopY)) > 0.025, `hop range=${span(wk.map(p => p.hopY)).toFixed(3)}`);
const phases = wk.map(p => p.phase);
check('walk: gait phase advances', phases[phases.length - 1] > phases[0] + 0.5, `${phases[0]} → ${phases[phases.length - 1]}`);

// 3. 停步：速度权重衰减，四肢回站姿
const stopped = await waitFor(dbg, d => d.pose.speedN < 0.05, 12000, 200);
await wait(600);
const rest = (await dbg()).pose;
check('stop: blends back to standing pose', !!stopped && Math.abs(rest.armL) < 0.22 && Math.abs(rest.legL) < 0.16 && Math.abs(rest.lean) < 0.04,
  `armL=${rest.armL} legL=${rest.legL} lean=${rest.lean} speedN=${rest.speedN}`);

// 4. 跳跃：腾空时收腿 + 双臂抬起（armZL 明显变大）
await page.keyboard.press('Space');
let apexAir = 0, airArmZL = 0, airLeg = 0;
const tJump = Date.now();
while (Date.now() - tJump < 9000) {
  const d = await dbg();
  if (d && d.pose) {
    if (d.pose.air > 0.3) {
      apexAir = Math.max(apexAir, d.pose.air);
      if (Math.abs(d.pose.armZL) > Math.abs(airArmZL)) { airArmZL = d.pose.armZL; airLeg = d.pose.legL; }
    }
    if (apexAir > 0.3 && d.grounded && d.pose.air < 0.12) break;
  }
  await wait(90);
}
check('jump: arms lift out while airborne', apexAir > 0.3 && Math.abs(airArmZL) > 0.6, `air=${apexAir.toFixed(2)} armZL=${airArmZL.toFixed(2)}`);
check('jump: legs tuck in air', Math.abs(airLeg) > 0.15, `legL=${airLeg}`);
await waitFor(dbg, d => d.grounded && d.pose.air < 0.1, 12000, 200);

// 5. 点猫头鹰（重新进主世界，从出生点出发避免走太远） → 走路到跟前 → 猫头鹰挥手 + 主角点头 + 对话框头像
await page.evaluate(() => window.__nav('overworld'));
await wait(1600);
// 大岛放大后猫头鹰祭坛在主岛中西部 (-16,-32.5)，离出生点 ~40m：先调试走位到祭坛南侧 ~2.5m 再真实点击
await page.evaluate(() => window.__owTeleport && window.__owTeleport(-16.6, -30.0));
await wait(1300);
const tgt = await page.evaluate(() => (window.__owTargets || {}).owl_altar);
check('owl target exposed', !!tgt);
let sawWave = false, sawNod = false, dlgOpened = false;
if (tgt) {
  await page.mouse.click(tgt.x, tgt.y);
  const t0 = Date.now();
  while (Date.now() - t0 < 50000) {
    const d = await dbg();
    if (d && d.npcAct && d.npcAct.owl === 'wave') sawWave = true;
    if (d && d.pose && d.pose.action === 'nod') sawNod = true;
    dlgOpened = await page.evaluate(() => !!document.querySelector('.dialog'));
    if (dlgOpened && sawWave) break;
    await wait(200);
  }
  if (!dlgOpened) dlgOpened = await page.evaluate(() => !!document.querySelector('.dialog'));
}
check('NPC waves when dialogue opens', sawWave, `sawWave=${sawWave}`);
check('hero nods in reply', sawNod, `sawNod=${sawNod}`);
check('dialog opens with avatar canvas', dlgOpened && await page.evaluate(() => !!document.querySelector('.dialog .avatar canvas')));
await page.evaluate(() => document.querySelector('.dialog .row .btn.ghost')?.click());

// 6. Boss 战：开场张盾 → 选卡托腮思考 → 取消回站姿 → 答对施法 → Boss 受击后仰
await page.evaluate(() => window.__nav('battle'));
const b0 = await waitFor(bdbg, d => !!d.hero, 8000);
check('battle debug exposed', !!b0);
const shout = await waitFor(bdbg, d => d.boss.action === 'shout', 4000);
check('boss opening shout', !!shout, shout ? `boss=${shout.boss.action}` : `boss=${b0 && b0.boss.action}`);

await page.evaluate(() => document.querySelector('.skill-card')?.click());
const think = await waitFor(bdbg, d => d.hero.action === 'think', 5000);
check('hero thinks while choosing rune', !!think, think ? `armR=${think.hero.armR}` : '');
await page.evaluate(() => document.querySelector('#s-cancel')?.click());
const cancelled = await waitFor(bdbg, d => d.hero.action === '', 4000);
check('cancel clears think pose', !!cancelled);

await page.evaluate(() => document.querySelector('.skill-card')?.click());
await waitFor(bdbg, d => d.hero.action === 'think', 5000);
async function tapTile(text) {
  await page.evaluate((tx) => {
    const t = [...document.querySelectorAll('#s-runes .tile')].find(el => el.textContent.trim() === tx);
    if (t) t.click();
  }, text);
}
async function tapSlot(i) {
  await page.evaluate((i) => document.querySelectorAll('#s-slots .slot')[i]?.click(), i);
}
await tapTile('雨'); await tapSlot(0);
await tapTile('树'); await tapSlot(1);
const cast = await waitFor(bdbg, d => d.hero.action === 'cast', 6000);
check('hero casts spell after correct answer', !!cast, cast ? `armZL=${cast.hero.armZL}` : '');
const staggered = await waitFor(bdbg, d => d.boss.action === 'stagger', 6000);
check('boss staggers on hit', !!staggered, staggered ? `boss lean=${staggered.boss.lean}` : '');

console.log('ERRORS:', errors.length);
errors.slice(0, 8).forEach(e => console.log('  -', e));
console.log(fails.length ? `FAILED: ${fails.join(', ')}` : 'ALL ANIMATION CHECKS PASSED');
await browser.close();
process.exit(fails.length || errors.length ? 1 : 0);
