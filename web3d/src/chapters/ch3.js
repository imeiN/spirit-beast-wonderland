// 灵兽奇境 3D · 第三章「镜海词湾 · 词句与想象」（三年级 · v10 世界接入，可进入）
// 与 ch1 / ch2 同构的配置包：星印（6 枚）/ 主题（15 个）/ 22 关主线（11 枚镜海印记 + 11 座试炼星门）/
// 5 个闲逛副本 / 序章剧情 / 难度阶梯（沿用 ch1 的 TIERS 与 TIER_CFG）/ 四岛领域 /
// 世界几何（4 岛 + 3 条吊桥 + 镜河 + 海葵潮池）/ 镜海印记（CH3_SIGILS）/ 小伙伴与对话 / 32 枚橡果 / 知识槽位（15 枚）。
// 题库见 ch3-knowledge.js（80 条，grade=3 / chapter='ch3'）。
import { DOMAINS, HERO_RANKS, TIERS, TIER_CFG, TRIAL_MOTIFS } from './ch1.js';

export const CH3_ID = 'ch3';
export const CH3_GRADE = 3;

// ---------- 星印（掌握度主题，6 枚）----------
export const CH3_MASTERY_TOPICS = {
  synonym_antonym: '近义词与反义词 · 词语搭配',
  sentence_build: '连词成句 · 比喻与拟人',
  measure_word3: '量词与标点 · 引号与冒号',
  mul_begin: '乘法启蒙 · 倍的认识与整十数乘法',
  shape_direction: '图形与方向 · 平移旋转与东南西北',
  data_stats: '数据统计 · 分类整理与统计表',
};

// ---------- 知识点主题注册表（15 个：6 星印 + 9 拓展）----------
export const CH3_KNOWLEDGE_TOPICS = {
  synonym_antonym: { label: '近义词与反义词 · 词语搭配', subject: 'chinese', mastery: true },
  sentence_build: { label: '连词成句 · 比喻与拟人', subject: 'chinese', mastery: true },
  measure_word3: { label: '量词与标点 · 引号与冒号', subject: 'chinese', mastery: true },
  mul_begin: { label: '乘法启蒙 · 倍的认识与整十数乘法', subject: 'math', mastery: true },
  shape_direction: { label: '图形与方向 · 平移旋转与东南西北', subject: 'math', mastery: true },
  data_stats: { label: '数据统计 · 分类整理与统计表', subject: 'math', mastery: true },
  math_calc3: { label: '数学 · 万以内加减与估算', subject: 'math', mastery: false },
  math_perimeter: { label: '数学 · 周长与长度单位', subject: 'math', mastery: false },
  english_letters: { label: '英语 · 字母 Aa–Zz 与元音', subject: 'english', mastery: false },
  english_colors: { label: '英语 · 颜色、动物与数字 1–10', subject: 'english', mastery: false },
  english_hello: { label: '英语 · 问候与自我介绍', subject: 'english', mastery: false },
  science_water: { label: '自然科学 · 水、空气与声音', subject: 'science', mastery: false },
  safety_sea: { label: '生活安全 · 水边与海边安全', subject: 'safety', mastery: false },
  art_ocean: { label: '艺术审美 · 海洋色彩、手工与节拍', subject: 'art', mastery: false },
  heart_friend: { label: '情绪品格 · 交朋友与表达自己', subject: 'heart', mastery: false },
};

// ---------- 主线剧情：序章 + 22 关（词句与想象）----------
export const CH3_STORY = {
  title: '序章 · 哑雾漫进了镜海',
  lines: [
    '云海更深处的镜海词湾，海水像一面大镜子，照着天空和远处的灯塔。',
    '可这几天，一团叫做「哑雾」的灰雾漫进了海湾：浪花不出声，词语也躲了起来。',
    '泡泡鲸说，只要把散落的词语、字母和数字一颗颗找回来，镜子就会重新亮起来。',
    '你带着灵兽伙伴跨过星图航线，从主湾的「词贝风铃」开始吧。',
  ],
};

const STEP_TITLES = [
  ['word_shell_rung', '词贝风铃', '摇响镜海主湾的「词贝风铃」，帮泡泡鲸找回躲起来的词语'],
  [null, '贝壳记忆', '试炼星门 · 贝壳记忆：在沙滩上翻开星牌，把词语和它的近义词配成对'],
  ['mirror_ferry_moored', '镜面渡口', '帮海豚老师把量词牌送回镜面渡口的小船上（量词搭配）'],
  ['coral_sentence_bloom', '珊瑚句花园', '帮珊瑚精灵把打乱的词语连成通顺的句子（连词成句）'],
  [null, '算珠渡桥', '试炼星门 · 算珠渡桥：每算对一道乘法算式，就铺下一块算珠桥板'],
  ['whale_song_learned', '泡泡鲸歌', '帮泡泡鲸补全鲸歌里的比喻和拟人句（修辞与古诗）'],
  [null, '镜海问答', '试炼星门 · 镜海问答：限时答对自然科学星题'],
  ['pearl_lamp_lit', '珍珠路灯', '点亮珊瑚浅湾的珍珠路灯（倍的认识与乘法启蒙）'],
  [null, '潮音音阶', '试炼星门 · 潮音音阶：听清海螺里的声调，吹响四声海螺'],
  ['tide_chart_read', '潮汐图表', '帮珊瑚精灵读懂潮汐统计表，画出清楚的条形统计图（简单统计）'],
  [null, '数据记忆', '试炼星门 · 数据记忆：翻开星牌，把算式和答案配上对'],
  ['sea_postbox_open', '海风邮筒', '在海风礁岸帮海马邮差整理字母明信片（英语字母与问候）'],
  [null, '字母星图', '试炼星门 · 字母星图：按字母顺序点亮海风礁岸上空的星星'],
  ['rainbow_palette_mixed', '彩虹调色盘', '调和彩虹调色盘的颜色，找回被哑雾吞掉的色彩（三原色与英语颜色）'],
  [null, '方向石桥', '试炼星门 · 方向石桥：算对图形与方向小题，把石桥铺到对岸'],
  ['island_map_folded', '折纸海图', '帮寄居蟹折一张方向正确的海图（图形与东南西北）'],
  [null, '海边问答', '试炼星门 · 海边问答：限时答对水边与海边安全星题'],
  ['sand_safety_guard', '沙滩小卫士', '在星砂灯洲的沙滩上立好安全旗，答对海边安全小题'],
  [null, '心愿记忆', '试炼星门 · 心愿记忆：翻开星牌，把心情和最好的做法配上对'],
  ['starfish_wish', '海星心愿', '听海星宝宝说说心愿，学会关心朋友、表达自己'],
  [null, '色彩问答', '试炼星门 · 色彩问答：限时答对艺术审美星题'],
  [null, '灯塔星图', '试炼星门 · 灯塔星图：按顺序点亮灯塔的星星，让镜海重新亮起来'],
];
const CH3_TRIAL_BY_TITLE = {
  '贝壳记忆': 'gate_ch3_shell_memory', '算珠渡桥': 'gate_ch3_calc_bridge', '镜海问答': 'gate_ch3_mirror_quiz',
  '潮音音阶': 'gate_ch3_tide_tune', '数据记忆': 'gate_ch3_data_memory', '字母星图': 'gate_ch3_letter_stars',
  '方向石桥': 'gate_ch3_direction_bridge', '海边问答': 'gate_ch3_sea_quiz', '心愿记忆': 'gate_ch3_wish_memory',
  '色彩问答': 'gate_ch3_art_quiz', '灯塔星图': 'gate_ch3_lighthouse',
};
const CH3_ISLAND_OF = ['main', 'main', 'main', 'main', 'main', 'main', 'main', 'west', 'west', 'west', 'west', 'east', 'east', 'east', 'east', 'north', 'north', 'north', 'north', 'north', 'north', 'north'];
const CH3_STEP_STORY = [
  '词贝风铃“叮咚”一声响起来，镜海主湾的雾散开了一角。',
  '贝壳星牌一对对翻开，近义词和它的伙伴重新牵上了手。',
  '量词牌稳稳插在船头，镜面渡口的小船轻轻离了岸。',
  '打乱的词语排好了队，珊瑚花园里开出一句句通顺的话。',
  '算珠桥板一块块落下，海面上架起了一道会算数的桥。',
  '鲸歌补全了：浪花像白莲花，小贝壳在沙滩上唱歌。',
  '镜海的星题答完了，水面亮起一圈圈清清的涟漪。',
  '珍珠路灯一盏盏亮起，把珊瑚浅湾照得像白天一样。',
  '四个声调的海螺吹响了，潮水跟着声音一涨一落。',
  '潮汐统计表填好了，条形一格一格画得清清楚楚。',
  '算式和答案凑成一对，浅湾里的贝壳都张开了嘴。',
  '字母明信片分好了类，海风邮筒“咚”地吞下了第一封信。',
  'A、B、C、D、E、F——海风礁岸上空的星星连成了一只小海豚。',
  '红黄蓝调出了橙绿紫，彩虹调色盘在海面上架起一座彩桥。',
  '方向石桥铺到了对岸，东西南北再也不会认错啦。',
  '折纸海图折好了，寄居蟹举着它找到了藏在礁石后的贝壳。',
  '海边安全星题答完了，浪花也温柔地退了下去。',
  '沙滩上立起了一面面安全小旗，小蟹们排着队来听。',
  '心愿星牌翻开，把每一种心情和最好的做法配成了对。',
  '海星宝宝的心愿说完了，灯塔的灯芯亮起了第一点光。',
  '色彩问答答完了，灯塔的墙面画上了蓝蓝的海和暖暖的霞。',
  '灯塔一层层亮起，哑雾散尽，镜海重新照出了满天星星——词湾又热闹起来！',
];

export const CH3_FLAGS = {};
const CH3_MAINLINE_RAW = STEP_TITLES.map(([flag, title, hint], i) => {
  const no = i + 1;
  const isTrial = !flag;
  const f = flag || `trial_${CH3_TRIAL_BY_TITLE[title]}`;
  CH3_FLAGS[f] = false;
  return {
    id: `c3_${String(no).padStart(2, '0')}`, no, island: CH3_ISLAND_OF[i],
    kind: isTrial ? 'trial' : 'flag', flag: f,
    trial: isTrial ? CH3_TRIAL_BY_TITLE[title] : undefined,
    title, hint, story: CH3_STEP_STORY[i],
  };
});
export const CH3_MAINLINE = CH3_MAINLINE_RAW;

// 11 座试炼星门（母题沿用 TRIAL_MOTIFS；难度 tier 由所在主线步数决定：1~7 步 1 星、8~14 步 2 星、15~19 步 3 星、20 步起 4 星）
// x / z 坐标与世界场景在「世界接入」步骤补齐
export const CH3_TRIALS = [
  { id: 'gate_ch3_shell_memory', name: '贝壳记忆', motif: 'memory', island: 'main', domain: 'chinese', subject: 'chinese', x: 26, z: 30, reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 }, intro: { lines: ['沙滩上的星牌被潮水打湿了。', '翻开两张星牌，把词语和它的近义词配成一对吧。'] } },
  { id: 'gate_ch3_calc_bridge', name: '算珠渡桥', motif: 'bridge', island: 'main', domain: 'math', subject: 'math', x: -24, z: -22, reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 }, intro: { lines: ['镜海上的算珠桥缺了几块桥板。', '每算对一道算式，就有一块桥板稳稳落下。'] } },
  { id: 'gate_ch3_mirror_quiz', name: '镜海问答', motif: 'quiz', island: 'main', domain: 'science', subject: 'science', x: 40, z: -8, reward: { acorns: 20, xp: 28, feed: 22, stardust: 1 }, intro: { lines: ['镜面一样的海面上飘来几张星题卡。', '限时答对自然科学星题，帮泡泡鲸打起精神吧。'] } },
  { id: 'gate_ch3_tide_tune', name: '潮音音阶', motif: 'tune', island: 'west', domain: 'chinese', subject: 'chinese', x: -104, z: 22, tones: [['海', 'hǎi', 3], ['风', 'fēng', 1], ['浪', 'làng', 4], ['潮', 'cháo', 2]], reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 }, intro: { lines: ['海螺里的四个音被潮水冲乱了。', '看清拼音的声调，点出对应的调号，让海螺重新唱歌。'] } },
  { id: 'gate_ch3_data_memory', name: '数据记忆', motif: 'memory', island: 'west', domain: 'math', subject: 'math', x: -134, z: 0, reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 }, intro: { lines: ['珊瑚浅湾的统计星牌撒了一地。', '翻开两张牌，把算式和得数配成一对吧。'] } },
  { id: 'gate_ch3_letter_stars', name: '字母星图', motif: 'constellation', island: 'east', domain: 'english', subject: 'english', x: 133, z: 2, seq: ['A', 'B', 'C', 'D', 'E', 'F'], reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 }, intro: { lines: ['海风礁岸上空，一串字母星星被大风吹散了。', '按字母顺序点亮星星，把字母星座连起来吧！'] } },
  { id: 'gate_ch3_direction_bridge', name: '方向石桥', motif: 'bridge', island: 'east', domain: 'math', subject: 'math', x: 104, z: 30, reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 }, intro: { lines: ['礁岸之间的石桥板不见了，只剩方向标还立着。', '算对图形与方向小题，把石桥一块块铺到对岸。'] } },
  { id: 'gate_ch3_sea_quiz', name: '海边问答', motif: 'quiz', island: 'north', domain: 'safety', subject: 'safety', x: -4, z: -121, reward: { acorns: 20, xp: 28, feed: 22, stardust: 1 }, intro: { lines: ['星砂灯洲的沙滩上飘来几张安全星题。', '限时答对它们，平平安安在海边玩耍。'] } },
  { id: 'gate_ch3_wish_memory', name: '心愿记忆', motif: 'memory', island: 'north', domain: 'heart', subject: 'heart', x: 24, z: -99, reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 }, intro: { lines: ['灯塔下的心愿星牌散了一地。', '翻开两张牌，把心情和最好的做法配上对。'] } },
  { id: 'gate_ch3_art_quiz', name: '色彩问答', motif: 'quiz', island: 'north', domain: 'art', subject: 'art', x: 0, z: -105, reward: { acorns: 20, xp: 28, feed: 22, stardust: 1 }, intro: { lines: ['灯塔的墙面上还留着几道空白的画框。', '限时答对艺术星题，把灯塔画得漂漂亮亮！'] } },
  { id: 'gate_ch3_lighthouse', name: '灯塔星图', motif: 'constellation', island: 'north', domain: 'science', subject: 'science', x: 8, z: -139, seq: ['1', '2', '3', '4', '5', '6', '7', '8'], reward: { acorns: 22, xp: 30, feed: 24, stardust: 1 }, intro: { lines: ['灯塔的灯一盏盏暗了下去。', '按从小到大的顺序点亮星星，让灯塔照亮整片镜海。'] } },
];
const CH3_STEP_OF_TRIAL = Object.fromEntries(CH3_MAINLINE.filter(m => m.kind === 'trial').map(m => [m.trial, m.no]));
for (const t of CH3_TRIALS) {
  const step = CH3_STEP_OF_TRIAL[t.id] || 1;
  t.tier = step <= 7 ? 1 : step <= 14 ? 2 : step <= 19 ? 3 : 4;
  t.flag = `trial_${t.id}`;
}

export const CH3_DUNGEONS = [
  { id: 'd3_bubble_whale_song', name: '泡泡鲸的歌唱比赛', motif: 'quiz', domain: 'science', subject: 'science', speaker: '泡泡鲸', npc: 'whale', reward: { acorns: 16, xp: 22, feed: 18, stardust: 1 },
    lines: ['呜——歌唱比赛要开始了，可我的歌里少了几个科学小知识。', '答对自然科学星题，帮我把歌完整地唱出来吧。'] },
  { id: 'd3_coral_garden', name: '珊瑚花园的小秘密', motif: 'memory', domain: 'chinese', subject: 'chinese', speaker: '珊瑚精灵', npc: 'coral', reward: { acorns: 16, xp: 22, feed: 18, stardust: 1 },
    lines: ['咕噜咕噜——珊瑚花园里漂着好多写满词语的星牌。', '把词语和它的近义词配成对，珊瑚就会悄悄开放。'] },
  { id: 'd3_seahorse_post', name: '海马邮差的加急件', motif: 'constellation', domain: 'english', subject: 'english', seq: ['1', '2', '3', '4', '5', '6'], speaker: '海马邮差', npc: 'seahorse', reward: { acorns: 18, xp: 24, feed: 20, stardust: 1 },
    lines: ['嗒嗒嗒——加急件的邮票号码被海风吹乱了。', '按顺序点亮数字星星，把号码排对就能寄出去啦。'] },
  { id: 'd3_crab_lighthouse', name: '寄居蟹的灯塔值班', motif: 'bridge', domain: 'math', subject: 'math', speaker: '寄居蟹', npc: 'crab', reward: { acorns: 18, xp: 24, feed: 20, stardust: 1 },
    lines: ['咔嗒——灯塔的台阶缺了几块，我背着壳爬不上去。', '算对算式，把台阶一块块补好，我就能上去点灯啦。'] },
  { id: 'd3_octopus_painter', name: '章鱼画家的调色盘', motif: 'tune', domain: 'art', subject: 'art', tones: [['红', 'hóng', 2], ['海', 'hǎi', 3], ['绿', 'lǜ', 4], ['帆', 'fān', 1]], speaker: '章鱼画家', npc: 'octopus', reward: { acorns: 16, xp: 22, feed: 18, stardust: 1 },
    lines: ['哎呀——调色盘上的四个音都跑调了，颜色全混成一团。', '听清拼音的声调，把调号拨回来，颜色就能分开啦。'] },
];

// 与 ch1 同序：越往后难度越高（复用于第三章世界接入后的试炼 / 副本）
export const CH3_TERRITORY = {
  islands: [
    { id: 'main', name: '镜海词湾', r: 66 },
    { id: 'west', name: '珊瑚浅湾', r: 44 },
    { id: 'east', name: '海风礁岸', r: 46 },
    { id: 'north', name: '星砂灯洲', r: 42 },
  ],
};
export const CH3_QUEST_DONE = '镜海重新亮起来啦！回镜海词湾自由探索，或者经由星图回晨曦群岛、四时原野看看吧';
export function questHint3(flags = {}) {
  for (const step of CH3_MAINLINE) if (!flags[step.flag]) return step.hint;
  return CH3_QUEST_DONE;
}
export function trialTier3(id) {
  const t = CH3_TRIALS.find(x => x.id === id);
  return t ? t.tier : 1;
}

// ============================================================================
// 11 枚镜海印记（v9 内容层 + v10 世界接入：补齐 x / z / npc）+ 4 岛旗标归属
// ============================================================================
export const CH3_SIGILS = [
  {
    flag: 'word_shell_rung', no: 1, title: '词贝风铃', island: 'main', x: -14, z: 16, kind: 'bell', color: 0x7CC7F2, npc: 'whale',
    speaker: '泡泡鲸', domain: 'chinese',
    lines: ['叮咚——镜海主湾的词贝风铃被哑雾裹住了，怎么也响不了。', '贝壳上刻着一对近义词——答对下面的小题，风铃就会重新响起来！'],
    verse: '近义词：高兴—快乐；反义词：大—小。',
  },
  {
    flag: 'mirror_ferry_moored', no: 3, title: '镜面渡口', island: 'main', x: -3.2, z: -2.2, kind: 'ferry', color: 0x69C4B4, npc: 'dolphin',
    speaker: '海豚老师', domain: 'chinese',
    lines: ['镜面渡口的量词牌被雾打湿了，小船不知道用哪个量词才好。', '把量词送回句子里，答对这一题，渡口的小船就能出发啦！'],
    verse: '一叶扁舟，一（串）珍珠，一（幅）图画。',
  },
  {
    flag: 'coral_sentence_bloom', no: 4, title: '珊瑚句花园', island: 'main', x: 16, z: 10, kind: 'garden', color: 0xF28FA0, npc: 'coral',
    speaker: '珊瑚精灵', domain: 'chinese',
    lines: ['咕噜咕噜——珊瑚花园里的词语被浪打散了，句子都乱了套。', '把词语排成通顺的句子，答对这一题，珊瑚就会重新开花！'],
    verse: '因为海底很美，所以小鱼都爱来这里。',
  },
  {
    flag: 'whale_song_learned', no: 6, title: '泡泡鲸歌', island: 'main', x: -22, z: -16, kind: 'song', color: 0x7CC7F2, npc: 'dolphin',
    speaker: '海豚老师', domain: 'chinese',
    lines: ['泡泡鲸的鲸歌里少了一句，唱到一半就卡住了。', '补上这句用了比喻和拟人的歌词，让鲸歌重新飘满海湾吧！'],
    verse: '浪花好像一朵朵白莲花，小贝壳在沙滩上唱歌。',
  },
  {
    flag: 'pearl_lamp_lit', no: 8, title: '珍珠路灯', island: 'west', x: -118, z: -4, kind: 'lamp', color: 0xFFD98A, npc: 'lanternfish',
    speaker: '灯笼鱼', domain: 'math',
    lines: ['珊瑚浅湾的珍珠路灯暗了，小鱼们找不到回家的路。', '算对这一题乘法小题，珍珠路灯就会一盏盏亮起来！'],
    verse: '20 × 3 = 60；求一个数的几倍，用乘法。',
  },
  {
    flag: 'tide_chart_read', no: 10, title: '潮汐图表', island: 'west', x: -138, z: 22, kind: 'chart', color: 0x8FD3E8, npc: 'coral',
    speaker: '珊瑚精灵', domain: 'math',
    lines: ['潮汐统计表被海水泡花了，看不出每天潮水涨了几次。', '读懂表格、答对这一题，潮汐图表就会重新清楚起来！'],
    verse: '画“正”字统计，一个“正”字有 5 画。',
  },
  {
    flag: 'sea_postbox_open', no: 12, title: '海风邮筒', island: 'east', x: 114, z: 8, kind: 'postbox', color: 0xE0784A, npc: 'seahorse',
    speaker: '海马邮差', domain: 'english',
    lines: ['海风邮筒里的字母明信片被吹乱了，收信人找不到自己的信。', '认一认字母和问候语，答对这一题，把信投进邮筒吧！'],
    verse: '26 个字母，从 A 到 Z；Nice to meet you.',
  },
  {
    flag: 'rainbow_palette_mixed', no: 14, title: '彩虹调色盘', island: 'east', x: 130, z: 28, kind: 'palette', color: 0xF29A5A, npc: 'octopus',
    speaker: '章鱼画家', domain: 'art',
    lines: ['哎呀——彩虹调色盘上的颜色被哑雾调乱了，海面变成了灰色。', '认一认三原色，答对这一题，把彩虹重新调出来！'],
    verse: '红、黄、蓝是三原色；蓝 + 黄 = 绿。',
  },
  {
    flag: 'island_map_folded', no: 16, title: '折纸海图', island: 'north', x: 14, z: -107.5, kind: 'map', color: 0xC9E3DA, npc: 'crab',
    speaker: '寄居蟹', domain: 'math',
    lines: ['寄居蟹捡到一张折纸海图，可方向标全折反了。', '认一认方向和图形，答对这一题，海图就能重新指路！'],
    verse: '地图上北下南，左西右东；风车转动是旋转。',
  },
  {
    flag: 'sand_safety_guard', no: 18, title: '沙滩小卫士', island: 'north', x: 0, z: -129, kind: 'guard', color: 0xF2C25A, npc: 'starfish',
    speaker: '海星宝宝', domain: 'safety',
    lines: ['星砂灯洲的沙滩上，安全小旗被海风吹倒了一面。', '答对这一道海边安全小题，把安全旗重新立起来吧！'],
    verse: '不私自下水，看到“禁止游泳”要远离；发现落水大声呼救。',
  },
  {
    flag: 'starfish_wish', no: 20, title: '海星心愿', island: 'north', x: 20, z: -131, kind: 'wish', color: 0xF7B6A0, npc: 'starfish',
    speaker: '海星宝宝', domain: 'heart',
    lines: ['海星宝宝望着灯塔，心里藏着一个小小的心愿。', '答对这一题，学会关心朋友、表达自己，心愿就会亮起来！'],
    verse: '主动打招呼，认真倾听；做错了事，勇敢说“对不起”。',
  },
];

// 每座岛的探索进度（旗标写进 chapters.ch3.flags；用于岛内进度芯片）
export const CH3_ISLAND_FLAGS = {
  main: ['word_shell_rung', 'trial_gate_ch3_shell_memory', 'mirror_ferry_moored', 'coral_sentence_bloom', 'trial_gate_ch3_calc_bridge', 'whale_song_learned', 'trial_gate_ch3_mirror_quiz'],
  west: ['pearl_lamp_lit', 'trial_gate_ch3_tide_tune', 'tide_chart_read', 'trial_gate_ch3_data_memory'],
  east: ['sea_postbox_open', 'trial_gate_ch3_letter_stars', 'rainbow_palette_mixed', 'trial_gate_ch3_direction_bridge'],
  north: ['island_map_folded', 'trial_gate_ch3_sea_quiz', 'sand_safety_guard', 'trial_gate_ch3_wish_memory', 'starfish_wish', 'trial_gate_ch3_art_quiz', 'trial_gate_ch3_lighthouse'],
};

// ============================================================================
// v10「镜海词湾」世界接入：几何 / 小伙伴与对话 / 橡果 / 知识槽位
// ============================================================================
// ---------- 地图几何（由 src/world.js 的 createWorld 派生寻路 / 高度场）----------
export const CH3_RIVER_BLOCK = 1.75;
export const CH3_BRIDGE = { z: 1.2, half: 0.46, halfLen: 2.5 };
export const CH3_STREAM_X = (z) => 0.5 * Math.sin(z * 0.24 + 0.4) - 0.11 * z;
export const CH3_RIVER_HALF_LEN = 56;

// 四座浮空岛：主岛镜海词湾（被镜河分成东西两岸）＋ 珊瑚浅湾（西）＋ 海风礁岸（东）＋ 星砂灯洲（北）
export const CH3_ISLANDS = [
  {
    id: 'main', name: '镜海词湾', x: 0, z: 0, r: 66, edge: 65.1,
    topColor: 0xA8DCC8, cliffColor: 0xD0B58E, cliff2Color: 0xB99F7A, baseColor: 0x9AA8B6, tipColor: 0x8A96A4,
  },
  {
    id: 'west', name: '珊瑚浅湾', x: -120, z: 12, r: 44, edge: 43.1,
    topColor: 0xF2B8B0, cliffColor: 0xC99A8A, cliff2Color: 0xB58878, baseColor: 0x9E97A8, tipColor: 0x8D8698,
  },
  {
    id: 'east', name: '海风礁岸', x: 120, z: 16, r: 46, edge: 45.1,
    topColor: 0xE8D3A0, cliffColor: 0xB0A088, cliff2Color: 0x9C8C74, baseColor: 0x9A94A2, tipColor: 0x8A8492,
  },
  {
    id: 'north', name: '星砂灯洲', x: 8, z: -116, r: 42, edge: 41.1,
    topColor: 0xE6E9F2, cliffColor: 0xB7B8CE, cliff2Color: 0xA3A4BC, baseColor: 0x9493A8, tipColor: 0x858496,
  },
];
// 海葵潮池（主岛东侧的圆形潮池：只做景观 + 阻挡，不能走进去）
export const CH3_LAKE = { x: 26, z: -28, r: 5.5 };

export const CH3_SPANS = [
  {
    id: 'west', name: '珊瑚吊桥', island: 'west', a: [-62.29, 6.23], b: [-77.41, 7.74],
    half: 0.95, baseY: 0.14, archY: 0.34, deckA: 0xF6C9C0, deckB: 0xEAB0A6, post: 0x9A6B62, rope: 0xF3DDD6,
  },
  {
    id: 'east', name: '礁岸吊桥', island: 'east', a: [62.05, 8.27], b: [75.79, 10.11],
    half: 0.95, baseY: 0.14, archY: 0.42, deckA: 0xE7C98C, deckB: 0xD7B370, post: 0x8A6B45, rope: 0xD9C39A,
  },
  {
    id: 'north', name: '星砂长桥', island: 'north', a: [4.31, -62.45], b: [5.23, -75.9],
    half: 0.95, baseY: 0.14, archY: 0.36, deckA: 0xD9E0F2, deckB: 0xC6CFE6, post: 0x7684A6, rope: 0xD2DAF0,
  },
];
export const CH3_ZONES = ['mainW', 'mainE', 'west', 'east', 'north'];
export const CH3_ZONE_LABELS = {
  mainW: '镜海词湾·西岸', mainE: '镜海词湾·东岸', west: '珊瑚浅湾', east: '海风礁岸', north: '星砂灯洲',
};

// ---------- 岛上的小伙伴（对话为风味提示；状态随主线旗标变化）----------
export const CH3_NPCS = {
  whale:       { x: -10, z: -42, label: '泡泡鲸' },
  dolphin:     { x: -8, z: 6, label: '海豚老师' },
  coral:       { x: -112, z: 14, label: '珊瑚精灵' },
  lanternfish: { x: -125, z: 1, label: '灯笼鱼' },
  seahorse:    { x: 116, z: 18, label: '海马邮差' },
  octopus:     { x: 128, z: 20, label: '章鱼画家' },
  crab:        { x: 20, z: -104, label: '寄居蟹' },
  starfish:    { x: 12, z: -126, label: '海星宝宝' },
};
export const CH3_DIALOGS = {
  whale: (f) => f.word_shell_rung ? {
    npc: 'whale', speaker: '泡泡鲸',
    lines: ['噗噜噜——词贝风铃响啦，哑雾散开了一角！', '去主湾的贝壳星门看看吧，那里的星牌还湿漉漉的呢。'],
    verse: '词语像小贝壳，捡起来就能串成句子。', actionLabel: '再见', action: '',
  } : {
    npc: 'whale', speaker: '泡泡鲸',
    lines: ['噗噜——你是跨过星图航线来的小客人吧？', '哑雾把我的词语都藏起来了，先帮我摇响旁边的「词贝风铃」好不好？'],
    verse: '近义词：高兴—快乐；反义词：大—小。', actionLabel: '再见', action: '',
  },
  dolphin: (f) => f.mirror_ferry_moored ? {
    npc: 'dolphin', speaker: '海豚老师',
    lines: ['渡口的小船系稳啦，跨过镜河就能去东岸了。', '珊瑚浅湾的珍珠路灯还暗着，记得去点亮它们。'],
    verse: '量词要配对：一艘船、一叶舟、一串珍珠。', actionLabel: '再见', action: '',
  } : {
    npc: 'dolphin', speaker: '海豚老师',
    lines: ['镜面渡口的小船停住了，因为量词牌被雾打湿啦。', '去渡口点亮「镜面渡口」的镜海印记，小船就能出发过河。'],
    verse: '一（艘）小船，一（串）珍珠。', actionLabel: '再见', action: '',
  },
  coral: (f) => f.coral_sentence_bloom ? {
    npc: 'coral', speaker: '珊瑚精灵',
    lines: ['咕噜咕噜——珊瑚花园开花了，每朵花都是一句通顺的话！', '浅湾里的潮汐统计表还乱着，等你去读一读呢。'],
    verse: '句子要通顺：谁 + 做什么 + 怎么样。', actionLabel: '再见', action: '',
  } : {
    npc: 'coral', speaker: '珊瑚精灵',
    lines: ['咕噜……花园里的词语被浪打散了，句子都乱成一团。', '去「珊瑚句花园」的印记那里，帮我把词语排成通顺的句子吧！'],
    verse: '因为……所以……，句子就连起来了。', actionLabel: '再见', action: '',
  },
  lanternfish: (f) => f.pearl_lamp_lit ? {
    npc: 'lanternfish', speaker: '灯笼鱼',
    lines: ['咕噜咕噜——珍珠路灯亮起来啦，我再也不怕黑啦！', '珊瑚浅湾的潮汐图表也等着人去把它理清楚呢。'],
    verse: '20 × 3 = 60，求几个几用乘法。', actionLabel: '再见', action: '',
  } : {
    npc: 'lanternfish', speaker: '灯笼鱼',
    lines: ['呜……珊瑚浅湾的路灯全暗了，我提着小灯也照不亮整条路。', '帮我点亮「珍珠路灯」的印记吧，算对乘法题它就会亮。'],
    verse: '乘法口诀：二三得六。', actionLabel: '再见', action: '',
  },
  seahorse: (f) => f.sea_postbox_open ? {
    npc: 'seahorse', speaker: '海马邮差',
    lines: ['嗒嗒嗒——海风邮筒打开啦，字母明信片都能寄出去咯！', '礁岸上空的字母星星还散着，顺路去连一连吧。'],
    verse: 'A for apple, B for boat, C for coral.', actionLabel: '再见', action: '',
  } : {
    npc: 'seahorse', speaker: '海马邮差',
    lines: ['嗒嗒嗒——明信片上的字母被海风吹乱了，收信人都在等呢。', '帮我去「海风邮筒」的印记那里认一认字母，把信投进邮筒吧！'],
    verse: '字母歌：A B C D E F G…', actionLabel: '再见', action: '',
  },
  octopus: (f) => f.rainbow_palette_mixed ? {
    npc: 'octopus', speaker: '章鱼画家',
    lines: ['哇——彩虹调出来了，海面上多了一座彩色的桥！', '灯塔的墙面还空着，等你去画上蓝蓝的海和暖暖的霞。'],
    verse: '红 + 黄 = 橙；蓝 + 黄 = 绿。', actionLabel: '再见', action: '',
  } : {
    npc: 'octopus', speaker: '章鱼画家',
    lines: ['哎呀——调色盘上的颜色全混成一团灰啦，画什么都不好看。', '去「彩虹调色盘」的印记那里认一认三原色，帮我把颜色分开吧！'],
    verse: '红、黄、蓝是三原色。', actionLabel: '再见', action: '',
  },
  crab: (f) => f.island_map_folded ? {
    npc: 'crab', speaker: '寄居蟹',
    lines: ['咔嗒咔嗒——海图折好啦，我顺着方向找到了藏在礁石后的贝壳！', '灯塔的灯还暗着，最后就靠你啦。'],
    verse: '地图上北下南，左西右东。', actionLabel: '再见', action: '',
  } : {
    npc: 'crab', speaker: '寄居蟹',
    lines: ['咔嗒——我捡到一张折纸海图，可上北下南全折反了，我迷路啦。', '去「折纸海图」的印记那里认一认方向，帮我把海图折好吧！'],
    verse: '太阳从东边升起，西边落下。', actionLabel: '再见', action: '',
  },
  starfish: (f) => (f.sand_safety_guard && f.starfish_wish) ? {
    npc: 'starfish', speaker: '海星宝宝',
    lines: ['谢谢你！安全小旗立好了，我的心愿也亮起来啦。', '灯塔就要重新亮起来了，镜海会照出满天星星的！'],
    verse: '关心朋友，也要好好表达自己。', actionLabel: '再见', action: '',
  } : {
    npc: 'starfish', speaker: '海星宝宝',
    lines: ['沙滩上的安全小旗被海风吹倒了，我一个人的力气扶不起来。', '还有我的小心愿，也藏在「海星心愿」的印记里呢。'],
    verse: '不私自下水，看到「禁止游泳」要远离。', actionLabel: '再见', action: '',
  },
};

// ---------- 橡果（四岛共 32 枚：镜海词湾 12 / 珊瑚浅湾 7 / 海风礁岸 7 / 星砂灯洲 6）----------
export const CH3_ACORNS = [
  // 镜海词湾（12）
  { x: -14.9, z: 38.7 }, { x: 38.8, z: -28.8 }, { x: -6, z: -9.5 }, { x: 41.5, z: 13.8 },
  { x: -11.6, z: 24.6 }, { x: 41.6, z: 35.3 }, { x: -39.2, z: 38.8 }, { x: -21.1, z: 12.3 },
  { x: 11.6, z: 23.7 }, { x: 20.3, z: -35.1 }, { x: -39.2, z: 32.3 }, { x: 21.3, z: 9.9 },
  // 珊瑚浅湾（7）
  { x: -87, z: 25.2 }, { x: -141.8, z: -1 }, { x: -146.5, z: 16.5 }, { x: -118.9, z: 29.5 },
  { x: -103, z: 17.4 }, { x: -113.2, z: 3.5 }, { x: -132, z: -16.7 },
  // 海风礁岸（7）
  { x: 145.7, z: 29.7 }, { x: 86.1, z: 7.4 }, { x: 146.8, z: 19.6 }, { x: 121.5, z: 52.5 },
  { x: 107.5, z: -17.1 }, { x: 141.8, z: -1.7 }, { x: 106.8, z: -1 },
  // 星砂灯洲（6）
  { x: 26.8, z: -108 }, { x: -21.8, z: -132.2 }, { x: 1.7, z: -93.2 },
  { x: 19.7, z: -144.2 }, { x: 33.1, z: -132.2 }, { x: -17.6, z: -122.5 },
];

// ---------- 散落知识点：槽位计划（15 条：主岛 7 + 珊瑚浅湾 3 + 海风礁岸 3 + 星砂灯洲 2）----------
export const CH3_KNOWLEDGE_PLAN = [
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
export const CH3_KNOWLEDGE_SKY_REL = {
  main: [[-30, 0.55, 0.42, -36], [26, 0.55, 0.42, -38]],
  west: [[-24, 0.62, 0.38, -32]],
};

export const CH3 = {
  id: CH3_ID,
  order: 3,
  grade: CH3_GRADE,
  name: '镜海词湾',
  subtitle: '词句与想象',
  theme: 'mirror-sea',
  status: 'live',
  blurb: '镜面一样的海湾里，藏着词句、字母和方向的小秘密。',
  mastery: CH3_MASTERY_TOPICS,
  topics: CH3_KNOWLEDGE_TOPICS,
  flags: CH3_FLAGS,
  questSteps: CH3_MAINLINE.map(m => ({ flag: m.flag, hint: m.hint })),
  questDone: CH3_QUEST_DONE,
  mainline: CH3_MAINLINE,
  story: CH3_STORY,
  trials: CH3_TRIALS,
  trialMotifs: TRIAL_MOTIFS,
  tiers: TIERS,
  tierCfg: TIER_CFG,
  dungeons: CH3_DUNGEONS,
  domains: DOMAINS,
  heroRanks: HERO_RANKS,
  islandFlags: CH3_ISLAND_FLAGS,
  sigils: CH3_SIGILS,
  territory: CH3_TERRITORY,
  npcs: CH3_NPCS,
  dialogs: CH3_DIALOGS,
  acorns: CH3_ACORNS,
  world: {
    islands: CH3_ISLANDS,
    spans: CH3_SPANS,
    zones: CH3_ZONES,
    zoneLabels: CH3_ZONE_LABELS,
    riverBlock: CH3_RIVER_BLOCK,
    riverHalfLen: CH3_RIVER_HALF_LEN,
    bridge: CH3_BRIDGE,
    streamX: CH3_STREAM_X,
    lake: CH3_LAKE,
    bridgeFlag: 'mirror_ferry_moored',
    blockedMsg: '镜河的水面泛着雾，先去点亮「镜面渡口」的镜海印记吧',
  },
  knowledge: {
    plan: CH3_KNOWLEDGE_PLAN,
    skyRel: CH3_KNOWLEDGE_SKY_REL,
    slots: ['river', 'grass', 'tree', 'sky'],
    respawnMs: 600000,
    respawnChance: 0.5,
  },
};
