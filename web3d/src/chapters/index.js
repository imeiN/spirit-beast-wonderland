// 灵兽奇境 3D · 章节注册表
// 章节 = 内容配置包（不是玩法代码）。新增章节：写 chapters/chN.js 并在这里登记一行。
// 星图、存档分桶、任务指引、星印归属都从这份注册表读取。
import { CH1 } from './ch1.js';
import { CH2 } from './ch2.js';
import { CH3 } from './ch3.js';

// 已落地章节（可进入、可读档的群岛世界）：v8 第二章「四时原野」、v10 第三章「镜海词湾」世界接入
export const CHAPTERS = [CH1, CH2, CH3];
// 内容就绪但世界尚未接入的章节（星图显示「内容已备」）：当前没有，下一章接入前先写在这里
export const CONTENT_CHAPTERS = [];
export const CURRENT_CHAPTER = CH1.id;

// 已规划但尚未落地的章节蓝图：星图里作为「云海更远处」的灰星 / 锁定提示展示
export const CHAPTER_BLUEPRINTS = [
  { id: 'ch4', order: 4, name: '云上集市', subtitle: '生活与实践', theme: 'market', status: 'planned', unlockAfter: 'ch3', blurb: '云朵上的小集市，用人民币、尺子和钟表解决真问题。' },
  { id: 'ch5', order: 5, name: '星图高塔', subtitle: '复习与综合', theme: 'tower', status: 'planned', unlockAfter: 'ch4', blurb: '把前四章还没想明白的星星，一颗一颗重新点亮。' },
];

// 所有已登记章节（含内容就绪）：用于星印主题 / 旗标归属 / 题目主题校验
const REGISTERED = [...CHAPTERS, ...CONTENT_CHAPTERS];

// 全量星印（掌握度主题）与知识点主题注册表
export const ALL_MASTERY_TOPICS = {};
export const ALL_TOPICS = {};
for (const ch of REGISTERED) {
  for (const [k, v] of Object.entries(ch.mastery || {})) ALL_MASTERY_TOPICS[k] = v;
  for (const [k, v] of Object.entries(ch.topics || {})) ALL_TOPICS[k] = { ...v, chapter: ch.id, grade: ch.grade || 1 };
}

const FLAG_OWNER = {};
const TOPIC_OWNER = {};
for (const ch of REGISTERED) {
  for (const f of Object.keys(ch.flags || {})) FLAG_OWNER[f] = ch.id;
  for (const t of Object.keys(ch.mastery || {})) TOPIC_OWNER[t] = ch.id;
}

export function getChapter(id) {
  return REGISTERED.find(c => c.id === id) || null;
}

export function isChapterLive(id) {
  return CHAPTERS.some(c => c.id === id);
}

// 星图用：按序返回全部章节（已落地 + 内容就绪 + 规划中）
export function chapterList() {
  return [
    ...CHAPTERS.map(c => ({
      id: c.id, order: c.order, name: c.name, subtitle: c.subtitle,
      theme: c.theme, status: 'live', blurb: c.blurb, grade: c.grade || 1,
    })),
    ...CONTENT_CHAPTERS.map(c => ({
      id: c.id, order: c.order, name: c.name, subtitle: c.subtitle,
      theme: c.theme, status: 'content', blurb: c.blurb, grade: c.grade || 1,
    })),
    ...CHAPTER_BLUEPRINTS.map(c => ({ ...c })),
  ].sort((a, b) => a.order - b.order);
}

// 旗标 → 所属章节（新增章节的旗标写进自己的桶里，旧章节旗标语义不变）
export function chapterOfFlag(flag) {
  return FLAG_OWNER[flag] || CURRENT_CHAPTER;
}

// 星印主题 → 所属章节
export function chapterOfTopic(topic) {
  return TOPIC_OWNER[topic] || null;
}

export function defaultChapterState(id) {
  const ch = getChapter(id);
  return { flags: { ...(ch ? ch.flags : {}) }, stars: {} };
}
