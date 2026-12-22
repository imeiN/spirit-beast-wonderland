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

  // 1. 打开万象手册 2.0，左栏向下轻滚点击「★ 第三阶段 · 活态群岛长期日常」
  await tap(914, 196);
  await expectJourney('万象手册2.0');
  await t.mouse.move(247, 420);
  for (let i = 0; i < 4; i++) {
    await t.mouse.wheel({deltaY: 300});
    await wait(90);
  }
  await wait(160);
  await tap(247, 673);
  await expectJourney('活态群岛日常');

  // 2. Tab 0 纸船邮局（试航交付 P01 + 孩子自创题 [5,5] vs [4,4,2]）
  await shot('verify_p3_post_office');
  await tap(560, 210); // 试航并实寄交付 P01
  await tap(570, 305); // 试测 [5,5] 装不可拆 [4,4,2]

  // 3. Tab 1 四季岛历 + 无任务出门日
  await tap(289, 50);
  await wait(350);

  // 4. Tab 2 借风夜市 + X06 10筹公共街道沙盘
  await tap(459, 50);
  await wait(350);
  await shot('verify_p3_night_market');

  // 5. Tab 3 三班花圃（HD01-HD06）
  await tap(630, 50);
  await wait(350);

  // 6. Tab 4 小镇代班与防换皮动态委托（DY01-DY12 + DY02找漏）
  await tap(800, 50);
  await wait(350);
  await shot('verify_p3_delegation');

  // 7. Escape 返回探索
  await t.keyboard.press('Escape');
  await wait(420);
  await expectJourney('探索');

  assert.deepEqual(errors, []);
  console.log('PASS WEB P3 LIVING ARCHIPELAGO 5-TAB E2E');
} finally {
  await browser.close();
}
