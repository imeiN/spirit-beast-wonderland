// 真实画布与 DOM 输入，使用浏览器独立临时存档。
import puppeteer from 'puppeteer-core';
import assert from 'node:assert/strict';

const browser = await puppeteer.launch({
  executablePath: process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  args: ['--enable-unsafe-swiftshader'],
});
const page = await browser.newPage();
const errors = [];
page.on('pageerror', e => { console.error(e); errors.push(e.message); });
const state = () => page.evaluate(() => JSON.parse(localStorage.getItem('spirit_beast_save_v1')));
const shot = async name => {
  if (process.env.SHOTS) await page.screenshot({ path: process.env.SHOTS + '/' + name + '.jpg' });
};
const fits = async () => assert.ok(await page.evaluate(()=>{
  const stage=document.querySelector('.trial-stage');
  return stage.scrollWidth <= stage.clientWidth && stage.scrollHeight <= stage.clientHeight+1 &&
    document.querySelector('#tr-back').getBoundingClientRect().bottom < document.querySelector('.tr-board').getBoundingClientRect().top;
}), (await debug()).id + ' 盘面超出屏幕');
const debug = () => page.evaluate(()=>window.__trDebug);
const open = async (trial,width=1200,height=740) => {
  await page.setViewport({width,height,hasTouch:true});
  await page.evaluate(trial=>window.__nav('trial',{trial,mode:trial.startsWith('d_')?'dungeon':'trial'}),trial);
  await page.waitForFunction(id=>window.__trDebug?.id===id,{},trial);
};
const wait = ms=>new Promise(r=>setTimeout(r,ms));
const star = n=>'.tr-star[data-i="'+n+'"]';
const answer = async wrong=>{
  const {round:r}=await debug();
  await page.click('.tr-opt[data-i="'+(wrong?(r.answer+1)%r.opts.length:r.answer)+'"]');
};
try {
  await page.goto(process.env.GAME_URL || 'http://localhost:5173/');
  await page.waitForSelector('#btn-start');
  await page.click('#btn-start');
  await page.waitForSelector('.stick');
  await open('gate_south_memory',390,844);
  await fits();
  await shot('peek');
  await open('gate_main_memory');
  await page.click('.tr-card');
  await wait(300);
  await shot('memory');
  const {cards}=await debug();
  await page.click('.tr-card[data-i="'+cards.findIndex(c=>c.pair!==cards[0].pair)+'"]');
  await page.waitForSelector('.tr-card.bad',{hidden:true});
  assert.equal((await debug()).hearts,2);
  assert.equal(await page.$('.tr-card.open'),null);
  for (const pair of new Set(cards.map(c=>c.pair))) {
    for (const [i,c] of cards.entries()) if(c.pair===pair) await page.click('.tr-card[data-i="'+i+'"]');
  }
  await page.waitForSelector('#tr-continue');
  assert.ok((await state()).trials_cleared.includes('gate_main_memory'));
  console.log('翻牌失误、配对、首通写档通过');
  await open('gate_main_math',844,390);
  await fits();
  await shot('math');
  await open('gate_west_tune',390,844);
  await shot('tone');
  await open('gate_north_constellation');
  const {stars,seq}=await debug();
  const node = n=>star(stars.find(s=>s.label===seq[n]).i);
  await page.focus('#tr-back');
  for (let i=0;i<=stars.find(s=>s.label===seq[0]).i;i++) await page.keyboard.press('Tab');
  await page.keyboard.press('Enter');
  assert.equal((await debug()).next,1);
  const center = async selector=>page.$eval(selector,el=>{
    const r=el.getBoundingClientRect();
    return [r.x+r.width/2,r.y+r.height/2];
  });
  await page.touchscreen.touchStart(...await center(node(0)));
  await page.touchscreen.touchMove(...await center(node(1)));
  await page.touchscreen.touchEnd();
  assert.equal((await debug()).next,2);
  for(const label of seq.slice(2)) {
    await page.click(star(stars.find(s=>s.label===label).i));
    if((await debug()).next===4) { await wait(350); await shot('stars'); }
  }
  await page.waitForSelector('#tr-continue');
  await wait(450);
  await shot('won');
  assert.equal(await page.$$eval('.tr-line',els=>els.length),seq.length-1);
  assert.ok((await state()).trials_cleared.includes('gate_north_constellation'));
  console.log('键盘、触摸拖线、点击连星与写档通过');
  await open('gate_north_quiz',390,844);
  await answer(true);
  await fits();
  await shot('wrong');
  assert.equal((await debug()).hearts,2);
  await answer(false);
  await page.waitForFunction(()=>document.querySelector('.tr-game-cap')?.textContent.includes('第 2/'));
  await page.waitForFunction(()=>window.__trDebug.idx===2,{timeout:16000});
  assert.equal((await debug()).hearts,1);
  assert.equal(await page.$eval('.tr-pips',e=>e.textContent),'答对 1/5');
  await answer(true);
  await page.waitForSelector('#tr-retry');
  await wait(350);
  await shot('fail');
  await page.click('#tr-retry');
  assert.equal((await debug()).hearts,3);
  assert.equal((await debug()).idx,0);
  assert.equal(await page.$eval('.trial-stage',e=>e.inert),false);
  console.log('限时问答扣心、超时统计、失败重试通过');
  await open('d_star_elf');
  await shot('quiz');
  for(let n=0;n<2;n++) {
    const dust=(await state()).stardust;
    const {total}=await debug();
    for(let i=0;i<total;i++) {
      await page.waitForFunction(i=>document.querySelector('.tr-game-cap')?.textContent.includes('第 '+(i+1)+'/'),{},i);
      await answer(false);
    }
    await page.waitForSelector('#tr-continue');
    const result=await page.$eval('.tr-result-card',el=>el.textContent);
    assert.ok(result.includes('最长连对 '+total+' 题'));
    assert.ok(result.includes(n?'再次通关':'首次通关'));
    assert.equal((await state()).stardust-dust,n?0:1);
    if(!n) await open('d_star_elf',844,390);
  }
  console.log('副本连对、首通与重玩奖励通过');
  assert.deepEqual(errors,[]);
} finally { await browser.close(); }
