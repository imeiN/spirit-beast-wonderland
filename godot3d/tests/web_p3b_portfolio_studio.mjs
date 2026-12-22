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

  // 1. 打开万象手册 2.0，切至第 4 页签「成长天赋星图」
  await tap(914, 196);
  await expectJourney('万象手册2.0');
  await tap(769, 50);
  await wait(360);

  // 2. 点击左侧「★ 个人学习档案 · 星图 · 盲试与愿望册」（1280x960 y=581..637 -> 1024x768 y=487）
  await tap(247, 487);
  await expectJourney('学习档案与盲试工坊');

  // 3. Tab 0：30 核心能力簇星图与间隔复核
  await shot('verify_p3b_starmap');

  // 4. Tab 1：家长档案与成长简报
  await tap(352, 43);
  await wait(360);
  await shot('verify_p3b_parent_report');

  // 5. Tab 2：05E 自创图样与盲试工坊（4×4 木框点击缝合 甲2-甲3）
  await tap(568, 43);
  await wait(360);
  await tap(190, 130); // 点甲2
  await tap(298, 130); // 点甲3 -> 缝合甲2-甲3
  await shot('verify_p3b_pattern_studio');

  // 6. Tab 3：01E 小学六年个人愿望册
  await tap(785, 43);
  await wait(360);
  await shot('verify_p3b_wishbook');

  // 7. Escape 返回探索
  await t.keyboard.press('Escape');
  await wait(420);
  await expectJourney('探索');

  assert.deepEqual(errors, []);
  console.log('PASS WEB P3B PORTFOLIO & BLIND-TEST STUDIO 4-TAB E2E');
} finally {
  await browser.close();
}
