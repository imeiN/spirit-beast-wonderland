import { buildCritter, setupStage } from '../toon.js';

// 快照和对话共用一张 WebGL 画布。HUD 仅保留小尺寸位图，不启动独立动画循环。
let studio;
function shoot(model, height, distance, background) {
  if (!studio) {
    studio = setupStage(document.createElement('canvas'), { fixed:true, w:240, h:240 });
    studio.renderer.shadowMap.enabled = false;
    studio.lights.ambient.intensity = .84;
  }
  const { scene, camera, renderer } = studio;
  scene.background.set(background);
  camera.position.set(0,height+.12,distance);
  camera.lookAt(0,height,0);
  scene.add(model);
  renderer.render(scene,camera);
  scene.remove(model);
  return renderer.domElement;
}

export function portrait(model, kind, background) {
  const copy = model.root.clone();
  copy.position.set(0,0,0);
  copy.rotation.set(0,kind === 'boss' ? -.16 : .14,0);
  copy.scale.setScalar(1);
  const [height,distance] = kind === 'pet' ? [.08,2.16] :
    kind === 'boss' ? [2,4] : [2.38,kind === 'wizard_hat' ? 3.75 : 3.12];
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 112;
  canvas.setAttribute('aria-hidden','true');
  canvas.getContext('2d').drawImage(shoot(copy,height,distance,background),0,0,112,112);
  return canvas;
}

export function speakerPortrait(kind) {
  const actor = buildCritter(kind);
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let frame, last = performance.now(), time = 0;
  const draw = () => shoot(actor.root,1.9,4.52,0xb1e8d7);
  const canvas = draw();
  function animate(now) {
    if (!canvas.isConnected) return;
    if (now-last >= 1000/24) {
      const dt = Math.min(.08,(now-last)/1000);
      time += dt;
      last = now;
      actor.update(dt,time);
      draw();
    }
    frame = requestAnimationFrame(animate);
  }
  if (!reduced) frame = requestAnimationFrame(animate);
  return {
    canvas,
    respond(first) { actor.play(first ? 'wave' : 'nod',first ? 1.45 : .72); },
    dispose() { cancelAnimationFrame(frame); },
  };
}
