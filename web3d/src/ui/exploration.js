import { GameState } from '../state.js';
import { Audio } from '../audio.js';
import { toast, uiRoot } from '../ui.js';

const drawings = {
  lens: '<rect x="2" y="8" width="28" height="19" rx="5" fill="#76c5b3"/><circle cx="16" cy="17" r="7" fill="#fff7ca"/><path d="M10 8l2-4h8l2 4"/>',
  sunrise: '<circle cx="16" cy="20" r="9" fill="#ffc84e"/><path d="M2 22h28v5H2z" fill="#86d4c8"/><path d="M16 3v4M5 8l3 3m19-3-3 3"/>',
  star: '<path fill="#fdd052" d="m16 3 4 8 9 1-6.5 6.5 1.6 9-8.1-4.2-8.1 4.2 1.6-9L3 12l9-1z"/>',
  story: '<path fill="#f3ae58" d="M3 6q7-2 13 2 6-4 13-2v20q-7-2-13 2-6-4-13-2z"/><path d="M16 8v20M7 12l5 1m-5 4 5 1m8-5 5-1m-5 6 5-1"/>',
  home: '<path fill="#eeba77" d="M6 14v13h20V14"/><path fill="#ef8057" d="M2 15 16 3l14 12z"/><path fill="#ffecb2" d="M13 27v-8h6v8"/>',
  hero: '<circle cx="16" cy="11" r="7" fill="#ffc889"/><path fill="#71d8ba" d="M4 28c0-13 24-13 24 0z"/>',
  back: '<path d="M12 5 3 14l9 9v-6c8 0 12 1 16 9Q29 11 12 11z" fill="#9ae5bc"/>',
  jump: '<path d="M4 16 16 4l12 12h-7v9H11v-9z" fill="#fff6cf"/><path d="M8 29h16"/>',
  bag: '<path d="M11 10V7a5 5 0 0 1 10 0v3"/><rect x="5" y="7" width="22" height="22" rx="6" fill="#d98d51"/><rect x="9" y="17" width="14" height="9" rx="3" fill="#ffe290"/><path d="M13 12h6"/>',
};
function icon(name) {
  return `<svg aria-hidden="true" viewBox="0 0 32 32" width="28" height="28" fill="none" stroke="#533722" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${drawings[name]}</svg>`;
}

const labels = {
  treehouse_door: '回树屋', windmill_hub: '转风车', mine_gate: '转齿轮',
  pinwheel_park: '转风车', observatory: '观星', __dungeon__: '探险',
};
function actionLabel(id) {
  if (id.startsWith('__acorn__')) return '拾取';
  if (id.startsWith('gate_')) return '挑战';
  if (id.startsWith('sigil_')) return '查看印记';
  return labels[id] || '对话';
}

function joystick(pad) {
  const input = { x: 0, z: 0 };
  const knob = pad.firstElementChild;
  let pointer = null;
  function move(e) {
    if (pointer !== e.pointerId) return;
    const r = pad.getBoundingClientRect();
    const dx = e.clientX - r.left - r.width / 2;
    const dz = e.clientY - r.top - r.height / 2;
    const radius = r.width * .31;
    const length = Math.hypot(dx, dz);
    const factor = length < 5 ? 0 : 1 / Math.max(radius, length);
    input.x = dx * factor;
    input.z = dz * factor;
    knob.style.transform = `translate(${input.x * radius}px,${input.z * radius}px)`;
  }
  function reset() {
    pointer = null;
    input.x = input.z = 0;
    knob.style.transform = '';
  }
  pad.onpointerdown = e => {
    if (pointer !== null) return;
    pointer = e.pointerId;
    pad.setPointerCapture(pointer);
    move(e);
  };
  pad.onpointermove = move;
  pad.onpointerup = pad.onpointercancel = pad.onlostpointercapture = e => {
    if (pointer === e.pointerId) reset();
  };
  return { input, reset };
}

const shortTasks = {
  altar_lit: '找猫头鹰爷爷', bridge_repaired: '找河狸修木桥', cart_cleared: '找百灵鸟',
  mechcoon_met: '去奇械矿山找小狸猫', frog_met: '找星湖小蛙', sheep_met: '找棉花小羊',
};

// 共用场景的点击对象与寻路入口，避免为触屏复制任务逻辑。
export function attachExploration(hud, { view, pet, landing, step, target, items, ctrl, activate, blocked, story, keys }) {
  const root = document.createElement('div');
  root.className = 'adventure';
  const left = hud.nameEl.closest('.hud-left');
  const right = hud.btns['hud-star'].parentElement;
  const quest = hud.objEl.parentElement;
  root.append(left, right, quest);
  uiRoot().appendChild(root);
  root.insertAdjacentHTML('beforeend', `
    <div class="stick" aria-label="移动摇杆"><span></span></div>
    <button class="near-action" hidden></button>
    <button class="jump-action">${icon('jump')}跳跃</button>
    <section class="travel-pack" hidden></section>`);
  const pack = root.querySelector('.travel-pack');
  const bag = document.createElement('button');
  bag.className = 'pack-toggle';
  bag.innerHTML = icon('bag') + '行囊';
  right.append(bag);
  pack.append(hud.subEl, left.querySelector('.res-chip'));
  for (const [id, button] of Object.entries(hud.btns)) {
    button.querySelector('.ib-ico').innerHTML = icon(id.slice(4));
    if (!['hud-star', 'hud-story'].includes(id)) pack.append(button);
  }
  pack.insertAdjacentHTML('beforeend', `
    <button class="icon-btn" id="hud-view">${icon('lens')}<span></span></button>
    <button class="icon-btn" id="hud-landing">${icon('sunrise')}首页</button>`);
  const lens = pack.querySelector('#hud-view');
  const syncLens = () => { lens.lastElementChild.textContent = view.wide ? '拉近' : '拉远'; };
  syncLens();
  lens.onclick = () => { Audio.uiClick(); view.toggle(); syncLens(); toggle(false); };
  pack.querySelector('#hud-landing').onclick = () => { if (!blocked()) landing(); };

  let {acorns, stardust} = GameState.data;
  const loot = document.createElement('div');
  loot.className = 'field-loot';
  loot.setAttribute('role', 'status');
  root.append(loot);
  let timer;
  const unsubscribe = GameState.on(data => {
    const nuts = data.acorns - acorns, dust = data.stardust - stardust;
    acorns = data.acorns;
    stardust = data.stardust;
    if (nuts <= 0 && dust <= 0) return;
    pet.cheer();
    loot.textContent = [nuts > 0 && '橡果 +' + nuts, dust > 0 && '星尘 +' + dust].filter(Boolean).join('  ');
    if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
      bag.animate([{transform:'scale(1)'},{transform:'scale(1.18)'},{transform:'scale(1)'}], 430);
    }
    clearTimeout(timer);
    timer = setTimeout(() => { loot.textContent = ''; }, 1900);
  });
  function toggle(open) {
    pack.hidden = !open;
    bag.setAttribute('aria-expanded', String(open));
  }
  toggle(false);
  bag.onclick = () => { Audio.uiClick(); toggle(pack.hidden); };
  const outside = e => {
    if (!pack.hidden && !pack.contains(e.target) && !bag.contains(e.target)) toggle(false);
  };
  const escape = e => { if (e.key === 'Escape') toggle(false); };
  const stick = joystick(root.querySelector('.stick'));
  const clear = () => { stick.reset(); keys.clear(); toggle(false); };
  addEventListener('pointerdown', outside, true);
  addEventListener('keydown', escape);
  addEventListener('blur', clear);
  quest.querySelector('.obj-ico').innerHTML = icon('star');
  const near = root.querySelector('.near-action');
  let closest;
  near.onclick = () => { if (closest && !blocked()) activate(closest); };
  root.querySelector('.jump-action').onclick = () => {
    if (!blocked() && ctrl.jump()) Audio.chime(2);
  };
  function refresh() {
    const current = step();
    hud.objEl.textContent = current ? shortTasks[current.flag] || current.title : '查看冒险记录';
    quest.title = current?.hint || '查看冒险记录';
  }
  function go() {
    if (blocked()) return;
    const point = target();
    if (!point) return story();
    const item = items.find(it => it.obj.visible && !it.id.startsWith('__') &&
      it.pos.x === point[0] && it.pos.z === point[1]);
    if (!item) return toast('暂时找不到目标，请查看主线');
    Audio.uiClick();
    activate(item);
  }
  quest.onclick = go;
  refresh();
  function update() {
    let distance = Infinity;
    let candidate;
    if (!blocked()) for (const item of items) {
      if (!item.obj.visible || item.id.startsWith('__know__')) continue;
      const d = Math.hypot(ctrl.pos.x - item.pos.x, ctrl.pos.z - item.pos.z);
      if (d <= item.radius && d < distance) { candidate = item; distance = d; }
    }
    if (candidate !== closest) {
      closest = candidate;
      near.hidden = !closest;
      if (closest) near.textContent = actionLabel(closest.id);
    }
  }
  function dispose() {
    unsubscribe();
    clearTimeout(timer);
    removeEventListener('pointerdown', outside, true);
    removeEventListener('keydown', escape);
    removeEventListener('blur', clear);
  }
  return { input: stick.input, update, refresh, go, dispose };
}
