// 灵兽奇境 3D · 共用 UI 组件（HTML overlay）
import { portrait, speakerPortrait } from './ui/portraits.js';
import { Audio } from './audio.js';

export const uiRoot = () => document.getElementById('ui');

export function escapeHtml(s) {
  return String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

const HERO_TINT = { fox: '#FFF0DC', panda: '#E8F4EA', bunny: '#FDEAF1' };
export const heroTint = (id) => HERO_TINT[id] || '#E7F3E9';

// 灵兽活力条：>30 翠绿，<=30 琥珀警告，<=12 红色脉动
export function updateHudVitality(refs, v) {
  if (!refs || !refs.vitEl) return;
  const val = Math.max(0, Math.min(100, Math.round(+v || 0)));
  refs.vitEl.textContent = String(val);
  if (refs.vitFillEl) refs.vitFillEl.style.width = `${val}%`;
  if (refs.vitChipEl) {
    refs.vitChipEl.classList.toggle('warn', val <= 30 && val > 12);
    refs.vitChipEl.classList.toggle('low', val <= 12);
  }
}

// 统一顶部 HUD：左（头像+名字+橡果）/ 中（目标）/ 右（若干圆角操作按钮）
export function buildTopHud(opts = {}) {
  const left = document.createElement('div'); left.className = 'hud-left';
  left.innerHTML = `
    <div class="player-badge">
      <button type="button" class="pb-ava" aria-label="查看灵兽伙伴" title="查看灵兽伙伴"></button>
      <div><div class="pb-name"></div><div class="pb-sub"></div></div>
    </div>
    <div class="res-chip" title="星光橡果 · 星尘结晶">
      <span>🌰</span><span class="acorn-num">${opts.acorns != null ? opts.acorns : ''}</span>
      <span class="res-sep"></span>
      <span title="星尘结晶">✨</span><span class="shard-num">${opts.stardust != null ? opts.stardust : ''}</span>
    </div>
    <div class="vit-chip" title="灵兽活力 · 答对知识题就是喂它吃饭；归零会饿晕被送回树屋">

      <span class="vit-bar"><span class="vit-fill"></span></span>
      <span class="vit-num">${opts.vitality != null ? Math.round(opts.vitality) : 100}</span>
    </div>`;
  const badge = left.querySelector('.pb-ava');
  badge.append(portrait(opts.hero, opts.hat, opts.tint), portrait(opts.pet,'pet',0xffedb8));
  badge.onclick = opts.friends;
  left.querySelector('.pb-name').textContent = opts.name || '';
  left.querySelector('.pb-sub').textContent = opts.sub || '';
  uiRoot().appendChild(left);
  let objEl = null;
  if (opts.objective) {
    const obj = document.createElement(opts.interactive ? 'button' : 'div'); obj.className = 'objective';
    obj.innerHTML = `<span class="obj-ico">🎯</span><span class="obj-txt"></span>`;
    objEl = obj.querySelector('.obj-txt');
    objEl.textContent = opts.objective;
    uiRoot().appendChild(obj);
  }
  const refs = { acornEl: left.querySelector('.acorn-num'), shardEl: left.querySelector('.shard-num'), nameEl: left.querySelector('.pb-name'), subEl: left.querySelector('.pb-sub'), objEl, btns: {},
    vitEl: left.querySelector('.vit-num'), vitFillEl: left.querySelector('.vit-fill'), vitChipEl: left.querySelector('.vit-chip') };
  updateHudVitality(refs, opts.vitality != null ? opts.vitality : 100);
  if (opts.actions && opts.actions.length) {
    const right = document.createElement('div'); right.className = 'hud-right';
    opts.actions.forEach(a => {
      const b = document.createElement('button'); b.className = 'icon-btn'; b.id = a.id; b.title = a.title || a.label;
      b.innerHTML = `<span class="ib-ico">${a.icon}</span><span class="ib-lbl">${a.label}</span>`;
      b.onclick = a.onClick;
      right.appendChild(b); refs.btns[a.id] = b;
    });
    uiRoot().appendChild(right);
  }
  return refs;
}

export function toast(msg, ms = 2200) {
  let el = document.querySelector('.toast');
  if (!el) { el = document.createElement('div'); el.className = 'toast'; uiRoot().appendChild(el); }
  el.textContent = msg;
  el.classList.add('show');
  clearTimeout(el._t);
  el._t = setTimeout(() => el.classList.remove('show'), ms);
}

let activePortrait;
export function clearUI() {
  activePortrait?.dispose();
  activePortrait = null;
  uiRoot().replaceChildren();
}

// 剧情对话框：逐句推进，结尾触发 action
export function showDialog(dlg, onDone, onAction) {
  const card = document.createElement('dialog'); card.className = 'dialog panel';
  const avatar = document.createElement('div'); avatar.className = 'avatar';
  activePortrait?.dispose();
  const pv = speakerPortrait(dlg.npc);
  activePortrait = pv;
  avatar.appendChild(pv.canvas);
  card.setAttribute('aria-label',dlg.speaker);
  const body = document.createElement('div'); body.className = 'dbody';
  const speaker = document.createElement('div'); speaker.className = 'speaker';
  const line = document.createElement('div'); line.className = 'line';
  const verse = document.createElement('div'); verse.className = 'verse';
  const row = document.createElement('div'); row.className = 'row';
  const later = document.createElement('button'); later.className = 'btn ghost'; later.textContent = '稍后';
  const next = document.createElement('button'); next.className = 'btn sage';
  const prev = document.createElement('button');
  prev.className = 'prev-line';
  prev.textContent = '上一句';
  const count = document.createElement('span');
  count.className = 'line-count';
  line.setAttribute('aria-live','polite');
  row.append(later,prev,next);
  const byline = document.createElement('div');
  byline.className = 'dialog-byline';
  byline.append(speaker);
  body.append(byline, line, verse, row);
  card.append(avatar, body);
  uiRoot().appendChild(card);

  const replay = document.createElement('button');
  replay.className = 'replay-line';
  replay.textContent = '再听一遍';
  byline.append(count,replay);
  replay.onclick = () => { pv.respond(false); Audio.speak(dlg.lines[idx]); };
  prev.onclick = () => {
    if (!idx) return;
    idx--;
    refresh();
    if (prev.hidden) next.focus({preventScroll:true});
  };
  let idx = 0;
  function refresh() {
    pv.respond(idx===0);
    prev.hidden = idx===0;
    count.hidden = dlg.lines.length<2;
    count.textContent = (idx+1)+' / '+dlg.lines.length;
    speaker.textContent = dlg.speaker;
    line.textContent = dlg.lines[idx] || '';
    verse.textContent = dlg.verse || '';
    next.textContent = idx + 1 < dlg.lines.length ? '继续' : dlg.actionLabel;
    Audio.speak(dlg.lines[idx]);
  }
  function close(action) {
    Audio.stopSpeech();
    pv.dispose();
    if (activePortrait === pv) activePortrait = null;
    card.close();
    card.remove();
    onDone && onDone();
    if (action) onAction && onAction(action);
  }
  card.oncancel = e => { e.preventDefault(); later.click(); };
  card.onkeydown = e => {
    e.stopPropagation();
    if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
      e.preventDefault();
      if (e.repeat) return;
      if (e.key === 'ArrowLeft') prev.click();
      else if (idx+1 < dlg.lines.length) next.click();
    }
    if (e.repeat && (e.key === 'Enter' || e.key === ' ')) e.preventDefault();
  };
  later.onclick = () => { Audio.uiClick(); close(''); };
  next.onclick = () => {
    Audio.chime(1);
    if (idx + 1 < dlg.lines.length) { idx++; refresh(); }
    else close(dlg.action);
  };
  refresh();
  card.showModal();
  next.focus({preventScroll:true});
}
