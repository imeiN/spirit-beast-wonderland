// 环境生命力回归（大世界）：
// 1) 规模：群山（含近处雪峰 + 远景雪山环）、蹦跳小动物、蝴蝶、风中花草、瀑布、流动水面、涟漪都已生成；
// 2) 动起来：小动物真的蹦起来又落地、蝴蝶绕飞 + 扇翅膀、小花随风摇摆（阵风强弱变化）、
//    河面/瀑布贴图持续流动、湖面涟漪扩散；3) 0 报错。
// 说明：数据从 window.__owAmbient（overworld 每帧写入的调试摘要）读取；headless SwiftShader 帧率低，
// 统一用状态轮询 + 较长时间窗采样，不按固定毫秒假设动画进度。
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
const amb = () => page.evaluate(() => {
  const a = window.__owAmbient;
  if (!a) return null;
  return {
    mountains: a.mountains, hoppers: a.hoppers, butterflies: a.butterflies, flowers: a.flowers,
    falls: a.falls, flows: a.flows, rings: a.rings, massifs: a.massifs, streams: a.streams, houses: a.houses,
    hopY: a.hopY.slice(), lean: a.lean.slice(), bf: a.bf.map(b => b.slice()), flow: a.flow, fall: a.fall, ring: a.ring,
  };
});

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(500);
await page.evaluate(() => document.getElementById('btn-start').click()); await wait(1100);
await page.evaluate(() => window.__nav('overworld')); await wait(2600);

// 等摘要就绪
let a0 = null;
for (let i = 0; i < 60 && !a0; i++) { a0 = await amb(); if (!a0) await wait(250); }
check('ambient summary available (window.__owAmbient)', !!a0);
if (!a0) { console.log(`\n${pass} passed, ${fail} failed`); await browser.close(); process.exit(1); }

// A) 规模
check('mountains generated (outer peaks + far snow ring + 13 island massifs)', a0.mountains >= 36 && a0.massifs === 13, `mountains=${a0.mountains} massifs=${a0.massifs}`);
check('every island has mountain streams & tall houses', a0.streams === 5 && a0.houses === 16, `streams=${a0.streams} houses=${a0.houses}`);
check('bouncing critters placed on all islands', a0.hoppers >= 18, `hoppers=${a0.hoppers}`);
check('butterflies placed above flower clusters on all islands', a0.butterflies >= 30, `butterflies=${a0.butterflies}`);
check('flowers / dandelions / star grass sway', a0.flowers >= 800, `swayFlowers=${a0.flowers}`);
check('waterfalls on river ends / mountain lips / island edges', a0.falls >= 16 && a0.falls % 2 === 0, `falls=${a0.falls} (sheets)`);
check('flowing water overlays (river + lake + ponds + streams + chutes)', a0.flows >= 12, `flows=${a0.flows}`);
check('ripples on river + star lake + ponds', a0.rings >= 20, `rings=${a0.rings}`);
check('summary exposes live arrays', a0.hopY.length === a0.hoppers && a0.lean.length === 8 && a0.bf.length === 4, `hopY=${a0.hopY.length} lean=${a0.lean.length} bf=${a0.bf.length}`);

// B) 连续采样：约 5.5 秒（headless 慢，多采几帧）
const samples = [a0];
for (let i = 0; i < 32; i++) { await wait(170); const s = await amb(); if (s) samples.push(s); }

// 小动物蹦跳：任一只最高点离地 > 0.25，且多数时间在地面附近（说明是「蹦一下再落地」，不是飘着）
let maxHop = 0, hopIdx = -1;
for (const s of samples) s.hopY.forEach((y, i) => { if (y > maxHop) { maxHop = y; hopIdx = i; } });
const groundFrames = samples.filter(s => s.hopY.some(y => y < 0.05)).length;
check('critters hop off the ground', maxHop > 0.25, `maxHop=${maxHop.toFixed(3)} at hopper#${hopIdx}`);
check('critters land back between hops', groundFrames >= Math.ceil(samples.length * 0.35), `${groundFrames}/${samples.length} samples have a critter grounded`);

// 蝴蝶：位移 + 扇翅
let bfMove = 0, wingSwing = 0;
for (let i = 0; i < 4; i++) {
  const xs = samples.map(s => s.bf[i][0]), ys = samples.map(s => s.bf[i][1]), zs = samples.map(s => s.bf[i][2]);
  const xr = Math.max(...xs) - Math.min(...xs), zr = Math.max(...zs) - Math.min(...zs), yr = Math.max(...ys) - Math.min(...ys);
  if (Math.hypot(xr, yr, zr) > 0.25) bfMove++;
  const wr = samples.map(s => s.bf[i][3]);
  if (Math.max(...wr) - Math.min(...wr) > 0.12) wingSwing++;
}
check('butterflies flit around (positions change)', bfMove >= 3, `${bfMove}/4 butterflies moved > 0.25`);
check('butterflies flap wings', wingSwing >= 3, `${wingSwing}/4 butterflies changed wing angle > 0.12 rad`);

// 花草摇摆：每株 lean 有起伏且幅度合理（不是僵直，也不是乱转）
let swayCount = 0, maxLean = 0;
for (let i = 0; i < a0.lean.length; i++) {
  const ls = samples.map(s => Math.abs(s.lean[i]));
  const r = Math.max(...ls) - Math.min(...ls);
  maxLean = Math.max(maxLean, ...ls);
  if (r > 0.008) swayCount++;
}
check('flowers sway in the wind (lean oscillates)', swayCount >= 6, `${swayCount}/8 tracked sway amplitudes changed`);
check('sway stays subtle (no spinning flowers)', maxLean < 0.6, `max |lean|=${maxLean.toFixed(3)} rad`);

// 流水 / 瀑布 / 涟漪
const flowVals = samples.map(s => s.flow), fallVals = samples.map(s => s.fall), ringVals = samples.map(s => s.ring);
check('river / lake flow texture scrolls', Math.max(...flowVals) - Math.min(...flowVals) > 0.01, `flow offset range ${Math.min(...flowVals)}..${Math.max(...flowVals)}`);
check('waterfall sheets scroll downward', Math.max(...fallVals) - Math.min(...fallVals) > 0.02, `fall offset range ${Math.min(...fallVals)}..${Math.max(...fallVals)}`);
check('water ripples pulse / expand', Math.max(...ringVals) - Math.min(...ringVals) > 0.01, `ring scale range ${Math.min(...ringVals)}..${Math.max(...ringVals)}`);

// C) 0 报错
check('no console / page errors', errors.length === 0, errors.slice(0, 3).join(' | '));

console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
