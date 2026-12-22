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
const click = selector => page.click(selector);
const settle = () => new Promise(resolve => setTimeout(resolve, 950));
const cast = async (id,answers) => {
  await click('[data-skill="'+id+'"]');
  for (const [index,text] of answers.entries()) {
    const tile = await page.$$eval('#s-runes .tile',(els,text)=>els.findIndex(el=>el.textContent===text),text);
    await click('#s-runes .tile:nth-child('+(tile+1)+')');
    await click('#s-slots .slot:nth-child('+(index+1)+')');
  }
};
try {
  await page.setViewport({width:1100,height:720,hasTouch:true});
  await page.goto(process.env.GAME_URL || 'http://localhost:5173/');
  await page.waitForSelector('#btn-start');
  await click('#btn-start');
  await page.waitForSelector('.stick');
  const before = await state();
  await page.evaluate(()=>window.__nav('battle'));
  await settle();
  await shot('arena');
  await click('[data-skill=fire_couplet]');
  await click('#s-runes .tile');
  await click('#s-slots .slot');
  assert.equal(await page.$eval('#s-hint',e=>e.dataset.result),'retry');
  assert.match(await page.$eval('#s-progress',e=>e.textContent),/0 \/ 2/);
  await shot('retry');
  await click('#s-cancel');
  await cast('fire_couplet',['雨','树']);
  await page.waitForFunction(()=>window.__battleDebug.hero.action==='cast');
  assert.match(await page.$eval('.spell-call',e=>e.textContent),/云对雨，花对树/);
  await shot('cast');
  await page.waitForFunction(()=>window.__battleDebug.vfx.impacts===1);
  await shot('hit');
  await cast('water_huiyi',['亻','木']);
  await page.waitForFunction(()=>window.__battleDebug.shield);
  await settle();
  await shot('shield');
  await cast('fire_couplet',['酷暑','秋凉']);
  await page.waitForSelector('#v-back');
  await settle();
  assert.match(await page.$eval('.prize-recap',e=>e.textContent),/6 枚符文 · 重试 1 次/);
  await shot('win');
  await page.setViewport({width:844,height:390,hasTouch:true});
  await shot('small-win');
  await click('#v-back');
  await page.waitForSelector('.stick');
  const after = await state();
  assert.equal(after.acorns,before.acorns+50);
  assert.equal(after.active_pet_id,'sunbird');
  await page.setViewport({width:390,height:844,hasTouch:true});
  await page.evaluate(()=>window.__nav('battle'));
  await cast('thunder_math',['5']);
  await page.waitForFunction(()=>window.__battleDebug.vfx.impacts===1);
  const hp = () => page.$eval('.side-boss [role=meter]',e=>Number(e.getAttribute('aria-valuenow')));
  assert.equal(await hp(),95);
  await cast('thunder_math',['6']);
  await page.waitForFunction(()=>window.__battleDebug.vfx.impacts===2);
  // 第二次命中，掌握度 2/4，基础伤害 round(28 * 1.05) = 29，共鸣清零不应倒扣。
  assert.equal(await hp(),66);
  assert.equal(await page.$$eval('.b-reso .lit',els=>els.length),0);
  assert.equal(await page.$eval('.heal-number',e=>e.textContent),'体力 +5本回合消耗 −5');
  await shot('heal');
  await cast('fire_couplet',['酷暑','秋凉']);
  await page.waitForSelector('#v-back');
  await settle();
  await shot('repeat');
  assert.equal((await state()).acorns,after.acorns+20);
  assert.deepEqual(errors,[]);
  console.log('重复用卡无负加成、实际回复和重玩奖励通过');
  console.log('错题重试、施法、破盾和首次奖励通过');
} finally {await browser.close()}
