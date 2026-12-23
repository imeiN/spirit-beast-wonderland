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

  // 1. 打开万象手册 2.0 -> Tab 2「职业造物行囊」-> 点击「★ 全龄学坊 · 12C/13E/14E/分层回访」
  await tap(914, 196);
  await expectJourney('万象手册2.0');
  await tap(560, 50);
  await wait(360);
  await tap(247, 458);
  await expectJourney('全龄学坊与分层回访');

  // 2. Tab 0：12C/12E 自适应选题与五维偏好
  await shot('verify_p5_adaptive');

  // 3. Tab 1：13E 画室寄回的十二件实物 (LX01–LX12)
  await tap(315, 43);
  await wait(360);
  await shot('verify_p5_studio');

  // 4. Tab 2：14E 初中数学三十个衔接单元 (U01–U30)
  await tap(507, 43);
  await wait(360);
  await shot('verify_p5_junior');

  // 5. Tab 3：08A–10A 第一部三档分层 + 11A 远航四域回访
  await tap(699, 43);
  await wait(360);
  await shot('verify_p5_voyage');

  // 6. Escape 返回探索
  await t.keyboard.press('Escape');
  await wait(420);
  await expectJourney('探索');

  assert.deepEqual(errors, []);
  console.log('PASS WEB P5 ALL-AGE ACADEMY (12C/13E/14E/TIERED VOYAGE) 4-TAB E2E');
} finally {
  await browser.close();
}
