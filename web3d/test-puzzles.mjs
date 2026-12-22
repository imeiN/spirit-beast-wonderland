import puppeteer from 'puppeteer-core';
const browser = await puppeteer.launch({ executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless:'new', args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'] });
const page = await browser.newPage();
await page.setViewport({width:1280,height:800});
const errors=[];
page.on('pageerror',e=>errors.push(e.message));
page.on('console',m=>{if(m.type()==='error'&&!/favicon|404/.test(m.text()))errors.push(m.text());});
const wait=ms=>new Promise(r=>setTimeout(r,ms));
const state=()=>page.evaluate(()=>JSON.parse(localStorage.getItem('spirit_beast_save_v1')||'{}'));
await page.goto('http://127.0.0.1:5173/',{waitUntil:'networkidle0'});
await page.evaluate(()=>localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 });
await wait(500);
await page.evaluate(()=>{document.getElementById('btn-start')?.click();});
await wait(500);

// 3D 目标：每帧发布到 window.__pzTargets，真实鼠标点击（走射线拾取）
async function clickTarget(id) {
  const t = await page.evaluate(i => (window.__pzTargets || {})[i], id);
  if (!t) throw new Error('no 3D target: ' + id);
  await page.mouse.click(t.x, t.y);
  await wait(200);
}

// 桥谜题：条(block_1)→slot_0，座(block_3)→slot_1
await page.evaluate(()=>window.__nav('puzzle',{puzzle:'bridge_balance'}));
await wait(700);
await clickTarget('block_1'); await clickTarget('slot_0');
await clickTarget('block_3'); await clickTarget('slot_1');
await wait(2800);
let st=await state();
console.log('BRIDGE FLAG:',st.world_flags?.bridge_repaired,'measure mastery:',JSON.stringify(st.mastery?.measure_word));

// 三声谜题：点中间音柱(post_1)两次，珠子降到谷底成型
await page.evaluate(()=>window.__nav('puzzle',{puzzle:'sonic_minecart'}));
await wait(700);
await clickTarget('post_1'); await clickTarget('post_1');
await wait(2800);
st=await state();
console.log('TONE FLAG:',st.world_flags?.cart_cleared,'tone mastery:',JSON.stringify(st.mastery?.tone_3));

// 祭坛谜题：日(stone_2)→bowl_0，山(stone_0)→bowl_1，水(stone_3)→bowl_2
await page.evaluate(()=>window.__nav('puzzle',{puzzle:'altar_oracle'}));
await wait(700);
await clickTarget('stone_2'); await clickTarget('bowl_0');
await clickTarget('stone_0'); await clickTarget('bowl_1');
await clickTarget('stone_3'); await clickTarget('bowl_2');
await wait(2800);
st=await state();
console.log('ALTAR FLAG:',st.world_flags?.altar_lit,'oracle mastery:',JSON.stringify(st.mastery?.oracle_shape));
console.log('ERRORS:',errors.length);
errors.slice(0,8).forEach(e=>console.log('  -',e));
await browser.close();
