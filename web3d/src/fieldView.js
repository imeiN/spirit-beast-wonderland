import { Vector3 } from 'three';

// 镜头只读物理位置，灵兽不参与碰撞或修改寻路队列。
export function fieldView(camera, base) {
  const focus = new Vector3(), point = new Vector3();
  const reduced = matchMedia('(prefers-reduced-motion: reduce)');
  let wide = false;
  try { wide = localStorage.getItem('sbw-wide') === '1'; } catch {}
  let idle = 0;
  function follow(ctrl, dt, snap = false) {
    const {pos, vel, y} = ctrl;
    const speed = Math.min(1, Math.hypot(vel.x, vel.y) / 7);
    const ratio = wide ? 1 : .66 + (reduced.matches ? 0 : .12 * speed);
    const lead = reduced.matches ? 0 : .16;
    const x = pos.x + vel.x * lead, z = pos.z + vel.y * lead;
    const blend = snap ? 1 : 1 - Math.exp(-4 * dt);
    camera.position.lerp(point.set(x, base.y * ratio, z + base.z * ratio), blend);
    focus.lerp(point.set(x, base.lookY * ratio + y * .5, z + base.lookZ * ratio), blend);
    camera.lookAt(focus);
  }
  function companion(ctrl, pet, dt, t) {
    const goal = ctrl.goal;
    const moving = Math.hypot(ctrl.vel.x, ctrl.vel.y) > .45;
    idle = moving || goal || !ctrl.grounded ? 0 : idle + dt;
    let dx = 1.35, dz = -.42;
    if (goal || moving) {
      const x = goal ? goal.x - ctrl.pos.x : ctrl.vel.x;
      const z = goal ? goal.z - ctrl.pos.z : ctrl.vel.y;
      const length = Math.max(.01, Math.hypot(x,z));
      const lead = goal ? Math.min(2.1, length * .7) : -.8;
      dx = (x * lead + z * 1.22) / length;
      dz = (z * lead - x * 1.22) / length;
    } else if (!reduced.matches) {
      dx += .25 * Math.sin(idle * 1.8);
      dz += .48 * Math.sin(idle);
      if (idle >= 9) { pet.cheer(.8); idle = 0; }
    }
    pet.update(dt,t);
    const height = ctrl.y + (goal ? 2.05 : 1.55) + .13 * Math.sin(t * 2.6);
    pet.root.position.lerp(point.set(ctrl.pos.x + dx, height, ctrl.pos.z + dz), 1 - Math.exp(-6 * dt));
  }
  return {
    follow, companion, get wide() { return wide; },
    toggle() {
      wide = !wide;
      try { localStorage.setItem('sbw-wide', wide ? '1' : '0'); } catch {}
    },
  };
}
