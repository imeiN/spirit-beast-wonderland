import {createRequire} from 'node:module';
import assert from 'node:assert/strict';
import {mkdirSync} from 'node:fs';

const p = createRequire(new URL('../../web3d/package.json', import.meta.url))('puppeteer-core');
const browser = await p.launch({
  executablePath: process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
});

try {
  const t = await browser.newPage();
  const errors = [];
  t.on('console', m => {
    if (/SCRIPT ERROR|^ERROR:/.test(m.text())) errors.push(m.text().slice(0, 240));
  });
  t.on('pageerror', e => errors.push(e.message));
  await t.setViewport({width: 1024, height: 768, hasTouch: true, isMobile: true});
  const wait = ms => new Promise(r => setTimeout(r, ms));
  const tap = async (x, y) => { await t.touchscreen.tap(x, y); await wait(480); };
  const shot = async name => {
    if (!process.env.SHOTS) return;
    mkdirSync(process.env.SHOTS, {recursive: true});
    await wait(360);
    await t.screenshot({path: process.env.SHOTS + '/' + name + '.png'});
  };
  const expectJourney = async part => {
    try {
      await t.waitForFunction(q => document.body.dataset.journey?.includes(q), {timeout: 30000}, part);
    } catch (e) {
      console.log('ACTUAL:', await t.evaluate(() => document.body.dataset.journey), 'ERRORS:', errors);
      throw e;
    }
    console.log(await t.evaluate(() => document.body.dataset.journey));
  };

  await t.goto(process.env.GAME_URL || 'http://192.168.6.3:5210/');
  await expectJourney('选择探险家');
  await tap(250, 660);
  await expectJourney('探索');

  // 1. 打开万象手册 2.0，切至 Tab 2「职业造物行囊」，点击「★ 05C 旧风井吞风匣与 04A 家园四本账」
  await tap(914, 196);
  await expectJourney('万象手册2.0');
  await tap(560, 50);
  await wait(360);
  await tap(247, 346);
  await expectJourney('旧风井家园与伙伴深度');

  // 2. Tab 0：05C 旧风井九室与 Z08 吞风匣
  await shot('verify_p4a_wind_well');

  // 3. Tab 1：04A 6×5 屋子通路与四本账（点击甲4 挪开箱子恢复全畅通并截图）
  await tap(352, 43);
  await wait(360);
  await tap(63, 304); // 甲4 挪开箱子（separation=16 新坐标）
  await shot('verify_p4a_homestead');

  // 4. Tab 2：03D 五只伙伴双线成长
  await tap(568, 43);
  await wait(360);
  await shot('verify_p4a_companions');

  // 5. Tab 3：03E 伙伴想先做的事（LY01–LY05）
  await tap(785, 43);
  await wait(360);

  // 6. Escape 返回探索
  await t.keyboard.press('Escape');
  await wait(420);
  await expectJourney('探索');

  assert.deepEqual(errors, []);
  console.log('PASS WEB P4A WIND-WELL, HOMESTEAD & COMPANIONS 4-TAB E2E');
} finally {
  await browser.close();
}
