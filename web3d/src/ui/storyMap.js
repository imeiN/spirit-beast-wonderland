import { heroRank } from '../data.js';
import { Audio } from '../audio.js';
import { uiRoot } from '../ui.js';

// 同一份章节配置驱动路线、回顾和出发。未完成关卡不展示结局。
export function openStoryMap({ chapter, flags, kicker, note, leave, go }) {
  const steps = chapter.mainline;
  const current = steps.find(m => !flags[m.flag]);
  const done = steps.filter(m => flags[m.flag]).length;
  const dialog = document.createElement('dialog');
  dialog.className = 'story-dim';
  dialog.setAttribute('aria-label', chapter.name + '冒险路线');
  dialog.innerHTML = `
    <div class="story-card" data-chapter="${chapter.id}">
      <header class="route-head">
        <div><div class="story-kicker">${kicker}</div>
          <div class="modal-title">${chapter.story.title}</div></div>
        <div><div class="sr-name">${heroRank(done).name}</div>
          <div class="sr-prog">主线 ${done}/${steps.length}</div></div>
      </header>
      <div class="ms-list" aria-label="关卡路线">${steps.map((m,i) => {
        const state = flags[m.flag] ? 'done' : m === current ? 'cur' : 'locked';
        return `<button class="ms-row ${state}" data-state="${state}" data-flag="${m.flag}" data-tier="${m.tier || 1}"
          aria-label="第${i+1}关 ${m.title} ${{done:'已完成',cur:'当前',locked:'待完成'}[state]}">
          <span class="route-pin">${state === 'done' ? '✓' : i+1}</span>
          <span class="ms-title">${m.title}</span>
          <span class="ms-tier">${'★'.repeat(m.tier || 1)}</span>
        </button>`;
      }).join('')}</div>
      <div class="route-info" aria-live="polite"></div>
      <section hidden class="story-lore">${chapter.story.lines.map(l => `<p>${l}</p>`).join('')}
        <p class="story-note">${note}</p>
      </section>
      <footer class="route-foot">
        <button class="btn ghost" id="story-read">读序章</button>
        <button class="btn ghost" id="story-close">返回</button>
        ${current ? '<button class="btn sage" id="story-go">出发！</button>' : ''}
      </footer>
    </div>`;
  const nodes = [...dialog.querySelectorAll('.ms-row')];
  const info = dialog.querySelector('.route-info');
  const lore = dialog.querySelector('.story-lore');
  const read = dialog.querySelector('#story-read');
  const start = dialog.querySelector('#story-go');
  function focusStep(step) {
    const index = steps.indexOf(step);
    nodes.forEach((node, i) => node.setAttribute('aria-pressed', String(i === index)));
    const active = nodes[index];
    const text = !step ? chapter.questDone : flags[step.flag] ? step.story :
      step === current ? step.hint : '先完成「' + current.title + '」，再继续探索吧。';
    info.textContent = text;
    if (active) active.scrollIntoView({ block:'nearest', inline:'center' });
    if (start) start.textContent = step === current ? '出发！' : '定位当前';
  }
  function toggleLore(show) {
    lore.hidden = !show;
    info.hidden = show;
    dialog.querySelector('.ms-list').hidden = show;
    read.textContent = show ? '看路线' : '读序章';
    if (start) start.hidden = show;
    if (!show) focusStep(current);
  }
  function close() {
    dialog.close();
    dialog.remove();
    leave();
  }
  nodes.forEach((node, i) => node.onclick = () => { Audio.uiClick(); focusStep(steps[i]); });
  read.onclick = () => { Audio.uiClick(); toggleLore(lore.hidden); };
  dialog.oncancel = e => { e.preventDefault(); close(); };
  dialog.onclick = e => { if (e.target === dialog) close(); };
  dialog.querySelector('#story-close').onclick = () => { Audio.uiClick(); close(); };
  if (start) start.onclick = () => {
    if (!lore.hidden || !dialog.querySelector('.cur[aria-pressed=true]')) return toggleLore(false);
    close();
    go();
  };
  uiRoot().append(dialog);
  dialog.showModal();
  focusStep(current);
  return dialog;
}
