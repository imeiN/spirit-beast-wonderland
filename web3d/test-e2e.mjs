import puppeteer from 'puppeteer-core';

const browser = await puppeteer.launch({
  executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  headless: 'new',
  args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=1280,800'],
});
const page = await browser.newPage();
await page.setViewport({ width: 1280, height: 800 });
const errors = [];
page.on('console', m => { if (m.type() === 'error' && !/favicon|404/.test(m.text())) errors.push(m.text()); });
page.on('pageerror', e => errors.push('PAGEERROR: ' + e.message));

const shot = async (name) => { await new Promise(r => setTimeout(r, 900)); await page.screenshot({ path: `/tmp/e2e_${name}.png` }); console.log('SHOT', name); };
const nav = async (name, params = {}) => { await page.evaluate((n, p) => window.__nav(n, p), name, params); await shot(name); };

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
// 清空存档从头开始
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 });
await shot('select');

// 创角
await page.evaluate(() => {
  const cards = document.querySelectorAll('.hero-card');
  if (cards[1]) cards[1].click();
  const inp = document.getElementById('hero-name');
  if (inp) inp.value = '团团';
  const b = document.getElementById('btn-start'); if (b) b.click();
});
await shot('overworld');

// 逐个谜题
await nav('puzzle', { puzzle: 'altar_oracle' });
await nav('puzzle', { puzzle: 'bridge_balance' });
await nav('puzzle', { puzzle: 'sonic_minecart' });

// 战斗
await nav('battle');
await shot('battle_skills');

// 家园 / 图鉴
await nav('home');
await nav('compendium');

// 读取关键状态
const state = await page.evaluate(() => {
  const raw = localStorage.getItem('spirit_beast_save_v1');
  return raw ? JSON.parse(raw) : null;
});
console.log('SAVE_KEYS:', state ? Object.keys(state).join(',') : 'NONE');
console.log('FLAGS:', state ? JSON.stringify(state.world_flags) : 'NONE');
console.log('ERRORS:', errors.length);
errors.slice(0, 12).forEach(e => console.log('  -', e));
await browser.close();
