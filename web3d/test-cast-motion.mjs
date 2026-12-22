// 只测试骨架与表情状态，光晕贴图使用空画布替身。实际渲染由 test-cast.mjs 验证。
import assert from 'node:assert/strict';
import { buildKid, buildSpirit } from './src/toon.js';

globalThis.document = {
  createElement: () => ({
    getContext: () => ({
      createRadialGradient: () => ({ addColorStop() {} }),
      fillRect() {},
    }),
  }),
};

for (const id of ['fox', 'panda', 'bunny']) {
  const hero = buildKid(id);
  const { arms, legs } = hero.rig;
  const angles = [];
  for (let i=0;i<90;i++) {
    hero.update(1/60,i/60,{ speed:5, grounded:true });
    angles.push([legs[0].knee.rotation.x, legs[1].knee.rotation.x, arms[0].elbow.rotation.x]);
  }
  for (const index of [0,1,2]) {
    const samples = angles.map(a => a[index]);
    assert.ok(Math.max(...samples)-Math.min(...samples)>.25, id+' 的关节需要参与步态');
  }
  assert.ok(angles.every(([a,b]) => Math.min(a,b)<.1), '支撑腿保持伸展');
  for (const hat of ['straw_hat','wizard_hat','scholar_cap','none']) hero.setHat(hat);
  hero.play('cheer',.2);
  assert.equal(hero.state.mood,'happy');
  for (let i=0;i<20;i++) hero.update(1/60,2+i/60);
  assert.equal(hero.state.mood,'normal');
}
for (const id of ['firefly','sprout','cloud','sunbird','mechcoon']) {
  const pet = buildSpirit(id);
  const advance = () => { for(let i=0;i<90;i++) pet.update(1/60,i/60); };
  for(const action of ['eat','cheer','sad']) {
    pet.play(action,.4);
    assert.equal(pet.state.mood,action==='sad'?'sad':'happy');
    advance();
    assert.equal(pet.state.mood,'normal');
    assert.equal(pet.state.eatT,0);
  }
  pet.play('sad');
  pet.cheer();
  advance();
  assert.equal(pet.state.mood,'sad','临时动作不能覆盖持续状态');
  pet.play('normal');
  assert.equal(pet.state.mood,'normal');
}
console.log('三位主角关节步态、五只伙伴表情恢复通过');
