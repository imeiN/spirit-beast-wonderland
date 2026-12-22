// 战斗演出回归：面对面站位 / 蓄力→前冲推掌(同步法珠发射)→收势回位 / 云兽受击击退回位 / 偶数回合缓过神张盾 / 击败晕眩→金乌飞出
import puppeteer from 'puppeteer-core';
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
const bdbg = () => page.evaluate(() => window.__battleDebug || null);
async function until(pred, ms = 15000, step = 60) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) { const d = await bdbg(); if (d && pred(d)) return d; await wait(step); }
  return null;
}

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(500);
await page.evaluate(() => document.getElementById('btn-start').click()); await wait(1100);
await page.evaluate(() => window.__nav('battle')); await wait(1100);

// 1. 面对面站位：主角朝 +x、云兽朝 -x（各偏 20° 面向镜头），且互相面对
const b0 = await until(d => !!d.hero, 6000);
const hf = { x: Math.sin(b0.faceHero), z: Math.cos(b0.faceHero) };
const bf = { x: Math.sin(b0.faceBoss), z: Math.cos(b0.faceBoss) };
const toBoss = { x: b0.bossPos[0] - b0.heroPos[0], z: b0.bossPos[1] - b0.heroPos[1] };
const toHero = { x: -toBoss.x, z: -toBoss.z };
const len = Math.hypot(toBoss.x, toBoss.z);
const cosHero = (hf.x * toBoss.x + hf.z * toBoss.z) / len, cosBoss = (bf.x * toHero.x + bf.z * toHero.z) / len;
check('hero & boss face each other (3/4 stance)', Math.abs(b0.faceHero) > 0.9 && Math.abs(b0.faceBoss) > 0.9 && b0.faceHero * b0.faceBoss < 0 && cosHero > 0.85 && cosBoss > 0.85,
  `faceH=${b0.faceHero.toFixed(2)} faceB=${b0.faceBoss.toFixed(2)} cos=${cosHero.toFixed(2)}/${cosBoss.toFixed(2)}`);
check('boss opening taunt (shout)', b0.boss.action === 'shout' || !!(await until(d => d.boss.action === 'shout', 3000)), `boss=${b0.boss.action}`);

async function solve(cardIdx, pairs) {
  await until(d => !d.casting && d.victoryPhase < 0, 8000);
  await page.evaluate(i => { document.querySelectorAll('.skill-card')[i]?.click(); }, cardIdx);
  for (let i = 0; i < 60; i++) { await wait(100); if (await page.evaluate(() => !!document.getElementById('s-runes'))) break; }
  for (const [text, slot] of pairs) {
    await page.evaluate(tx => { const t = [...document.querySelectorAll('#s-runes .tile')].find(e => e.textContent.trim() === tx); t && t.click(); }, text);
    await wait(100);
    await page.evaluate(si => document.querySelectorAll('#s-slots .slot')[si]?.click(), slot);
    await wait(130);
  }
}

// 2. 第 1 发对韵之风：蓄力后坐 → 前冲推掌（同步发射）→ 收势回位
await solve(0, [['雨', 0], ['树', 1]]);
const wind = await until(d => d.hero.action === 'cast' && d.hero.variant === 'fire_couplet' && d.hero.t >= 0.30 && d.hero.t < 0.52, 12000, 40);
check('windup: hero leans back & gathers (cast phase 1)', !!wind && wind.hero.lean < -0.1 && wind.heroPos[0] < -4.2 && wind.vfx.projs === 1,
  wind ? `t=${wind.hero.t} lean=${wind.hero.lean} x=${wind.heroPos[0]} projs=${wind.vfx.projs}` : 'timeout');
const lunge = await until(d => d.hero.action === 'cast' && d.hero.t >= 0.66 && d.hero.t < 0.9, 12000, 40);
check('thrust: hero lunges toward boss while orb flies', !!lunge && lunge.heroPos[0] > -3.6 && lunge.hero.lean > 0.2 && lunge.vfx.impacts >= 0,
  lunge ? `t=${lunge.hero.t} x=${lunge.heroPos[0]} lean=${lunge.hero.lean}` : 'timeout');
const hit1 = await until(d => d.vfx.impacts === 1 && d.boss.action === 'stagger' && d.boss.t >= 0.12, 8000, 40);
check('boss hit: staggers back & is knocked away from hero', !!hit1 && hit1.boss.lean < -0.15 && hit1.bossPos[0] > 4.35, hit1 ? `bossX=${hit1.bossPos[0]} lean=${hit1.boss.lean}` : 'timeout');
const back1 = await until(d => d.hero.action === '' && d.boss.action === '' && Math.abs(d.heroPos[0] + 4.1) < 0.03 && Math.abs(d.bossPos[0] - 4.1) < 0.03, 14000, 80);
check('after cast: both return to their home marks', !!back1, back1 ? `heroX=${back1.heroPos[0]} bossX=${back1.bossPos[0]}` : 'timeout');

// 3. 第 2 发合字晨光：受击 → 缓过神后自己撑起雾盾（shout:shield）
await solve(1, [['亻', 0], ['木', 1]]);
const hit2 = await until(d => d.vfx.impacts === 2, 12000);
check('light: boss staggers then pending shield raise', !!hit2 && hit2.shield === true, hit2 ? `shield=${hit2.shield}` : 'timeout');
const raise = await until(d => d.boss.action === 'shout' && d.boss.variant === 'shield', 14000, 40);
check('boss recovers and raises mist shield (shout:shield)', !!raise && raise.pendingShield === 0, raise ? `bossX=${raise.bossPos[0]}` : 'timeout');
const ringOn = await until(d => d.shield === true && d.boss.action === '' && Math.abs(d.bossPos[0] - 4.1) < 0.05, 8000);
check('shield state stays on after recovery', !!ringOn, ringOn ? `shield=${ringOn.shield}` : 'timeout');

// 4. 第 3 发对韵之风破盾击杀：云兽晕眩摇晃 → 化光升起 → 金乌飞出 → 结算
await solve(0, [['酷暑', 0], ['秋凉', 1]]);
const dizzy = await until(d => d.victoryPhase === 0 && d.boss.action === 'dizzy' && d.boss.t >= 0.1, 12000, 40);
check('kill: boss dizzies before transforming', !!dizzy && dizzy.shield === false, dizzy ? `boss=${dizzy.boss.action}` : 'timeout');
const ph1 = await until(d => d.victoryPhase >= 1, 6000, 20);
check('victory: boss starts rising after dizzy', !!ph1 && ph1.bossOut >= 0 && ph1.bossOut <= 1, ph1 ? `vp=${ph1.victoryPhase} bossOut=${ph1.bossOut}` : 'timeout');
const sun = await until(d => d.victoryPhase >= 2 && d.sunbirdVisible === true, 8000, 30);
check('victory: boss dissolves & sunbird appears', !!sun && sun.bossOut === 1, sun ? `vp=${sun.victoryPhase} bossOut=${sun.bossOut}` : 'timeout');
const panel = await until(() => page.evaluate(() => !!document.getElementById('v-back')), 6000, 80);
check('victory: reward panel appears', !!panel);

check('no page errors', errors.length === 0, errors.slice(0, 3).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
