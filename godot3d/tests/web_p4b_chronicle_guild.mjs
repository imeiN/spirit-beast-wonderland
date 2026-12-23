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

  // 1. 打开万象手册 2.0 -> Tab 2「职业造物行囊」-> 点击「★ 07A-H 支线 · 04B 带徒 · 02E/F 远足」
  await tap(914, 196);
  await expectJourney('万象手册2.0');
  await tap(560, 50);
  await wait(360);
  await tap(247, 402);
  await expectJourney('长篇支线与带徒远足');

  // 2. Tab 0：07A–07H 长篇深度支线剧场（切换至 07C 纠删码/07F 星湖并截图）
  await shot('verify_p4b_sidelines');

  // 3. Tab 1：04B 八职廿四项带徒委托（O01–O24）
  await tap(315, 43);
  await wait(360);
  await shot('verify_p4b_apprentice');

  // 4. Tab 2：02E 四季跨年接力（SE01–SE12 + 第二年）
  await tap(507, 43);
  await wait(360);
  await shot('verify_p4b_seasons');

  // 5. Tab 3：02F 草野发现与随机远足（CY01–CY12 + 3/2/1 签袋）
  await tap(699, 43);
  await wait(360);
  await shot('verify_p4b_excursions');

  // 6. Escape 返回探索
  await t.keyboard.press('Escape');
  await wait(420);
  await expectJourney('探索');

  assert.deepEqual(errors, []);
  console.log('PASS WEB P4B CHRONICLE SIDELINES, APPRENTICE & EXCURSIONS 4-TAB E2E');
} finally {
  await browser.close();
}
