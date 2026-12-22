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
try {
  await page.setViewport({width:1100,height:720,hasTouch:true});
  await page.goto(process.env.GAME_URL || 'http://localhost:5173/');
  await page.waitForSelector('#btn-start');
  for (const id of ['fox','panda','bunny']) {
    await click('[data-id="'+id+'"]');
    await settle();
    await shot(id);
  }
  await click('#btn-start');
  await page.waitForSelector('.stick');
  await shot('field');
  const pets = ['firefly','sprout','cloud','sunbird','mechcoon'];
  await page.evaluate(ids=>{
    const key = 'spirit_beast_save_v1';
    const save = JSON.parse(localStorage.getItem(key));
    save.captured_spirits = ids;
    localStorage.setItem(key,JSON.stringify(save));
  },pets);
  await page.reload();
  await page.waitForSelector('#hud-star');
  assert.equal(await page.$$eval('.pb-ava canvas',els=>els.length),2);
  await click('.pb-ava');
  await page.waitForSelector('.sp-stage canvas',{visible:true});
  for (const id of pets) {
    await click('[data-pet="'+id+'"]');
    await settle();
    const canvas = await page.waitForSelector('.sp-stage canvas',{visible:true});
    if (process.env.SHOTS) await canvas.screenshot({path:process.env.SHOTS+'/'+id+'.png'});
    const cue = () => page.$eval('.sp-stage small',el=>el.textContent);
    const prompt = await cue();
    const bounds = await canvas.boundingBox();
    const x = bounds.x + bounds.width/2, y = bounds.y + bounds.height/2;
    await page.mouse.move(x,y);
    await page.mouse.down();
    await page.mouse.move(x+30,y);
    await page.mouse.move(x,y);
    await page.mouse.up();
    assert.equal(await cue(),prompt,'拖动不触发打招呼');
    await canvas.tap();
    assert.notEqual(await cue(),prompt,'轻触后应有回应');
    assert.equal((await state()).active_pet_id,'cloud');
  }
  await shot('codex');
  await click('#cp-back');
  await page.waitForSelector('.stick');
  await page.setViewport({width:390,height:844,hasTouch:true});
  await page.evaluate(()=>window.__owTeleport(-16,-31));
  await page.waitForSelector('.near-action',{visible:true});
  await click('.near-action');
  await page.waitForSelector('.dialog[open]');
  const line = () => page.$eval('.dialog .line',el=>el.textContent);
  const first = await line();
  await page.keyboard.press('ArrowRight');
  assert.notEqual(await line(),first);
  await settle();
  await shot('dialog');
  await page.keyboard.press('ArrowRight');
  assert.ok(await page.$('.dialog[open]'),'方向键不触发关卡');
  await click('.prev-line');
  assert.equal(await line(),first);
  await page.keyboard.press('Escape');
  await page.waitForSelector('.dialog',{hidden:true});
  await page.setViewport({width:1100,height:720});
  await page.evaluate(()=>window.__nav('battle'));
  await page.waitForSelector('.hp-ava canvas');
  assert.equal(await page.$$eval('.hp-ava canvas',els=>els.length),2);
  await settle();
  await shot('battle');
  assert.deepEqual(errors,[]);
  console.log('三位主角与五只灵兽展示通过');
} finally {await browser.close()}
