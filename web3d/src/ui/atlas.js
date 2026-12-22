import { Audio } from '../audio.js';
import { GameState } from '../state.js';
import { buildSpirit, setupStage } from '../toon.js';
import { SPIRIT_CATALOG } from '../data.js';

// 航线图章与章节共用同一组色彩。图章是按钮的一部分，整座岛都可以点。
export function islandSeal(id) {
  const [grass, tree, roof] = ({
    ch1: ['#a4dc78','#459660','#fa9151'],
    ch2: ['#ffce75','#df7652','#9c5840'],
    ch3: ['#83dfda','#298ea6','#7771bd'],
  })[id] || ['#bbe1ad','#488963','#ef8876'];
  const building = id === 'ch3'
    ? '<path fill="#fff4ce" d="M47 46l4-31h10l4 31z"/><path fill="#e87364" d="M50 23h12l1 8H49zM46 15l10-9 10 9z"/><path fill="#305579" d="M54 37h5v9h-5z"/>'
    : `<path fill="#fff3ce" d="M42 29h28v19H42z"/><path fill="${roof}" d="M36 31l20-18 20 18z"/><path fill="#705044" d="M52 37h8v11h-8z"/>`;
  return `<svg viewBox="0 0 110 82" aria-hidden="true">
    <path d="M9 46l16 18 19 5 12 10 10-9 21-9 14-15z" fill="#825845"/>
    <path d="M10 44l23 19 17-5 6 21 13-19 23-5 9-11" fill="#bd8a58"/>
    <ellipse cx="55" cy="45" rx="46" ry="14" fill="${grass}"/>
    <path d="M31 44Q68 46 71 56L67 70 62 57Q59 51 31 48" fill="#87d9fb"/>
    ${building}
    <path d="M24 46h5V28h-5zm55 1h5V31h-5z" fill="#664b36"/>
    <path d="M26 9L13 35h26zM82 16L70 38h24z" fill="${tree}"/>
    <path d="M26 8L16 25h20zM82 15L73 29h18z" fill="${grass}"/>
    <path d="M95 5l2 6 6 2-6 2-2 6-2-6-6-2 6-2z" fill="#ffd76d"/>
  </svg>`;
}

export function spiritViewer(section, hints) {
  const box = section.querySelector('#cp-spirits');
  const display = document.createElement('div');
  display.className = 'sp-display';
  display.innerHTML = `<div class="sp-stage"><canvas tabindex="0" role="button" aria-label="点一下与灵兽互动，左右拖动或按方向键旋转" width="360" height="300"></canvas><b hidden>？</b></div>
    <div class="sp-copy"><small></small><h2></h2><p></p><div><button class="btn ghost">听故事</button>
    <button class="btn sage">一起出发</button></div></div>`;
  section.prepend(display);
  display.querySelector('.sp-stage').insertAdjacentHTML('beforeend', '<small>点一下互动 · 左右拖动旋转</small>');
  const canvas = display.querySelector('canvas');
  const [listen, follow] = display.querySelectorAll('button');
  const models = new Map();
  const cue = display.querySelector('.sp-stage small');
  const prompt = cue.textContent;
  cue.setAttribute('aria-live','polite');
  let stage, pet, rotation = 0, drag, greetingTime = 0;
  function select(meta, i) {
    const known = GameState.captured_spirits.includes(meta.id);
    const active = meta.id === GameState.active_pet_id;
    Audio.stopSpeech();
    const story = known ? meta.lore : hints[i] || '继续探索群岛，寻找新伙伴吧。';
    for (const b of box.children) b.setAttribute('aria-pressed', String(b.dataset.pet === meta.id));
    display.querySelector('.sp-copy small').textContent = known ? meta.element : '寻找线索';
    display.querySelector('h2').textContent = known ? meta.name : '神秘伙伴';
    display.querySelector('p').textContent = story;
    drag = null;
    canvas.hidden = !known;
    if (!known) canvas.parentElement.style.backgroundColor = '';
    cue.hidden = !known;
    display.querySelector('b').hidden = known;
    listen.textContent = known ? '听故事' : '听线索';
    listen.onclick = () => Audio.speak(story);
    follow.hidden = !known;
    follow.disabled = active;
    follow.textContent = active ? '跟随中' : '一起出发';
    follow.onclick = () => {
      if (!known || active) return;
      GameState.active_pet_id = meta.id;
      GameState.save();
      Audio.chime(3);
      follow.disabled = true;
      follow.textContent = '跟随中';
      pet?.cheer();
    };
    if (!known) return;
    if (!stage) {
      stage = setupStage(canvas, { fixed:true, w:360, h:300 });
      stage.camera.position.set(0,.3,3.1);
      stage.lights.ambient.intensity = .74;
      stage.camera.lookAt(0,.1,0);
    }
    if (pet) stage.scene.remove(pet.root);
    if (!models.has(meta.id)) models.set(meta.id, buildSpirit(meta.id,1));
    pet = models.get(meta.id);
    stage.scene.add(pet.root);
    rotation = 0;
    const tint = {firefly:0xb9e5ec,sprout:0xffeaba,cloud:0xa9d8ef,sunbird:0xfce2c9,mechcoon:0xcdd6fc}[meta.id];
    stage.scene.background.setHex(tint);
    canvas.parentElement.style.backgroundColor = '#' + tint.toString(16);
    greetingTime = 0;
    cue.textContent = prompt;
  }
  function greet() {
    if (!pet || canvas.hidden) return;
    pet.cheer(1.1);
    Audio.chime(2);
    greetingTime = 2.4;
    cue.textContent = {
      firefly:'为你点亮一盏小灯！', sprout:'今天也长高了一点！', cloud:'送你一道小彩虹！',
      sunbird:'一起飞向太阳吧！', mechcoon:'咔哒，发条上好啦！',
    }[pet.state.id];
  }
  canvas.onpointerdown = e => {
    if (drag || e.button !== 0) return;
    drag = {id:e.pointerId,x:e.clientX,y:e.clientY,start:rotation,moved:false};
    canvas.setPointerCapture(e.pointerId);
  };
  canvas.onpointermove = e => {
    if (e.pointerId !== drag?.id) return;
    const dx = e.clientX-drag.x;
    if (Math.hypot(dx,e.clientY-drag.y)>6) drag.moved = true;
    if (drag.moved) rotation = drag.start+dx/40;
  };
  canvas.onpointerup = e => {
    if (e.pointerId !== drag?.id) return;
    if (!drag.moved) greet();
    drag = null;
  };
  canvas.onpointercancel = canvas.onlostpointercapture = e => {
    if (e.pointerId === drag?.id) drag = null;
  };
  canvas.onkeydown = e => {
    if (e.key === 'ArrowLeft') rotation -= .35;
    else if (e.key === 'ArrowRight') rotation += .35;
    else if (e.key === 'Enter' || e.key === ' ') { if (!e.repeat) greet(); }
    else return;
    e.preventDefault();
  };
  const pets = Object.values(SPIRIT_CATALOG);
  pets.forEach((meta,i) => {
    const known = GameState.captured_spirits.includes(meta.id);
    const btn = document.createElement('button');
    btn.className = 'spirit-card' + (known ? '' : ' locked');
    btn.dataset.pet = meta.id;
    btn.textContent = known ? meta.name : '？ ' + (i+1);
    btn.setAttribute('aria-label', known ? meta.name : '伙伴线索 ' + (i+1));
    btn.onclick = () => { Audio.chime(1); select(meta,i); };
    box.append(btn);
  });
  return {
    open() {
      if (stage) return;
      const i = Math.max(0,pets.findIndex(m => m.id === GameState.active_pet_id));
      select(pets[i],i);
    },
    update(dt,t) {
      if (!pet || canvas.hidden || section.hidden) return;
      if (greetingTime > 0) {
        greetingTime -= dt;
        if (greetingTime <= 0) cue.textContent = prompt;
      }
      pet.update(dt,t);
      pet.root.rotation.y = rotation;
      stage.renderer.render(stage.scene,stage.camera);
    },
    dispose() {
      models.clear();
      stage?.renderer.dispose();
      stage?.renderer.forceContextLoss();
    },
  };
}
