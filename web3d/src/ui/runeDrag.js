// 指针位移越过阈值才开始拖动，保留点选和键盘按钮操作。
export function runeDrag(button, drop) {
  let pointer, start, ghost;
  let dragged = false;
  button.onpointerdown = e => {
    if (!e.isPrimary || e.button !== 0) return;
    pointer = e.pointerId;
    start = [e.clientX, e.clientY];
    dragged = false;
    button.setPointerCapture(pointer);
  };
  button.onpointermove = e => {
    if (pointer !== e.pointerId) return;
    if (!ghost) {
      if (Math.hypot(e.clientX - start[0], e.clientY - start[1]) < 7) return;
      dragged = true;
      ghost = document.createElement('span');
      ghost.className = 'rune-ghost';
      ghost.textContent = button.textContent;
      button.closest('.spell-layer').appendChild(ghost);
    }
    ghost.style.left = e.clientX + 'px';
    ghost.style.top = e.clientY + 'px';
  };
  function clear(e) {
    if (pointer !== e.pointerId) return;
    pointer = undefined;
    ghost?.remove();
    ghost = null;
  }
  button.onpointercancel = button.onlostpointercapture = clear;
  button.onpointerup = e => {
    if (pointer !== e.pointerId) return;
    clear(e);
    if (!dragged) return;
    const target = document.elementFromPoint(e.clientX,e.clientY)?.closest('#s-slots .slot');
    if (target) drop(Number(target.dataset.slot));
  };
  button.addEventListener('click', e => {
    if (dragged && e.detail) e.stopImmediatePropagation();
  }, true);
}
