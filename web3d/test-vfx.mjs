// 战斗法术特效回归：三系蓄力/飞行/命中、字牌合拢、雾盾受击/破盾、资源回收
import puppeteer from 'puppeteer-core';
const browser = await puppeteer.launch({ executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless:'new', args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--window-size=1280,800','--autoplay-policy=no-user-gesture-required'] });
const page = await browser.newPage(); await page.setViewport({width:1280,height:800});
const errors=[]; page.on('pageerror', e=>errors.push(e.message));
page.on('console', m=>{ if(m.type()==='error' && !/favicon/.test(m.text())) errors.push(m.text()); });
const wait=ms=>new Promise(r=>setTimeout(r,ms));
let pass=0, fail=0;
const check=(name, ok, detail='')=>{ console.log(`${ok?'PASS':'FAIL'} ${name}${detail?' · '+detail:''}`); ok?pass++:fail++; };
const bdbg=()=>page.evaluate(()=>window.__battleDebug||null);

await page.goto('http://127.0.0.1:5173/', { waitUntil:'networkidle0' });
await page.evaluate(()=>localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(500);
await page.evaluate(()=>document.getElementById('btn-start').click()); await wait(900);
await page.evaluate(()=>window.__nav('battle')); await wait(1100);

const b0 = await bdbg();
check('battle exposes vfx stats', !!b0 && !!b0.vfx && b0.vfx.impacts === 0, JSON.stringify(b0 && b0.vfx));

async function solve(cardIdx, pairs) {
  await page.evaluate(i=>{ document.querySelectorAll('.skill-card')[i]?.click(); }, cardIdx);
  for (let i=0;i<50;i++){ await wait(120); if (await page.evaluate(()=>!!document.getElementById('s-runes'))) break; }
  for (const [text, slot] of pairs) {
    await page.evaluate(tx=>{ const t=[...document.querySelectorAll('#s-runes .tile')].find(e=>e.textContent.trim()===tx); t&&t.click(); }, text);
    await wait(120);
    await page.evaluate(si=>{ document.querySelectorAll('#s-slots .slot')[si]?.click(); }, slot);
    await wait(150);
  }
}
// 轮询直到条件满足
async function until(pred, ms=12000) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) { const d = await bdbg(); if (d && pred(d)) return d; await wait(70); }
  return null;
}

// ---- 第 1 发：对韵之风 ----
await solve(0, [['雨',0],['树',1]]);
let sawProj = false, sawTrail = false, maxParts = 0;
{
  const t0 = Date.now();
  while (Date.now() - t0 < 6000) {
    const d = await bdbg(); const v = d && d.vfx;
    if (v) { maxParts = Math.max(maxParts, v.parts); if (v.projs > 0) { sawProj = true; if (v.parts > 0) sawTrail = true; } }
    if (v && v.impacts >= 1 && v.projs === 0) break;
    await wait(60);
  }
}
check('wind: projectile flies with trail particles', sawProj && sawTrail, `maxParts=${maxParts}`);
const hit1 = await until(d => d.vfx && d.vfx.impacts === 1);
check('wind: impact resolves skill', !!hit1 && hit1.vfx.lastSkill === 'fire_couplet', hit1 ? JSON.stringify(hit1.vfx) : 'timeout');
check('wind: boss takes damage & staggers', !!hit1 && hit1.boss.action === 'stagger', hit1 ? `boss=${hit1.boss.action}` : '');
const hp1 = await page.evaluate(()=>document.getElementById('b-hp')?.style.width);
check('wind: boss hp bar reduced', parseFloat(hp1) < 100 && parseFloat(hp1) > 0, `hp=${hp1}`);

// ---- 第 2 发：合字晨光（亻+木 → 字牌合拢）----
await wait(700);
await solve(1, [['亻',0],['木',1]]);
const lightHit = await until(d => d.vfx && d.vfx.impacts === 2);
check('light: two glyph tokens merged into orb', !!lightHit && lightHit.vfx.glyphs >= 2, lightHit ? `glyphs=${lightHit.vfx.glyphs}` : 'timeout');
check('light: impact resolves skill', !!lightHit && lightHit.vfx.lastSkill === 'water_huiyi', lightHit ? lightHit.vfx.lastSkill : '');
// 第 2 回合结束 Boss 重新张盾
const shielded = await page.evaluate(()=>({ shield: document.getElementById('b-shield')?.textContent || '', hp: document.getElementById('b-hp')?.style.width }));
check('light: boss re-raises mist shield after round 2', /雾盾/.test(shielded.shield), `shield="${shielded.shield.trim()}" hp=${shielded.hp}`);

// ---- 第 3 发：对韵之风破盾（round=2 → bank[2]：酷暑/秋凉）----
await wait(700);
await solve(0, [['酷暑',0],['秋凉',1]]);
const hit3 = await until(d => d.vfx && d.vfx.impacts === 3);
check('shield: wind spell breaks mist shield', !!hit3 && hit3.vfx.lastShieldBreak === true, hit3 ? JSON.stringify(hit3.vfx) : 'timeout');
const ended = await until(() => true, 500);
await wait(1600);
const fin = await page.evaluate(()=>({ victory: !!document.getElementById('v-back'), log: document.getElementById('b-log')?.textContent || '', projs: (window.__battleDebug?.vfx || {}).projs }));
check('victory flow reached after shield break kill', fin.victory && /金乌/.test(fin.log), `victory=${fin.victory} log="${fin.log.slice(0,26)}"`);
check('projectiles cleaned up after impact', fin.projs === 0, `projs=${fin.projs}`);

check('no page errors', errors.length === 0, errors.slice(0,2).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
