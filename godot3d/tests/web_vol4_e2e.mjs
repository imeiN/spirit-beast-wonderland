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
    await wait(400);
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

  const openHandbookBottom = async () => {
    await tap(914, 196);
    await expectJourney('万象手册2.0');
    await t.mouse.move(722, 420);
    for (let i = 0; i < 6; i++) {
      await t.mouse.wheel({deltaY: 400});
      await wait(90);
    }
    await wait(160);
  };

  // 1. Vol.3 尾章 RD06 晶簇磁极暗窟（3D室内 + 挂签暂离）
  await openHandbookBottom();
  await tap(719, 198);
  await expectJourney('三层秘境RD06');
  await tap(886, 176);
  await expectJourney('探索');

  // 2. Vol.3 BG05 苍苔鹿灵 & BG06 玄晶巨穿山甲
  await openHandbookBottom();
  await tap(719, 253);
  await expectJourney('节拍棋盘BG05');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  await openHandbookBottom();
  await tap(719, 307);
  await expectJourney('节拍棋盘BG06');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 3. Vol.4 终章《万象共生约》六章剧场（WJ19–24）
  await openHandbookBottom();
  await tap(719, 362);
  await expectJourney('第二部Vol4剧场');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 4. RD07 云端逆风巢穴（3D室内 + 挂签暂离）
  await openHandbookBottom();
  await tap(719, 417);
  await expectJourney('三层秘境RD07');
  await tap(886, 176);
  await expectJourney('探索');

  // 5. RD08 深海盐晶残垣（3D室内 + 实时点击浮力配平 + 挂签暂离）
  await openHandbookBottom();
  await tap(719, 471);
  await expectJourney('三层秘境RD08');
  await shot('verify_rd08_abyss_3d');
  await tap(886, 176);
  await expectJourney('探索');

  // 6. BG07 苍穹信天翁王
  await openHandbookBottom();
  await tap(719, 526);
  await expectJourney('节拍棋盘BG07');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 7. 切至手册 Tab 3 底部开启「色觉友好纹样（Okabe-Ito）」，随后打开终局 BG08 瀚海晶鲸四阶段棋盘验证无障碍渲染
  await tap(914, 196);
  await expectJourney('万象手册2.0');
  await tap(769, 50);
  await wait(350);
  await t.mouse.move(722, 420);
  for (let i = 0; i < 12; i++) {
    await t.mouse.wheel({deltaY: 500});
    await wait(80);
  }
  await wait(160);
  await tap(719, 566); // 开启「色觉友好纹样：开」
  await wait(300);
  // 切回 Tab 0 底部启动 BG08 瀚海晶鲸（四阶段终局大合奏）
  await tap(140, 50);
  await wait(300);
  await t.mouse.move(722, 420);
  for (let i = 0; i < 6; i++) {
    await t.mouse.wheel({deltaY: 400});
    await wait(90);
  }
  await wait(160);
  await tap(719, 580);
  await expectJourney('节拍棋盘BG08');
  await shot('verify_bg08_colorblind');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  assert.deepEqual(errors, []);
  console.log('PASS WEB VOL4 GRAND FINALE & A11Y E2E');
} finally {
  await browser.close();
}
