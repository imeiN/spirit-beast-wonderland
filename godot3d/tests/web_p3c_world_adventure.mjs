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

  // 1. 打开万象手册 2.0，切至 Tab 3「成长天赋星图」，点「★ 3D 大世界 · 花车滑道/寻踪/偶遇/长大」（y=545）
  await tap(914, 196);
  await expectJourney('万象手册2.0');
  await tap(769, 50);
  await wait(360);
  await tap(247, 545);
  await expectJourney('大世界实体冒险');

  // 2. Tab 0：05F 风推花车（点「↑北」+「→东」两吹直达小铃丁4并截图）
  await tap(85, 396); // ↑北
  await tap(392, 396); // →东
  await shot('verify_p3c_flower_cart');

  // 3. Tab 1：03C 野外灵兽寻踪
  await tap(352, 43);
  await wait(360);
  await shot('verify_p3c_wild_tracking');

  // 4. Tab 2：02D 世界偶遇后果（抽一签）
  await tap(568, 43);
  await wait(360);
  await shot('verify_p3c_encounters');

  // 5. Tab 3：01B 主角八次长大（切换体态触发 3D 缩放同步）
  await tap(785, 43);
  await wait(360);
  await shot('verify_p3c_growth_01b');

  // 6. Escape 返回探索
  await t.keyboard.press('Escape');
  await wait(420);
  await expectJourney('探索');

  assert.deepEqual(errors, []);
  console.log('PASS WEB P3C 3D OPEN-WORLD ADVENTURE 4-TAB E2E');
} finally {
  await browser.close();
}
