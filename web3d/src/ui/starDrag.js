// 从最近点亮的星星拖线。只在松手时判定，途中经过别的星星不扣心。
export function bindStarDrag(svg, pick) {
  let drag;
  const line = svg.querySelector('.tr-preview');
  const local = e => new DOMPoint(e.clientX, e.clientY).matrixTransform(svg.getScreenCTM().inverse());
  const reset = () => {
    drag = null;
    line.style.display = 'none';
  };
  svg.onpointerdown = e => {
    const start = e.target.closest('.tr-star.current');
    if (!start || !e.isPrimary || e.button !== 0) return;
    drag = {id:e.pointerId, start};
    svg.setPointerCapture(e.pointerId);
    const center = start.transform.baseVal.getItem(0).matrix;
    line.setAttribute('x1', center.e);
    line.setAttribute('y1', center.f);
  };
  svg.onpointermove = e => {
    if (e.pointerId !== drag?.id) return;
    const end = local(e);
    line.setAttribute('x2', end.x);
    line.setAttribute('y2', end.y);
    line.style.display = 'block';
  };
  svg.onpointerup = e => {
    if (e.pointerId !== drag?.id) return;
    const target = document.elementFromPoint(e.clientX, e.clientY)?.closest('.tr-star');
    if (drag.start.classList.contains('current') && target && svg.contains(target)) pick(Number(target.dataset.i));
    reset();
  };
  svg.onlostpointercapture = svg.onpointercancel = reset;
}
