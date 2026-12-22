// 音频回归：音效触发、自然语音素材覆盖、解码播放
import puppeteer from 'puppeteer-core';
const browser = await puppeteer.launch({ executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless:'new', args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'] });
const page = await browser.newPage();
const errs=[]; page.on('pageerror', e=>errs.push(e.message));
const wait=ms=>new Promise(r=>setTimeout(r,ms));
let pass=0, fail=0;
const check=(name, ok, detail='')=>{ console.log(`${ok?'PASS':'FAIL'} ${name}${detail?' · '+detail:''}`); ok?pass++:fail++; };
await page.goto('http://127.0.0.1:5173/', { waitUntil:'networkidle0' });
await wait(500);

const r = await page.evaluate(async () => {
  const { Audio } = await import('/src/audio.js');
  const data = await import('/src/data.js');
  const manifest = (await import('/src/voice-manifest.json')).default;
  const needed = ['欢迎来到万象群岛，选一位喜欢的小朋友主角出发吧。','小云兽睡迷糊了，选一张魔法卡唤醒它吧。'];
  for (const p of Object.values(data.PUZZLES)) needed.push(p.voice);
  for (const m of Object.values(data.SPIRIT_CATALOG)) needed.push(`${m.name}。${m.lore}`);
  for (const c of Object.values(data.KNOWLEDGE_CARDS)) needed.push(c.summary);
  for (const bank of Object.values(data.SPELL_BANKS)) for (const p of bank) needed.push(p.q);
  const missing = needed.filter(t => !manifest[t]);

  const fx = {};
  for (const m of ['uiClick','errorGentle','magicCast','worldUnlock','captureFanfare','happy']) {
    try { Audio[m](); fx[m]='ok'; } catch(e) { fx[m]='ERR '+e.message; }
  }
  Audio.chime(2); Audio.step(0); Audio.step(1);

  // 朗读一条，等解码完成
  Audio.speak(needed[needed.length - 1]);
  let buf = null;
  for (let i = 0; i < 60 && !buf; i++) {
    await new Promise(r => setTimeout(r, 100));
    buf = [...Audio._voiceBufs.values()][0] || null;
  }
  const files = Object.values(manifest);
  const bad = [];
  for (const f of files) {
    const res = await fetch('/voice/' + f, { method: 'HEAD' });
    if (!res.ok) bad.push(f + ':' + res.status);
  }
  return {
    needed: needed.length, missing, fileCount: files.length, bad,
    decodedDuration: buf ? +buf.duration.toFixed(2) : 0,
    ctxState: Audio.ctx?.state || null, fx,
    playing: !!Audio._voiceSrc, speaking: window.speechSynthesis?.speaking || false,
  };
});
check('全部固定台词都有配音素材', r.missing.length === 0, `${r.needed} 条，缺 ${r.missing.length}`);
check('所有配音文件可访问', r.bad.length === 0, `${r.fileCount} 个文件`);
check('配音已解码进入缓存', r.decodedDuration > 1.0, `duration=${r.decodedDuration}s`);
check('朗读走 WebAudio（未退回系统 TTS）', r.ctxState === 'running' && r.playing && !r.speaking, `ctx=${r.ctxState} playing=${r.playing}`);
check('8 个音效全部可触发', Object.values(r.fx).every(v => v === 'ok'), JSON.stringify(r.fx));
check('无页面异常', errs.length === 0, errs.slice(0,2).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
