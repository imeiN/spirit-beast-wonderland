// 真实画布与 DOM 输入，使用浏览器独立临时存档。
import puppeteer from 'puppeteer-core';
import assert from 'node:assert/strict';

const browser = await puppeteer.launch({
  executablePath: process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  args: ['--enable-unsafe-swiftshader'],
});
const page = await browser.newPage();
const errors = [];
page.on('pageerror', (e) => {
  console.error(e);
  errors.push(e.message);
});
// 固定机位取样。调试传送仅用于定位，点击和人物状态沿用游戏场景。
try {
  await page.setViewport({ width: 1080, height: 600 });
  await page.goto(process.env.GAME_URL || 'http://localhost:5173/');
  await page.waitForSelector('#btn-start');
  await page.click('#btn-start');
  await page.waitForSelector('.stick');
  for (const [scene, locations] of [
    [
      'overworld',
      [
        ['bank', -3, 5],
        ['village', -15, 21],
        ['altar', -14, -28],
        ['valley', -119, 12],
      ],
    ],
    ['seasons', [['spring', -10, 22]]],
    ['mirror', [['bay', -10, 22]]],
  ]) {
    if (scene !== 'overworld') await page.evaluate((name) => window.__nav(name), scene);
    for (const [name, x, z] of locations) {
      await page.evaluate((x, z) => (window.__owTeleport || window.__szTeleport)(x, z), x, z);
      await new Promise((resolve) => setTimeout(resolve, 650));
      console.log(name, await page.evaluate(() => window.__stage.renderer.info.render.calls));
      if (process.env.SHOTS)
        await page.screenshot({ path: process.env.SHOTS + '/' + name + '.jpg', quality: 92 });
    }
  }
  assert.deepEqual(errors, []);
} finally {
  await browser.close();
}
