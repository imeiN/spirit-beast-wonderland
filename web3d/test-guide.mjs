// 主世界点击走步·路径箭头回归：点地面出现落点大箭头 + 沿途推进箭头；再次点击替换；走到收掉；键盘接管/跳转时清理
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
const dbg = () => page.evaluate(() => window.__owDebug || null);
const screenOf = (x, z, y = 0) => page.evaluate(([x, z, y]) => {
  const cam = window.__stage.camera; cam.updateMatrixWorld();
  const v = new window.__THREE.Vector3(x, y, z).project(cam);
  const r = document.getElementById('app').getBoundingClientRect();
  return [(v.x * 0.5 + 0.5) * r.width + r.left, (-v.y * 0.5 + 0.5) * r.height + r.top];
}, [x, z, y]);
async function until(pred, ms = 20000, step = 90) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) { const d = await dbg(); if (d && pred(d)) return d; await wait(step); }
  return null;
}
// 与正式点击同一套射线：确认该屏幕点落在空地（不会点到知识点 / NPC / 橡果 / 树屋，也不落在知识小问答卡片上）
async function groundClear(sx, sy) {
  return page.evaluate(([sx, sy]) => {
    const el = document.elementFromPoint(sx, sy);
    if (!el || el.id !== 'app') return false;
    return typeof window.__owPick === 'function' ? !window.__owPick(sx, sy) : true;
  }, [sx, sy]);
}
async function dismissKnowCard() {
  await page.evaluate(() => {
    const x = document.querySelector('.know-card .kc-x');
    if (x) x.click();
  });
  await wait(60);
}
async function clickWorld(x, z) {
  const [sx, sy] = await screenOf(x, z);
  await page.mouse.click(sx, sy);
}
// 点候选草地，直到落点贴近目标（避开树/NPC/知识点等可点物件，避免误开对话或知识小问答）
async function clickGround(cands) {
  for (const [x, z] of cands) {
    await dismissKnowCard();
    const [sx, sy] = await screenOf(x, z);
    if (!(await groundClear(sx, sy))) continue;
    await page.mouse.click(sx, sy);
    await wait(150);
    const g = (await dbg()).guide;
    if (g.last && Math.hypot(g.last.dest[0] - x, g.last.dest[1] - z) < 0.9) return { g, x, z };
  }
  return { g: (await dbg()).guide, x: NaN, z: NaN };
}

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(500);
await page.evaluate(() => document.getElementById('btn-start').click()); await wait(1100);
await page.evaluate(() => window.__nav('overworld')); await wait(1600);

const d0 = await dbg();
check('overworld exposes walk guide', !!d0 && !!d0.guide && d0.guide.active === false, JSON.stringify(d0 && d0.guide));

// 1. 第一次点击草地（选离主角较远的空地）：落点大箭头 + 沿途推进箭头
const shows0 = d0.guide.shows;
const c1 = await clickGround([[-4.3, 0.8], [-4.8, 1.2], [-4.0, 0.0], [-5.2, 0.6], [-3.8, 1.2], [-5.6, 0.2], [-3.4, 0.4], [-4.4, 1.6]]);
const g1 = c1.g;
check('click: guide activates with beacon', g1.active && g1.beaconVisible && g1.shows > shows0, JSON.stringify(g1));
check('click: path chevrons laid along route', g1.chevrons >= 3, `chevrons=${g1.chevrons} dist=${g1.last && g1.last.total.toFixed(1)}`);
check('click: destination matches clicked point', !!g1.last && Math.hypot(g1.last.dest[0] - c1.x, g1.last.dest[1] - c1.z) < 0.9, JSON.stringify(g1.last && g1.last.dest));
const mv1 = await until(d => d.guide.active && d.guide.visible >= 1 && d.speed > 0.8, 8000);
check('click: hero walks toward destination with arrows ahead', !!mv1, mv1 ? `speed=${mv1.speed.toFixed(2)} visible=${mv1.guide.visible}` : 'timeout');

// 2. 第二次点击：立刻替换为新的一条（chevs 数量/落点更新，shows+1）
const c2 = await clickGround([[-4.6, 9.0], [-5.4, 8.6], [-3.8, 9.6], [-6.0, 10.0], [-4.2, 8.6], [-5.8, 9.4], [-3.2, 9.0]]);
const g2 = c2.g;
check('second click: replaces previous guide', g2.active && g2.shows > g1.shows && !!g2.last && Math.hypot(g2.last.dest[0] - c2.x, g2.last.dest[1] - c2.z) < 0.9, JSON.stringify(g2.last && g2.last.dest) + ` shows=${g1.shows}→${g2.shows}`);
check('second click: beacon stays visible', g2.beaconVisible === true);

// 3. 走到落点后整体收掉
const arr = await until(d => d.guide.shows >= g2.shows && d.guide.active === false, 45000);
check('arrival: guide fades out and clears', !!arr && arr.guide.beaconVisible === false, arr ? JSON.stringify(arr.guide) : 'timeout');

// 4. 键盘接管：点击远处后按键盘，箭头让位给键盘走路
let g4 = null;
for (const [x, z] of [[-4.8, 2.0], [-5.4, 1.6], [-4.2, 1.4], [-5.0, 2.6], [-4.4, 2.2], [-5.6, 2.4], [-3.9, 1.8]]) {
  await dismissKnowCard();
  const [sx, sy] = await screenOf(x, z);
  if (sy < 130 || sy > 700) continue;
  if (!(await groundClear(sx, sy))) continue;
  await page.mouse.click(sx, sy);
  await wait(150);
  const d = await dbg();
  if (d && d.guide && d.guide.active && d.guide.last && Math.hypot(d.x - d.guide.last.dest[0], d.z - d.guide.last.dest[1]) > 2.5) { g4 = d.guide; break; }
}
check('click before keyboard: guide active', !!g4 && g4.active === true, JSON.stringify(g4));
await page.keyboard.down('KeyA'); await wait(450); await page.keyboard.up('KeyA');
const kb = await until(d => d.guide.active === false, 12000);
check('keyboard overrides walk: guide clears', !!kb, kb ? JSON.stringify(kb.guide) : 'timeout');

// 5. 跳转场景再回来：无残留、可再次触发
await page.evaluate(() => window.__nav('home')); await wait(800);
await page.evaluate(() => window.__nav('overworld')); await wait(1800);
const g5a = (await dbg()).guide;
check('re-enter overworld: guide reset clean', g5a.active === false && g5a.chevrons === 0, JSON.stringify(g5a));
let g5 = null;
for (const [x, z] of [[-4.8, 2.6], [-4.8, 1.4], [-4.4, 8.8], [-5.2, 2.2], [-4.0, 1.0], [-5.6, 1.0], [-4.2, 9.4]]) {
  await dismissKnowCard();
  const [sx, sy] = await screenOf(x, z);
  if (!(await groundClear(sx, sy))) continue;
  await page.mouse.click(sx, sy);
  await wait(150);
  const g = (await dbg()).guide;
  if (g.active && g.beaconVisible && g.last && Math.hypot(g.last.dest[0] - x, g.last.dest[1] - z) < 0.9) { g5 = g; break; }
}
check('re-enter overworld: guide works again fresh', !!g5 && g5.shows >= 1 && g5.beaconVisible, JSON.stringify(g5));

check('no page errors', errors.length === 0, errors.slice(0, 3).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
