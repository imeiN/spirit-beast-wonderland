import {createRequire} from 'node:module';
import assert from 'node:assert/strict';

const p = createRequire(new URL('../../web3d/package.json', import.meta.url))('puppeteer-core');
const browser = await p.launch({
  executablePath: process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
});

try {
  const t = await browser.newPage();
  const errors = [];
  t.on('console', m => {
    if (/SCRIPT ERROR|^ERROR:/.test(m.text())) errors.push(m.text().slice(0, 220));
  });
  t.on('pageerror', e => errors.push(e.message));
  await t.setViewport({width: 1024, height: 768, hasTouch: true, isMobile: true});
  const wait = ms => new Promise(r => setTimeout(r, ms));
  const tap = async (x, y) => { await t.touchscreen.tap(x, y); await wait(480); };
  const expectJourney = async part => {
    try {
      await t.waitForFunction(q => document.body.dataset.journey?.includes(q), {timeout: 30000}, part);
    } catch (e) {
      console.log('ACTUAL:', await t.evaluate(() => document.body.dataset.journey), 'ERRORS:', errors);
      throw e;
    }
    console.log(await t.evaluate(() => document.body.dataset.journey));
  };

  await t.goto(process.env.GAME_URL || 'http://127.0.0.1:5220/');
  await expectJourney('选择探险家');
  // 选角色出发进入探索
  await tap(250, 660);
  await expectJourney('探索');

  // 1. 点击探索屏右侧「万象手册 2.0」触屏按钮 (1280x960 中 x=1037..1248, y=214..276 -> 1024x768 中 x=914, y=196)
  const openHandbook2 = async () => {
    await tap(914, 196);
    await expectJourney('万象手册2.0');
  };

  // 2. WE01 实验反证台
  await openHandbook2();
  await tap(247, 358);
  await expectJourney('实验反证台');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 3. RD01 潮汐星锚三层秘境（3D室内）+ 右上挂签暂离
  await openHandbook2();
  await tap(247, 415);
  await expectJourney('三层秘境RD01');
  // 点击右上折叠剖面卡里的「挂签暂离」
  await tap(886, 176);
  await expectJourney('探索');

  // 4. BG01 3x4 节拍棋盘首领战
  await openHandbook2();
  await tap(247, 473);
  await expectJourney('节拍棋盘BG01');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 5. EP01 棱镜蝶四步观察缔约
  await openHandbook2();
  await tap(247, 530);
  await expectJourney('灵兽生态观察');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 5b. CX01 双职融合筹码工坊（Tab 0 底部入口 y=645）
  await openHandbook2();
  await tap(247, 645);
  await expectJourney('双职筹码工坊');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 5c. 第二部 Vol.1《潮汐初信》六章连续剧场（右侧栏顶部 x=722, y=150）
  await openHandbook2();
  await tap(722, 150);
  await expectJourney('第二部Vol1剧场');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 5d. RD02 季风风钟古塔（右侧栏 x=722, y=206，经纸船淡切进入后挂签暂离）
  await openHandbook2();
  await tap(722, 206);
  await expectJourney('三层秘境RD02');
  await tap(886, 176);
  await expectJourney('探索');

  // 5e. BG02 季风鸣钟鸮 3x4 节拍棋盘（右侧栏 x=722, y=260）
  await openHandbook2();
  await tap(722, 260);
  await expectJourney('节拍棋盘BG02');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 5f. 第二部 Vol.2《镜海回声》六章剧场（右侧栏 x=722, y=314）
  await openHandbook2();
  await tap(722, 314);
  await expectJourney('第二部Vol2剧场');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 5g. RD03 镜海折光棱镜塔（右侧栏 x=722, y=369，经纸船淡切进入后挂签暂离）
  await openHandbook2();
  await tap(722, 369);
  await expectJourney('三层秘境RD03');
  await tap(886, 176);
  await expectJourney('探索');

  // 5h. RD04 冰晶棋盘地宫（右侧栏 x=722, y=423，经纸船淡切进入后挂签暂离）
  await openHandbook2();
  await tap(722, 423);
  await expectJourney('三层秘境RD04');
  await tap(886, 176);
  await expectJourney('探索');

  // 5i. BG03 镜海折光水母 3x4 节拍棋盘（右侧栏 x=722, y=478）
  await openHandbook2();
  await tap(722, 478);
  await expectJourney('节拍棋盘BG03');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 5j. BG04 冰晶重甲龟 3x4 节拍棋盘（右侧栏 x=722, y=532）
  await openHandbook2();
  await tap(722, 532);
  await expectJourney('节拍棋盘BG04');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 5k. 第二部 Vol.3《星锚合奏》六章剧场（右侧栏 x=722, y=586）
  await openHandbook2();
  await tap(722, 586);
  await expectJourney('第二部Vol3剧场');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  // 5l. RD05 雾林回音迷径（右侧栏 x=722, y=641，经纸船淡切进入后挂签暂离）
  await openHandbook2();
  await tap(722, 641);
  await expectJourney('三层秘境RD05');
  await tap(886, 176);
  await expectJourney('探索');

  // 6. 切到手册 2.0 第 4 页签「成长天赋星图」并启动 P1 隔离盲测
  await openHandbook2();
  await tap(769, 50);
  await wait(400);
  await tap(722, 183);
  await expectJourney('隔离盲测');
  await t.keyboard.press('Escape');
  await wait(400);
  await expectJourney('探索');

  assert.deepEqual(errors, []);
  console.log('PASS WEB V2 PLAYABLE SLICES E2E');
} finally {
  await browser.close();
}
