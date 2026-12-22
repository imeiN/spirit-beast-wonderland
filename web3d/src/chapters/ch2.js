// 灵兽奇境 3D · 第二章「四时原野 · 四季与时间」（二年级 · v8 世界接入，可进入）
// 与第一章同构的配置包：星印（6 枚）/ 主题 / 22 关主线（11 探索印记 + 11 试炼星门）/ 5 个闲逛副本 /
// 序章剧情 / 难度阶梯（沿用 ch1 的 TIERS 与 TIER_CFG）/ 世界几何（4 岛 + 3 条吊桥 + 谷雨溪 + 夏至荷塘）/
// 四时印记（CH2_SIGILS）/ 小伙伴与对话 / 32 枚橡果 / 知识槽位（15 枚）。题库见 ch2-knowledge.js（80 条，grade=2）。
import { DOMAINS, HERO_RANKS, TIERS, TIER_CFG, TRIAL_MOTIFS } from './ch1.js';

export const CH2_ID = 'ch2';
export const CH2_GRADE = 2;

// ---------- 星印（掌握度主题，6 枚）----------
export const CH2_MASTERY_TOPICS = {
  mul_table: '表内乘法 · 乘法口诀',
  div_basic: '表内除法 · 平均分',
  time_clock: '认识时间 · 几时几分',
  radical_dict: '部首查字 · 偏旁归类',
  seasons_poem: '四季诗文 · 古诗积累',
  sentence_write: '句子与写话 · 比喻与留言条',
};

// ---------- 知识点主题注册表（15 个：6 星印 + 9 拓展）----------
export const CH2_KNOWLEDGE_TOPICS = {
  mul_table: { label: '表内乘法 · 乘法口诀', subject: 'math', mastery: true },
  div_basic: { label: '表内除法 · 平均分', subject: 'math', mastery: true },
  time_clock: { label: '认识时间 · 几时几分', subject: 'math', mastery: true },
  radical_dict: { label: '部首查字 · 偏旁归类', subject: 'chinese', mastery: true },
  seasons_poem: { label: '四季诗文 · 古诗积累', subject: 'chinese', mastery: true },
  sentence_write: { label: '句子与写话 · 比喻与留言条', subject: 'chinese', mastery: true },
  math_100: { label: '数学 · 100 以内加减', subject: 'math', mastery: false },
  math_measure: { label: '数学 · 长度、质量与角', subject: 'math', mastery: false },
  math_data: { label: '数学 · 统计、方向与图形运动', subject: 'math', mastery: false },
  english_letter: { label: '英语 · 字母与拼读', subject: 'english', mastery: false },
  english_life2: { label: '英语 · 季节与生活句型', subject: 'english', mastery: false },
  science_world: { label: '自然科学 · 四季、磁铁与星空', subject: 'science', mastery: false },
  safety_life2: { label: '生活安全 · 校园与户外', subject: 'safety', mastery: false },
  art_craft: { label: '艺术审美 · 手工与民族乐器', subject: 'art', mastery: false },
  heart_self: { label: '情绪品格 · 认识自己与合作', subject: 'heart', mastery: false },
};

// ---------- 主线剧情：序章 + 22 关（四季与时间）----------
export const CH2_STORY = {
  title: '序章 · 四时之风停了',
  lines: [
    '云海那头的四时原野，本该春有花、夏有雨、秋有果、冬有雪。',
    '可这几天，四时之风停在了半路：花不开、钟不响、雪也不落。',
    '风铃声里藏着时间的秘密——每弄懂一个知识点，就能让一个季节重新转起来。',
    '你带着灵兽伙伴跨过星图航线，从第一座春分风铃开始吧。',
  ],
};

const STEP_TITLES = [
  ['spring_bell_rung', '春分风铃', '摇响四时原野入口的春分风铃，叫醒沉睡的春天'],
  [null, '晨光记忆', '试炼星门 · 晨光记忆：在四时原野的晨光花田，翻开星牌把词语和意思配成对'],
  ['rain_bridge_fixed', '谷雨小桥', '帮河狸木匠修好谷雨小桥（两位数加减数板）'],
  ['kite_untangled', '清明纸鸢', '帮小动物解开缠在树上的清明纸鸢（句子与标点）'],
  [null, '时分石桥', '试炼星门 · 时分石桥：用算式石板铺出越过溪面的石桥'],
  ['pond_clock_set', '池塘时钟', '帮池塘小蛙拨准钟表，让池塘重新按点唱歌'],
  [null, '夏至问答', '试炼星门 · 夏至问答：限时答对自然科学星题'],
  ['season_song_learned', '四季歌谣', '在谷雨溪畔学会四季歌谣（四季词语与古诗）'],
  [null, '秋风词笛', '试炼星门 · 秋风词笛：听音辨调，吹响四个声调的牧笛'],
  ['harvest_counted', '秋收数果', '帮小松鼠用乘法数清楚秋收的果篮'],
  [null, '秋收配对', '试炼星门 · 秋收配对：翻开星牌把算式和答案配成对'],
  ['leaf_postbox', '霜叶邮局', '在霜叶山丘写一张留言条，投进霜叶邮筒'],
  [null, '霜叶星图', '试炼星门 · 霜叶星图：按字母顺序点亮霜叶星座'],
  ['radical_gate_open', '部首石门', '用部首查字法打开山丘上的部首石门（偏旁归类）'],
  [null, '雪地量桥', '试炼星门 · 雪地量桥：算对算式，把雪地量桥铺到对岸'],
  ['snow_gauge_read', '雪地量尺', '在冬雪台地读一读雪地量尺（厘米、米、克与千克）'],
  [null, '雪原问答', '试炼星门 · 雪原问答：限时答对校园与户外安全星题'],
  ['year_tree_planted', '年轮树', '种下一棵年轮树，数一数年轮记住时间'],
  [null, '时钟记忆', '试炼星门 · 时钟记忆：翻开星牌，把时间和活动配上对'],
  ['spring_found', '找春天', '在台地边找一找春天留下的讯号（四季变化与月相）'],
  [null, '四季画廊', '试炼星门 · 四季画廊：限时答对艺术审美星题'],
  [null, '星塔综合', '试炼星门 · 星塔综合：按顺序点亮星塔，把四季重新点亮'],
];
const CH2_TRIAL_BY_TITLE = {
  '晨光记忆': 'gate_ch2_memory', '时分石桥': 'gate_ch2_bridge', '夏至问答': 'gate_ch2_quiz',
  '秋风词笛': 'gate_ch2_tune', '秋收配对': 'gate_ch2_harvest', '霜叶星图': 'gate_ch2_frost_stars',
  '雪地量桥': 'gate_ch2_measure_bridge', '雪原问答': 'gate_ch2_snow_quiz', '时钟记忆': 'gate_ch2_clock_memory',
  '四季画廊': 'gate_ch2_art_quiz', '星塔综合': 'gate_ch2_star_tower',
};
const CH2_ISLAND_OF = ['main', 'main', 'main', 'main', 'main', 'main', 'main', 'west', 'west', 'west', 'west', 'east', 'east', 'east', 'east', 'north', 'north', 'north', 'north', 'north', 'main', 'main'];
const CH2_STEP_STORY = [
  '风铃“叮”地响了一声，四时原野的草尖冒出了嫩绿。',
  '星牌一张张翻开又合上，晨光把知识的影子照得清清楚楚。',
  '“谷雨前后，种瓜点豆。”小桥稳稳地架在了溪面上。',
  '纸鸢重新飞上了天，尾巴上的句子也顺顺当当了。',
  '算式石板一块块落下，溪水从桥下唱着歌流过去。',
  '钟面滴答滴答走起来，池塘按着整点唱起了歌。',
  '夏至的太阳高高挂起，星题一颗颗装进了伙伴的肚子。',
  '四季歌谣在溪畔飘开：春天柳绿花红，秋天秋高气爽。',
  '四声调子从笛孔里跑出来，秋风跟着一起打拍子。',
  '乘法口诀念了一遍又一遍，果篮里的果子数得清清楚楚。',
  '算式和答案凑成一对对，山谷里的枫叶红了一层。',
  '留言条投进邮筒，风把字句捎给了远方的朋友。',
  'A、B、C、D、E、F——字母星星在霜叶上空连成一只小鸟。',
  '部首石门上的偏旁一个个对齐，“吱呀”一声开了。',
  '雪地里的量桥铺平了，脚印一串串通向台地。',
  '量尺上刻度清清楚楚：一树高三米，一果重五十克。',
  '雪原上的安全星题答完了，风雪也温柔了许多。',
  '年轮树扎下了根，一圈一圈把四季都记在了心里。',
  '时间星牌一对对翻开，钟声“当——”地响了。',
  '春天留下的讯号找到了，雪下冒出了星星点点的小花。',
  '四季画廊里挂满了画，家长和孩子们驻足看了又看。',
  '星塔一层层亮起，四时之风重新吹过原野——春夏秋冬都回来了！',
];

export const CH2_FLAGS = {};
const CH2_MAINLINE_RAW = STEP_TITLES.map(([flag, title, hint], i) => {
  const no = i + 1;
  const isTrial = !flag;
  const f = flag || `trial_${CH2_TRIAL_BY_TITLE[title]}`;
  CH2_FLAGS[f] = false;
  return {
    id: `c2_${String(no).padStart(2, '0')}`, no, island: CH2_ISLAND_OF[i],
    kind: isTrial ? 'trial' : 'flag', flag: f,
    trial: isTrial ? CH2_TRIAL_BY_TITLE[title] : undefined,
    title, hint, story: CH2_STEP_STORY[i],
  };
});
export const CH2_MAINLINE = CH2_MAINLINE_RAW;
export const CH2_TRIALS = [
  { id: 'gate_ch2_memory', name: '晨光记忆', motif: 'memory', island: 'main', domain: 'chinese', subject: 'chinese', x: 26, z: 30, reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 }, intro: { lines: ['晨光花田里的星牌被露水打湿了。', '翻开两张星牌，把词语和它的意思配成一对吧。'] } },
  { id: 'gate_ch2_bridge', name: '时分石桥', motif: 'bridge', island: 'main', domain: 'math', subject: 'math', x: -24, z: -22, reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 }, intro: { lines: ['溪面上的石桥缺了几块石板。', '每算对一道算式，就有一块石板落进桥面。'] } },
  { id: 'gate_ch2_quiz', name: '夏至问答', motif: 'quiz', island: 'main', domain: 'science', subject: 'science', x: 40, z: -8, reward: { acorns: 20, xp: 28, feed: 22, stardust: 1 }, intro: { lines: ['夏至的太阳把星尘晒得暖烘烘的。', '限时答对自然科学星题，帮伙伴解解渴吧。'] } },
  { id: 'gate_ch2_tune', name: '秋风词笛', motif: 'tune', island: 'west', domain: 'art', subject: 'chinese', x: -104, z: 24, tones: [['风', 'fēng', 1], ['云', 'yún', 2], ['雨', 'yǔ', 3], ['雾', 'wù', 4]], reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 }, intro: { lines: ['秋风把牧笛的四个音吹乱了。', '看清拼音的声调，点出对应的调号，让笛声重新悠扬。'] } },
  { id: 'gate_ch2_harvest', name: '秋收配对', motif: 'memory', island: 'west', domain: 'math', subject: 'math', x: -132, z: 6, reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 }, intro: { lines: ['晒谷场上摆满了写着算式的星牌。', '翻开两张牌，把算式和得数配成一对吧。'] } },
  { id: 'gate_ch2_frost_stars', name: '霜叶星图', motif: 'constellation', island: 'east', domain: 'english', subject: 'english', x: 132, z: 4, seq: ['A', 'B', 'C', 'D', 'E', 'F'], reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 }, intro: { lines: ['霜叶山丘上空，一串字母星星被风吹散了。', '按字母顺序点亮星星，把霜叶星座连起来吧！'] } },
  { id: 'gate_ch2_measure_bridge', name: '雪地量桥', motif: 'bridge', island: 'east', domain: 'math', subject: 'math', x: 105, z: 30, reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 }, intro: { lines: ['雪地量桥的桥板被积雪盖住了。', '每算对一道算式，就扫出一块桥板，铺到对岸去。'] } },
  { id: 'gate_ch2_snow_quiz', name: '雪原问答', motif: 'quiz', island: 'north', domain: 'safety', subject: 'safety', x: -4, z: -124, reward: { acorns: 20, xp: 28, feed: 22, stardust: 1 }, intro: { lines: ['风雪里飘来几张安全小卡片。', '限时答对它们，平平安安走过雪原。'] } },
  { id: 'gate_ch2_clock_memory', name: '时钟记忆', motif: 'memory', island: 'north', domain: 'heart', subject: 'heart', x: 22, z: -100, reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 }, intro: { lines: ['台地上的老钟摆停了，时钟星牌撒了一地。', '翻开两张牌，把时间和活动配上对，钟声就会再响。'] } },
  { id: 'gate_ch2_art_quiz', name: '四季画廊', motif: 'quiz', island: 'main', domain: 'art', subject: 'art', x: -44, z: 26, reward: { acorns: 20, xp: 28, feed: 22, stardust: 1 }, intro: { lines: ['四季画廊开张啦，可小画框还藏着谜题。', '限时答对艺术星题，把四季的画挂上墙吧。'] } },
  { id: 'gate_ch2_star_tower', name: '星塔综合', motif: 'constellation', island: 'main', domain: 'science', subject: 'science', x: 16, z: -48, seq: ['1', '2', '3', '4', '5', '6', '7', '8'], reward: { acorns: 22, xp: 30, feed: 24, stardust: 1 }, intro: { lines: ['星塔的灯一盏盏暗下去了。', '按从小到大的顺序点亮星星，让四时之风重新吹过原野。'] } },
];
const CH2_STEP_OF_TRIAL = Object.fromEntries(CH2_MAINLINE.filter(m => m.kind === 'trial').map(m => [m.trial, m.no]));
for (const t of CH2_TRIALS) {
  const step = CH2_STEP_OF_TRIAL[t.id] || 1;
  t.tier = step <= 7 ? 1 : step <= 14 ? 2 : step <= 19 ? 3 : 4;
  t.flag = `trial_${t.id}`;
}

export const CH2_DUNGEONS = [
  { id: 'd2_spring_rain', name: '谷雨的第一滴雨', motif: 'quiz', domain: 'science', subject: 'science', speaker: '布谷鸟', npc: 'owl', reward: { acorns: 16, xp: 22, feed: 18, stardust: 1 },
    lines: ['布谷——布谷——谷雨要来了，可第一滴雨还在云里打盹。', '答对自然科学星题，请第一滴雨落下来吧。'] },
  { id: 'd2_summer_pond', name: '夏夜的荷塘', motif: 'memory', domain: 'chinese', subject: 'chinese', speaker: '池塘小蛙', npc: 'frog', reward: { acorns: 16, xp: 22, feed: 18, stardust: 1 },
    lines: ['呱呱！荷塘上漂着好多写满诗文的星牌。', '把诗句和它的意思配成对，荷花就会在月光里开放。'] },
  { id: 'd2_autumn_market', name: '秋日小集市', motif: 'bridge', domain: 'math', subject: 'math', speaker: '棉花小羊', npc: 'sheep', reward: { acorns: 18, xp: 24, feed: 20, stardust: 1 },
    lines: ['咩——秋日小集市的摊子摆成了长长一排，可账还没算清。', '算对算式，帮小摊主把果子一篮一篮数好吧。'] },
  { id: 'd2_winter_lantern', name: '冬夜灯笼星座', motif: 'constellation', domain: 'english', subject: 'english', seq: ['1', '2', '3', '4', '5', '6'], speaker: '清醒的小云兽', npc: 'boss', reward: { acorns: 18, xp: 24, feed: 20, stardust: 1 },
    lines: ['呼——冬夜的灯笼全灭了，只剩几颗小星星还亮着。', '帮云兽按顺序连起星星，把灯笼重新点亮吧。'] },
  { id: 'd2_clock_repair', name: '修不好的小闹钟', motif: 'tune', domain: 'art', subject: 'chinese', tones: [['天', 'tiān', 1], ['云', 'yún', 2], ['雨', 'yǔ', 3], ['夜', 'yè', 4]], speaker: '风铃小鹿', npc: 'deer', reward: { acorns: 16, xp: 22, feed: 18, stardust: 1 },
    lines: ['叮铃——小闹钟的四个音都跑调了，它急得直转圈。', '听一听拼音的声调，把调号一个个拨回来吧。'] },
];

// 与 ch1 同序：越往后难度越高（复用于第二章世界接入后的试炼/副本）
export const CH2_TERRITORY = {
  islands: [
    { id: 'main', name: '四时原野', r: 64 },
    { id: 'west', name: '谷雨溪畔', r: 44 },
    { id: 'east', name: '霜叶山丘', r: 46 },
    { id: 'north', name: '冬雪台地', r: 42 },
  ],
};
export const CH2_QUEST_DONE = '四季之风重新吹过原野啦！回四时原野自由探索，或者经由星图回到晨曦群岛看看吧';
export function questHint2(flags = {}) {
  for (const step of CH2_MAINLINE) if (!flags[step.flag]) return step.hint;
  return CH2_QUEST_DONE;
}
export function trialTier2(id) {
  const t = CH2_TRIALS.find(x => x.id === id);
  return t ? t.tier : 1;
}

// ============================================================================
// v8「四时原野」世界接入：几何 / 四时印记 / 小伙伴 / 橡果 / 知识槽位
// ============================================================================
// ---------- 地图几何（由 src/world.js 的 createWorld 派生寻路 / 高度场）----------
export const CH2_RIVER_BLOCK = 1.75;
export const CH2_BRIDGE = { z: 1.2, half: 0.46, halfLen: 2.5 };
export const CH2_STREAM_X = (z) => 0.55 * Math.sin(z * 0.26) - 0.13 * z;
export const CH2_RIVER_HALF_LEN = 56;

// 四座浮空岛：主岛四时原野（春）＋ 谷雨溪畔（西，夏雨）＋ 霜叶山丘（东，秋）＋ 冬雪台地（北，冬）
export const CH2_ISLANDS = [
  {
    id: 'main', name: '四时原野', x: 0, z: 0, r: 64, edge: 63.1,
    topColor: 0x9BD58C, cliffColor: 0xC49A6E, cliff2Color: 0xB2875E, baseColor: 0xA2949E, tipColor: 0x8F828F,
  },
  {
    id: 'west', name: '谷雨溪畔', x: -118, z: 14, r: 44, edge: 43.1,
    topColor: 0x8FD2C2, cliffColor: 0xB58F6F, cliff2Color: 0xA27F60, baseColor: 0x9A93A2, tipColor: 0x877F90,
  },
  {
    id: 'east', name: '霜叶山丘', x: 118, z: 18, r: 46, edge: 45.1,
    topColor: 0xE2B77C, cliffColor: 0xB98457, cliff2Color: 0xA67349, baseColor: 0x9C8E92, tipColor: 0x8B7D84,
  },
  {
    id: 'north', name: '冬雪台地', x: 10, z: -114, r: 42, edge: 41.1,
    topColor: 0xEFF6F8, cliffColor: 0xB9B4C8, cliff2Color: 0xA5A1B6, baseColor: 0x9893A8, tipColor: 0x868096,
  },
];
// 夏至荷塘（主岛东岸的池塘：只做景观 + 阻挡，不能走进去；旁边就是「池塘时钟」印记）
export const CH2_LAKE = { x: 27, z: -26, r: 5.5 };

export const CH2_SPANS = [
  {
    id: 'west', name: '谷雨吊桥', island: 'west', a: [-62.16, 7.38], b: [-75.1, 8.9],
    half: 0.95, baseY: 0.14, archY: 0.34, deckA: 0xC9E3DA, deckB: 0xB4D4C9, post: 0x6E8F85, rope: 0xD9E9E2,
  },
  {
    id: 'east', name: '霜叶吊桥', island: 'east', a: [62.16, 9.44], b: [73.9, 11.27],
    half: 0.95, baseY: 0.14, archY: 0.42, deckA: 0xE7B87E, deckB: 0xD7A468, post: 0x8F5B34, rope: 0xC99A62,
  },
  {
    id: 'north', name: '冬雪长桥', island: 'north', a: [5.47, -62.36], b: [6.45, -73.55],
    half: 0.95, baseY: 0.14, archY: 0.36, deckA: 0xF2EAD9, deckB: 0xE2D8C4, post: 0x8A7F96, rope: 0xCFC6DC,
  },
];
export const CH2_ZONES = ['mainW', 'mainE', 'west', 'east', 'north'];
export const CH2_ZONE_LABELS = {
  mainW: '四时原野·西岸', mainE: '四时原野·东岸', west: '谷雨溪畔', east: '霜叶山丘', north: '冬雪台地',
};

// ---------- 四时印记（11 个非星门主线关的探索点：点击 → 对话 → 答对一小道本章题 → 落旗标）----------
// 与星门交替排满 22 关；kind 决定场景里立什么造型（bell/bridge/kite/clock/song/harvest/postbox/gate/ruler/tree/spring）
export const CH2_SIGILS = [
  {
    flag: 'spring_bell_rung', no: 1, title: '春分风铃', island: 'main', x: -14, z: 16,
    kind: 'bell', color: 0xFFC85A, npc: 'deer', speaker: '风铃小鹿', domain: 'chinese',
    lines: ['叮铃——四时原野的春天睡过了头，春分风铃怎么摇都不响。', '铃身上刻着一句《春晓》——答对下面的小题，风铃就会醒过来！'],
    verse: '春眠不觉晓，处处闻啼鸟。夜来风雨声，花落知多少。',
  },
  {
    flag: 'rain_bridge_fixed', no: 3, title: '谷雨小桥', island: 'main', x: -3.4, z: -1.8,
    kind: 'bridge', color: 0x69C4B4, npc: 'beaver', speaker: '河狸木匠', domain: 'math',
    lines: ['谷雨前后，种瓜点豆。可小桥的木板少了一块，过不了河啦。', '算对这一题，就有一块写着答案的木板补进桥面！'],
    verse: '二十四节气 · 谷雨：雨生百谷，播种的好时节。',
  },
  {
    flag: 'kite_untangled', no: 4, title: '清明纸鸢', island: 'main', x: 16, z: 8,
    kind: 'kite', color: 0x7CC7F2, npc: 'lark', speaker: '百灵鸟歌手', domain: 'chinese',
    lines: ['清明时节风正好，可纸鸢缠在了大树上，尾巴上的句子也被吹乱了。', '把标点送回句子里，纸鸢就能重新飞上天！'],
    verse: '清明时节雨纷纷，路上行人欲断魂。',
  },
  {
    flag: 'pond_clock_set', no: 6, title: '池塘时钟', island: 'main', x: 18.5, z: -24.5,
    kind: 'clock', color: 0x8FD3E8, npc: 'frog', speaker: '池塘小蛙', domain: 'math',
    lines: ['呱呱！荷塘边的大钟停在了 7 时半，青蛙们的整点合唱都乱套了。', '认一认钟面上的时间，把钟拨回正确的位置吧！'],
    verse: '分针指着 6，时针走过 7，就是 7 时 30 分。',
  },
  {
    flag: 'season_song_learned', no: 8, title: '四季歌谣', island: 'west', x: -111, z: 6,
    kind: 'song', color: 0xF28FA0, npc: 'lark', speaker: '百灵鸟歌手', domain: 'chinese',
    lines: ['谷雨溪畔飘着四季歌谣的调子，可有一句怎么也想不起来。', '补上这句写四季的诗，歌谣就完整啦！'],
    verse: '春有百花秋有月，夏有凉风冬有雪。',
  },
  {
    flag: 'harvest_counted', no: 10, title: '秋收数果', island: 'west', x: -127, z: 21,
    kind: 'harvest', color: 0xF0A64A, npc: 'sheep', speaker: '棉花小羊', domain: 'math',
    lines: ['咩——秋收啦！果篮里装着好多橡果，可我数来数去总也数不清。', '用乘法口诀算一算，帮我把果篮数清楚吧！'],
    verse: '每篮 6 个，3 篮就是 3 × 6 = 18 个。',
  },
  {
    flag: 'leaf_postbox', no: 12, title: '霜叶邮局', island: 'east', x: 114, z: 11,
    kind: 'postbox', color: 0xE0784A, npc: 'lark', speaker: '百灵鸟邮差', domain: 'chinese',
    lines: ['霜叶邮局的邮筒被枫叶埋住了，留言条上的称呼和署名也被风吹掉了。', '帮它把留言条写完整，把信投进邮筒吧！'],
    verse: '留言条：先写称呼，再写事情，最后写署名和日期。',
  },
  {
    flag: 'radical_gate_open', no: 14, title: '部首石门', island: 'east', x: 125, z: 26,
    kind: 'gate', color: 0xE8A23C, npc: 'sheep', speaker: '棉花小羊', domain: 'chinese',
    lines: ['霜叶山丘的石门紧闭着，门上刻着「氵、扌、艹」几个偏旁。', '用部首查字法找出正确的部首，石门就会「吱呀」一声打开！'],
    verse: '「江」的部首是「氵」，「拍」的部首是「扌」，「花」的部首是「艹」。',
  },
  {
    flag: 'snow_gauge_read', no: 16, title: '雪地量尺', island: 'north', x: 16, z: -109.5,
    kind: 'ruler', color: 0xBFD9EE, npc: 'owl', speaker: '守时猫头鹰', domain: 'math',
    lines: ['冬雪台地上立着一把大雪尺，刻着厘米和米。', '读一读量尺上的刻度，量对雪人的身高吧！'],
    verse: '1 米 = 100 厘米；一树高三米，一果重五十克。',
  },
  {
    flag: 'year_tree_planted', no: 18, title: '年轮树', island: 'north', x: 4, z: -120,
    kind: 'tree', color: 0x7FBF8A, npc: 'owl', speaker: '守时猫头鹰', domain: 'science',
    lines: ['年轮树的小树苗还没扎下根，树桩上一圈圈年轮藏着时间的秘密。', '数一数年轮、答对这个小题，把小树苗种进土里吧！'],
    verse: '树木每长一年，年轮就多一圈；数年轮就能知道树几岁。',
  },
  {
    flag: 'spring_found', no: 20, title: '找春天', island: 'north', x: 17, z: -122,
    kind: 'spring', color: 0x9BE08A, npc: 'boss', speaker: '清醒的小云兽', domain: 'science',
    lines: ['雪地边藏着一点绿芽，那是春天留下的讯号。', '辨一辨四季的变化，找出春天的小讯号吧！'],
    verse: '春芽夏荷秋叶冬雪，四季轮转不停歇。',
  },
];

// ---------- 岛上的小伙伴（对话为风味提示；状态随主线旗标变化）----------
export const CH2_NPCS = {
  deer:   { x: -19, z: 12, label: '风铃小鹿' },
  beaver: { x: -5.2, z: 3.6, label: '河狸木匠' },
  lark:   { x: -101, z: 16, label: '百灵鸟歌手' },
  frog:   { x: 21.5, z: -32.5, label: '池塘小蛙' },
  sheep:  { x: 113, z: 34, label: '棉花小羊' },
  owl:    { x: 0, z: -107, label: '守时猫头鹰' },
  boss:   { x: 14, z: -40, label: '清醒的小云兽' },
};
export const CH2_DIALOGS = {
  deer: (f) => f.spring_bell_rung ? {
    npc: 'deer', speaker: '风铃小鹿',
    lines: ['叮铃——风铃响啦，四时原野的春天回来了！', '去晨光花田的星门看看吧，那里的星牌被露水打湿了。'],
    verse: '春眠不觉晓，处处闻啼鸟。', actionLabel: '再见', action: '',
  } : {
    npc: 'deer', speaker: '风铃小鹿',
    lines: ['呀，你是从星图航线来的小客人吧？', '原野的四季停住了，先帮我摇响旁边的春分风铃好不好？'],
    verse: '四时之风：春生、夏长、秋收、冬藏。', actionLabel: '再见', action: '',
  },
  beaver: (f) => f.rain_bridge_fixed ? {
    npc: 'beaver', speaker: '河狸木匠',
    lines: ['谷雨小桥稳稳当当，可以过河去东岸啦。', '谷雨溪畔的歌谣还等着有人去学呢。'],
    verse: '一道小溪，一孔石桥。', actionLabel: '再见', action: '',
  } : {
    npc: 'beaver', speaker: '河狸木匠',
    lines: ['谷雨前后，种瓜点豆。可我的小桥还缺一块木板呢。', '去桥头看看「谷雨小桥」的印记，帮我算对那道题吧。'],
    verse: '谷雨：雨生百谷，播种好时节。', actionLabel: '再见', action: '',
  },
  lark: (f) => f.season_song_learned ? {
    npc: 'lark', speaker: '百灵鸟歌手',
    lines: ['歌谣学全啦，四季的风都跟着唱起来了！', '摘果子的时候可别忘了用乘法数一数哟。'],
    verse: '春有百花秋有月，夏有凉风冬有雪。', actionLabel: '再见', action: '',
  } : {
    npc: 'lark', speaker: '百灵鸟歌手',
    lines: ['谷雨溪畔的风会唱歌，可有一句歌词被雨打湿啦。', '替我去「四季歌谣」的印记那里补上它吧！'],
    verse: '四季歌谣：春有百花秋有月。', actionLabel: '再见', action: '',
  },
  frog: (f) => f.pond_clock_set ? {
    npc: 'frog', speaker: '池塘小蛙',
    lines: ['呱呱！荷塘的钟又准了，整点合唱开始啦！', '夏天的雨就要来了，荷花开得正好呢。'],
    verse: '分针指着 12，时针指着几，就是几时整。', actionLabel: '再见', action: '',
  } : {
    npc: 'frog', speaker: '池塘小蛙',
    lines: ['呱呱——荷塘边的大钟停住啦，我连几点都不知道了。', '帮我看看「池塘时钟」的印记，把钟拨准吧！'],
    verse: '时针走一大格是 1 小时。', actionLabel: '再见', action: '',
  },
  sheep: (f) => f.harvest_counted ? {
    npc: 'sheep', speaker: '棉花小羊',
    lines: ['咩——果篮数清啦，谢谢你把乘法用得这么好！', '霜叶山丘上的邮筒还等着信使呢。'],
    verse: '每篮 6 个，3 篮是 18 个。', actionLabel: '再见', action: '',
  } : {
    npc: 'sheep', speaker: '棉花小羊',
    lines: ['咩——秋收的果子堆成了小山，我数来数去总也数不清。', '帮我去「秋收数果」的印记看看，用乘法数一数吧！'],
    verse: '乘法口诀：三六十八。', actionLabel: '再见', action: '',
  },
  owl: (f) => (f.snow_gauge_read && f.year_tree_planted) ? {
    npc: 'owl', speaker: '守时猫头鹰',
    lines: ['咕咕——量尺量完了，年轮树也种下了，时间都记在心里啦。', '冬雪台地边还有一点春天留下的讯号，去找找看吧。'],
    verse: '一年有四季，四季十二月。', actionLabel: '再见', action: '',
  } : {
    npc: 'owl', speaker: '守时猫头鹰',
    lines: ['咕咕——冬雪台地上的量尺和年轮树都记着时间呢。', '去量一量雪、数一数年轮，点亮这两枚四时印记吧。'],
    verse: '1 米 = 100 厘米；树木一年长一圈年轮。', actionLabel: '再见', action: '',
  },
  boss: (f) => f.spring_found ? {
    npc: 'boss', speaker: '清醒的小云兽',
    lines: ['呼——四季之风重新吹过原野啦！你真是了不起的小探险家。', '星图航线随时都能回晨曦群岛，也可以继续在这里闲逛答题。'],
    verse: '春生夏长，秋收冬藏。', actionLabel: '再见', action: '',
  } : {
    npc: 'boss', speaker: '清醒的小云兽',
    lines: ['呼——我清醒多啦！可星塔的灯还暗着，四季还差最后一步。', '跟着目标提示，把剩下的四时印记和星塔都点亮吧！'],
    verse: '云对雨，雪对风，晚照对晴空。', actionLabel: '再见', action: '',
  },
};

// ---------- 橡果（四岛共 32 枚：主岛 12 / 谷雨溪畔 7 / 霜叶山丘 7 / 冬雪台地 6）----------
export const CH2_ACORNS = [
  // 四时原野（12）
  { x: -49.1, z: -23.8 }, { x: 20.5, z: 30.2 }, { x: 34.8, z: 42.3 }, { x: 2.3, z: 14.5 },
  { x: -41.8, z: -18.2 }, { x: 12.9, z: 36.1 }, { x: 20.5, z: 3.7 }, { x: 12.6, z: -19.3 },
  { x: 48.8, z: -5.7 }, { x: 23.5, z: 13.8 }, { x: -26.7, z: 41.7 }, { x: 27.3, z: 41.8 },
  // 谷雨溪畔（7）
  { x: -99.5, z: -18.3 }, { x: -128.4, z: -18 }, { x: -134.7, z: -11.2 }, { x: -108.4, z: -18.1 },
  { x: -133.9, z: 48.2 }, { x: -139.8, z: 9.9 }, { x: -84.8, z: 0.7 },
  // 霜叶山丘（7）
  { x: 87.5, z: 15.2 }, { x: 110.9, z: -14.1 }, { x: 151.7, z: -0.5 }, { x: 140.7, z: -5 },
  { x: 110.1, z: -23.3 }, { x: 147.7, z: 36.2 }, { x: 125.6, z: -11.2 },
  // 冬雪台地（6）
  { x: -7.9, z: -134.5 }, { x: 40, z: -100.9 }, { x: 11.7, z: -147.2 },
  { x: -2.7, z: -118.5 }, { x: -15.4, z: -116.9 }, { x: 47.1, z: -107.6 },
];

// ---------- 散落知识点：槽位计划（15 条：主岛 7 + 谷雨溪畔 3 + 霜叶山丘 3 + 冬雪台地 2）----------
export const CH2_KNOWLEDGE_PLAN = [
  { island: 'main', zone: 'river', n: 1 },
  { island: 'main', zone: 'grass', n: 3 },
  { island: 'main', zone: 'tree', n: 1 },
  { island: 'main', zone: 'sky', n: 2 },
  { island: 'west', zone: 'grass', n: 1 },
  { island: 'west', zone: 'tree', n: 1 },
  { island: 'west', zone: 'sky', n: 1 },
  { island: 'east', zone: 'grass', n: 2 },
  { island: 'east', zone: 'tree', n: 1 },
  { island: 'north', zone: 'grass', n: 1 },
  { island: 'north', zone: 'tree', n: 1 },
];
export const CH2_KNOWLEDGE_SKY_REL = {
  main: [[-32, 0.55, 0.42, -38], [24, 0.55, 0.42, -38]],
  west: [[-24, 0.62, 0.38, -34]],
};

// 每座岛的探索进度（旗标写进 chapters.ch2.flags）
export const CH2_ISLAND_FLAGS = {
  main: ['spring_bell_rung', 'trial_gate_ch2_memory', 'rain_bridge_fixed', 'kite_untangled', 'trial_gate_ch2_bridge', 'pond_clock_set', 'trial_gate_ch2_quiz', 'trial_gate_ch2_art_quiz', 'trial_gate_ch2_star_tower'],
  west: ['season_song_learned', 'trial_gate_ch2_tune', 'harvest_counted', 'trial_gate_ch2_harvest'],
  east: ['leaf_postbox', 'trial_gate_ch2_frost_stars', 'radical_gate_open', 'trial_gate_ch2_measure_bridge'],
  north: ['snow_gauge_read', 'trial_gate_ch2_snow_quiz', 'year_tree_planted', 'trial_gate_ch2_clock_memory', 'spring_found'],
};

export const CH2 = {
  id: CH2_ID,
  order: 2,
  grade: CH2_GRADE,
  name: '四时原野',
  subtitle: '四季与时间',
  theme: 'seasons',
  status: 'live',
  blurb: '风铃、时钟和四季精灵，把春夏秋冬与时间写进同一首歌。',
  mastery: CH2_MASTERY_TOPICS,
  topics: CH2_KNOWLEDGE_TOPICS,
  flags: CH2_FLAGS,
  questSteps: CH2_MAINLINE.map(m => ({ flag: m.flag, hint: m.hint })),
  questDone: CH2_QUEST_DONE,
  mainline: CH2_MAINLINE,
  story: CH2_STORY,
  trials: CH2_TRIALS,
  trialMotifs: TRIAL_MOTIFS,
  tiers: TIERS,
  tierCfg: TIER_CFG,
  dungeons: CH2_DUNGEONS,
  domains: DOMAINS,
  heroRanks: HERO_RANKS,
  islandFlags: CH2_ISLAND_FLAGS,
  sigils: CH2_SIGILS,
  npcs: CH2_NPCS,
  dialogs: CH2_DIALOGS,
  acorns: CH2_ACORNS,
  territory: CH2_TERRITORY,
  world: {
    islands: CH2_ISLANDS,
    spans: CH2_SPANS,
    zones: CH2_ZONES,
    zoneLabels: CH2_ZONE_LABELS,
    riverBlock: CH2_RIVER_BLOCK,
    riverHalfLen: CH2_RIVER_HALF_LEN,
    bridge: CH2_BRIDGE,
    streamX: CH2_STREAM_X,
    lake: CH2_LAKE,
    bridgeFlag: 'rain_bridge_fixed',
    blockedMsg: '溪水挡住啦，先去岸边点亮「谷雨小桥」的四时印记吧',
  },
  knowledge: {
    plan: CH2_KNOWLEDGE_PLAN,
    skyRel: CH2_KNOWLEDGE_SKY_REL,
    slots: ['river', 'grass', 'tree', 'sky'],
    respawnMs: 600000,
    respawnChance: 0.5,
  },
};
