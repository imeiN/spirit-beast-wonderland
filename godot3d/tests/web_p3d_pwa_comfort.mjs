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

  // 1. 打开万象手册 2.0，切至 Tab 3，轻滚左栏点击「★ 语音点读 · 天气氛围与 iPad 导入」
  await tap(914, 196);
  await expectJourney('万象手册2.0');
  await tap(769, 50);
  await wait(360);
  await t.mouse.move(247, 420);
  await t.mouse.wheel({deltaY: 160});
  await wait(160);
  await tap(247, 602);
  await expectJourney('语音天气与离线助手');

  // 2. 试听语音点读 + 切换 3D 天气氛围为「夏夜流萤」并截图验证 0 缺字
  await tap(180, 200); // 试听一句群岛点读问候
  await tap(320, 390); // 夏夜流萤
  await shot('verify_p3d_pwa_comfort');

  // 3. Escape 返回探索（实时带着夏夜流萤 3D 粒子）
  await t.keyboard.press('Escape');
  await wait(420);
  await expectJourney('探索');

  assert.deepEqual(errors, []);
  console.log('PASS WEB P3D TTS, WEATHER & IPAD PWA COMFORT E2E');
} finally {
  await browser.close();
}
