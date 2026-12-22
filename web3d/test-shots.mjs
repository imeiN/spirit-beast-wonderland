// 开发期截图工具：逐场景输出到 /tmp/shot_*.png，便于检查构图与溢出
import puppeteer from 'puppeteer-core';

const W = +(process.argv[2] || 1280), H = +(process.argv[3] || 800);
const tag = process.argv[4] || 'd';
const browser = await puppeteer.launch({
  executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  headless: 'new',
  args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', `--window-size=${W},${H}`],
});
const page = await browser.newPage();
await page.setViewport({ width: W, height: H });
const errors = [];
page.on('console', m => { if (m.type() === 'error' && !/favicon|404/.test(m.text())) errors.push(m.text()); });
page.on('pageerror', e => errors.push('PAGEERROR: ' + e.message));
const wait = ms => new Promise(r => setTimeout(r, ms));
const shot = async (name) => { await wait(1100); await page.screenshot({ path: `/tmp/shot_${tag}_${name}.png` }); console.log('SHOT', name); };

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 });
await shot('select');
await page.evaluate(() => {
  document.querySelectorAll('.hero-card')[1].click();
  const inp = document.getElementById('hero-name'); if (inp) inp.value = '团团';
  document.getElementById('btn-start').click();
});
await shot('overworld');
for (const p of ['altar_oracle', 'bridge_balance', 'sonic_minecart']) {
  await page.evaluate((pz) => window.__nav('puzzle', { puzzle: pz }), p);
  await shot(p);
}
await page.evaluate(() => window.__nav('battle'));
await shot('battle');
await page.evaluate(() => document.querySelectorAll('.skill-card')[0].click());
await shot('spell_modal');
await page.evaluate(() => { const d = document.querySelectorAll('.dim'); if (d[0]) d[0].parentElement.querySelector('#s-runes') || d[0].click(); });
await page.evaluate(() => window.__nav('home'));
await shot('home');
await page.evaluate(() => window.__nav('compendium'));
await shot('compendium');
console.log('ERRORS:', errors.length);
errors.slice(0, 10).forEach(e => console.log('  -', e));
await browser.close();
