import puppeteer from 'puppeteer-core';
const browser = await puppeteer.launch({ executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless:'new', args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--window-size=1280,800'] });
const page = await browser.newPage();
await page.setViewport({ width:1280, height:800 });
const errors = [];
page.on('console', m => { if (m.type()==='error' && !/favicon|404/.test(m.text())) errors.push(m.text()); });
page.on('pageerror', e => errors.push('PAGEERROR: '+e.message));
const wait = ms => new Promise(r=>setTimeout(r,ms));
const S = async n => { await wait(700); await page.screenshot({path:`/tmp/play_${n}.png`}); };
const getState = () => page.evaluate(() => JSON.parse(localStorage.getItem('spirit_beast_save_v1')||'{}'));

await page.goto('http://127.0.0.1:5173/', {waitUntil:'networkidle0'});
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 });
await wait(500);

// 1. 创角：选熊猫、命名、出发
await page.evaluate(() => {
  document.querySelectorAll('.hero-card')[1].click();
  document.getElementById('hero-name').value = '团团';
  document.getElementById('btn-start').click();
});
await S('01_after_select');
console.log('AFTER SELECT:', (await getState()).hero_id, (await getState()).hero_created);

// 2. 祭坛谜题：点石碗配对（日山石放进对应碗）——直接导航进入验证解题
await page.evaluate(() => window.__nav('puzzle', {puzzle:'altar_oracle'}));
await wait(600);
// 3D 谜题交互：真实鼠标点击射线拾取（窗口 __pzTargets 每帧发布屏幕坐标）
async function click3D(id) {
  const t = await page.evaluate((i) => (window.__pzTargets || {})[i], id);
  if (!t) throw new Error('missing 3D target: ' + id);
  await page.mouse.click(t.x, t.y);
  await wait(220);
}
// 石块顺序：山(0) 月(1) 日(2) 水(3)；碗顺序：日(0) 山(1) 水(2)
await click3D('stone_0'); await click3D('bowl_1'); // 山→山碗
await click3D('stone_2'); await click3D('bowl_0'); // 日→日碗
await S('02_altar_progress');
await click3D('stone_3'); await click3D('bowl_2'); // 水→水碗 → 完成
await wait(2800);
let st = await getState();
console.log('ALTAR FLAG:', st.world_flags?.altar_lit, 'CARDS:', st.unlocked_cards?.length, 'MASTERY:', JSON.stringify(st.mastery));

// 3. 石坛谜题完成会自动回 overworld。验证
await S('03_back_overworld');

// 4. Boss 战：进战斗，出"对韵之风"，答对两空
await page.evaluate(() => window.__nav('battle'));
await wait(600);
await page.evaluate(() => document.querySelectorAll('.skill-card')[0].click());
await wait(400);
await S('04_spell_modal');
// 题库第0题：云对雨花对树，pool=[风,雨,虫,树] → tile[1]=雨→slot0, tile[3]=树→slot1
async function playRune(ti, si) {
  await page.evaluate((ti) => document.querySelectorAll('#s-runes .tile')[ti].click(), ti);
  await wait(120);
  await page.evaluate((si) => document.querySelectorAll('#s-slots .slot')[si].click(), si);
  await wait(200);
}
await playRune(1,0);
await playRune(3,1);
await wait(1400);
await S('05_after_cast');
st = await getState();
console.log('AFTER CAST mastery couplet:', JSON.stringify(st.mastery?.couplet));

// 辅助：安全读取槽位文本
const slotText = (si) => page.evaluate(si => { const e=document.querySelectorAll('#s-slots .slot')[si]; return e?e.textContent:'__NONE__'; }, si);
// 打完 boss（重复出牌直到胜利）；用正确答案表直接解题，稳健
const ANSWERS = {
  fire_couplet: [['雨','树'], ['水秀','桃红'], ['酷暑','秋凉']],
  water_huiyi: [['日','月'], ['亻','木'], ['小','大']],
  thunder_math: [['5'],['6'],['9']],
};
let solveRound = 1; // 第一发已用 fire_couplet 第0题
for (let r=0; r<12; r++) {
  if (await page.evaluate(() => !!document.getElementById('v-back'))) break;
  // 等技能卡可用
  await wait(400);
  const skills = await page.evaluate(() => document.querySelectorAll('.skill-card').length);
  if (!skills) { await wait(600); continue; }
  // 选合字卡（高伤）
  await page.evaluate(() => { const c=document.querySelectorAll('.skill-card'); if(c[1]) c[1].click(); });
  await wait(450);
  if (!await page.evaluate(() => !!document.getElementById('s-runes'))) { await wait(400); continue; }
  const qIdx = solveRound % 3;
  const answers = ANSWERS.water_huiyi[qIdx];
  const pool = await page.evaluate(() => [...document.querySelectorAll('#s-runes .tile')].map(e=>e.textContent));
  for (let si=0; si<answers.length; si++) {
    const ti = pool.indexOf(answers[si]);
    if (ti<0) continue;
    await page.evaluate(ti => document.querySelectorAll('#s-runes .tile')[ti].click(), ti);
    await wait(120);
    await page.evaluate(si => { const e=document.querySelectorAll('#s-slots .slot')[si]; if(e) e.click(); }, si);
    await wait(180);
  }
  solveRound++;
  await wait(1300);
}
await S('06_boss_end');
st = await getState();
console.log('BOSS FLAG:', st.world_flags?.boss_defeated, 'CAPTURED:', JSON.stringify(st.captured_spirits));

// 胜利后回家园
const backBtn = await page.evaluate(() => !!document.getElementById('v-back'));
if (backBtn) { await page.evaluate(() => document.getElementById('v-back').click()); await wait(900); }
await S('07_final');
st = await getState();
console.log('FINAL FLAGS:', JSON.stringify(st.world_flags));
console.log('ERRORS:', errors.length);
errors.slice(0,10).forEach(e=>console.log('  -',e));
await browser.close();
