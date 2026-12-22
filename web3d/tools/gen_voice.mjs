// 预生成全部固定台词的自然语音（神经网络 TTS），产出 public/voice/*.mp3 + src/voice-manifest.json
// 运行：node tools/gen_voice.mjs [--force]
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { PUZZLES, SPIRIT_CATALOG, KNOWLEDGE_CARDS, SPELL_BANKS } from '../src/data.js';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const outDir = path.join(root, 'public', 'voice');
fs.mkdirSync(outDir, { recursive: true });

const jobs = [];
const add = (raw, spoken) => {
  if (!raw || jobs.some(j => j.raw === raw)) return;
  jobs.push({ raw, spoken: spoken || raw });
};

add('欢迎来到万象群岛，选一位喜欢的小朋友主角出发吧。');
add('小云兽睡迷糊了，选一张魔法卡唤醒它吧。');
for (const p of Object.values(PUZZLES)) add(p.voice, p.voice);
for (const m of Object.values(SPIRIT_CATALOG)) add(`${m.name}。${m.lore}`, `${m.name}。${m.lore}`);
for (const c of Object.values(KNOWLEDGE_CARDS)) add(c.summary, c.summary);

// 战斗题面：把符号/拼音改写成适合朗读的口语（入场文本不变，只影响配音）
function spokenForSpell(q) {
  return q
    .replace(/【\s*】/g, (m, _i, s) => (s.includes('＝') ? '几' : '什么'))
    .replace(/「([^」]*?)\s*[a-zāáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜü]+」/gi, '「$1」字')
    .replace(/（([^）]*)）/g, '。$1。')
    .replace(/＋/g, ' 加 ')
    .replace(/－/g, ' 减 ')
    .replace(/＝/g, ' 等于 ')
    .replace(/\s+/g, ' ')
    .trim();
}
for (const bank of Object.values(SPELL_BANKS)) {
  for (const p of bank) add(p.q, spokenForSpell(p.q));
}

const manifest = {};
const pyJobs = [];
for (const j of jobs) {
  const file = crypto.createHash('sha1').update(j.spoken).digest('hex').slice(0, 10) + '.mp3';
  manifest[j.raw] = file;
  pyJobs.push({ name: j.raw.slice(0, 14), text: j.spoken, file: path.join(outDir, file) });
}
const jobFile = '/tmp/voice_jobs.json';
fs.writeFileSync(jobFile, JSON.stringify(pyJobs));
const args = [path.join(root, 'tools', 'synth_voice.py'), jobFile];
if (process.argv.includes('--force')) args.push('--force');
const r = spawnSync('python3', args, { stdio: 'inherit' });
if (r.status !== 0) process.exit(r.status || 1);
fs.writeFileSync(path.join(root, 'src', 'voice-manifest.json'), JSON.stringify(manifest, null, 2));
console.log(`manifest: ${Object.keys(manifest).length} lines`);
