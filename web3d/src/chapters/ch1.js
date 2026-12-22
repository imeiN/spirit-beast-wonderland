// 灵兽奇境 3D · 第一章「晨曦群岛 · 启程季」
// 章节 = 一个配置包：世界观/地图几何、星印（掌握度主题）、任务链、地标与对话、谜题数据包、
// 战斗题库、散落知识点槽位计划都在这里。新增章节照此再写一份 chapters/chN.js，不改玩法代码。
//
// 第一章由 2D 版第一章「晨曦森友岛」扩展而来：辽阔的群岛由五座浮空岛组成 ——
//   晨曦草甸（主岛，一条河把它分成东西两岸）＋ 星语花谷（西）＋ 奇械矿山（东）＋ 星湖畔（北）＋ 蒲公英牧坡（南），
// 四条长吊桥把四座卫星岛接到主岛：西/南桥落主岛西岸（mainW），东/北桥落主岛东岸（mainE）。

export const CH1_ID = 'ch1';

// ---------- 星印（掌握度主题，共 6 枚）----------
// 星印 = 本章被点亮的知识点主题；掌握度写入存档 chapters.ch1.stars。
export const MASTERY_TOPICS = {
  oracle_shape: '象形字 · 日月山水',
  measure_word: '量词 · 条与座',
  tone_3: '拼音 · 第三声',
  couplet: '对韵歌 · 词语相对',
  compound_char: '会意字 · 合字成义',
  math20: '数学 · 20以内加减',
};

// 知识点主题注册表：每一条题库都必须归属一个 topicId（且只归属一个）。
// mastery=true 的是上面 6 枚星印；其余为拓展主题（参与抽取与环境槽位偏好，但不计星印）。
export const KNOWLEDGE_TOPICS = {
  oracle_shape: { label: '象形字 · 日月山水', subject: 'chinese', mastery: true },
  measure_word: { label: '量词 · 条与座', subject: 'chinese', mastery: true },
  tone_3: { label: '拼音 · 第三声', subject: 'chinese', mastery: true },
  couplet: { label: '对韵歌 · 词语相对', subject: 'chinese', mastery: true },
  compound_char: { label: '会意字 · 合字成义', subject: 'chinese', mastery: true },
  math20: { label: '数学 · 20以内加减', subject: 'math', mastery: true },
  // 拓展主题（非星印；按七领域记入成长）
  math_life: { label: '数学 · 生活中的数学', subject: 'math', mastery: false },
  math100: { label: '数学 · 100 以内的数', subject: 'math', mastery: false },
  math_pattern: { label: '数学 · 分类与规律', subject: 'math', mastery: false },
  english_nature: { label: '英语 · 自然万物', subject: 'english', mastery: false },
  english_daily: { label: '英语 · 日常用语', subject: 'english', mastery: false },
  english_school: { label: '英语 · 校园与生活', subject: 'english', mastery: false },
  science_nature: { label: '自然科学 · 动植物与天气', subject: 'science', mastery: false },
  science_material: { label: '自然科学 · 材料与观察', subject: 'science', mastery: false },
  safety_life: { label: '生活安全 · 保护自己', subject: 'safety', mastery: false },
  art_beauty: { label: '艺术审美 · 色彩与旋律', subject: 'art', mastery: false },
  heart_growth: { label: '情绪品格 · 做更好的自己', subject: 'heart', mastery: false },
  // v7：一年级完整（拼音规则 / 标点句子 / 偏旁笔顺）
  pinyin_rule: { label: '语文 · 拼音规则与查字', subject: 'chinese', mastery: false },
  sentence_punct: { label: '语文 · 标点与句子', subject: 'chinese', mastery: false },
  radical_stroke: { label: '语文 · 偏旁与笔顺', subject: 'chinese', mastery: false },
};

// ---------- 七领域成长（主角不断学习的不同层面）----------
export const DOMAINS = [
  { id: 'chinese', name: '语文', icon: '📖', color: '#54A87C', blurb: '识字 · 量词 · 拼音 · 对韵' },
  { id: 'math', name: '数学', icon: '🔢', color: '#E89A2E', blurb: '20 以内加减 · 生活数学' },
  { id: 'english', name: '英语', icon: '🔤', color: '#5A96D6', blurb: '自然单词 · 日常用语 · 字母' },
  { id: 'science', name: '自然科学', icon: '🌿', color: '#3E9E8A', blurb: '动植物 · 天气 · 星辰' },
  { id: 'safety', name: '生活安全', icon: '🛡️', color: '#D97742', blurb: '保护自己 · 安全习惯' },
  { id: 'art', name: '艺术审美', icon: '🎨', color: '#9A7FD4', blurb: '色彩 · 音乐 · 形状' },
  { id: 'heart', name: '情绪品格', icon: '💗', color: '#E0709A', blurb: '分享 · 勇气 · 坚持' },
];

// 成长称号（按主线完成的关卡数）
export const HERO_RANKS = [
  { n: 0, name: '星光学徒', icon: '🌱' },
  { n: 3, name: '见习星旅人', icon: '🎒' },
  { n: 7, name: '星图探险家', icon: '🧭' },
  { n: 12, name: '群岛守护者', icon: '🛡️' },
  { n: 17, name: '星海引路人', icon: '🌟' },
  { n: 22, name: '万象星旅人', icon: '👑' },
];
export function heroRank(doneCount = 0) {
  let out = HERO_RANKS[0];
  for (const r of HERO_RANKS) if (doneCount >= r.n) out = r;
  return out;
}

export const TOPIC_GRADE = 1;

// ---------- 任务链（按顺序检查未完成旗标）----------
export const CH1_FLAGS = {
  altar_lit: false,
  trial_main_memory: false,
  bridge_repaired: false,
  cart_cleared: false,
  trial_main_math: false,
  boss_defeated: false,
  trial_main_stars: false,
  windmill_spun: false,
  trial_west_tune: false,
  trial_west_quiz: false,
  mechcoon_met: false,
  trial_east_math: false,
  mine_spun: false,
  trial_east_memory: false,
  frog_met: false,
  trial_north_constellation: false,
  star_gazed: false,
  trial_north_quiz: false,
  sheep_met: false,
  trial_south_tune: false,
  pinwheel_spun: false,
  trial_south_memory: false,
};

// ---------- 主线剧情：序章 + 22 关（每关一次解谜 / 试炼星门 / 地标 / Boss，串成一条「学知识喂伙伴、点亮星图」的路）----------
export const STORY = {
  title: '序章 · 星图的灯灭了',
  lines: [
    '云海之上，五座浮空岛原本像一串亮晶晶的星星。',
    '可是昨晚，群岛的星印一颗接一颗暗了下来，连灵兽伙伴都饿得没力气飞了。',
    '传说知识的光就是灵兽的食物：每弄懂一个知识点，就能喂饱伙伴、点亮一颗星。',
    '你背上小书包，带着灵兽伙伴踏上了群岛——从唤醒晨光的第一盏石坛开始吧。',
  ],
};
// 主线关卡表：kind=flag（解谜/地标/Boss）| trial（试炼星门小游戏）；flag 达成即过关
export const MAINLINE = [
  { id: 'm01', no: 1, island: 'main', kind: 'flag', flag: 'altar_lit', title: '唤醒晨光',
    hint: '序章 · 唤醒晨光：去主岛西北的日月山川石坛找猫头鹰爷爷',
    story: '三块古画石回到了日、山、水的石碗里，晨光重新照进群岛，灵兽伙伴的眼睛亮了起来。' },
  { id: 'm02', no: 2, island: 'main', kind: 'trial', flag: 'trial_main_memory', trial: 'gate_main_memory', title: '记忆星阵',
    hint: '试炼星门 · 记忆星阵：去主岛东南草地，翻开星牌把题目和答案配成对',
    story: '星牌一张张翻开又合上，你在记忆星阵里把知识连成了线。' },
  { id: 'm03', no: 3, island: 'main', kind: 'flag', flag: 'bridge_repaired', title: '修好木桥',
    hint: '去河边帮河狸木匠修木桥（量词木块）',
    story: '“一条弯弯的小河，一座结实的木桥。”木桥稳稳地跨过了河面。' },
  { id: 'm04', no: 4, island: 'main', kind: 'flag', flag: 'cart_cleared', title: '音律滑梯',
    hint: '过桥去东南边找百灵鸟，调好第三声音律滑梯',
    story: '三声先降后升，像滑梯一样拐了个弯。百灵鸟的歌声把睡雾都唱薄了。' },
  { id: 'm05', no: 5, island: 'main', kind: 'trial', flag: 'trial_main_math', trial: 'gate_main_math', title: '算术架桥',
    hint: '试炼星门 · 算术架桥：去主岛东北草地，用数字石板一块块搭桥过河',
    story: '每算对一道算式，石桥就长出一块新石板，一直通到河对岸。' },
  { id: 'm06', no: 6, island: 'main', kind: 'flag', flag: 'boss_defeated', title: '驱散迷糊云兽',
    hint: '去东北山谷唤醒迷糊云兽，用对韵与合字魔法帮它清醒',
    story: '小云兽揉揉眼睛清醒过来，把日曜小金乌交给了你——第一位真正的战斗伙伴。' },
  { id: 'm07', no: 7, island: 'main', kind: 'trial', flag: 'trial_main_stars', trial: 'gate_main_stars', title: '星图连线',
    hint: '试炼星门 · 星图连线：去主岛西北草地，按顺序把天上的星星连成星座',
    story: '星星按顺序一颗颗亮起，一条银线把它们牵成了主岛的星座。' },
  { id: 'm08', no: 8, island: 'west', kind: 'flag', flag: 'windmill_spun', title: '星语风车',
    hint: '过花语吊桥去西边星语花谷，找风铃小鹿一起推转风车',
    story: '风车呼啦啦转起来，花香被风送到云朵上，星语花谷的星印亮了一半。' },
  { id: 'm09', no: 9, island: 'west', kind: 'trial', flag: 'trial_west_tune', trial: 'gate_west_tune', title: '音律花铃',
    hint: '试炼星门 · 音律花铃：在星语花谷东南草地，听音辨调摇响花铃',
    story: '一声平、二声扬、三声拐弯、四声降——花铃在你手里唱出了四个音。' },
  { id: 'm10', no: 10, island: 'west', kind: 'trial', flag: 'trial_west_quiz', trial: 'gate_west_quiz', title: '星尘问答',
    hint: '试炼星门 · 星尘问答：在星语花谷东北草地，限时答对英语星题',
    story: '“Hello! Moon! Star!”——英语星题一颗颗被你喂给了灵兽伙伴。' },
  { id: 'm11', no: 11, island: 'east', kind: 'flag', flag: 'mechcoon_met', title: '发条小狸猫',
    hint: '过河往东去奇械矿山找发条小狸猫（齿轮吊桥）',
    story: '“10 加 3 等于 13！”发条小狸猫的齿轮啵地转起来，它成了你的新伙伴。' },
  { id: 'm12', no: 12, island: 'east', kind: 'trial', flag: 'trial_east_math', trial: 'gate_east_math', title: '算术矿道',
    hint: '试炼星门 · 算术矿道：在奇械矿山南部，用算式铺出通向矿洞的路',
    story: '算式一块块铺进矿道，矿车咕噜噜沿着新路滑了下去。' },
  { id: 'm13', no: 13, island: 'east', kind: 'flag', flag: 'mine_spun', title: '齿轮矿洞',
    hint: '点亮奇械矿山的齿轮矿洞，让矿石传送带转起来',
    story: '齿轮咬合，矿灯亮起，奇械矿山的星印一闪一闪。' },
  { id: 'm14', no: 14, island: 'east', kind: 'trial', flag: 'trial_east_memory', trial: 'gate_east_memory', title: '齿轮配对',
    hint: '试炼星门 · 齿轮配对：在奇械矿山最东边，翻开齿轮牌配成对',
    story: '一对对齿轮牌咔嗒合拢，矿山最东边的星门亮成了金色。' },
  { id: 'm15', no: 15, island: 'north', kind: 'flag', flag: 'frog_met', title: '星湖小蛙',
    hint: '过东岸的星湖长桥一直往北，去星湖畔找小蛙',
    story: '呱呱！小蛙跳上荷叶，把你带到了像镜子一样的星湖边。' },
  { id: 'm16', no: 16, island: 'north', kind: 'trial', flag: 'trial_north_constellation', trial: 'gate_north_constellation', title: '湖畔星图',
    hint: '试炼星门 · 湖畔星图：在星湖畔东岸草地，按字母顺序连起星湖星座',
    story: 'A、B、C、D、E、F——字母变成星点，在湖面上空连成一只小水鸟。' },
  { id: 'm17', no: 17, island: 'north', kind: 'flag', flag: 'star_gazed', title: '观星台',
    hint: '启动星湖观星台，让望远镜对准星星',
    story: '三层石塔的穹顶慢慢打开，望远镜里，星星像撒在湖里的糖。' },
  { id: 'm18', no: 18, island: 'north', kind: 'trial', flag: 'trial_north_quiz', trial: 'gate_north_quiz', title: '星湖问答',
    hint: '试炼星门 · 星湖问答：在星湖畔西岸草地，限时答对安全与自然星题',
    story: '湖风轻轻吹，你把安全小知识一条条说给灵兽伙伴听。' },
  { id: 'm19', no: 19, island: 'south', kind: 'flag', flag: 'sheep_met', title: '棉花小羊',
    hint: '过西岸的蒲公英吊桥一直往南，去牧坡找小羊',
    story: '咩——棉花小羊把一朵最大的蒲公英递到你手里当向导。' },
  { id: 'm20', no: 20, island: 'south', kind: 'trial', flag: 'trial_south_tune', trial: 'gate_south_tune', title: '牧坡牧笛',
    hint: '试炼星门 · 牧坡牧笛：在蒲公英牧坡北侧草地，听音辨调吹响牧笛',
    story: '牧笛声一起，蒲公英的小伞兵排着队飞向天边。' },
  { id: 'm21', no: 21, island: 'south', kind: 'flag', flag: 'pinwheel_spun', title: '蒲公英风车',
    hint: '转起蒲公英牧坡的大蒲公英风车，看小伞兵起飞',
    story: '大蒲公英风车转起来啦，白色的小伞兵乘着风去旅行。' },
  { id: 'm22', no: 22, island: 'south', kind: 'trial', flag: 'trial_south_memory', trial: 'gate_south_memory', title: '牧坡记忆',
    hint: '试炼星门 · 牧坡记忆：在蒲公英牧坡东侧草地，翻开心情星牌配成对',
    story: '最后一扇星门亮起，五座岛的星座在夜空里连成了一整张万象星图。' },
];

export const QUEST_STEPS = MAINLINE.map(m => ({ flag: m.flag, hint: m.hint }));
export const QUEST_DONE = '自由探索五座岛吧（主线已通关；闲逛时还会遇到副本小故事，记得多答知识题喂养灵兽）';

// ---------- 难度阶梯（v6）：主线越往后，星门 / 副本小游戏越难、奖励越高；探索也会遇上星雾与星陨 ----------
// 入门(1~7 关) → 进阶(8~14 关) → 挑战(15~19 关) → 大师(20~22 关)
export const TIERS = [
  { id: 1, name: '入门', stars: '★', color: '#54A87C', blurb: '3 颗心 · 小试身手' },
  { id: 2, name: '进阶', stars: '★★', color: '#5A96D6', blurb: '题量变多 · 星牌先记后翻' },
  { id: 3, name: '挑战', stars: '★★★', color: '#E89A2E', blurb: '限时更短 · 干扰星 · 答错扣心' },
  { id: 4, name: '大师', stars: '★★★★', color: '#D9534F', blurb: '2 颗心 · 全靠真本领' },
];
// 每档玩法参数（trial.js 与 overworld.js 共用）：
//   hearts 心数 / memPairs 星牌对数 + memPeek 预览秒数 / bridgeRounds 题数 + bridgeMax 数值上限 + bridgeClose 干扰项贴近答案
//   tuneRounds 声调题数 + tunePinyin('always'|'peek'|'never') 拼音显示策略 + tunePeek 秒数
//   constStars 星星数 + constDecoys 干扰星 / quizRounds 题数 + quizSec 每题秒数 + quizWrongHeart 答错扣心
//   rewardMul 奖励倍率
export const TIER_CFG = {
  1: { hearts: 3, memPairs: 3, memPeek: 0, bridgeRounds: 4, bridgeMax: 20, bridgeClose: false, tuneRounds: 4, tunePinyin: 'always', tunePeek: 0, constStars: 6, constDecoys: 0, quizRounds: 4, quizSec: 12, quizWrongHeart: false, rewardMul: 1 },
  2: { hearts: 3, memPairs: 4, memPeek: 5, bridgeRounds: 5, bridgeMax: 20, bridgeClose: false, tuneRounds: 5, tunePinyin: 'always', tunePeek: 0, constStars: 6, constDecoys: 0, quizRounds: 4, quizSec: 10, quizWrongHeart: false, rewardMul: 1.2 },
  3: { hearts: 3, memPairs: 4, memPeek: 3, bridgeRounds: 6, bridgeMax: 30, bridgeClose: true, tuneRounds: 6, tunePinyin: 'peek', tunePeek: 2.4, constStars: 8, constDecoys: 1, quizRounds: 5, quizSec: 8, quizWrongHeart: true, rewardMul: 1.45 },
  4: { hearts: 2, memPairs: 5, memPeek: 2, bridgeRounds: 6, bridgeMax: 30, bridgeClose: true, tuneRounds: 6, tunePinyin: 'never', tunePeek: 0, constStars: 8, constDecoys: 2, quizRounds: 5, quizSec: 6, quizWrongHeart: true, rewardMul: 1.75 },
};
export const tierOfStep = (no = 1) => (no <= 7 ? 1 : no <= 14 ? 2 : no <= 19 ? 3 : 4);
export const tierOfProgress = (done = 0) => (done <= 6 ? 1 : done <= 13 ? 2 : done <= 18 ? 3 : 4);
MAINLINE.forEach(m => { m.tier = tierOfStep(m.no); });
export function trialTier(id) {
  const m = MAINLINE.find(x => x.trial === id);
  return m ? m.tier : 1;
}
// 难度奖励：按倍率放大橡果 / 经验 / 活力（星尘结晶不叠加）
export function tieredReward(reward = {}, tier = 1) {
  const mul = (TIER_CFG[tier] || TIER_CFG[1]).rewardMul;
  return {
    acorns: Math.max(1, Math.round((reward.acorns || 0) * mul)),
    xp: Math.max(1, Math.round((reward.xp || 0) * mul)),
    feed: Math.max(1, Math.round((reward.feed || 0) * mul)),
    stardust: reward.stardust || 0,
  };
}
// 声调题扩展词库（进阶以上用：与星门自带 4 个字不重复地补足题量）
export const TONE_BANK = [
  ['天', 'tiān', 1], ['地', 'dì', 4], ['人', 'rén', 2], ['你', 'nǐ', 3], ['好', 'hǎo', 3], ['星', 'xīng', 1],
  ['月', 'yuè', 4], ['水', 'shuǐ', 3], ['火', 'huǒ', 3], ['山', 'shān', 1], ['石', 'shí', 2], ['风', 'fēng', 1],
  ['雨', 'yǔ', 3], ['雪', 'xuě', 3], ['春', 'chūn', 1], ['夏', 'xià', 4], ['秋', 'qiū', 1], ['冬', 'dōng', 1],
  ['草', 'cǎo', 3], ['树', 'shù', 4], ['叶', 'yè', 4], ['鸟', 'niǎo', 3], ['鱼', 'yú', 2], ['牛', 'niú', 2],
  ['马', 'mǎ', 3], ['羊', 'yáng', 2], ['猫', 'māo', 1], ['狗', 'gǒu', 3], ['兔', 'tù', 4],
];

// 与 GameState.get_current_quest_hint 等价：读旗标，返回下一条主线指引
export function questHint(flags = {}) {
  for (const step of MAINLINE) if (!flags[step.flag]) return step.hint;
  return QUEST_DONE;
}

// ---------- 试炼星门（每岛 2~3 道门，5 种小游戏母题：记忆星阵 / 算术架桥 / 音律滑梯 / 星图连线 / 知识连击）----------
export const TRIAL_MOTIFS = ['memory', 'bridge', 'tune', 'constellation', 'quiz'];
export const TRIALS = [
  { id: 'gate_main_memory', name: '记忆星阵', motif: 'memory', island: 'main', domain: 'chinese', subject: 'chinese',
    x: 24, z: 46, flag: 'trial_main_memory', reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 },
    intro: { lines: ['欢迎来到试炼星门 · 记忆星阵！', '翻开两张星牌：一张写着题目，一张写着答案，把它们配成一对吧。'] } },
  { id: 'gate_main_math', name: '算术架桥', motif: 'bridge', island: 'main', domain: 'math', subject: 'math',
    x: 44, z: -12, flag: 'trial_main_math', reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 },
    intro: { lines: ['河道被雾遮住了，石桥缺了好几块石板。', '每算对一道算式，就有一块数字石板落进桥面，帮你走到对岸！'] } },
  { id: 'gate_main_stars', name: '星图连线', motif: 'constellation', island: 'main', domain: 'science', subject: 'science',
    x: -44, z: -8, flag: 'trial_main_stars', seq: ['1', '2', '3', '4', '5', '6'], reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 },
    intro: { lines: ['天上的星星被雾吹乱了，星座的线也断了。', '按从小到大的顺序点星星，把它们重新连起来吧！'] } },
  { id: 'gate_west_tune', name: '音律花铃', motif: 'tune', island: 'west', domain: 'art', subject: 'chinese',
    x: -134, z: 36, flag: 'trial_west_tune',
    tones: [['妈', 'mā', 1], ['麻', 'má', 2], ['马', 'mǎ', 3], ['骂', 'mà', 4]],
    reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 },
    intro: { lines: ['星语花谷的花铃被露水打湿，四个音都跑调啦。', '看清拼音的声调，点出对应的调号，帮花铃找回声音吧！'] } },
  { id: 'gate_west_quiz', name: '星尘问答', motif: 'quiz', island: 'west', domain: 'english', subject: 'english',
    x: -96, z: -10, flag: 'trial_west_quiz', reward: { acorns: 20, xp: 28, feed: 22, stardust: 1 },
    intro: { lines: ['星尘精灵把英语单词藏进了星题里。', '每道题只有几秒钟，看准了就选，答对了灵兽伙伴就能饱餐一顿！'] } },
  { id: 'gate_east_math', name: '算术矿道', motif: 'bridge', island: 'east', domain: 'math', subject: 'math',
    x: 100, z: 48, flag: 'trial_east_math', reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 },
    intro: { lines: ['矿道塌了一小段，矿车过不去啦。', '用算式石板把矿道铺平吧，算对一块铺一块！'] } },
  { id: 'gate_east_memory', name: '齿轮配对', motif: 'memory', island: 'east', domain: 'science', subject: 'science',
    x: 148, z: -8, flag: 'trial_east_memory', reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 },
    intro: { lines: ['矿山最东边的齿轮箱里，星牌哗啦啦响。', '翻开两张牌，把自然科学的小问题和答案配成一对，齿轮就会咬合！'] } },
  { id: 'gate_north_constellation', name: '湖畔星图', motif: 'constellation', island: 'north', domain: 'english', subject: 'english',
    x: 36, z: -100, flag: 'trial_north_constellation', seq: ['A', 'B', 'C', 'D', 'E', 'F'], reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 },
    intro: { lines: ['星湖上空，一只字母小鸟的星座散开了。', '按 A 到 F 的顺序点亮星星，让它在夜空里重新飞起来吧！'] } },
  { id: 'gate_north_quiz', name: '星湖问答', motif: 'quiz', island: 'north', domain: 'safety', subject: 'safety',
    x: -20, z: -100, flag: 'trial_north_quiz', reward: { acorns: 20, xp: 28, feed: 22, stardust: 1 },
    intro: { lines: ['湖边的雾里飘来几张安全小卡片。', '限时答对它们，保护好自己，也喂饱灵兽伙伴！'] } },
  { id: 'gate_south_tune', name: '牧坡牧笛', motif: 'tune', island: 'south', domain: 'art', subject: 'chinese',
    x: -18, z: 92, flag: 'trial_south_tune',
    tones: [['花', 'huā', 1], ['华', 'huá', 2], ['雨', 'yǔ', 3], ['月', 'yuè', 4]],
    reward: { acorns: 18, xp: 26, feed: 20, stardust: 1 },
    intro: { lines: ['蒲公英牧坡的小牧笛只会吹四个调。', '看清拼音的声调，点出正确的调号形状，牧笛就又会唱歌啦！'] } },
  { id: 'gate_south_memory', name: '牧坡记忆', motif: 'memory', island: 'south', domain: 'heart', subject: 'heart',
    x: -14, z: 130, flag: 'trial_south_memory', reward: { acorns: 20, xp: 28, feed: 20, stardust: 1 },
    intro: { lines: ['最后一扇星门藏在牧坡东边的花丛里。', '翻开心情星牌，把情绪品格的小问题配上正确的做法吧！'] } },
];
// 星门难度由它在主线中的位置决定（越靠后的岛，星门越难）
TRIALS.forEach(t => { t.tier = trialTier(t.id); });

// ---------- 闲逛副本（五岛闲逛时随机遇见的短篇小故事，复用星门小游戏母题）----------
export const DUNGEONS = [
  { id: 'd_star_elf', name: '迷路的星尘精灵', motif: 'quiz', domain: 'english', subject: 'english',
    speaker: '百灵鸟歌手', npc: 'lark', reward: { acorns: 14, xp: 20, feed: 18, stardust: 1 },
    lines: ['叽叽——我看见一颗会说话的小星尘，在草叶上打转呢。', '它说只要答对藏在星尘里的英语题，就带它回云海的家。'] },
  { id: 'd_tree_hollow', name: '雾中树洞', motif: 'memory', domain: 'science', subject: 'science',
    speaker: '河狸木匠', npc: 'beaver', reward: { acorns: 14, xp: 20, feed: 18, stardust: 1 },
    lines: ['咦，这棵老树的树洞里飘出白雾，还有小星牌在闪。', '把自然科学的小问题配上答案，雾气就会散开啦。'] },
  { id: 'd_lost_cloud', name: '迷路的云朵', motif: 'tune', domain: 'art', subject: 'chinese',
    speaker: '清醒的小云兽', npc: 'boss', reward: { acorns: 14, xp: 20, feed: 18, stardust: 1 },
    tones: [['云', 'yún', 2], ['雨', 'yǔ', 3], ['风', 'fēng', 1], ['雾', 'wù', 4]],
    lines: ['呼——一朵小云被风吹得晕头转向，找不到回家的音调了。', '帮它把拼音的声调一个个认对，它就能顺着歌声飘回云海。'] },
  { id: 'd_starlight_ruins', name: '星光遗迹', motif: 'constellation', domain: 'math', subject: 'math',
    speaker: '风铃小鹿', npc: 'deer', seq: ['2', '4', '6', '8', '10', '12'], reward: { acorns: 16, xp: 22, feed: 18, stardust: 1 },
    lines: ['森林边上有一圈会发光的石头，像是很古老的星图遗迹。', '按从小到大的顺序连起偶数星星，遗迹的门就会亮起来。'] },
  { id: 'd_broken_plank', name: '断桥上的木牌', motif: 'bridge', domain: 'math', subject: 'math',
    speaker: '河狸木匠', npc: 'beaver', reward: { acorns: 16, xp: 22, feed: 18, stardust: 1 },
    lines: ['云边的小栈桥断了一截，木牌上写着几道算式。', '算对一道就补上一块木板，帮后面的小动物安全走过吧。'] },
];

// ---------- 地图几何（由 src/world.js 消费并派生寻路/高度场工具）----------
export const RIVER_BLOCK = 1.85;                                   // 河道半宽（不可涉水）
export const BRIDGE = { z: 0.5, half: 0.46, halfLen: 2.6 };        // 主岛河桥（修好后）
export const streamX = (z) => 0.6 * Math.sin(z * 0.28) - 0.15 * z;
export const RIVER_HALF_LEN = 58;                                  // 河道纵贯整座主岛（z ≈ -58 .. +58）

// 五座浮空岛：r = 岛顶半径（下崖/石沿用），edge = 角色可站半径
// 「一座岛就是一片大天地」：主岛 r 64、四座卫星岛 r 40~46，岛心外移，岛与岛之间仍由长吊桥相连；
// 岛上各有岛内高山、山腰溪槽与崖口瀑布、山脚小池与多层高屋，不再是「一块小草坪」
export const ISLANDS = [
  {
    id: 'main', name: '晨曦草甸', x: 0, z: 0, r: 64, edge: 63.1,
    topColor: 0x96D37E, cliffColor: 0xBA8A5E, cliff2Color: 0xA87B55, baseColor: 0xA3939F, tipColor: 0x8F7F8C,
  },
  {
    id: 'west', name: '星语花谷', x: -120, z: 16, r: 44, edge: 43.1,
    topColor: 0x9FD891, cliffColor: 0xC79A72, cliff2Color: 0xB58A64, baseColor: 0xA79AA6, tipColor: 0x948694,
  },
  {
    id: 'east', name: '奇械矿山', x: 120, z: 20, r: 46, edge: 45.1,
    topColor: 0xC5B878, cliffColor: 0xAC8259, cliff2Color: 0x99724C, baseColor: 0x9B8F95, tipColor: 0x897E86,
  },
  {
    id: 'north', name: '星湖畔', x: 12, z: -116, r: 42, edge: 41.1,
    topColor: 0x8FD3C2, cliffColor: 0x9A8FA8, cliff2Color: 0x887E96, baseColor: 0x8F87A0, tipColor: 0x7C7590,
  },
  {
    id: 'south', name: '蒲公英牧坡', x: -36, z: 112, r: 40, edge: 39.1,
    topColor: 0xC8DC86, cliffColor: 0xC0946A, cliff2Color: 0xAE855D, baseColor: 0xA5999F, tipColor: 0x938890,
  },
];

// 星湖（北岛上的小湖，只做景观 + 阻挡，不能走进去）
export const LAKE = { x: 23, z: -123.5, r: 8.0 };

// 连岛吊桥：a 端在主岛，b 端在卫星岛；桥面为带拱度的木板桥（物理与视觉共用同一拱高）
// 约定：a 端距主岛岛心 ≈ edge - 0.5，b 端距卫星岛岛心 ≈ edge - 0.5；a 端必须偏离河道（|ax-streamX(az)| > RIVER_BLOCK+1）
export const SPANS = [
  {
    id: 'west', name: '花语吊桥', island: 'west', a: [-62.05, 8.27], b: [-77.77, 10.37],
    half: 0.95, baseY: 0.14, archY: 0.34, deckA: 0xE7BC84, deckB: 0xD9A76C, post: 0x9C6B3B, rope: 0xC9A36A,
  },
  {
    id: 'east', name: '齿轮吊桥', island: 'east', a: [61.75, 10.29], b: [76.01, 12.67],
    half: 0.95, baseY: 0.14, archY: 0.44, deckA: 0xDDB87F, deckB: 0xCBA266, post: 0x8F6038, rope: 0xB8935C,
  },
  {
    id: 'north', name: '星湖长桥', island: 'north', a: [6.44, -62.27], b: [7.82, -75.62],
    half: 0.95, baseY: 0.14, archY: 0.30, deckA: 0xE0CFA4, deckB: 0xD0BC8C, post: 0x7E6A4A, rope: 0xBFAE84,
  },
  {
    id: 'south', name: '蒲公英吊桥', island: 'south', a: [-19.16, 59.6], b: [-24.19, 75.25],
    half: 0.95, baseY: 0.14, archY: 0.48, deckA: 0xE6C68C, deckB: 0xD4B176, post: 0x8F6038, rope: 0xC2A066,
  },
];

export const ZONES = ['mainW', 'mainE', 'west', 'east', 'north', 'south'];
export const ZONE_LABELS = {
  mainW: '晨曦草甸·西岸', mainE: '晨曦草甸·东岸', west: '星语花谷', east: '奇械矿山',
  north: '星湖畔', south: '蒲公英牧坡',
};

// 每座岛的探索进度（星图里显示；旗标写进 chapters.ch1.flags）
export const ISLAND_FLAGS = {
  main: ['altar_lit', 'trial_main_memory', 'bridge_repaired', 'cart_cleared', 'trial_main_math', 'boss_defeated', 'trial_main_stars'],
  west: ['windmill_spun', 'trial_west_tune', 'trial_west_quiz'],
  east: ['mechcoon_met', 'trial_east_math', 'mine_spun', 'trial_east_memory'],
  north: ['frog_met', 'trial_north_constellation', 'star_gazed', 'trial_north_quiz'],
  south: ['sheep_met', 'trial_south_tune', 'pinwheel_spun', 'trial_south_memory'],
};

// ---------- 知识印记（解开谜题 / 驱散 Boss 的纪念卡）----------
export const KNOWLEDGE_CARDS = {
  card_oracle_sun: { id: 'card_oracle_sun', title: '日月山水 · 象形字印记', summary: '古人照着太阳、大山和溪水的样子，画出了日、山、水。' },
  card_bridge_ten: { id: 'card_bridge_ten', title: '一条小河 · 一座木桥', summary: '细长的河用「一条」，稳固的桥用「一座」。' },
  card_tone_v: { id: 'card_tone_v', title: '拼音四声 · 三声拐弯', summary: '一声平，二声扬，三声拐弯先降后升，四声降。' },
  card_boss_sunbird: { id: 'card_boss_sunbird', title: '对韵歌与会意字印记', summary: '云对雨、山清对水秀；日加月是明、人靠木是休。' },
};

// ---------- 剧情对话（带 {name} 插值；按旗标返回不同台词与 action）----------
export const DIALOGS = {
  owl_altar: (lit, name) => lit ? {
    npc: 'owl', speaker: '猫头鹰爷爷', lines: ['阳光暖洋洋的真舒服呀，想再看看古画石吗？'],
    verse: '天地分上下，日月照今古。', actionLabel: '再玩一次', action: 'open_altar',
  } : {
    npc: 'owl', speaker: '猫头鹰爷爷',
    lines: [
      `${name}，森林里的太阳石睡着了，天色还有点暗呢。`,
      '帮我把三块古画石放回日、山、水石碗里，唤醒早晨的阳光吧。',
    ],
    verse: '课本识字：日 · 山 · 水（古人照着太阳和山水画出的象形字）',
    actionLabel: '点亮石坛', action: 'open_altar',
  },
  beaver_bridge: (fixed) => fixed ? {
    npc: 'beaver', speaker: '河狸木匠', lines: ['小木桥稳稳当当，随时可以走过去玩啦。'],
    verse: '一道小溪，一孔石桥，一丛翠竹，一群飞鸟。', actionLabel: '再修一次', action: 'open_bridge',
  } : {
    npc: 'beaver', speaker: '河狸木匠',
    lines: ['去河对岸的小木桥缺了两块木板，我正发愁呢。', '帮我选对「一条小河」和「一座木桥」两块木头补上去吧。'],
    verse: '课本词句：一条弯弯的小河 · 一座结实的木桥', actionLabel: '修好木桥', action: 'open_bridge',
  },
  lark_minecart: (cleared) => cleared ? {
    npc: 'lark', speaker: '百灵鸟歌手', lines: ['山坡上的雾散开啦，快去北边看看迷糊的小云兽吧。'],
    verse: '三声拐弯，先降后升。', actionLabel: '再调一次', action: 'open_minecart',
  } : {
    npc: 'lark', speaker: '百灵鸟歌手',
    lines: ['北边山坡飘着一层睡雾，歌声传不过去啦。', '帮我把音律滑梯拉成「马 mǎ」的第三声拐弯形状，唤醒山坡吧。'],
    verse: '课本拼音：一声平，二声扬，三声拐弯，四声降', actionLabel: '调好音律', action: 'open_minecart',
  },
  fog_boss: (beaten) => beaten ? {
    npc: 'boss', speaker: '清醒的小云兽', lines: ['云对雨，花对树，我都记住啦！要再切磋一下吗？'],
    verse: '山清对水秀，柳绿对桃红。', actionLabel: '切磋魔法', action: 'start_boss',
  } : {
    npc: 'boss', speaker: '迷糊小云兽',
    lines: ['呼噜……云对什么，花对什么，我全忘啦……', '快用《对韵歌》和造字魔法帮我清醒一下，我就让小金乌陪你去探险。'],
    verse: '课本对韵：云对雨，雪对风。花对树，鸟对虫。', actionLabel: '施展魔法', action: 'start_boss',
  },
  deer_windmill: (spun) => spun ? {
    npc: 'deer', speaker: '风铃小鹿',
    lines: ['风车呼啦啦地转，花香都飘到云朵上啦，谢谢你！'],
    verse: '对韵歌：云对雨，雪对风，晚照对晴空。', actionLabel: '再见', action: '',
  } : {
    npc: 'deer', speaker: '风铃小鹿',
    lines: ['呀，有客人来星语花谷啦！我是守着风车的风铃小鹿。', '风车被露水打湿，转不动了，帮我轻轻推一推它的叶轮好不好？'],
    verse: '课本对韵：云对雨，雪对风。花对树，鸟对虫。', actionLabel: '去推风车', action: 'go_windmill',
  },
  mechcoon_outpost: (met) => met ? {
    npc: 'mechcoon', speaker: '发条小狸猫',
    lines: ['叮铃铃——齿轮转得顺顺当当，都是你帮忙算得准呀！', '矿山里的矿石亮晶晶，要不要一起数一数？'],
    verse: '数学小口诀：凑十凑十，先找好朋友；7 找 3，8 找 2。', actionLabel: '再见', action: '',
  } : {
    npc: 'mechcoon', speaker: '发条小狸猫',
    lines: [
      '叮铃铃——欢迎来到奇械矿山前哨站，我是发条小狸猫！',
      '矿洞的齿轮卡住啦：1 个十和 3 个一合起来是 13，可我数来数去少算了一个「十」。',
      '你帮我算一算：10 加 3 等于多少？……对啦，是 13！齿轮转起来啦，我们做朋友吧！',
    ],
    verse: '课本数学：1 个十和 3 个一合起来是 13（10 ＋ 3 ＝ 13）', actionLabel: '做朋友', action: 'meet_mechcoon',
  },
  frog_starlake: (met) => met ? {
    npc: 'frog', speaker: '星湖小蛙',
    lines: ['呱呱！观星台转起来啦，星星都跑到湖里去洗澡了。', '你数数看，湖面上是不是亮着好几颗小星星？'],
    verse: '数一数：1、2、3、4、5，一共五颗小星星。', actionLabel: '再见', action: '',
  } : {
    npc: 'frog', speaker: '星湖小蛙',
    lines: [
      '呱呱——欢迎来到星湖畔，我是小蛙跳跳！',
      '湖水像一面大镜子，白天装云朵，晚上装星星。',
      '湖边有座观星台，你帮我看看它还能不能转起来吧！',
    ],
    verse: '白天湖里装云，夜里湖里装星。', actionLabel: '做朋友', action: 'meet_frog',
  },
  sheep_pinwheel: (met) => met ? {
    npc: 'sheep', speaker: '棉花小羊',
    lines: ['咩——大蒲公英转起来啦，小伞兵都飞到山那边去咯！', '下次起风的时候，记得再来牧坡看它们呀。'],
    verse: '蒲公英的小伞兵，坐着风去旅行。', actionLabel: '再见', action: '',
  } : {
    npc: 'sheep', speaker: '棉花小羊',
    lines: [
      '咩——我是棉花小羊，每天守着这片蒲公英牧坡。',
      '风一吹，蒲公英的小伞兵就背着降落伞出门旅行啦。',
      '你轻轻推一推山坡上的大蒲公英风车，风就会变大哦！',
    ],
    verse: '蒲公英，小伞兵，跟着风儿去旅行。', actionLabel: '做朋友', action: 'meet_sheep',
  },
};

// ---------- 三套谜题（template 指向 src/puzzles/ 下的母题模板）----------
export const PUZZLES = {
  altar_oracle: {
    id: 'altar_oracle', template: 'classify', title: '点亮日月山川石坛',
    goal: '点选下方的古画石，再点对应的汉字石碗放进去',
    voice: '看一看古人画的太阳、大山和溪水，点选或拖进日、山、水三个石碗里吧。',
    topic: 'oracle_shape',
    bowls: [
      { char: '日', pinyin: 'rì' }, { char: '山', pinyin: 'shān' }, { char: '水', pinyin: 'shuǐ' },
    ],
    stones: ['山', '月', '日', '水'],
    wrongHint: '再仔细看看这块古画石像什么呢？',
    success: '太阳石亮起来了，森林天亮啦',
    reward: { acorns: 25, xp: 35, card: 'card_oracle_sun', flag: 'altar_lit' },
  },
  bridge_balance: {
    id: 'bridge_balance', template: 'complete', title: '帮河狸修好木桥',
    goal: '点选合适的量词木块，再点桥面的空位放进去',
    voice: '点击或拖动下面合适的量词木块放进空位，修好木桥吧。',
    topic: 'measure_word',
    slots: [
      { left: '一', right: '弯弯的小河', ans: '条' },
      { left: '一', right: '结实的木桥', ans: '座' },
    ],
    blocks: ['颗', '条', '张', '座'],
    wrongHint: '想想看：细长的河水、稳稳的石桥，各该用哪个量词？',
    success: '木桥修好啦，可以过河去探险了',
    reward: { acorns: 30, xp: 40, card: 'card_bridge_ten', flag: 'bridge_repaired' },
  },
  sonic_minecart: {
    id: 'sonic_minecart', template: 'tune', title: '调好音律滑梯',
    goal: '点击中间音柱降低音调，摆出「马 mǎ」的第三声拐弯轨道',
    voice: '第三声先降后升，点击中间音柱下方的谷底位置就能调好音律滑梯啦。',
    topic: 'tone_3',
    success: '三声滑梯调好啦，前方的路打开了',
    reward: { acorns: 30, xp: 40, card: 'card_tone_v', flag: 'cart_cleared' },
  },
};

// ---------- 战斗：技能卡与题库 ----------
export const SKILL_DEFS = {
  fire_couplet: {
    topic: 'couplet', baseDmg: 40, heal: 0, breakShield: true,
    role: '破雾盾 · 对韵克制',
    nudge: '对子要找同类：天上的对天上的，地上的对地上的。',
    title: '对韵之风', sub: '配对词语 · 破云兽雾盾', color: '#5B8E73',
  },
  water_huiyi: {
    topic: 'compound_char', baseDmg: 58, heal: 0, breakShield: false,
    role: '高伤单体 · 合字',
    nudge: '把两个部件的意思合起来想一想，它们各代表什么？',
    title: '合字晨光', sub: '合成汉字 · 伤害最高', color: '#5B89A6',
  },
  thunder_math: {
    topic: 'math20', baseDmg: 28, heal: 18, breakShield: false,
    role: '回体力 · 星数',
    nudge: '先看清是加还是减，再想想凑成目标还差多少。',
    title: '星数甘露', sub: '算准数字 · 回复体力', color: '#B08457',
  },
};

export const SPELL_BANKS = {
  fire_couplet: [
    { q: '对对子：云对【  】，花对【  】', a1: '雨', a2: '树', pool: ['风', '雨', '虫', '树'], hint: '云对雨，花对树' },
    { q: '对对子：山清对【  】，柳绿对【  】', a1: '水秀', a2: '桃红', pool: ['桃红', '天蓝', '水秀', '草青'], hint: '山清对水秀，柳绿对桃红' },
    { q: '对对子：严寒对【  】，春暖对【  】', a1: '酷暑', a2: '秋凉', pool: ['秋凉', '冬雪', '酷暑', '夏雨'], hint: '严寒对酷暑，春暖对秋凉' },
  ],
  water_huiyi: [
    { q: '拼出「明 míng」（太阳和月亮一起发光）', a1: '日', a2: '月', pool: ['目', '日', '木', '月'], hint: '日加月就是光明的明' },
    { q: '拼出「休 xiū」（人靠在大树旁休息）', a1: '亻', a2: '木', pool: ['木', '田', '亻', '火'], hint: '人靠在木旁就是休息的休' },
    { q: '拼出「尖 jiān」（上面小、下面大）', a1: '小', a2: '大', pool: ['土', '大', '力', '小'], hint: '上小下大就是笔尖的尖' },
  ],
  thunder_math: [
    { q: '点选或拖入正确的数字：7 ＋ 【  】 ＝ 12', ans: '5', pool: ['4', '5', '6', '7'], hint: '7 加 5 等于 12' },
    { q: '点选或拖入正确的数字：14 － 【  】 ＝ 8', ans: '6', pool: ['5', '6', '7', '8'], hint: '14 减 6 等于 8' },
    { q: '点选或拖入正确的数字：6 ＋ 【  】 ＝ 15', ans: '9', pool: ['7', '8', '9', '6'], hint: '6 加 9 等于 15' },
  ],
};

export const BOSS_MAX_HP = 120;
export const HERO_MAX_HP = 100;

// Boss 综合检验的星印主题（星图/后续星门按此生成复习题）
export const BOSS_TOPICS = ['couplet', 'compound_char', 'math20'];

// ---------- 五座岛上的地标位置（世界坐标，单位≈米；河流沿 x≈0 的曲线纵贯主岛南北）----------
export const LANDMARKS = {
  treehouse:   { x: -24, z: 24, label: '秘密树屋', id: 'treehouse_door' },
  altar:       { x: -19, z: -35, label: '日月山川石坛', id: 'owl_altar' },
  // 西岛 · 星语花谷
  windmill:    { x: -121, z: 6, label: '星语风车', id: 'windmill_hub' },
  // 东岛 · 奇械矿山
  mine:        { x: 129, z: 14, label: '齿轮矿洞', id: 'mine_gate' },
  // 北岛 · 星湖畔
  observatory: { x: -2, z: -123, label: '星湖观星台', id: 'observatory' },
  // 南岛 · 蒲公英牧坡
  pinwheel:    { x: -42, z: 118, label: '蒲公英风车', id: 'pinwheel_park' },
};

// 岛上的小伙伴站位（和 LANDMARKS 分开：小伙伴会挥手说话，不是地标机关）
export const NPCS = {
  owl:      { x: -16, z: -32.5 },
  beaver:   { x: -4.6, z: 3 },
  lark:     { x: 36, z: 28 },
  boss:     { x: 31, z: -36 },
  deer:     { x: -105, z: 22 },
  mechcoon: { x: 111, z: 27 },
  frog:     { x: 6, z: -106.8 },
  sheep:    { x: -30, z: 100.3 },
};

// 橡果收集点（五座岛共 48 枚：主岛 16 + 每座卫星岛 8；由布局脚本生成并校验避开山体/溪流/房屋/地标）
export const ACORN_SPAWNS = [
  // 晨曦草甸（16）
  { x: 2, z: 37.5 }, { x: 46.5, z: 1.5 }, { x: 24, z: 33.5 }, { x: -18.5, z: -4 }, { x: 42.5, z: -25 },
  { x: -10, z: 33.5 }, { x: 41, z: 16.5 }, { x: 23.5, z: -46.5 }, { x: 10.5, z: 37.5 }, { x: -49.5, z: -31 },
  { x: 46.5, z: -8.5 }, { x: -5, z: -54.5 }, { x: 37, z: -34.5 }, { x: 45, z: 7.5 }, { x: -24, z: 15.5 }, { x: 13.5, z: -51.5 },
  // 星语花谷（8）
  { x: -120, z: 0.5 }, { x: -97.5, z: 40.5 }, { x: -90, z: -6.5 }, { x: -125.5, z: 46 }, { x: -86.5, z: 25 }, { x: -108, z: 45.5 }, { x: -140.5, z: 6 }, { x: -85, z: 5 },
  // 奇械矿山（8）
  { x: 103.5, z: -6 }, { x: 138.5, z: 25 }, { x: 88, z: 36.5 }, { x: 135, z: 57.5 }, { x: 90, z: 6 }, { x: 141.5, z: 13.5 }, { x: 101, z: 52.5 }, { x: 114, z: -9 },
  // 星湖畔（8）
  { x: 36, z: -136.5 }, { x: 9, z: -93 }, { x: 40, z: -110 }, { x: -4.5, z: -106.5 }, { x: 22, z: -147.5 }, { x: 23, z: -92.5 }, { x: 40.5, z: -126.5 }, { x: 35.5, z: -101 },
  // 蒲公英牧坡（8）
  { x: -62, z: 123.5 }, { x: -27.5, z: 93.5 }, { x: -26, z: 142.5 }, { x: -53, z: 137 }, { x: -39, z: 89.5 }, { x: -10, z: 133.5 }, { x: -63.5, z: 113.5 }, { x: -23, z: 99 },
];

// ---------- 散落知识点：槽位计划（每座岛放几条）与云朵相对位置 ----------
// v7：一年级知识简单、密度调高——全图 25 条（主岛 10 + 四座卫星岛 15），
// 大多数离岛心不远，走几步就能偶遇一颗知识星；抽题仍从本章 193 条随机池里抽。
export const KNOWLEDGE_PLAN = [
  { island: 'main', zone: 'river', n: 2 },
  { island: 'main', zone: 'grass', n: 4 },
  { island: 'main', zone: 'tree', n: 2 },
  { island: 'main', zone: 'sky', n: 2 },
  { island: 'west', zone: 'grass', n: 2 },
  { island: 'west', zone: 'tree', n: 1 },
  { island: 'west', zone: 'sky', n: 1 },
  { island: 'east', zone: 'grass', n: 2 },
  { island: 'east', zone: 'tree', n: 1 },
  { island: 'east', zone: 'sky', n: 1 },
  { island: 'north', zone: 'grass', n: 2 },
  { island: 'north', zone: 'tree', n: 1 },
  { island: 'north', zone: 'sky', n: 1 },
  { island: 'south', zone: 'grass', n: 2 },
  { island: 'south', zone: 'tree', n: 1 },
];

// 云朵相对岛心的位置 [relX, yMin, ySpan, relZ]：落在顶部 HUD 下方的天际带
export const KNOWLEDGE_SKY_REL = {
  main: [[-34, 0.55, 0.42, -40], [24, 0.55, 0.42, -40]],
  west: [[-27, 0.62, 0.38, -37]],
  east: [[29, 0.62, 0.38, -35]],
  north: [[16, 0.64, 0.38, -34]],
  south: [[-12, 0.62, 0.38, -30]],
};

export const KNOWLEDGE_SLOTS = ['river', 'grass', 'tree', 'sky'];

// 答对后的节奏：10 分钟后才可能长回来，而且只有一半概率回来（其余安静地休息到下次再来）
export const KNOWLEDGE_RESPAWN_MS = 600000;
export const KNOWLEDGE_RESPAWN_CHANCE = 0.5;

// ---------- 章节配置包 ----------
export const CH1 = {
  id: CH1_ID,
  order: 1,
  name: '晨曦群岛',
  subtitle: '启程季',
  theme: 'dawn',
  status: 'live',
  blurb: '云海之上，五座浮空岛像一串还没被完全读懂的星星。',
  mastery: MASTERY_TOPICS,
  topics: KNOWLEDGE_TOPICS,
  flags: CH1_FLAGS,
  questSteps: QUEST_STEPS,
  questDone: QUEST_DONE,
  mainline: MAINLINE,
  story: STORY,
  trials: TRIALS,
  trialMotifs: TRIAL_MOTIFS,
  tiers: TIERS,
  tierCfg: TIER_CFG,
  toneBank: TONE_BANK,
  dungeons: DUNGEONS,
  domains: DOMAINS,
  heroRanks: HERO_RANKS,
  islandFlags: ISLAND_FLAGS,
  world: {
    islands: ISLANDS,
    spans: SPANS,
    zones: ZONES,
    zoneLabels: ZONE_LABELS,
    riverBlock: RIVER_BLOCK,
    riverHalfLen: RIVER_HALF_LEN,
    bridge: BRIDGE,
    streamX,
    lake: LAKE,
  },
  knowledge: {
    plan: KNOWLEDGE_PLAN,
    skyRel: KNOWLEDGE_SKY_REL,
    slots: KNOWLEDGE_SLOTS,
    respawnMs: KNOWLEDGE_RESPAWN_MS,
    respawnChance: KNOWLEDGE_RESPAWN_CHANCE,
  },
  cards: KNOWLEDGE_CARDS,
  landmarks: LANDMARKS,
  npcs: NPCS,
  acorns: ACORN_SPAWNS,
  dialogs: DIALOGS,
  puzzles: PUZZLES,
  battle: {
    skills: SKILL_DEFS,
    banks: SPELL_BANKS,
    bossHp: BOSS_MAX_HP,
    heroHp: HERO_MAX_HP,
    bossTopics: BOSS_TOPICS,
  },
};
