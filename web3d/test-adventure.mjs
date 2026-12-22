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
const tablet = process.env.IPAD === '1';
const click = selector => tablet ? page.tap(selector) : page.click(selector);
const target = async id => {
  const pos = await page.evaluate(key => window.__pzTargets[key], id);
  if (tablet) await page.touchscreen.tap(pos.x, pos.y);
  else await page.mouse.click(pos.x, pos.y);
};
try {
  await page.setViewport(tablet
    ? { width: 1366, height: 1024, deviceScaleFactor: 2, isMobile: true, hasTouch: true }
    : { width: 844, height: 390, hasTouch: true });
  await page.goto(process.env.GAME_URL || 'http://127.0.0.1:5173/');
  await page.waitForSelector('#btn-start');
  await click('[data-id="panda"]');
  await shot('choose');
  await click('#btn-start');
  await page.waitForSelector('.stick');
  assert.equal((await state()).hero_id, 'panda');
  await shot('explore');
  await click('.objective');
  await page.waitForFunction(() => window.__owDebug?.goal);
  const pad = await page.$eval('.stick', el => el.getBoundingClientRect().toJSON());
  await page.touchscreen.touchStart(pad.x + pad.width * .85, pad.y + pad.height / 2);
  await page.waitForFunction(() => !window.__owDebug.goal && window.__owDebug.vx > 0);
  await page.touchscreen.touchEnd();
  await click('.jump-action');
  await page.waitForFunction(() => !window.__owDebug.grounded);
  await click('#hud-story');
  if (tablet) {
    const bounds = await page.$eval('#story-go', el => {
      const r = el.getBoundingClientRect();
      return [innerWidth,innerHeight,r.right <= 1366 && r.bottom <= 1024];
    });
    assert.deepEqual(bounds, [1366,1024,true], '高分屏下主线按钮必须位于可视区');
  }
  await shot('story');
  await click('#story-go');
  await page.waitForFunction(() => window.__owDebug.goal);
  console.log('摇杆接管、跳跃和卷轴出发通过');
  await shot('guide');
  await page.waitForSelector('.dialog', {timeout:90000});
  await shot('owl');
  assert.match(await page.$eval('.speaker', el => el.textContent), /猫头鹰/);
  console.log('到达位置', await page.evaluate(() => [window.__owDebug.x,window.__owDebug.z]));
  await click('.replay-line');
  await click('.dialog .btn.sage');
  await click('.dialog .btn.sage');
  await page.waitForFunction(() => window.__pzTargets?.stone_2);
  await shot('altar');
  for (const key of ['stone_2','bowl_1','stone_2','bowl_1']) await target(key);
  assert.match(await page.$eval('.pz-hint', e=>e.textContent), /发光/);
  for (const key of ['bowl_0','stone_0','bowl_1','stone_3','bowl_2']) await target(key);
  await page.waitForSelector('.puzzle-reward');
  await shot('reward');
  await page.waitForSelector('.objective');
  const after = await state();
  assert.equal(after.chapters.ch1.flags.altar_lit, true);
  assert.match(await page.$eval('.obj-txt', el => el.textContent), /记忆星阵/);
  console.log('石坛完成，已切换至记忆星阵');
  await click('.pack-toggle');
  await click('#hud-hero');
  await click('[data-id="bunny"]');
  await click('#btn-start');
  const changed = await state();
  assert.equal(changed.hero_id, 'bunny');
  for (const field of ['active_pet_id','chapters','acorns','hero_xp','captured_spirits','mastery','owned_furniture','unlocked_cards']) {
    assert.deepEqual(changed[field], after[field], field);
  }
  await page.reload();
  await page.waitForSelector('.objective');
  assert.equal((await state()).hero_id, 'bunny');
  console.log('换人和重载保留进度');
  for (const [name, word] of [['seasons','春分风铃'],['mirror','词贝风铃']]) {
    await page.evaluate(scene => window.__nav(scene), name);
    assert.ok((await page.$eval('.obj-txt', el => el.textContent)).includes(word));
    await click('.objective');
    await page.waitForSelector('.dialog');
    assert.ok((await page.$eval('.dialog', el => el.textContent)).includes(word));
    await click('.dialog .ghost');
    console.log(word + '引导通过');
  }
  assert.deepEqual(errors, []);
} catch (e) {
  console.error(await page.evaluate(() => document.body.innerText));
  await shot('failed');
  throw e;
} finally { await browser.close(); }
