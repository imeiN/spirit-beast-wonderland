// 灵兽奇境 3D · 散落知识点（河面 / 草地 / 树上 / 云朵）
// 七领域题库 353 条：ch1 一年级 193 条（grade 1）+ ch2 二年级 80 条（grade 2）+ ch3 三年级 80 条（grade 3）；
// 条目按 chapter 过滤抽取，随机散落在万象群岛四处（草地较密，避开地标/NPC/桥头）：
//   - 河面：荷叶知识舟，随水波起伏 + 涟漪扩散
//   - 草地：悬浮小书本 + 光晕 + 脉冲环
//   - 树上：挂在小树前的知识牌，随风轻摆
//   - 云朵：飘在空中的知识云，缓慢漂移
// 每次进入主世界、每个位置的内容都从题库随机抽取（不固定）；
// 点开知识卡后「换一个」可立即重抽，收起卡片后同一处也会悄悄换成另一条新知识。
import * as THREE from 'three';
import { box, textSprite } from './toon.js';
import { cloud } from './layout.js';
import { Audio } from './audio.js';
import { uiRoot } from './ui.js';
import { ISLANDS } from './world.js';
import { CH1 } from './chapters/ch1.js';
import { KNOWLEDGE_G1_EXT } from './chapters/ch1-knowledge.js';
import { KNOWLEDGE_G2 } from './chapters/ch2-knowledge.js';
import { KNOWLEDGE_G3 } from './chapters/ch3-knowledge.js';

export const SUBJECTS = {
  math:    { label: '数学', hex: 0xE89A2E, css: '#B26A0C', bg: 'rgba(255,247,226,0.97)', border: '#F0B85A', glow: 0xFFD98A },
  chinese: { label: '语文', hex: 0x54A87C, css: '#2C7B57', bg: 'rgba(240,250,244,0.97)', border: '#8CCFA8', glow: 0xA8E3C0 },
  english: { label: '英语', hex: 0x5A96D6, css: '#2C65A6', bg: 'rgba(238,246,255,0.97)', border: '#93BFE8', glow: 0xB4D8FA },
  science: { label: '自然科学', hex: 0x3E9E8A, css: '#237063', bg: 'rgba(236,250,246,0.97)', border: '#7FC9BB', glow: 0x9FE6D6 },
  safety:  { label: '生活安全', hex: 0xD97742, css: '#A24B1F', bg: 'rgba(255,244,234,0.97)', border: '#F0AC84', glow: 0xFFC79E },
  art:     { label: '艺术审美', hex: 0x9A7FD4, css: '#6647A8', bg: 'rgba(246,241,255,0.97)', border: '#C3ACEA', glow: 0xD9C6FF },
  heart:   { label: '情绪品格', hex: 0xE0709A, css: '#A83A64', bg: 'rgba(255,241,247,0.97)', border: '#F2A9C4', glow: 0xFFC2DA },
};

// 题库：tag 是散落在场景里的小标签（要短，3D 尺寸才合适），
// title / text 是答对后的知识点讲解；quiz 是「知识小问答」（q 题干、opts 选项、a 正确项下标、hint 方向提示）。
export const KNOWLEDGE_BANK = {
  math: [
    { tag: '7 + 5 = ?', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '凑十法', text: '7 加 5：把 5 分成 3 和 2，7 + 3 = 10，10 + 2 = 12。',
      quiz: { q: '7 + 5 = ?', opts: ['11', '12', '13'], a: 1, hint: '把 5 分成 3 和 2，先凑成 10 再加剩下的。' } },
    { tag: '9 + 6 = ?', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '凑十法', text: '9 加 6：把 6 分成 1 和 5，9 + 1 = 10，10 + 5 = 15。',
      quiz: { q: '9 + 6 = ?', opts: ['14', '15', '16'], a: 1, hint: '把 6 分成 1 和 5，先凑成 10。' } },
    { tag: '8 + 8 = ?', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '凑十法', text: '8 加 8：把 8 分成 2 和 6，8 + 2 = 10，10 + 6 = 16。',
      quiz: { q: '8 + 8 = ?', opts: ['14', '15', '16'], a: 2, hint: '把第二个 8 分成 2 和 6，先凑成 10。' } },
    { tag: '14 － 6 = ?', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '破十法', text: '14 减 6：先算 10 － 6 = 4，再算 4 + 4 = 8，所以 14 － 6 = 8。',
      quiz: { q: '14 － 6 = ?', opts: ['7', '8', '9'], a: 1, hint: '先算 10 － 6，再加上剩下的 4。' } },
    { tag: '13 － 8 = ?', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '破十法', text: '13 减 8：先算 10 － 8 = 2，再算 2 + 3 = 5，所以 13 － 8 = 5。',
      quiz: { q: '13 － 8 = ?', opts: ['4', '5', '6'], a: 1, hint: '先算 10 － 8，再加上剩下的 3。' } },
    { tag: '5 + 5 + 3 = ?', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '连加', text: '先算 5 + 5 = 10，再算 10 + 3 = 13。',
      quiz: { q: '5 + 5 + 3 = ?', opts: ['12', '13', '14'], a: 1, hint: '先算 5 + 5，再加 3。' } },
    { tag: '15 － 4 － 3 = ?', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '连减', text: '先算 15 － 4 = 11，再算 11 － 3 = 8。',
      quiz: { q: '15 － 4 － 3 = ?', opts: ['7', '8', '9'], a: 1, hint: '先算 15 － 4，再减 3。' } },
    { tag: '6 和 8 谁大？', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '比大小', text: '8 比 6 大，写作 8 ＞ 6，读作：8 大于 6。',
      quiz: { q: '6 和 8 谁大？', opts: ['6 大', '8 大', '一样大'], a: 1, hint: '想一想数轴上谁排在后面。' } },
    { tag: '10 ＝ 4 ＋ 几？', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '数的分成', text: '10 可以分成 4 和 6，4 和 6 合起来是 10。',
      quiz: { q: '10 ＝ 4 ＋ 几？', opts: ['5', '6', '7'], a: 1, hint: '10 可以分成 4 和几？' } },
    { tag: '30 里有几个十？', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '认识数位', text: '30 里面有 3 个十，读作：三十。',
      quiz: { q: '30 里有几个十？', opts: ['3 个', '30 个', '1 个'], a: 0, hint: '看看十位上的数字是几。' } },
    { tag: '长方形有几条边？', topicId: 'math_life', grade: 1, chapter: 'ch1', sceneFit: ['tree', 'grass'], title: '认识图形', text: '长方形有 4 条边，对边一样长，还有 4 个角。',
      quiz: { q: '长方形有几条边？', opts: ['3 条', '4 条', '5 条'], a: 1, hint: '数一数长方形有几条边、几个角。' } },
    { tag: '分针指 12，时针指 7', topicId: 'math_life', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'grass'], title: '认识钟表', text: '分针指着 12，时针指着 7，就是 7 时整。',
      quiz: { q: '分针指着 12，时针指着 7，是几时？', opts: ['7 时整', '7 时半', '12 时整'], a: 0, hint: '分针指着 12 就是整时，再看时针指着几。' } },
    { tag: '1 元 ＝ 几角？', topicId: 'math_life', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '认识人民币', text: '1 元 ＝ 10 角，1 角 ＝ 10 分。',
      quiz: { q: '1 元 ＝ 几角？', opts: ['5 角', '10 角', '100 角'], a: 1, hint: '1 元 ＝ 10 角，1 角 ＝ 10 分。' } },
    { tag: '比 9 多 1 是几？', topicId: 'math20', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '10 的认识', text: '比 9 多 1 是 10，10 个一是 1 个十。',
      quiz: { q: '比 9 多 1 是几？', opts: ['8', '9', '10'], a: 2, hint: '9 再往后数一个数。' } },
  ],
  chinese: [
    { tag: '云对雨，雪对风', topicId: 'couplet', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'grass'], title: '对韵歌', text: '《对韵歌》：云对雨，雪对风，花对树，鸟对虫，山清对水秀，柳绿对桃红。',
      quiz: { q: '云对雨，雪对风，花对（ ），鸟对虫。', opts: ['草', '树', '叶'], a: 1, hint: '《对韵歌》里，花和树是一对。' } },
    { tag: '日 + 月 = 明', topicId: 'compound_char', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'tree'], title: '会意字', text: '太阳和月亮一起发光，就是光明的「明」。',
      quiz: { q: '太阳和月亮合在一起，是什么字？', opts: ['朋', '明', '晴'], a: 1, hint: '「日」和「月」都会发光，合起来表示光亮。' } },
    { tag: '亻 + 木 = 休', topicId: 'compound_char', grade: 1, chapter: 'ch1', sceneFit: ['tree', 'grass'], title: '会意字', text: '「亻」加「木」是「休」，人靠在大树旁休息。',
      quiz: { q: '「亻」加「木」是什么字？', opts: ['体', '休', '林'], a: 1, hint: '一个人靠在大树旁歇一歇。' } },
    { tag: '小 + 大 = 尖', topicId: 'compound_char', grade: 1, chapter: 'ch1', sceneFit: ['tree', 'grass'], title: '会意字', text: '上面小、下面大，就是笔尖的「尖」。',
      quiz: { q: '上面小、下面大，是什么字？', opts: ['尘', '尖', '光'], a: 1, hint: '笔尖、山尖都用到这个字。' } },
    { tag: '一（ ）弯弯的小河', topicId: 'measure_word', grade: 1, chapter: 'ch1', sceneFit: ['river', 'grass'], title: '量词', text: '细长的河水用「条」：一条弯弯的小河。',
      quiz: { q: '一（ ）弯弯的小河，括号里填什么？', opts: ['座', '条', '张'], a: 1, hint: '细长的东西常常用哪个量词？' } },
    { tag: '一（ ）结实的木桥', topicId: 'measure_word', grade: 1, chapter: 'ch1', sceneFit: ['river', 'grass'], title: '量词', text: '稳固、有底座的桥用「座」：一座结实的木桥。',
      quiz: { q: '一（ ）结实的木桥，括号里填什么？', opts: ['座', '条', '颗'], a: 0, hint: '稳固、有底座的东西用哪个量词？' } },
    { tag: 'mā má mǎ mà', topicId: 'tone_3', grade: 1, chapter: 'ch1', sceneFit: ['river', 'sky'], title: '四声调号', text: '一声平，二声扬，三声拐弯先降后升，四声降。「马」读第三声 mǎ。',
      quiz: { q: '「马」读第几声？', opts: ['第一声', '第二声', '第三声'], a: 2, hint: '三声拐弯先降后升，mǎ 就是这个调。' } },
    { tag: '「山」像什么？', topicId: 'oracle_shape', grade: 1, chapter: 'ch1', sceneFit: ['tree', 'grass'], title: '象形字', text: '古人照着山峰的样子画出「山」：中间一峰高，两边两峰低。',
      quiz: { q: '古人照着什么样子画出「山」？', opts: ['流动的溪水', '高低的山峰', '弯弯的月牙'], a: 1, hint: '中间一峰高，两边两峰低。' } },
    { tag: '「水」像什么？', topicId: 'oracle_shape', grade: 1, chapter: 'ch1', sceneFit: ['river', 'grass'], title: '象形字', text: '古人照着溪水流动的样子，画出了「水」。',
      quiz: { q: '古人照着什么样子画出「水」？', opts: ['流动的溪水', '圆圆的太阳', '高低的山峰'], a: 0, hint: '溪水弯弯地流。' } },
    { tag: '「日」像什么？', topicId: 'oracle_shape', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'grass'], title: '象形字', text: '古人照着圆圆的太阳，画出了「日」。',
      quiz: { q: '古人照着什么画出「日」？', opts: ['弯弯的月牙', '圆圆的太阳', '流动的溪水'], a: 1, hint: '又圆又亮，挂在天上。' } },
    { tag: '「月」像什么？', topicId: 'oracle_shape', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'tree'], title: '象形字', text: '古人照着弯弯的月牙，画出了「月」。',
      quiz: { q: '古人照着什么画出「月」？', opts: ['弯弯的月牙', '圆圆的太阳', '高高低低的山峰'], a: 0, hint: '像一条弯弯的小船。' } },
    { tag: '种瓜得瓜，…', topicId: 'couplet', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '谚语', text: '种瓜得瓜，种豆得豆。',
      quiz: { q: '种瓜得瓜，种（ ）得豆。', opts: ['瓜', '豆', '果'], a: 1, hint: '这是一句谚语，种什么就得什么。' } },
    { tag: '白日依山尽，…', topicId: 'couplet', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'tree'], title: '古诗', text: '白日依山尽，黄河入海流。欲穷千里目，更上一层楼。',
      quiz: { q: '补全古诗：白日依山尽，黄河入海流。', opts: ['欲穷千里目，更上一层楼', '种瓜得瓜，种豆得豆', '大对小，多对少'], a: 0, hint: '《登鹳雀楼》后两句讲的是站得高看得远。' } },
    { tag: '大对小，多对少', topicId: 'couplet', grade: 1, chapter: 'ch1', sceneFit: ['tree', 'grass'], title: '反义词', text: '反义词：大—小，多—少，上—下，来—去。',
      quiz: { q: '下面哪一组是反义词？', opts: ['大—小', '大—多', '小—少'], a: 0, hint: '反义词要意思相反，而且属于同一类。' } },
  ],
  english: [
    { tag: 'river · 河', topicId: 'english_nature', grade: 1, chapter: 'ch1', sceneFit: ['river', 'grass'], title: 'river 小河', text: 'river 是小河。The boat is on the river. 小船在河上。',
      quiz: { q: '“小河”用英语怎么说？', opts: ['river', 'tree', 'cloud'], a: 0, hint: 'The boat is on the ...' } },
    { tag: 'tree · 树', topicId: 'english_nature', grade: 1, chapter: 'ch1', sceneFit: ['tree', 'grass'], title: 'tree 树', text: 'tree 是树。Look at the big tree. 看那棵大树。',
      quiz: { q: '“树”用英语怎么说？', opts: ['flower', 'tree', 'bridge'], a: 1, hint: 'Look at the big ...' } },
    { tag: 'cloud · 云', topicId: 'english_nature', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'tree'], title: 'cloud 云', text: 'cloud 是云。The cloud is white. 云是白色的。',
      quiz: { q: '“云”用英语怎么说？', opts: ['sun', 'cloud', 'moon'], a: 1, hint: 'The ... is white.' } },
    { tag: 'flower · 花', topicId: 'english_nature', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: 'flower 花', text: 'flower 是花。This flower is pink. 这朵花是粉色的。',
      quiz: { q: '“花”用英语怎么说？', opts: ['flower', 'fish', 'bird'], a: 0, hint: 'This ... is pink.' } },
    { tag: 'bridge · 桥', topicId: 'english_nature', grade: 1, chapter: 'ch1', sceneFit: ['river', 'grass'], title: 'bridge 桥', text: 'bridge 是桥。Let us cross the bridge. 我们过桥吧。',
      quiz: { q: '“桥”用英语怎么说？', opts: ['book', 'bridge', 'river'], a: 1, hint: 'Let us cross the ...' } },
    { tag: 'sun · 太阳', topicId: 'english_nature', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'grass'], title: 'sun 太阳', text: 'sun 是太阳。The sun is bright. 太阳很明亮。',
      quiz: { q: '“太阳”用英语怎么说？', opts: ['moon', 'sun', 'cloud'], a: 1, hint: 'The ... is bright.' } },
    { tag: 'moon · 月亮', topicId: 'english_nature', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'tree'], title: 'moon 月亮', text: 'moon 是月亮。The moon is round. 月亮圆圆的。',
      quiz: { q: '“月亮”用英语怎么说？', opts: ['moon', 'sun', 'cloud'], a: 0, hint: 'The ... is round.' } },
    { tag: 'bird · 小鸟', topicId: 'english_nature', grade: 1, chapter: 'ch1', sceneFit: ['tree', 'sky'], title: 'bird 小鸟', text: 'bird 是小鸟。The bird can sing. 小鸟会唱歌。',
      quiz: { q: '“小鸟”用英语怎么说？', opts: ['fish', 'bird', 'book'], a: 1, hint: 'The ... can sing.' } },
    { tag: 'fish · 小鱼', topicId: 'english_nature', grade: 1, chapter: 'ch1', sceneFit: ['river', 'grass'], title: 'fish 小鱼', text: 'fish 是小鱼。The fish swims in the river. 小鱼在河里游。',
      quiz: { q: '“小鱼”用英语怎么说？', opts: ['fish', 'flower', 'tree'], a: 0, hint: 'The ... swims in the river.' } },
    { tag: 'red · 红色', topicId: 'english_daily', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: 'red 红色', text: 'red 是红色。The apple is red. 苹果是红色的。',
      quiz: { q: '“红色”用英语怎么说？', opts: ['red', 'blue', 'green'], a: 0, hint: 'The apple is ...' } },
    { tag: 'Good morning!', topicId: 'english_daily', grade: 1, chapter: 'ch1', sceneFit: ['sky', 'grass'], title: '早上好', text: 'Good morning! 早上好！早上见到老师说一句吧。',
      quiz: { q: '早上见到老师，应该说什么？', opts: ['Good morning!', 'Thank you!', 'Good night!'], a: 0, hint: '早上好！' } },
    { tag: 'Thank you!', topicId: 'english_daily', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '谢谢你', text: 'Thank you! 谢谢你！别人帮助了你，就这样说。',
      quiz: { q: '别人帮助了你，应该说什么？', opts: ['Sorry.', 'Thank you!', 'Good morning!'], a: 1, hint: '别人帮了你，要说谢谢。' } },
    { tag: 'one · two · three', topicId: 'english_daily', grade: 1, chapter: 'ch1', sceneFit: ['grass', 'tree'], title: '数字 1-3', text: 'one 一，two 二，three 三。One, two, three, go!',
      quiz: { q: '“three”是数字几？', opts: ['一', '二', '三'], a: 2, hint: '按顺序数：one, two, three。' } },
    { tag: 'book · 书', topicId: 'english_daily', grade: 1, chapter: 'ch1', sceneFit: ['tree', 'grass'], title: 'book 书', text: 'book 是书。This is my book. 这是我的书。',
      quiz: { q: '“书”用英语怎么说？', opts: ['book', 'bird', 'bridge'], a: 0, hint: 'This is my ...' } },
  ],
};

// ---------- 七领域扩容：新增自然科学 / 生活安全 / 艺术审美 / 情绪品格，并为语数英加厚 ----------
// （学科主题与非星印拓展主题见 chapters/ch1.js 的 KNOWLEDGE_TOPICS；每条含 tag/topicId/sceneFit/title/text/quiz）
const KNOWLEDGE_EXT = {
  math: [
    { tag: '6 + 7 = ?', topicId: 'math20', sceneFit: ['grass', 'tree'], title: '凑十法', text: '6 加 7：把 7 分成 4 和 3，6 + 4 = 10，10 + 3 = 13。',
      quiz: { q: '6 + 7 = ?', opts: ['12', '13', '14'], a: 1, hint: '把 7 分成 4 和 3，先凑成 10。' } },
    { tag: '11 － 5 = ?', topicId: 'math20', sceneFit: ['grass', 'tree'], title: '破十法', text: '11 减 5：先算 10 － 5 = 5，再算 5 + 1 = 6。',
      quiz: { q: '11 － 5 = ?', opts: ['5', '6', '7'], a: 1, hint: '先算 10 － 5，再加剩下的 1。' } },
    { tag: '9 + 9 = ?', topicId: 'math20', sceneFit: ['grass', 'sky'], title: '凑十法', text: '9 加 9：把第二个 9 分成 1 和 8，9 + 1 = 10，10 + 8 = 18。',
      quiz: { q: '9 + 9 = ?', opts: ['17', '18', '19'], a: 1, hint: '9 再添 1 就是 10。' } },
    { tag: '20 － 8 = ?', topicId: 'math20', sceneFit: ['grass', 'tree'], title: '破十法', text: '20 减 8：把 20 分成 10 和 10，10 － 8 = 2，10 + 2 = 12。',
      quiz: { q: '20 － 8 = ?', opts: ['11', '12', '13'], a: 1, hint: '先算 10 － 8 = 2。' } },
    { tag: '8 + 7 = ?', topicId: 'math20', sceneFit: ['grass', 'tree'], title: '凑十法', text: '8 加 7：把 7 分成 2 和 5，8 + 2 = 10，10 + 5 = 15。',
      quiz: { q: '8 + 7 = ?', opts: ['14', '15', '16'], a: 1, hint: '8 差 2 就凑成 10。' } },
    { tag: '时针指 3，分针指 12', topicId: 'math_life', sceneFit: ['sky', 'grass'], title: '认识钟表', text: '分针指着 12，时针指着 3，就是 3 时整。',
      quiz: { q: '分针指着 12，时针指着 3，是几时？', opts: ['3 时整', '12 时整', '3 时半'], a: 0, hint: '分针指着 12 就是整时，再看时针指着几。' } },
    { tag: '2 元 ＝ 几角？', topicId: 'math_life', sceneFit: ['grass', 'tree'], title: '认识人民币', text: '1 元 ＝ 10 角，2 元就是 20 角。',
      quiz: { q: '2 元 ＝ 几角？', opts: ['2 角', '20 角', '10 角'], a: 1, hint: '1 元是 10 角，2 元就是两个 10 角。' } },
    { tag: '正方形有几条边？', topicId: 'math_life', sceneFit: ['tree', 'grass'], title: '认识图形', text: '正方形有 4 条一样长的边和 4 个角。',
      quiz: { q: '正方形有几条边？', opts: ['3 条', '4 条', '5 条'], a: 1, hint: '数一数正方形一圈有几条边。' } },
  ],
  chinese: [
    { tag: 'm + ǎ = ?', topicId: 'tone_3', sceneFit: ['tree', 'grass'], title: '拼一拼', text: '声母 m 和韵母 ǎ 拼在一起读 mǎ，第三声，像小马在跑。',
      quiz: { q: '声母 m 和韵母 ǎ 拼在一起读什么？', opts: ['mā', 'má', 'mǎ'], a: 2, hint: 'ǎ 是第三声，声调要拐个弯。' } },
    { tag: '黑对白，高对什么？', topicId: 'couplet', sceneFit: ['sky', 'grass'], title: '反义词', text: '黑对白，高对低，大对小，远对近——意思相反的词是反义词。',
      quiz: { q: '黑对白，高对（ ）', opts: ['低', '大', '远'], a: 0, hint: '“高”的反面是哪个字？' } },
    { tag: '一（ ）小花', topicId: 'measure_word', sceneFit: ['grass', 'tree'], title: '量词', text: '一朵小花、一朵白云，小小的花和云用「朵」。',
      quiz: { q: '一（ ）小花，填什么？', opts: ['朵', '座', '条'], a: 0, hint: '花朵小小的、圆圆的一团。' } },
    { tag: '一（ ）小鱼', topicId: 'measure_word', sceneFit: ['river', 'grass'], title: '量词', text: '一条小鱼、一条小河，长长细细的用「条」。',
      quiz: { q: '一（ ）小鱼，填什么？', opts: ['朵', '座', '条'], a: 2, hint: '长长的小鱼在小河里游。' } },
    { tag: '古人画“羊”像什么？', topicId: 'oracle_shape', sceneFit: ['grass', 'sky'], title: '象形字', text: '古人照着羊的头和弯弯的角，画出了像羊脸一样的「羊」字。',
      quiz: { q: '古人照着羊头和弯角画出来的字是？', opts: ['羊', '牛', '马'], a: 0, hint: '弯弯的角 + 方方的脸。' } },
    { tag: '田 + 力 = ?', topicId: 'compound_char', sceneFit: ['tree', 'grass'], title: '会意字', text: '在田里使劲出力干活的人，就是「男」字。',
      quiz: { q: '「田」和「力」合起来是什么字？', opts: ['男', '里', '界'], a: 0, hint: '在田里出力气。' } },
    { tag: '小 + 土 = ?', topicId: 'compound_char', sceneFit: ['grass', 'tree'], title: '会意字', text: '小小的土粒聚在一起就是灰尘的「尘」。',
      quiz: { q: '「小」和「土」合起来是什么字？', opts: ['尘', '尖', '坐'], a: 0, hint: '小小的土，就是灰……' } },
    { tag: '曲项向天（ ）', topicId: 'couplet', sceneFit: ['river', 'sky'], title: '古诗《咏鹅》', text: '鹅，鹅，鹅，曲项向天歌。白毛浮绿水，红掌拨清波。',
      quiz: { q: '《咏鹅》：“鹅，鹅，鹅，曲项向天（ ）”', opts: ['歌', '叫', '游'], a: 0, hint: '大白鹅伸着脖子对着天唱歌。' } },
    { tag: '疑是地上（ ）', topicId: 'couplet', sceneFit: ['sky', 'grass'], title: '古诗《静夜思》', text: '床前明月光，疑是地上霜。举头望明月，低头思故乡。',
      quiz: { q: '《静夜思》：“床前明月光，疑是地上（ ）”', opts: ['霜', '雪', '光'], a: 0, hint: '白白的月光像地上铺了一层凉凉的……' } },
  ],
  english: [
    { tag: 'cat · 小猫', topicId: 'english_nature', sceneFit: ['grass', 'tree'], title: 'cat 小猫', text: 'cat 是小猫。The cat is cute. 小猫真可爱。',
      quiz: { q: '“小猫”用英语怎么说？', opts: ['cat', 'dog', 'pig'], a: 0, hint: 'C-A-T, cat.' } },
    { tag: 'dog · 小狗', topicId: 'english_nature', sceneFit: ['grass', 'tree'], title: 'dog 小狗', text: 'dog 是小狗。The dog runs fast. 小狗跑得快。',
      quiz: { q: '“小狗”用英语怎么说？', opts: ['duck', 'dog', 'bird'], a: 1, hint: 'D-O-G, dog.' } },
    { tag: 'sun · 太阳', topicId: 'english_nature', sceneFit: ['sky', 'grass'], title: 'sun 太阳', text: 'sun 是太阳。The sun is bright. 太阳亮亮的。',
      quiz: { q: '“太阳”用英语怎么说？', opts: ['sun', 'moon', 'star'], a: 0, hint: 'S-U-N, sun.' } },
    { tag: 'star · 星星', topicId: 'english_nature', sceneFit: ['sky', 'tree'], title: 'star 星星', text: 'star 是星星。I see a star. 我看见一颗星星。',
      quiz: { q: '“星星”用英语怎么说？', opts: ['moon', 'star', 'sky'], a: 1, hint: 'S-T-A-R, star.' } },
    { tag: 'blue · 蓝色', topicId: 'english_daily', sceneFit: ['sky', 'grass'], title: 'blue 蓝色', text: 'blue 是蓝色。The sky is blue. 天空是蓝色的。',
      quiz: { q: '“蓝色”用英语怎么说？', opts: ['red', 'green', 'blue'], a: 2, hint: 'B-L-U-E, blue.' } },
    { tag: 'apple · 苹果', topicId: 'english_daily', sceneFit: ['tree', 'grass'], title: 'apple 苹果', text: 'apple 是苹果。I like apples. 我喜欢苹果。',
      quiz: { q: '“苹果”用英语怎么说？', opts: ['apple', 'banana', 'orange'], a: 0, hint: 'A-P-P-L-E, apple.' } },
    { tag: 'four · five · six', topicId: 'english_daily', sceneFit: ['grass', 'tree'], title: '数字 4-6', text: 'four 四，five 五，six 六。Four, five, six!',
      quiz: { q: '“five”是数字几？', opts: ['四', '五', '六'], a: 1, hint: 'four 四，five 五，six 六。' } },
    { tag: 'Hello!', topicId: 'english_daily', sceneFit: ['grass', 'tree'], title: '你好', text: 'Hello! 你好！见到朋友可以挥挥手说 Hello!',
      quiz: { q: '见到朋友，可以说什么？', opts: ['Goodbye!', 'Hello!', 'Good night!'], a: 1, hint: 'Hello! 你好！' } },
    { tag: 'Goodbye!', topicId: 'english_daily', sceneFit: ['grass', 'sky'], title: '再见', text: 'Goodbye! 再见！放学和朋友分开时说 Goodbye!',
      quiz: { q: '和朋友分开时，应该说什么？', opts: ['Goodbye!', 'Hello!', 'Good morning!'], a: 0, hint: '再见！' } },
  ],
  science: [
    { tag: '小鱼用什么呼吸？', topicId: 'science_nature', sceneFit: ['river', 'grass'], title: '鱼儿的鳃', text: '小鱼在水里用鳃呼吸，鳃能把水里的空气吸出来。',
      quiz: { q: '小鱼在水里用什么呼吸？', opts: ['鳃', '鼻子', '翅膀'], a: 0, hint: '鱼头两边一开一合的小盖子下面是什么？' } },
    { tag: '青蛙小时候叫什么？', topicId: 'science_nature', sceneFit: ['river', 'grass'], title: '小蝌蚪找妈妈', text: '青蛙小时候叫蝌蚪，黑黑的小尾巴，长大才长出四条腿。',
      quiz: { q: '青蛙小时候叫什么？', opts: ['蝌蚪', '小鱼', '小鸭'], a: 0, hint: '黑黑的、有尾巴，在水里游。' } },
    { tag: '向日葵朝着什么转？', topicId: 'science_nature', sceneFit: ['grass', 'sky'], title: '向日葵', text: '向日葵的花盘会朝着太阳转，所以叫“向日葵”。',
      quiz: { q: '向日葵的花盘朝着什么转？', opts: ['太阳', '月亮', '星星'], a: 0, hint: '“向日”就是朝着太阳。' } },
    { tag: '水遇冷会变成什么？', topicId: 'science_nature', sceneFit: ['river', 'grass'], title: '水结冰', text: '水遇冷会变成冰，冰遇热又会化成水。',
      quiz: { q: '水很冷很冷的时候会变成什么？', opts: ['冰', '水汽', '沙子'], a: 0, hint: '冬天河水表面结的那层亮亮的……' } },
    { tag: '彩虹有几种颜色？', topicId: 'science_nature', sceneFit: ['sky', 'river'], title: '彩虹', text: '雨后太阳出来，天空有时会挂起七色彩虹：红橙黄绿青蓝紫。',
      quiz: { q: '彩虹一般有几种颜色？', opts: ['5 种', '7 种', '9 种'], a: 1, hint: '红橙黄绿青蓝紫，数一数。' } },
    { tag: '大树用什么喝水？', topicId: 'science_nature', sceneFit: ['tree', 'grass'], title: '树根', text: '大树用扎在土里的根吸收水分和养料，再送到树干和树叶。',
      quiz: { q: '大树主要用什么吸收水分？', opts: ['根', '叶', '花'], a: 0, hint: '藏在泥土下面的那部分。' } },
    { tag: '白天为什么亮？', topicId: 'science_nature', sceneFit: ['sky', 'grass'], title: '太阳光', text: '白天太阳把光照到地球上，所以天空亮堂堂的。',
      quiz: { q: '白天天空为什么亮亮的？', opts: ['太阳发出的光照亮了大地', '月亮在发光', '星星在发光'], a: 0, hint: '白天挂在天上的大光球是谁？' } },
    { tag: '月亮自己会发光吗？', topicId: 'science_nature', sceneFit: ['sky', 'tree'], title: '月亮的光', text: '月亮不会自己发光，它把太阳的光反射到地球上，所以看起来亮亮的。',
      quiz: { q: '月亮自己会发光吗？', opts: ['会，它有自己的光', '不会，它反射太阳的光', '只会发蓝光'], a: 1, hint: '月亮像一面大镜子。' } },
    { tag: '蝴蝶长大前是什么？', topicId: 'science_nature', sceneFit: ['grass', 'tree'], title: '毛毛虫变蝴蝶', text: '蝴蝶小时候是毛毛虫，结茧以后才变成漂亮的蝴蝶。',
      quiz: { q: '蝴蝶长大以前是什么样子？', opts: ['毛毛虫', '小蝌蚪', '小虾'], a: 0, hint: '在叶子上慢慢爬的小虫子。' } },
    { tag: '一年有几个季节？', topicId: 'science_nature', sceneFit: ['tree', 'grass'], title: '四季', text: '一年有春、夏、秋、冬四个季节，天气和景物各不相同。',
      quiz: { q: '一年有几个季节？', opts: ['2 个', '3 个', '4 个'], a: 2, hint: '春、夏、秋、冬。' } },
    { tag: '雪花是什么形状？', topicId: 'science_nature', sceneFit: ['sky', 'grass'], title: '雪花', text: '雪花大多是六角形的，每一片都像一朵小小的冰花。',
      quiz: { q: '雪花大多是什么形状？', opts: ['三角形', '六角形', '正方形'], a: 1, hint: '数一数雪花的小花瓣，有六个角。' } },
    { tag: '小鸟的羽毛有什么用？', topicId: 'science_nature', sceneFit: ['sky', 'tree'], title: '羽毛', text: '羽毛又轻又暖，能帮小鸟保暖，还能帮它在天上飞。',
      quiz: { q: '小鸟的羽毛有什么作用？', opts: ['保暖和飞行', '用来喝水', '用来挖土'], a: 0, hint: '又轻又暖，扇一扇还能飞。' } },
    { tag: '蚂蚁住在哪里？', topicId: 'science_nature', sceneFit: ['grass', 'tree'], title: '蚂蚁的家', text: '蚂蚁住在地下的蚂蚁窝里，一个窝里住着很多蚂蚁。',
      quiz: { q: '蚂蚁一般住在哪里？', opts: ['树上的鸟窝', '地下的蚂蚁窝', '水里的贝壳'], a: 1, hint: '在泥土下面挖出来的小洞。' } },
    { tag: '种子发芽需要什么？', topicId: 'science_nature', sceneFit: ['grass', 'tree'], title: '种子发芽', text: '种子发芽需要水、空气和合适的温度，有的还需要阳光。',
      quiz: { q: '种子发芽最需要下面哪一组？', opts: ['水、空气和阳光', '石头和沙子', '玩具和糖果'], a: 0, hint: '小苗要喝水，也要晒太阳。' } },
    { tag: '风是什么？', topicId: 'science_nature', sceneFit: ['sky', 'grass'], title: '风', text: '风就是流动的空气，空气跑起来就变成了风。',
      quiz: { q: '风是什么？', opts: ['流动的空气', '大树的呼吸', '云的跑步'], a: 0, hint: '看不见、摸不着，但树叶会被它吹动。' } },
    { tag: '星星为什么会眨眼？', topicId: 'science_nature', sceneFit: ['sky', 'tree'], title: '星星眨眼', text: '星光穿过地球上空流动的空气时会晃动，所以我们看星星好像在一闪一闪眨眼睛。',
      quiz: { q: '星星看起来为什么会眨眼？', opts: ['星星自己在跑', '空气流动让星光晃动', '星星真的在眨眼睛'], a: 1, hint: '隔着晃动的水面看东西，会怎样？' } },
  ],
  safety: [
    { tag: '过马路看什么灯？', topicId: 'safety_life', sceneFit: ['grass', 'tree'], title: '红绿灯', text: '红灯停，绿灯行，黄灯亮了等一等。过马路要走斑马线。',
      quiz: { q: '过马路时，什么时候才能走？', opts: ['红灯亮了就走', '绿灯亮了才走', '黄灯亮了快跑'], a: 1, hint: '红灯停，绿灯行。' } },
    { tag: '陌生人给的糖能吃吗？', topicId: 'safety_life', sceneFit: ['grass', 'tree'], title: '不吃陌生人的东西', text: '陌生人给的糖果、饮料不能随便吃，要先告诉爸爸妈妈或老师。',
      quiz: { q: '陌生人给你糖果，应该怎么做？', opts: ['马上吃掉', '不要拿，先告诉大人', '跟他走'], a: 1, hint: '不认识的人给的东西不能要。' } },
    { tag: '着火打什么电话？', topicId: 'safety_life', sceneFit: ['grass', 'tree'], title: '火警电话 119', text: '发现着火要赶快离开，并请大人拨打火警电话 119。',
      quiz: { q: '发生火灾时，火警电话是多少？', opts: ['110', '119', '120'], a: 1, hint: '“一一九”救火。' } },
    { tag: '生病急救电话？', topicId: 'safety_life', sceneFit: ['grass', 'tree'], title: '急救电话 120', text: '有人突然生病或受伤很严重，请大人拨打急救电话 120。',
      quiz: { q: '有人受伤生病很严重，急救电话是多少？', opts: ['119', '120', '122'], a: 1, hint: '“一二零”救护车。' } },
    { tag: '找警察打什么电话？', topicId: 'safety_life', sceneFit: ['grass', 'tree'], title: '报警电话 110', text: '遇到危险或和家人走散了，可以找警察叔叔，拨打 110。',
      quiz: { q: '遇到危险要找警察，报警电话是多少？', opts: ['110', '119', '12315'], a: 0, hint: '“一一零”找警察。' } },
    { tag: '烫到手怎么办？', topicId: 'safety_life', sceneFit: ['grass', 'tree'], title: '烫伤处理', text: '被热水烫到，先用凉凉的流动水冲一冲，再告诉大人，不要用手去揉。',
      quiz: { q: '被热水烫到，第一步应该怎么做？', opts: ['用凉水冲一冲', '用手使劲揉', '涂上辣椒'], a: 0, hint: '先降温。' } },
    { tag: '吃饭前要做什么？', topicId: 'safety_life', sceneFit: ['grass', 'tree'], title: '饭前洗手', text: '吃饭前要用洗手液和流动水认真洗手，把细菌洗掉，肚子才不会疼。',
      quiz: { q: '吃饭前应该先做什么？', opts: ['洗手', '看电视', '吃糖'], a: 0, hint: '把小手洗干净。' } },
    { tag: '阳台边缘能爬吗？', topicId: 'safety_life', sceneFit: ['sky', 'grass'], title: '高处危险', text: '阳台栏杆、窗台和高高低低的边缘都不能爬，一不小心会掉下去。',
      quiz: { q: '可以爬到阳台栏杆上看风景吗？', opts: ['可以，视野好', '不可以，很危险', '扶着栏杆站上去就行'], a: 1, hint: '高处会摔下去。' } },
    { tag: '打雷能在树下躲吗？', topicId: 'safety_life', sceneFit: ['tree', 'sky'], title: '雷雨天', text: '打雷下雨时不要躲在大树底下，也不要站在空旷的高处，要尽快回到屋里。',
      quiz: { q: '打雷下雨时，可以躲在大树底下吗？', opts: ['可以，树叶挡雨', '不可以，容易遭雷击', '站在树顶就行'], a: 1, hint: '大树又高又尖，容易被雷打到。' } },
    { tag: '有人敲门怎么办？', topicId: 'safety_life', sceneFit: ['tree', 'grass'], title: '独自在家', text: '一个人在家时，有陌生人敲门不要开门，可以先问是谁，再打电话给爸爸妈妈。',
      quiz: { q: '一个人在家，陌生人敲门时应该？', opts: ['马上开门', '绝不开门，先联系大人', '告诉他家里只有你'], a: 1, hint: '安全第一，先别开。' } },
    { tag: '小珠子能放嘴里吗？', topicId: 'safety_life', sceneFit: ['tree', 'grass'], title: '小心误吞', text: '小珠子、小纽扣、硬币不能放进嘴里、耳朵和鼻子里，卡住了会很危险。',
      quiz: { q: '小珠子、小纽扣可以放进嘴里吗？', opts: ['不可以，会卡住', '可以尝尝味道', '含一会儿没关系'], a: 0, hint: '吞下去或卡住都很危险。' } },
    { tag: '游泳要去哪里？', topicId: 'safety_life', sceneFit: ['river', 'grass'], title: '安全游泳', text: '不能自己到河边、水塘里玩水，游泳要有大人陪着去正规的泳池。',
      quiz: { q: '想玩水游泳，应该去哪里？', opts: ['自己跳进小河里', '有大人陪着的正规泳池', '和伙伴躲到深水塘'], a: 1, hint: '要有大人陪，去安全的地方。' } },
  ],
  art: [
    { tag: '红色 + 黄色 = ?', topicId: 'art_beauty', sceneFit: ['grass', 'tree'], title: '调色', text: '红色和黄色调在一起，会变成暖暖的橙色。',
      quiz: { q: '红色加黄色，调出来是什么颜色？', opts: ['绿色', '橙色', '紫色'], a: 1, hint: '像橘子一样的颜色。' } },
    { tag: '蓝色 + 黄色 = ?', topicId: 'art_beauty', sceneFit: ['grass', 'tree'], title: '调色', text: '蓝色和黄色调在一起，会变成嫩嫩的绿色。',
      quiz: { q: '蓝色加黄色，调出来是什么颜色？', opts: ['绿色', '橙色', '棕色'], a: 0, hint: '像小草一样的颜色。' } },
    { tag: '红色 + 蓝色 = ?', topicId: 'art_beauty', sceneFit: ['grass', 'sky'], title: '调色', text: '红色和蓝色调在一起，会变成葡萄一样的紫色。',
      quiz: { q: '红色加蓝色，调出来是什么颜色？', opts: ['绿色', '紫色', '黄色'], a: 1, hint: '像葡萄一样的颜色。' } },
    { tag: '三原色是哪三个？', topicId: 'art_beauty', sceneFit: ['grass', 'tree'], title: '三原色', text: '红、黄、蓝是三原色，它们可以调出很多很多别的颜色。',
      quiz: { q: '画画的三原色是哪三个？', opts: ['红、黄、蓝', '红、绿、紫', '黑、白、灰'], a: 0, hint: '最基础的三种颜色。' } },
    { tag: '五线谱有几条线？', topicId: 'art_beauty', sceneFit: ['sky', 'tree'], title: '五线谱', text: '五线谱上有五条线、四个间，音符在里面跳舞。',
      quiz: { q: '五线谱一共有几条线？', opts: ['三条', '五条', '七条'], a: 1, hint: '名字里就藏着答案。' } },
    { tag: 'do re mi 下一个？', topicId: 'art_beauty', sceneFit: ['sky', 'grass'], title: '唱名', text: 'do re mi fa sol la ti，是七个好听的唱名。',
      quiz: { q: 'do、re、mi 的下一个唱名是？', opts: ['fa', 'la', 'si'], a: 0, hint: '按顺序接着唱。' } },
    { tag: '太阳是什么形状？', topicId: 'art_beauty', sceneFit: ['sky', 'grass'], title: '形状', text: '圆圆的太阳是圆形，三角帆船有三角形，窗户常常是方形。',
      quiz: { q: '圆圆的太阳像什么形状？', opts: ['圆形', '三角形', '正方形'], a: 0, hint: '没有角、圆溜溜的。' } },
    { tag: '三角形有几条边？', topicId: 'art_beauty', sceneFit: ['grass', 'tree'], title: '三角形', text: '三角形有三条边和三个角，像小帆船上的帆。',
      quiz: { q: '三角形有几条边？', opts: ['两条', '三条', '四条'], a: 1, hint: '“三角”——数一数角。' } },
    { tag: '二拍子的强弱规律？', topicId: 'art_beauty', sceneFit: ['sky', 'grass'], title: '节拍', text: '二拍子的歌是“强、弱、强、弱”，像走路一样一步重一步轻。',
      quiz: { q: '2 拍子的歌曲，强弱规律是怎样的？', opts: ['强、弱', '弱、强', '强、强'], a: 0, hint: '第一拍重一点。' } },
    { tag: '天空通常涂什么色？', topicId: 'art_beauty', sceneFit: ['sky', 'grass'], title: '颜色联想', text: '晴朗的天空是蓝色的，草地是绿色的，太阳是红彤彤暖洋洋的。',
      quiz: { q: '晴朗的天空，画画时通常涂什么颜色？', opts: ['蓝色', '黑色', '红色'], a: 0, hint: '抬头看看天。' } },
    { tag: '“床前明月光”像幅什么画？', topicId: 'art_beauty', sceneFit: ['sky', 'tree'], title: '诗中有画', text: '月光洒在床前，像铺了一层白霜——这是一幅安静的月夜思乡图。',
      quiz: { q: '“床前明月光”让你想到一幅怎样的画？', opts: ['月夜思乡图', '热闹的集市', '海底世界'], a: 0, hint: '月光、夜晚、想家。' } },
    { tag: '纸对折一次变几层？', topicId: 'art_beauty', sceneFit: ['tree', 'grass'], title: '对称剪纸', text: '把纸对折一次再剪，打开就会得到左右对称的漂亮图案。',
      quiz: { q: '把一张纸对折一次，叠成了几层？', opts: ['1 层', '2 层', '3 层'], a: 1, hint: '对折就是叠成两层。' } },
  ],
  heart: [
    { tag: '撞到同学怎么办？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '学会道歉', text: '不小心撞到别人，要马上说“对不起”，再问问对方有没有受伤。',
      quiz: { q: '不小心撞到同学，应该怎么做？', opts: ['说对不起，问问他有没有事', '假装没看见', '笑他走路不小心'], a: 0, hint: '做错事要勇敢道歉。' } },
    { tag: '玩具都想玩怎么办？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '分享与轮流', text: '只有一个玩具时，可以轮流玩或者一起玩，两个人都开心。',
      quiz: { q: '只有一个玩具，两个人都想玩，怎么办？', opts: ['抢过来先玩', '轮流玩或一起玩', '谁也别玩'], a: 1, hint: '想一想怎样两个人都开心。' } },
    { tag: '没考好怎么办？', topicId: 'heart_growth', sceneFit: ['tree', 'grass'], title: '不怕失败', text: '一次没做好没关系，找找哪里不会，下一次再努力就会进步。',
      quiz: { q: '一道题没做对，应该怎么想？', opts: ['我真笨，再也不学了', '找找原因，下次再试一次', '把题藏起来'], a: 1, hint: '失败是学习的好朋友。' } },
    { tag: '难过的时候怎么办？', topicId: 'heart_growth', sceneFit: ['tree', 'grass'], title: '说出心情', text: '心里难过、生气或害怕时，可以告诉爸爸妈妈、老师或好朋友，说出来会舒服很多。',
      quiz: { q: '心里很难过的时候，可以怎么做？', opts: ['告诉信任的大人', '一直憋在心里', '摔东西出气'], a: 0, hint: '找信任的人说说心里话。' } },
    { tag: '同学摔倒了怎么帮？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '乐于助人', text: '看到同学摔倒，先扶他起来、问问他疼不疼，需要时再叫老师。',
      quiz: { q: '看到同学摔倒了，你会怎么做？', opts: ['扶他起来并问问要不要帮忙', '在旁边笑', '跑开不管'], a: 0, hint: '换作是你，希望别人怎么对你？' } },
    { tag: '被指出错误怎么办？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '虚心接受', text: '别人指出我们的错误时，认真听一听，能改就改，会变得更棒。',
      quiz: { q: '老师指出你的一点小错误，应该怎么做？', opts: ['认真听并改正', '马上生气', '假装没听到'], a: 0, hint: '知错能改就是好孩子。' } },
    { tag: '想玩别人的玩具？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '先问一问', text: '想玩别人的东西，要先问“我可以玩一下吗？”，得到同意再拿。',
      quiz: { q: '想玩同学正在玩的玩具，应该先做什么？', opts: ['直接抢过来', '先问问他可不可以', '藏起来自己玩'], a: 1, hint: '先问一问，再一起玩。' } },
    { tag: '做不到的事怎么办？', topicId: 'heart_growth', sceneFit: ['tree', 'grass'], title: '学会求助', text: '遇到自己做不到的事，可以请大人或朋友帮忙，也可以慢慢学。',
      quiz: { q: '遇到自己做不到的事，可以怎么办？', opts: ['马上放弃', '请大人或朋友帮忙', '生气发脾气'], a: 1, hint: '求助也是一种本领。' } },
    { tag: '生气时怎么做？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '冷静小妙招', text: '生气的时候先深呼吸，慢慢数到十，等心情平静下来再说话。',
      quiz: { q: '很生气的时候，下面哪个办法最好？', opts: ['深呼吸，数到十', '打人', '大喊大叫'], a: 0, hint: '先让自己冷静下来。' } },
    { tag: '答应的事怎么做？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '守信用', text: '答应别人的事情要记在心上，尽量做到，这就是守信用。',
      quiz: { q: '答应了朋友一件事，应该怎么做？', opts: ['尽量做到', '忘了就算了', '随便改主意'], a: 0, hint: '说话要算数。' } },
    { tag: '别人帮了你要说什么？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '说谢谢', text: '别人帮了你，要看着对方说“谢谢”，让对方知道你很感激。',
      quiz: { q: '别人帮助了你，应该说什么？', opts: ['谢谢你', '对不起', '你好'], a: 0, hint: '表达感谢的话。' } },
    { tag: '有人插队怎么办？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '温和提醒', text: '排队时有人插队，可以温和地提醒他“请到后面排队”，不用推打骂人。',
      quiz: { q: '排队时有人插队，怎么做更好？', opts: ['大声骂他', '温和提醒他到后面排队', '用力推他'], a: 1, hint: '好好说，不动手。' } },
    { tag: '朋友不会怎么办？', topicId: 'heart_growth', sceneFit: ['grass', 'tree'], title: '帮助朋友', text: '自己会的事情，朋友还不会，可以耐心地教教他。',
      quiz: { q: '朋友不会做你会的事，你可以？', opts: ['耐心地教教他', '笑他笨', '不让他看'], a: 0, hint: '互相帮助，一起进步。' } },
    { tag: '每天坚持读书？', topicId: 'heart_growth', sceneFit: ['tree', 'grass'], title: '坚持的力量', text: '每天读一点书、练一点本领，坚持下去，就会越来越厉害。',
      quiz: { q: '想变厉害，下面哪种做法最好？', opts: ['坚持每天学一点点', '只学一天就够了', '什么都不用学'], a: 0, hint: '积少成多，水滴石穿。' } },
  ],
};
for (const [subj, items] of Object.entries(KNOWLEDGE_EXT)) {
  KNOWLEDGE_BANK[subj] = (KNOWLEDGE_BANK[subj] || []).concat(items);
}
// v7 起：按学段分包合并——一年级补充（ch1，grade 1）、二年级题库（ch2，grade 2）、三年级题库（ch3，grade 3，v9 内容就绪）。
// 包里的条目不带 grade/chapter，由这里统一补齐，保证「一条知识只属于一个年级 / 章节」。
for (const [pack, grade, chapter] of [[KNOWLEDGE_G1_EXT, 1, CH1.id], [KNOWLEDGE_G2, 2, 'ch2'], [KNOWLEDGE_G3, 3, 'ch3']]) {
  for (const [subj, items] of Object.entries(pack)) {
    KNOWLEDGE_BANK[subj] = (KNOWLEDGE_BANK[subj] || []).concat(items.map(k => ({ grade, chapter, ...k })));
  }
}

for (const subject of Object.keys(KNOWLEDGE_BANK)) {
  KNOWLEDGE_BANK[subject].forEach((k, i) => {
    k.subject = subject; k.id = `${subject}_${i}`;
    if (k.grade == null) k.grade = 1;
    if (!k.chapter) k.chapter = CH1.id;
  });
}
export const ALL_KNOWLEDGE = Object.values(KNOWLEDGE_BANK).flat();

// 按章节过滤后的题池：散落星尘只从当前章节的题库抽取（第一章 193 条 / 第二章 80 条 / 第三章 80 条）
export function knowledgePool(chapterId = CH1.id) {
  return ALL_KNOWLEDGE.filter(k => k.chapter === chapterId);
}

function shuffle(a) {
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

// 悬浮小书本：两片封面（学科色）+ 白色书页 + 书脊，用 box() 自带描边
function buildBook(hex, scale = 1) {
  const g = new THREE.Group();
  for (const s of [-1, 1]) {
    const half = new THREE.Group();
    half.rotation.z = s * 0.28;
    box(half, hex, [0.21, 0.036, 0.29], [s * 0.108, 0, 0]);
    box(half, 0xFFFBF0, [0.176, 0.03, 0.25], [s * 0.108, 0.038, 0]);
    g.add(half);
  }
  box(g, 0xE9C56E, [0.032, 0.062, 0.27], [0, 0.024, 0]);
  g.scale.setScalar(scale);
  return g;
}

export class KnowledgeField {
  constructor(scene, opts = {}) {
    this.scene = scene;
    this.groundY = opts.groundY || (() => 0);
    this.streamX = opts.streamX || (() => 0);
    this.riverBlock = opts.riverBlock != null ? opts.riverBlock : 1.85;
    this.bridge = opts.bridge || { z: 0.5, halfLen: 2.6 };
    this.trees = Array.isArray(opts.trees) ? opts.trees.slice() : [];
    // 答对奖励回调 (knowledge, item)；答对后进入冷却，respawnMs 后按 respawnChance 概率换一条新知识重新出现
    this.onReward = typeof opts.onReward === 'function' ? opts.onReward : null;
    // 槽位计划 / 云朵位置 / 刷新节奏来自章节配置包（默认第一章）；题库按章节过滤
    this.chapter = opts.chapter || CH1;
    // 岛屿几何跟随章节配置（第一章 / 第二章各自一套浮空岛）
    this.islands = opts.islands || (this.chapter.world && this.chapter.world.islands) || ISLANDS;
    const kcfg = this.chapter.knowledge || {};
    const rm = opts.respawnMs != null ? +opts.respawnMs : +kcfg.respawnMs;
    this.respawnMs = Number.isFinite(rm) && rm > 0 ? rm : 600000;
    const rc = opts.respawnChance != null ? +opts.respawnChance : (kcfg.respawnChance != null ? +kcfg.respawnChance : 0.5);
    this.respawnChance = Math.max(0, Math.min(1, Number.isFinite(rc) ? rc : 0.5));
    this.zonePlan = (kcfg.plan) || [];
    this.skyRel = (kcfg.skyRel) || {};
    this._pool = knowledgePool(this.chapter.id);
    // 每座岛各自要避开的点（地标 / 小伙伴 / 树 / 桥头 / 橡果…）：{ main: [[x,z,r]...], west: [...], east: [...] }
    const ab = opts.avoidByIsland || {};
    this.avoidByIsland = {};
    for (const is of this.islands) {
      this.avoidByIsland[is.id] = Array.isArray(ab[is.id]) ? ab[is.id].map(p => [p[0], p[1], p[2] || 0]) : [];
    }
    this.guards = Array.isArray(opts.guards) ? opts.guards.slice() : [];
    this.items = [];
    this.clicks = 0;
    this.opened = 0;
    this.rerolls = 0;
    this.rewards = 0;
    this.respawns = 0;
    this.currentId = null;
    this.cardItem = null;
    this.card = null;
    this.cardLeft = 0;
    this.cardState = 'ask';       // ask（答题中）| done（已答对）
    this.cardOpts = [];           // 当前展示顺序的选项 [{ text, ok }]
    this.cardAnswer = -1;         // 当前展示顺序里正确项的下标
    this._deck = [];
    this._reshuffle();
    this._hitMat = new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false });
    this._disposed = false;
    this._build();
  }

  // ---------- 抽题：洗牌发牌，发完再洗；换题时避开当前这条 ----------
  // 软偏好环境语义槽位：给定 zone 时，约 60% 概率优先抽 sceneFit 命中该槽位的条目，
  // 其余走普通牌堆；牌堆本身仍是全量随机，所以「每次重抽」与「同屏不重复」都保持。
  _reshuffle() { this._deck = shuffle(this._pool.slice()); }
  _draw(excludeId, zone) {
    const pool = this._pool;
    if (!pool.length) return ALL_KNOWLEDGE[0];
    if (zone && Math.random() < 0.6) {
      for (let i = this._deck.length - 1; i >= 0; i--) {
        const k = this._deck[i];
        if (k.id === excludeId) continue;
        if (Array.isArray(k.sceneFit) && k.sceneFit.includes(zone)) {
          this._deck.splice(i, 1);
          return k;
        }
      }
    }
    for (let i = 0; i < pool.length; i++) {
      if (!this._deck.length) this._reshuffle();
      const k = this._deck.pop();
      if (!excludeId || k.id !== excludeId) return k;
      this._deck.unshift(k);
    }
    return pool[0];
  }

  // 避开 NPC / 树屋名牌的屏幕投影走廊（它们在镜头里比地面知识点高，正后方地面会与之重叠）
  _blockedByLabel(x, z) {
    for (const g of this.guards) {
      const dz = z - g.z;
      if (dz > 1.2 || dz < -(g.reach || 5)) continue;
      if (Math.abs(x - g.x) < (g.r || 1.8)) return true;
    }
    return false;
  }

  _island(id) { return this.islands.find(i => i.id === id) || this.islands[0]; }

  // ---------- 选址（全部随机，不固定） ----------
  _riverSpots(n, used) {
    const out = [];
    // 河很长，但知识星只在出生点附近的开阔河段（镜头看得见、走得到）偶遇，
    // 其他河段留给风景，不挤满图标。
    const lim = 9;
    for (let tries = 0; tries < 160 && out.length < n; tries++) {
      const z = -lim + Math.random() * lim * 2;
      if (Math.abs(z - this.bridge.z) < 3.4) continue;           // 避开木桥两头
      const x = this.streamX(z) + (Math.random() - 0.5) * 0.9;
      if (out.some(p => Math.hypot(p.x - x, p.z - z) < 6.2)) continue;
      if (used.some(p => Math.hypot(p.x - x, p.z - z) < 2.7)) continue;
      out.push({ x, z }); used.push({ x, z });
    }
    return out;
  }

  _grassSpots(n, used, islandId) {
    const is = this._island(islandId);
    const avoid = this.avoidByIsland[islandId] || [];
    const out = [];
    const maxR = Math.max(3.2, is.edge - 1.9);
    const tryFill = (triesMax, pad, gapOut, gapUsed) => {
      for (let tries = 0; tries < triesMax && out.length < n; tries++) {
        const a = Math.random() * Math.PI * 2;
        const r = 1.8 + Math.sqrt(Math.random()) * (maxR - 1.8);
        const x = is.x + Math.cos(a) * r, z = is.z + Math.sin(a) * r;
        if (islandId === 'main' && Math.abs(x - this.streamX(z)) < this.riverBlock + 1.05) continue;
        // 主岛河桥两头留空（别让知识点落在桥面上）
        if (islandId === 'main' && Math.abs(x - this.streamX(this.bridge.z)) < 3.05 && Math.abs(z - this.bridge.z) < 1.05) continue;
        if (avoid.some(([ax, az, ar]) => Math.hypot(x - ax, z - az) < ar + pad)) continue;
        if (this._blockedByLabel(x, z)) continue;
        if (out.some(p => Math.hypot(p.x - x, p.z - z) < gapOut)) continue;
        if (used.some(p => Math.hypot(p.x - x, p.z - z) < gapUsed)) continue;
        out.push({ x, z }); used.push({ x, z });
      }
    };
    tryFill(700, 0.55, 4.0, 2.9);
    if (out.length < n) tryFill(600, 0.2, 3.5, 2.75);      // 被占满时略放宽，但最小间距仍 ≥ 2.65
    if (out.length < n) tryFill(600, -0.1, 3.0, 2.65);
    return out;
  }

  _treeSpots(n, used, islandId) {
    const is = this._island(islandId);
    const cands = shuffle(this.trees.filter(t => (t.island || 'main') === islandId
      && Math.hypot(t.x - is.x, t.z - is.z) < is.edge));
    const out = [];
    const tryPick = (gapOut, gapUsed, checkGuard) => {
      for (const t of cands) {
        if (out.length >= n) break;
        if (out.some(o => o.x === t.x && o.z === t.z)) continue;
        if (out.some(o => Math.hypot(o.x - t.x, o.z - t.z) < gapOut)) continue;
        if (used.some(p => Math.hypot(p.x - t.x, p.z - t.z) < gapUsed)) continue;
        if (checkGuard && (this._blockedByLabel(t.x, t.z + 0.6) || this._blockedByLabel(t.x, t.z - 2.2))) continue;
        out.push(t); used.push({ x: t.x, z: t.z });
      }
    };
    tryPick(4.0, 3.0, true);
    if (out.length < n) tryPick(3.0, 2.65, false);         // 候选树不够时放宽走廊限制，间距仍 ≥ 2.65
    return out;
  }

  _skySpots(n, islandId, used) {
    const is = this._island(islandId);
    const rel = this.skyRel[islandId] || this.skyRel.main || [[-8, 0.5, 0.4, -14.8]];
    const out = [];
    for (let i = 0; i < n; i++) {
      const p = rel[i % rel.length];
      for (let tries = 0; tries < 30; tries++) {
        const x = is.x + p[0] + (Math.random() - 0.5) * 0.9;
        const z = is.z + p[3] + (Math.random() - 0.5) * 2.0;
        // 云朵在岛外上空，但 2D 投影也要和地面知识点保持距离（观测的最小间距）
        if (used.some(u => Math.hypot(u.x - x, u.z - z) < 3.0)) continue;
        const spot = { x, y: p[1] + Math.random() * p[2], z };
        out.push(spot); used.push({ x, z });
        break;
      }
    }
    return out;
  }

  // ---------- 组装 ----------
  _build() {
    const used = [];
    for (const plan of this.zonePlan) {
      const { island, zone, n } = plan;
      if (zone === 'river') {
        this._riverSpots(n, used).forEach((sp, i) => this._makeRiver(sp, `__know__${island}_${zone}_${i}`));
      } else if (zone === 'grass') {
        this._grassSpots(n, used, island).forEach((sp, i) => this._makeGrass(sp, `__know__${island}_${zone}_${i}`, island));
      } else if (zone === 'tree') {
        this._treeSpots(n, used, island).forEach((t, i) => this._makeTree(t, `__know__${island}_${zone}_${i}`, island));
      } else if (zone === 'sky') {
        this._skySpots(n, island, used).forEach((sp, i) => this._makeSky(sp, `__know__${island}_${zone}_${i}`, island));
      }
    }
  }

  _baseItem(key, zone, root, labelScale, island) {
    return {
      key, zone, island: island || 'main', root,
      pos: new THREE.Vector3(), projY: 0,
      labelLocal: new THREE.Vector3(0, 1, 0),
      labelScale, labelW: 0, labelH: 0,
      sprite: null, hit: null,
      iconHolder: null, icon: null, iconScale: 1, iconBaseY: 0,
      phase: Math.random() * Math.PI * 2,
      knowledge: null, popT: 0, base: null,
      cooling: false, resting: false, answered: false, respawnAt: 0, wrongCount: 0,
      glowMat: null, ringMat: null, ring: null, ripple: null, rippleMat: null, swing: null,
      ownMats: [], strMat: null,
    };
  }

  _finishItem(it) {
    this.items.push(it);
    this._applyKnowledge(it, this._draw(null, it.zone), false);
    it.popT = 0;
    return it;
  }

  _makeGrass(spot, key, island) {
    const gy = this.groundY(spot.x, spot.z);
    const root = new THREE.Group(); root.position.set(spot.x, gy, spot.z);
    const glowMat = new THREE.MeshBasicMaterial({ color: 0xFFE28A, transparent: true, opacity: 0.14, depthWrite: false, side: THREE.DoubleSide });
    const glow = new THREE.Mesh(new THREE.CircleGeometry(0.54, 28), glowMat);
    glow.rotation.x = -Math.PI / 2; glow.position.y = 0.025;
    const ringMat = new THREE.MeshBasicMaterial({ color: 0xE89A2E, transparent: true, opacity: 0.42, depthWrite: false, side: THREE.DoubleSide });
    const ring = new THREE.Mesh(new THREE.RingGeometry(0.35, 0.42, 36), ringMat);
    ring.rotation.x = -Math.PI / 2; ring.position.y = 0.032;
    const iconHolder = new THREE.Group(); iconHolder.position.set(0, 0.64, 0);
    root.add(glow, ring, iconHolder);
    this.scene.add(root);
    const it = this._baseItem(key, 'grass', root, 0.36, island);
    it.iconHolder = iconHolder; it.iconScale = 0.9;
    it.glowMat = glowMat; it.ringMat = ringMat; it.ring = ring;
    it.pos.set(spot.x, 0, spot.z); it.projY = gy + 1.08;
    it.labelLocal.set(0, 1.08, 0);
    return this._finishItem(it);
  }

  _makeRiver(spot, key) {
    const root = new THREE.Group(); root.position.set(spot.x, 0, spot.z);
    const padMat = new THREE.MeshToonMaterial({ color: 0x6DBF7A });
    const pad = new THREE.Mesh(new THREE.CylinderGeometry(0.36, 0.43, 0.07, 22), padMat);
    pad.position.y = 0.075; pad.receiveShadow = true;
    const rimMat = new THREE.MeshToonMaterial({ color: 0x4F9F63 });
    const rim = new THREE.Mesh(new THREE.TorusGeometry(0.385, 0.035, 8, 26), rimMat);
    rim.rotation.x = Math.PI / 2; rim.position.y = 0.11;
    const rippleMat = new THREE.MeshBasicMaterial({ color: 0xE8F8FD, transparent: true, opacity: 0.6, depthWrite: false, side: THREE.DoubleSide });
    const ripple = new THREE.Mesh(new THREE.RingGeometry(0.46, 0.52, 36), rippleMat);
    ripple.rotation.x = -Math.PI / 2; ripple.position.y = 0.05;
    const ringMat = new THREE.MeshBasicMaterial({ color: 0xE89A2E, transparent: true, opacity: 0.36, depthWrite: false, side: THREE.DoubleSide });
    const ring = new THREE.Mesh(new THREE.RingGeometry(0.24, 0.29, 28), ringMat);
    ring.rotation.x = -Math.PI / 2; ring.position.y = 0.125;
    const iconHolder = new THREE.Group(); iconHolder.position.set(0, 0.42, 0);
    root.add(pad, rim, ripple, ring, iconHolder);
    this.scene.add(root);
    const it = this._baseItem(key, 'river', root, 0.34, 'main');
    it.iconHolder = iconHolder; it.iconScale = 0.8;
    it.ringMat = ringMat; it.ring = ring; it.ripple = ripple; it.rippleMat = rippleMat;
    it.ownMats = [padMat, rimMat];
    it.pos.set(spot.x, 0, spot.z); it.projY = 0.82;
    it.labelLocal.set(0, 0.82, 0);
    return this._finishItem(it);
  }

  _makeTree(t, key, island) {
    const s = t.s || 1, pine = t.kind === 'pine';
    const ox = (Math.random() - 0.5) * 0.46 * s;
    const oz = (pine ? 0.52 : 0.86) * s;
    const yTop = (pine ? 1.95 : 1.82) * s;
    const yBadge = (pine ? 1.30 : 1.12) * s;
    const root = new THREE.Group(); root.position.set(t.x, 0, t.z);
    const swing = new THREE.Group(); swing.position.set(ox, yTop, oz);
    const len = Math.max(0.3, yTop - yBadge);
    const strMat = new THREE.MeshBasicMaterial({ color: 0x7A5A38 });
    const string = new THREE.Mesh(new THREE.CylinderGeometry(0.016, 0.016, len, 6), strMat);
    string.position.y = -len / 2;
    const iconHolder = new THREE.Group(); iconHolder.position.set(0, -len, 0);
    swing.add(string, iconHolder); root.add(swing);
    this.scene.add(root);
    const it = this._baseItem(key, 'tree', root, 0.36, island);
    it.iconHolder = iconHolder; it.iconScale = 0.8;
    it.swing = swing; it.strMat = strMat;
    it.pos.set(t.x + ox, 0, t.z + oz); it.projY = yBadge + 0.30;
    it.labelLocal.set(ox, yBadge + 0.30, oz + 0.06);
    return this._finishItem(it);
  }

  _makeSky(spot, key, island) {
    const root = new THREE.Group(); root.position.set(spot.x, spot.y, spot.z);
    cloud(root, 0xFFFFFF, 0, 0, 0, 0.33);
    const iconHolder = new THREE.Group(); iconHolder.position.set(-1.55, 0.5, 0.6);
    root.add(iconHolder);
    this.scene.add(root);
    const it = this._baseItem(key, 'sky', root, 0.64, island);
    it.iconHolder = iconHolder; it.iconScale = 1.5; it.iconBaseY = 0.5;
    it.base = { x: spot.x, y: spot.y, z: spot.z };
    it.pos.set(spot.x, 0, spot.z); it.projY = spot.y + 1.0;
    it.labelLocal.set(0.15, 1.0, 0.55);
    return this._finishItem(it);
  }

  // ---------- 学科 / 知识内容 → 换封面颜色 + 重建书本 + 重建标签 ----------
  _applyKnowledge(it, k, animate = true) {
    it.knowledge = k;
    const subj = SUBJECTS[k.subject];
    if (it.icon) {
      it.iconHolder.remove(it.icon);
      it.icon.traverse(o => { if (o.isMesh && o.geometry) o.geometry.dispose(); });
      it.icon = null;
    }
    const book = buildBook(subj.hex, it.iconScale);
    it.iconHolder.add(book);
    it.icon = book;
    if (it.glowMat) it.glowMat.color.setHex(subj.glow);
    if (it.ringMat) it.ringMat.color.setHex(subj.hex);
    this._refreshLabel(it);
    if (animate) it.popT = 0.36;
  }

  _refreshLabel(it) {
    const k = it.knowledge, subj = SUBJECTS[k.subject];
    if (it.sprite) {
      it.root.remove(it.sprite);
      if (it.sprite.material.map) it.sprite.material.map.dispose();
      it.sprite.material.dispose();
      it.sprite = null;
    }
    if (it.hit) {
      it.root.remove(it.hit);
      it.hit.geometry.dispose();
      it.hit = null;
    }
    const sp = textSprite(it.root, k.tag, {
      size: 36, pad: 11, scale: it.labelScale,
      bg: subj.bg, border: subj.border, borderW: 6, color: '#4A362B',
    });
    sp.position.copy(it.labelLocal);
    sp.material.fog = false;
    // 云朵上的标签可能被近处树冠挡一半，关掉深度测试保证一直看得清
    if (it.zone === 'sky') sp.material.depthTest = false;
    sp.renderOrder = 30;
    it.sprite = sp;
    it.labelW = sp.scale.x; it.labelH = sp.scale.y;
    // 不可见的点击热区：点标签文字本身也能命中（标签 Sprite 本身不参与射线拾取）
    const hw = Math.max(sp.scale.x + 0.18, 0.95), hh = sp.scale.y + 0.28;
    const hit = new THREE.Mesh(new THREE.BoxGeometry(hw, hh, 1.0), this._hitMat);
    hit.position.copy(it.labelLocal);
    it.root.add(hit);
    it.hit = hit;
  }

  // ---------- 每帧动画 ----------
  update(dt, t) {
    if (this._disposed) return;
    if (this.card && this.cardItem) {
      this.cardLeft -= dt;
      if (this.cardLeft <= 0) this._closeCard();
    }
    const now = performance.now();
    for (const it of this.items) {
      // 冷却到点：只有 respawnChance 的概率换一条新知识重新长出来；没长出来就安静休息到下次再来
      if (it.cooling && now >= it.respawnAt) {
        if (Math.random() < this.respawnChance) this._respawn(it);
        else { it.cooling = false; it.resting = true; }
      }
      it.popT = Math.max(0, it.popT - dt);
      const pk = it.popT > 0 ? Math.sin((it.popT / 0.36) * Math.PI) : 0;
      let iconRotY = 0;
      if (it.zone === 'grass') {
        it.icon.position.y = Math.sin(t * 2.2 + it.phase) * 0.07;
        iconRotY = t * 0.85 + it.phase;
        it.ring.scale.setScalar(1 + 0.075 * Math.sin(t * 4.4 + it.phase));
        it.glowMat.opacity = 0.13 + 0.05 * Math.sin(t * 3.1 + it.phase);
        it.ringMat.opacity = 0.38 + 0.12 * Math.sin(t * 4.4 + it.phase);
      } else if (it.zone === 'river') {
        it.root.position.y = Math.sin(t * 2.0 + it.phase) * 0.045;
        it.root.rotation.z = Math.sin(t * 1.5 + it.phase) * 0.06;
        it.root.rotation.x = Math.cos(t * 1.8 + it.phase) * 0.04;
        iconRotY = t * 0.8 + it.phase;
        const ph2 = ((t * 0.5 + it.phase) % 1 + 1) % 1;
        it.ripple.scale.setScalar(0.78 + ph2 * 0.9);
        it.rippleMat.opacity = (1 - ph2) * 0.4;
        it.ringMat.opacity = 0.32 + 0.10 * Math.sin(t * 3.8 + it.phase);
      } else if (it.zone === 'tree') {
        it.swing.rotation.z = Math.sin(t * 1.5 + it.phase) * 0.085;
        it.swing.rotation.x = Math.sin(t * 1.15 + it.phase * 1.3) * 0.05;
        iconRotY = t * 0.75 + it.phase;
      } else if (it.zone === 'sky') {
        const nx = it.base.x + Math.sin(t * 0.16 + it.phase) * 0.9;
        const ny = it.base.y + Math.sin(t * 0.5 + it.phase) * 0.12;
        it.root.position.x = nx; it.root.position.y = ny;
        it.pos.x = nx; it.projY = ny + 1.0;
        it.iconHolder.position.y = it.iconBaseY + Math.sin(t * 1.2 + it.phase) * 0.10;
        iconRotY = Math.sin(t * 0.7 + it.phase) * 0.7;
      }
      if (it.icon) {
        it.icon.scale.setScalar(it.iconScale * (1 + 0.30 * pk));
        it.icon.rotation.y = iconRotY;
      }
      if (it.sprite) {
        const lk = 1 + 0.16 * pk;
        it.sprite.scale.set(it.labelW * lk, it.labelH * lk, 1);
      }
    }
  }

  // ---------- 点击打开「知识小问答」：答对得 1 个星尘结晶，原地冷却后刷新 ----------
  canOpen(key) {
    const it = this.items.find(i => i.key === key);
    return !!it && !it.cooling && !it.resting && !this._disposed;
  }

  open(key) {
    if (this._disposed) return;
    const it = this.items.find(i => i.key === key);
    if (!it || it.cooling || it.resting) return;
    this.clicks++;
    if (this.cardItem !== it) this.opened++;
    this.cardItem = it;
    this.currentId = it.knowledge.id;
    it.popT = 0.36;
    Audio.uiClick();
    Audio.chime(3);
    this._showCard(it);
  }

  _speakQuestion(k) {
    if (k.subject === 'english') return;
    Audio.speak(k.quiz.q);
  }

  _speakAnswer(k) {
    // 英语条目用中文语音读会带口音，只展示不朗读；语文 / 数学正常朗读
    if (k.subject === 'english') return;
    Audio.speak(`${k.title}。${k.text}`);
  }

  // 选项顺序每次打开都重新洗牌，避免孩子记位置而不是记知识
  _shuffleOpts(quiz) {
    const arr = quiz.opts.map((text, i) => ({ text, ok: i === quiz.a }));
    for (let i = arr.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [arr[i], arr[j]] = [arr[j], arr[i]];
    }
    return arr;
  }

  _showCard(it) {
    const k = it.knowledge, subj = SUBJECTS[k.subject];
    let el = this.card;
    if (!el) {
      el = document.createElement('div');
      el.className = 'know-card';
      el.innerHTML = `
        <button class="kc-x" title="关闭" aria-label="关闭">✕</button>
        <div class="kc-head"><span class="kc-tag"></span><span class="kc-title"></span></div>
        <div class="kc-q"></div>
        <div class="kc-opts"></div>
        <div class="kc-hint" hidden></div>
        <div class="kc-res" hidden>
          <div class="kc-res-line"></div>
          <div class="kc-text"></div>
        </div>
        <div class="kc-row">
          <button class="btn ghost sm kc-next">换一题</button>
          <button class="btn sage sm kc-ok" hidden>记住啦</button>
        </div>`;
      uiRoot().appendChild(el);
      el.querySelector('.kc-x').onclick = () => { Audio.uiClick(); this._closeCard(); };
      el.querySelector('.kc-ok').onclick = () => { Audio.uiClick(); this._closeCard(); };
      el.querySelector('.kc-next').onclick = () => this._rerollCardItem();
      this.card = el;
    }
    el.dataset.subject = k.subject;
    el.dataset.state = 'ask';
    el.style.setProperty('--kc', subj.css);
    el.style.setProperty('--kc-bg', subj.bg);
    el.style.setProperty('--kc-border', subj.border);
    el.querySelector('.kc-tag').textContent = subj.label;
    el.querySelector('.kc-title').textContent = '知识小问答';
    el.querySelector('.kc-q').textContent = k.quiz.q;
    const hint = el.querySelector('.kc-hint');
    hint.hidden = true; hint.textContent = '';
    el.querySelector('.kc-res').hidden = true;
    el.querySelector('.kc-res-line').textContent = '';
    el.querySelector('.kc-text').textContent = '';
    el.querySelector('.kc-next').hidden = false;
    el.querySelector('.kc-ok').hidden = true;

    this.cardState = 'ask';
    this.cardOpts = this._shuffleOpts(k.quiz);
    this.cardAnswer = this.cardOpts.findIndex(o => o.ok);
    const optsEl = el.querySelector('.kc-opts');
    optsEl.innerHTML = '';
    this.cardOpts.forEach((o, i) => {
      const b = document.createElement('button');
      b.className = 'kc-opt';
      b.dataset.i = String(i);
      b.textContent = o.text;
      b.onclick = () => this._pickOption(i);
      optsEl.appendChild(b);
    });
    el.classList.remove('pop', 'shake'); void el.offsetWidth; el.classList.add('pop');
    this.cardLeft = 30;
    this._speakQuestion(k);
  }

  _pickOption(i) {
    const el = this.card, it = this.cardItem;
    if (!el || !it || this.cardState !== 'ask') return;
    const o = this.cardOpts[i];
    if (!o) return;
    if (o.ok) {
      // 答对：锁定选项、展示讲解、发奖励、开始冷却
      this.cardState = 'done';
      el.dataset.state = 'done';
      this.cardLeft = 30;
      const k = it.knowledge;
      el.querySelectorAll('.kc-opt').forEach((b, j) => { b.disabled = true; if (j === i) b.classList.add('ok'); });
      el.querySelector('.kc-title').textContent = k.title;
      el.querySelector('.kc-hint').hidden = true;
      el.querySelector('.kc-res').hidden = false;
      el.querySelector('.kc-res-line').textContent = '答对啦！获得 ✨ 星尘结晶 ×1，灵兽口粮到手';
      el.querySelector('.kc-text').textContent = k.text;
      el.querySelector('.kc-next').hidden = true;
      el.querySelector('.kc-ok').hidden = false;
      Audio.magicCast();
      Audio.happy();
      this._speakAnswer(k);
      this._grantReward(it);
      return;
    }
    // 答错：只标灰这一项并给方向提示（去答案化），可继续选
    it.wrongCount++;
    const btn = el.querySelector(`.kc-opt[data-i="${i}"]`);
    if (btn) { btn.classList.add('bad'); btn.disabled = true; }
    const hint = el.querySelector('.kc-hint');
    hint.hidden = false;
    hint.textContent = `💡 ${it.knowledge.quiz.hint}`;
    el.classList.remove('shake'); void el.offsetWidth; el.classList.add('shake');
    Audio.errorGentle();
  }

  _grantReward(it) {
    it.answered = true;
    it.cooling = true;
    it.respawnAt = performance.now() + this.respawnMs;
    it.root.visible = false;
    this.rewards++;
    if (this.onReward && !this._disposed) this.onReward(it.knowledge, it);
  }

  // 冷却结束：原地换一条新知识并带弹出动画重新出现
  _respawn(it) {
    if (this.cardItem === it) this._closeCard();
    const k = this._draw(it.knowledge.id, it.zone);
    it.cooling = false;
    it.answered = false;
    it.wrongCount = 0;
    this._applyKnowledge(it, k, false);
    it.root.visible = true;
    it.popT = 0.36;
    this.respawns++;
  }

  _rerollCardItem() {
    if (!this.cardItem || this._disposed || this.cardState !== 'ask') return;
    const it = this.cardItem;
    const k = this._draw(it.knowledge.id, it.zone);
    this._applyKnowledge(it, k);
    this.rerolls++;
    this.currentId = k.id;
    Audio.chime(1);
    this._showCard(it);
  }

  // 外部（如打开 NPC 对话框 / 切场景）可主动收起知识卡；未答对的题保持原样，答对的靠冷却刷新
  closeCard() { if (this.card || this.cardItem) this._closeCard(); }

  _closeCard() {
    if (this.card) { this.card.remove(); this.card = null; }
    this.cardLeft = 0;
    this.cardItem = null;
    this.cardState = 'ask';
  }

  stats() {
    const zones = { river: 0, grass: 0, tree: 0, sky: 0 };
    const subjects = Object.fromEntries(Object.keys(SUBJECTS).map(k => [k, 0]));
    const islands = Object.fromEntries(this.islands.map(i => [i.id, 0]));
    for (const it of this.items) {
      zones[it.zone]++;
      subjects[it.knowledge.subject]++;
      islands[it.island || 'main']++;
    }
    let minGap = Infinity;
    for (let i = 0; i < this.items.length; i++) {
      for (let j = i + 1; j < this.items.length; j++) {
        const a = this.items[i], b = this.items[j];
        const g = Math.hypot(a.pos.x - b.pos.x, a.pos.z - b.pos.z);
        if (g < minGap) minGap = g;
      }
    }
    const now = performance.now();
    const coolingCount = this.items.filter(it => it.cooling).length;
    const bank = Object.fromEntries(Object.keys(SUBJECTS).map(k => [k, 0]));
    for (const k of ALL_KNOWLEDGE) bank[k.subject]++;
    return {
      total: this.items.length,
      chapter: this.chapter.id,
      pool: this._pool.length,
      bank,
      zones, subjects, islands,
      opened: this.opened,
      rerolls: this.rerolls,
      rewards: this.rewards,
      respawns: this.respawns,
      cooling: coolingCount,
      resting: this.items.filter(it => it.resting).length,
      respawnMs: this.respawnMs,
      respawnChance: this.respawnChance,
      cardOpen: !!this.card,
      currentId: this.currentId,
      cardState: this.cardState,
      card: this.card && this.cardItem ? {
        subject: this.cardItem.knowledge.subject,
        id: this.cardItem.knowledge.id,
        tag: this.cardItem.knowledge.tag,
        title: this.cardItem.knowledge.title,
        text: this.cardItem.knowledge.text,
        q: this.cardItem.knowledge.quiz.q,
        hint: this.cardItem.knowledge.quiz.hint,
        opts: this.cardOpts.map(o => o.text),
        answer: this.cardAnswer,
        state: this.cardState,
      } : null,
      minGap: isFinite(minGap) ? +minGap.toFixed(2) : 0,
      items: this.items.map(it => ({
        key: it.key, island: it.island || 'main', zone: it.zone,
        subject: it.knowledge.subject, id: it.knowledge.id, tag: it.knowledge.tag,
        topicId: it.knowledge.topicId, sceneFit: it.knowledge.sceneFit,
        x: +it.pos.x.toFixed(2), z: +it.pos.z.toFixed(2), projY: +it.projY.toFixed(2),
        labelH: +it.labelScale.toFixed(2), labelW: +it.labelW.toFixed(2),
        cooling: !!it.cooling, resting: !!it.resting, answered: !!it.answered,
        respawnIn: it.cooling ? +Math.max(0, (it.respawnAt - now) / 1000).toFixed(2) : 0,
      })),
    };
  }

  dispose() {
    this._disposed = true;
    this._closeCard();
    for (const it of this.items) {
      this.scene.remove(it.root);
      if (it.sprite) {
        if (it.sprite.material.map) it.sprite.material.map.dispose();
        it.sprite.material.dispose();
      }
      if (it.hit) it.hit.geometry.dispose();
      if (it.icon) it.icon.traverse(o => { if (o.isMesh && o.geometry) o.geometry.dispose(); });
      if (it.glowMat) it.glowMat.dispose();
      if (it.ringMat) it.ringMat.dispose();
      if (it.rippleMat) it.rippleMat.dispose();
      if (it.strMat) it.strMat.dispose();
      for (const m of it.ownMats) m.dispose();
    }
    this._hitMat.dispose();
    this.items = [];
  }
}
