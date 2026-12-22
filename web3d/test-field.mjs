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
const distance = () => page.evaluate(() => window.__stage.camera.position.y);
try {
  await page.setViewport({width:844,height:390,hasTouch:true});
  await page.goto(process.env.GAME_URL || 'http://localhost:5173/');
  await page.waitForSelector('#btn-start');
  await click('#btn-start');
  await page.waitForSelector('.stick');
  await settle();
  await shot('river');
  const near = await distance();
  await click('.pack-toggle');
  await click('#hud-view');
  await settle();
  assert.ok(await distance() > near + 3);
  await shot('wide');
  const balance = (await state()).acorns;
  await page.evaluate(() => window.__owTeleport(-18.5, -4));
  await page.waitForFunction(() => document.querySelector('.near-action')?.textContent === '拾取');
  await click('.near-action');
  await page.waitForFunction(() => document.querySelector('.field-loot')?.textContent.includes('橡果 +10'));
  assert.equal((await state()).acorns, balance + 10);
  await shot('loot');
  console.log('拾取奖励与存档金额一致');
  for (const [chapter, name] of [['ch1','晨曦群岛'],['ch2','四时原野'],['ch3','镜海词湾']]) {
    if (chapter !== 'ch1') {
      await page.evaluate(id => {
        const key = 'spirit_beast_save_v1';
        const save = JSON.parse(localStorage.getItem(key));
        save.current_chapter = id;
        localStorage.setItem(key,JSON.stringify(save));
      },chapter);
      await page.reload();
    }
    await page.waitForSelector('.stick');
    const before = await state();
    await click('.pack-toggle');
    await click('#hud-landing');
    await page.waitForSelector('.landing-route');
    assert.ok((await page.$eval('.landing-route',el=>el.textContent)).includes(name));
    if (chapter === 'ch1') {
      await shot('landing');
      await page.setViewport({width:390,height:844,hasTouch:true});
      await settle();
      await shot('portrait');
      await page.setViewport({width:844,height:390,hasTouch:true});
    }
    await click('#btn-start');
    await page.waitForSelector('.stick');
    assert.ok(await distance() > near + 3);
    const after = await state();
    for (const field of ['chapters','current_chapter','hero_custom_name','active_pet_id','acorns']) {
      assert.deepEqual(after[field],before[field]);
    }
    console.log(name + '首页往返和远景偏好通过');
  }
  assert.deepEqual(errors, []);
} finally { await browser.close(); }
