import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import { CHAPTERS } from '../../web3d/src/chapters/index.js';
const root='Content/SpiritData/';
const {version,chapters,voices}=JSON.parse(readFileSync(root+'World.json'));
assert.equal(version,1);
assert.equal(chapters.length,3);
const ids=new Set();
for(const [i,c] of chapters.entries()) {
  const source=CHAPTERS[i];
  assert.equal(c.id,source.id);
  assert.equal(c.questions.length,[193,80,80][i]);
  for (const key of ['mainline','trials','dungeons','flags','topics','story','puzzles','npcs'])
    assert.equal(JSON.stringify(c[key]),JSON.stringify(source[key]),key);
  assert.equal(c.mainline.length,22);
  for (const q of c.questions) {
    assert(!ids.has(q.id) && q.chapter===c.id && c.topics[q.topicId]);
    assert(Number.isInteger(q.quiz.a) && q.quiz.opts[q.quiz.a]);
    ids.add(q.id);
  }
  for (const [z,x] of c.world.river) assert.equal(x,source.world.streamX(z));
  for(const step of c.mainline) if(step.trial) assert(c.trials.some(t=>t.id===step.trial&&t.flag===step.flag));
}
const first=chapters[0];
assert.deepEqual(first.mainline.slice(0,2).map(t=>t.flag),['altar_lit','trial_main_memory']);
assert.equal(first.trials[0].id,first.mainline[1].trial);
assert.equal(first.tierCfg[1].memPairs,3);
assert.equal(first.tierCfg[1].hearts,3);
assert.deepEqual(first.puzzles.altar_oracle.stones,['山','月','日','水']);
assert.deepEqual(first.puzzles.altar_oracle.bowls.map(b=>b.char),['日','山','水']);
assert(first.dialogs.owl_altar.initial.lines[1]);
for(const file of Object.values(voices))
  assert.deepEqual(readFileSync(root+'Voice/'+file),readFileSync('../web3d/public/voice/'+file));
console.log('源数据核对通过',ids.size,'题',Object.keys(voices).length,'条语音');
