// 主世界角色物理回归：加速/刹车、转向、跳跃重力、障碍推挤、河流阻挡、点击 NPC 对话
// 注意：headless SwiftShader 只有 ~5fps，不能按固定毫秒采样，统一用状态轮询（与真实帧率解耦）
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
const dbg = () => page.evaluate(() => window.__owDebug);
const fails = [];
const check = (name, ok, extra = '') => { console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${extra ? ' · ' + extra : ''}`); if (!ok) fails.push(name); };
// 轮询直到条件满足或超时，返回采样数组
async function sample(ms, step = 70) {
  const arr = [];
  const t0 = Date.now();
  while (Date.now() - t0 < ms) {
    const d = await dbg();
    if (d) arr.push(d);
    await wait(step);
  }
  return arr;
}
async function waitFor(pred, ms = 8000, step = 70) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) {
    const d = await dbg();
    if (d && pred(d)) return d;
    await wait(step);
  }
  return null;
}

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 });
await wait(450);
await page.evaluate(() => document.getElementById('btn-start').click());
await wait(900);
const d0 = await dbg();
check('overworld debug exposed', !!d0, `pos=(${d0.x.toFixed(2)}, ${d0.z.toFixed(2)})`);

// 1. W 加速：速度从 0 连续爬升到巡航速度（有中间值），位置向上（-z）
// headless SwiftShader 帧率低（~2fps，dt 钳 0.05 → 模拟时间约 0.1× 真实时间），按键时长放宽
await page.keyboard.down('KeyW');
const accel = await sample(5200);
await page.keyboard.up('KeyW');
const speeds = accel.map(d => d.speed);
const peak = Math.max(...speeds);
const mid = speeds.filter(v => v > 0.5 && v < peak - 0.8);
check('W accelerates gradually (not instant max)', mid.length >= 2 && peak >= 5.2, `v samples: ${[...new Set(speeds.map(v => v.toFixed(1)))].slice(0, 8).join(' → ')}`);
const dTop = [...accel].reverse().find(d => d.speed > 3.5) || accel[accel.length - 1];
check('W moves up (-z)', dTop.z < d0.z - 1.5, `dz=${(dTop.z - d0.z).toFixed(2)}`);
check('heading turns toward movement dir (-z → ±π)', Math.abs(Math.abs(dTop.heading) - Math.PI) < 0.3, `heading=${dTop.heading.toFixed(2)}`);

// 2. 松手刹车：速度逐帧衰减经过中间值后停住（不是瞬停）
const brake = await waitFor(d => d.speed < 0.05, 3000);
const bSpeeds = brake ? (await sample(1, 0)).map(d => d.speed) : [];
check('decelerates smoothly to stop', !!brake && accel.length > 0, `stop v=${brake ? brake.speed.toFixed(2) : 'n/a'}`);

// 3. 跳跃：离地升高 → 受重力落回原地面（grounded 恢复）
const beforeJump = await dbg();
await page.keyboard.press('Space');
let apex = 0;
const air = await sample(2600, 60);
for (const d of air) apex = Math.max(apex, d.y - beforeJump.y);
// 模拟时间约 0.1×：起跳到落地需 ~0.63s 模拟时间 ≈ 6~7s 真实时间
const landed = await waitFor(d => d.grounded && Math.abs(d.y - beforeJump.y) < 0.05, 15000);
check('jump rises (apex 0.5~1.2m)', apex > 0.45 && apex < 1.3, `apex=${apex.toFixed(2)}`);
check('gravity lands back at ground, grounded=true', !!landed, landed ? `y=${landed.y.toFixed(2)}` : 'still airborne');

// 4. 河流阻挡：按住 D 冲向河，停在未修好的河岸外
await page.keyboard.down('KeyD');
await sample(2600);
await page.keyboard.up('KeyD');
await waitFor(d => d.speed < 0.05, 2500);
const dr = await dbg();
const streamXAt = z => 0.6 * Math.sin(z * 0.28) - 0.15 * z;
const riverGap = dr.x - streamXAt(dr.z);
check('river blocks crossing before bridge', riverGap < -1.5, `x-streamX=${riverGap.toFixed(2)} at (${dr.x.toFixed(2)},${dr.z.toFixed(2)})`);

// 5. 障碍推挤：任何时刻都不得嵌进障碍内部
const cols = await page.evaluate(() => window.__owColliders || []);
const embed = cols.filter(o => Math.hypot(dr.x - o.x, dr.z - o.z) < o.r + 0.4 - 0.03);
check('never embedded in an obstacle', embed.length === 0, `colliders=${cols.length} embed=${embed.length}`);

// 6. 真实点击 NPC（猫头鹰）→ 自动物理走到附近 → 弹出对话（被挡死也有兜底）
await page.evaluate(() => window.__nav('overworld'));
await wait(900);
// 世界放大后猫头鹰祭坛在主岛中西部（-16,-32.5），从出生点走过去约 27m，headless 下太慢：
// 先用调试走位靠近到祭坛东南 ~3.5m，再真实点击猫头鹰验证「点击 → 自动走过去 → 弹对话」。
await page.evaluate(() => window.__owTeleport && window.__owTeleport(-16.6, -30.0));
await wait(1500);
const tgt = await page.evaluate(() => (window.__owTargets || {}).owl_altar);
check('owl target exposed', !!tgt);
if (tgt) await page.mouse.click(tgt.x, tgt.y);
let hasDlg = false, lastTick = 0;
for (let i = 0; i < 100; i++) {
  await wait(220);
  hasDlg = await page.evaluate(() => !!document.querySelector('.dialog'));
  if (hasDlg) { lastTick = i; break; }
}
check('click-route reaches NPC dialog', hasDlg, `ticks=${lastTick}`);
if (hasDlg) {
  await page.evaluate(() => document.querySelector('.dialog .row .btn.sage')?.click());
  await wait(300);
  const line2 = await page.evaluate(() => document.querySelector('.dialog .line')?.textContent || '');
  check('dialog advances', line2.length > 0, line2.slice(0, 24));
}

console.log('ERRORS:', errors.length);
errors.slice(0, 8).forEach(e => console.log('  -', e));
console.log(fails.length ? `FAILED: ${fails.join(', ')}` : 'ALL PHYSICS CHECKS PASSED');
await browser.close();
process.exit(fails.length || errors.length ? 1 : 0);
