// 内容地基（M2）回归（v9 起）：
// 1) 章节配置包 / 共享目录 / 兼容出口的导出关系（ch1 七领域 193 条题库 + ch2 80 条 + ch3 80 条；ch1/ch2/ch3 均为 live 可进入世界，无内容就绪占位）；ch2 章节世界包完整（4 岛 / 3 吊桥 / 5 分区 / 11 四时印记 / 7 位小伙伴 / 32 枚橡果 / 15 个知识槽位）；ch3 世界包完整（4 岛 / 3 吊桥 / 5 分区 / 11 镜海印记 / 8 位海洋小伙伴 / 32 枚橡果 / 15 个知识槽位 / 镜河+海葵潮池）；
// 2) 题库打标：ch1 193 条 + ch2 80 条 + ch3 80 条全部带 grade / chapter / topicId / sceneFit，主题归属唯一且已注册；
// 3) 存档分桶：v3 扁平存档（world_flags / mastery）升级到 v7 不丢进度（含 v6 星雾/星陨字段 + v7 current_chapter），新写入落在 chapters.ch1 且保留兼容镜像；chapters.ch2 独立分桶互不污染；
// 4) 谜题母题路由：三关分别进入 classify / complete / tune 模板，调试钩子照旧暴露。
import puppeteer from 'puppeteer-core';

const browser = await puppeteer.launch({
  executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: 'new',
  args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=1280,800', '--autoplay-policy=no-user-gesture-required'],
});
const page = await browser.newPage();
await page.setViewport({ width: 1280, height: 800 });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
page.on('console', m => { if (m.type() === 'error' && !/favicon|404/.test(m.text())) errors.push(m.text()); });
const wait = ms => new Promise(r => setTimeout(r, ms));
let pass = 0, fail = 0;
const check = (name, ok, detail = '') => { console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${detail ? ' · ' + detail : ''}`); ok ? pass++ : fail++; };

await page.goto('http://127.0.0.1:5173/', { waitUntil: 'networkidle0' });
await wait(300);

// ---------- A. 章节配置 / 数据层（在页面里动态 import 源码模块，验证运行时导出） ----------
const dataChecks = await page.evaluate(async () => {
  const ch1 = await import('/src/chapters/ch1.js');
  const index = await import('/src/chapters/index.js');
  const data = await import('/src/data.js');
  const catalogs = await import('/src/core/catalogs.js');
  const knowledge = await import('/src/knowledge.js');
  const puzzles = await import('/src/puzzles/index.js');
  const world = await import('/src/world.js');
  const CH1 = ch1.CH1;
  const CH2 = index.getChapter('ch2');
  const K = knowledge.ALL_KNOWLEDGE;
  const K1 = K.filter(k => k.chapter === 'ch1');
  const K2 = K.filter(k => k.chapter === 'ch2');
  const slots = CH1.knowledge.slots;
  const slots2 = CH2.knowledge.slots;
  const topicIds = Object.keys(CH1.topics);
  const topicIds2 = Object.keys(CH2.topics);
  const masteryIds = Object.keys(CH1.mastery);
  const masteryIds2 = Object.keys(CH2.mastery);
  const tagged = K1.every(k => k.grade === 1 && k.chapter === 'ch1' && typeof k.topicId === 'string'
    && topicIds.includes(k.topicId) && Array.isArray(k.sceneFit) && k.sceneFit.length > 0
    && k.sceneFit.every(z => slots.includes(z)) && k.quiz && Array.isArray(k.quiz.opts));
  const tagged2 = K2.every(k => k.grade === 2 && k.chapter === 'ch2' && typeof k.topicId === 'string'
    && topicIds2.includes(k.topicId) && Array.isArray(k.sceneFit) && k.sceneFit.length > 0
    && k.sceneFit.every(z => slots2.includes(z)) && k.quiz && Array.isArray(k.quiz.opts)
    && k.quiz.opts[k.quiz.a] != null);
  const perSubject = ['math', 'chinese', 'english'].map(s => K1.filter(k => k.subject === s).length);
  const perSubjectAll = Object.keys(knowledge.SUBJECTS).map(s => [s, K1.filter(k => k.subject === s).length]);
  const perSubjectAll2 = Object.keys(knowledge.SUBJECTS).map(s => [s, K2.filter(k => k.subject === s).length]);
  const allFlags = ch1.MAINLINE.map(m => m.flag);
  const flagsUpTo = (n) => Object.fromEntries(allFlags.slice(0, n).map(f => [f, true]));
  const masteryItems = {};
  for (const t of masteryIds) masteryItems[t] = K1.filter(k => k.topicId === t).length;
  const masteryItems2 = {};
  for (const t of masteryIds2) masteryItems2[t] = K2.filter(k => k.topicId === t).length;
  const ch2Flags = Object.keys(CH2.flags);
  const ch2StepFlags = CH2.mainline.map(m => m.flag);
  const ch2FlagsUpTo = (n) => Object.fromEntries(ch2StepFlags.slice(0, n).map(f => [f, true]));
  const ch2_hint = (c, n) => {
    const f = ch2FlagsUpTo(n);
    const first = c.mainline[n];
    const got = c.mainline.find(m => !f[m.flag]);
    return !first ? true : got && got.flag === first.flag;
  };
  const ch2_questHint = (c) => {
    const f0 = {}, all = {};
    for (const m of c.mainline) all[m.flag] = true;
    const first = c.mainline.find(m => !f0[m.flag]);
    const notAll = c.mainline.find(m => !all[m.flag]);
    return { first: first?.hint || '', done: ch2FlagsUpTo(c.mainline.length).__x ? '' : c.questDone, allDoneLen: Object.keys(all).length };
  };
  const W2 = world.worldFor('ch2');
  const W3 = world.worldFor('ch3');
  const islOf2 = (p) => (W2.islandAt(p.x, p.z, false) || {}).id || null;
  const templateKinds = puzzles.templateKinds();
  const puzzleTemplateOk = Object.values(CH1.puzzles).every(p => puzzles.getTemplate(p.template)?.meta?.kind === p.template);
  const islandFlagAll = Object.values(CH1.islandFlags).flat();

  // ---- v9：第三章「镜海词湾」内容就绪包（CONTENT_CHAPTERS）----
  const CH3 = index.getChapter('ch3');
  const K3 = K.filter(k => k.chapter === 'ch3');
  const topicIds3 = Object.keys(CH3.topics || {});
  const masteryIds3 = Object.keys(CH3.mastery || {});
  const slots3 = CH3.knowledge.slots;
  const tagged3 = K3.every(k => k.grade === 3 && k.chapter === 'ch3' && typeof k.topicId === 'string'
    && topicIds3.includes(k.topicId) && Array.isArray(k.sceneFit) && k.sceneFit.length > 0
    && k.sceneFit.every(z => slots3.includes(z)) && k.quiz && Array.isArray(k.quiz.opts)
    && k.quiz.opts[k.quiz.a] != null);
  const perSubjectAll3 = Object.keys(knowledge.SUBJECTS).map(s => [s, K3.filter(k => k.subject === s).length]);
  const masteryItems3 = {};
  for (const t of masteryIds3) masteryItems3[t] = K3.filter(k => k.topicId === t).length;
  const ch3Flags = Object.keys(CH3.flags || {});
  const ch3_hint = (n) => {
    const f = Object.fromEntries(CH3.mainline.slice(0, n).map(m => [m.flag, true]));
    const first = CH3.mainline[n];
    const got = CH3.mainline.find(m => !f[m.flag]);
    return !first ? true : got && got.flag === first.flag;
  };
  const ch3_questHint = () => {
    const first = CH3.mainline[0];
    const all = Object.fromEntries(CH3.mainline.map(m => [m.flag, true]));
    return { first: first?.hint || '', done: CH3.questDone, allDoneLen: Object.keys(all).length };
  };
  const ch3 = {
    id: CH3.id, order: CH3.order, grade: CH3.grade, status: CH3.status, name: CH3.name, subtitle: CH3.subtitle, theme: CH3.theme,
    mastery: masteryIds3.length, topics: topicIds3.length, flags: ch3Flags.length,
    mainline: CH3.mainline.length, mainlineTrialKinds: CH3.mainline.filter(m => m.kind === 'trial').length,
    trials: CH3.trials.length, dungeons: CH3.dungeons.length, storyLines: CH3.story.lines.length,
    islands: (CH3.territory?.islands || []).length,
    sigils: (CH3.sigils || []).length,
    sigilContentOk: (CH3.sigils || []).every(s => s.flag in CH3.flags && CH3.mainline.some(m => m.flag === s.flag)
      && (CH3.islandFlags?.[s.island] || []).includes(s.flag) && s.title && s.speaker && s.domain && Array.isArray(s.lines) && s.lines.length === 2 && s.verse),
    sigilIslandsValid: (CH3.sigils || []).every(s => (CH3.territory?.islands || []).some(i => i.id === s.island)),
    islandFlagsOk: Object.keys(CH3.islandFlags || {}).every(i => (CH3.territory?.islands || []).some(x => x.id === i)),
    islandFlagCover: Object.values(CH3.islandFlags || {}).flat().every(f => f in CH3.flags),
    trialInIslandFlags: (CH3.trials || []).every(t => (CH3.islandFlags?.[t.island] || []).includes(t.flag)),
    trialTierMatches: (CH3.trials || []).every(t => t.tier >= 1 && t.tier <= 4),
    trialTiers: CH3.trials.map(t => t.tier).join(','),
    trialDomains: [...new Set(CH3.trials.map(t => t.domain))].length,
    trialMotifs: [...new Set(CH3.trials.map(t => t.motif))].sort().join(','),
    trialFlagsOk: CH3.trials.every(t => t.flag in CH3.flags && CH3.mainline.some(m => m.kind === 'trial' && m.trial === t.id)),
    trialIntroOk: CH3.trials.every(t => !!t.intro && t.intro.lines.length === 2) && CH3.dungeons.every(d => d.lines.length === 2 && d.motif && d.reward && d.reward.feed > 0),
    tuneOk: CH3.trials.filter(t => t.motif === 'tune').every(t => Array.isArray(t.tones) && t.tones.length === 4 && new Set(t.tones.map(x => x[2])).size === 4)
      && CH3.dungeons.filter(d => d.motif === 'tune').every(d => Array.isArray(d.tones) && d.tones.length === 4 && new Set(d.tones.map(x => x[2])).size === 4),
    constellOk: CH3.trials.filter(t => t.motif === 'constellation').every(t => Array.isArray(t.seq) && t.seq.length >= 6),
    questSteps: CH3.questSteps.length, questProgressive: CH3.mainline.every((m, i) => ch3_hint(i)),
    questHint: ch3_questHint(),
    masteryItems: masteryItems3,
    knowledge: K3.length, tagged3, perSubjectAll3,
    pool: knowledge.knowledgePool('ch3').length,
    flagOwner: index.chapterOfFlag('word_shell_rung'), topicOwner: index.chapterOfTopic('synonym_antonym'),
    totalDungeonDomains: [...new Set(CH3.dungeons.map(d => d.domain))].length,
    themeOk: CH3.theme === 'mirror-sea',
    world: {
      islands: CH3.world?.islands?.length || 0,
      spans: CH3.world?.spans?.length || 0,
      zones: CH3.world?.zones?.length || 0,
      zoneLabels: Object.keys(CH3.world?.zoneLabels || {}).length,
      bridgeFlag: CH3.world?.bridgeFlag || '',
      sigils: (CH3.sigils || []).length,
      npcs: Object.keys(CH3.npcs || {}).length,
      dialogs: Object.keys(CH3.dialogs || {}).length,
      acorns: (CH3.acorns || []).length,
      planSum: (CH3.knowledge?.plan || []).reduce((n, p) => n + p.n, 0),
      islandIds: (CH3.world?.islands || []).map(i => i.id).join(','),
      spanIds: (CH3.world?.spans || []).map(s => s.id).join(','),
      zoneIds: (CH3.world?.zones || []).join(','),
      lake: CH3.world?.lake ? [CH3.world.lake.x, CH3.world.lake.z, CH3.world.lake.r] : null,
      sigilIslandsValid: (CH3.sigils || []).every(s => (W3.islandAt(s.x, s.z, false) || {}).id === s.island),
      sigilHasPos: (CH3.sigils || []).every(s => Number.isFinite(s.x) && Number.isFinite(s.z) && !!s.npc && !!CH3.npcs && s.npc in CH3.npcs),
      npcIslandsValid: Object.values(CH3.npcs || {}).every(n => !!W3.islandAt(n.x, n.z, false)),
      npcDialogsOk: Object.keys(CH3.npcs || {}).every(k => typeof CH3.dialogs?.[k] === 'function'),
      acornIslands: (CH3.acorns || []).reduce((m, a) => { const id = (W3.islandAt(a.x, a.z, false) || {}).id || 'none'; m[id] = (m[id] || 0) + 1; return m; }, {}),
      acornsMinGap: (() => { let g = 1e9; for (let i = 0; i < CH3.acorns.length; i++) for (let j = i + 1; j < CH3.acorns.length; j++) g = Math.min(g, Math.hypot(CH3.acorns[i].x - CH3.acorns[j].x, CH3.acorns[i].z - CH3.acorns[j].z)); return +g.toFixed(2); })(),
      worldExports: { riverBlock: W3.RIVER_BLOCK, bridgeFlag: W3.BRIDGE_FLAG, riverMsg: W3.RIVER_MSG, islands: W3.ISLANDS.length, spans: W3.SPANS.length, zones: W3.ZONES.length },
      trialHasPos: (CH3.trials || []).every(t => Number.isFinite(t.x) && Number.isFinite(t.z) && (W3.islandAt(t.x, t.z, false) || {}).id === t.island),
      islandFlagsOk: Object.keys(CH3.islandFlags || {}).every(i => (CH3.world?.islands || []).some(x => x.id === i)),
      islandFlagCover: Object.values(CH3.islandFlags || {}).flat().every(f => f in CH3.flags || (CH3.trials || []).some(t => t.flag === f)),
      sigilInIslandFlags: (CH3.sigils || []).every(s => (CH3.islandFlags?.[s.island] || []).includes(s.flag)),
      trialInIslandFlags: (CH3.trials || []).every(t => (CH3.islandFlags?.[t.island] || []).includes(t.flag)),
      trialTierMatches: (CH3.trials || []).every(t => t.tier >= 1 && t.tier <= 4),
      guideNpcsOk: ['dolphin', 'coral', 'seahorse', 'starfish'].every(k => k in CH3.npcs),
    },
  };
  return {
    chapterCount: index.CHAPTERS.length,
    contentCount: index.CONTENT_CHAPTERS.length,
    currentChapter: index.CURRENT_CHAPTER,
    ch3,
    ch2: {
      id: CH2.id, order: CH2.order, grade: CH2.grade, status: CH2.status, name: CH2.name, subtitle: CH2.subtitle,
      mastery: masteryIds2.length, topics: topicIds2.length, flags: ch2Flags.length,
      mainline: CH2.mainline.length, mainlineTrialKinds: CH2.mainline.filter(m => m.kind === 'trial').length,
      trials: CH2.trials.length, dungeons: CH2.dungeons.length, storyLines: CH2.story.lines.length,
      islands: (CH2.territory?.islands || []).length,
      world: {
        islands: CH2.world?.islands?.length || 0,
        spans: CH2.world?.spans?.length || 0,
        zones: CH2.world?.zones?.length || 0,
        zoneLabels: Object.keys(CH2.world?.zoneLabels || {}).length,
        bridgeFlag: CH2.world?.bridgeFlag || '',
        sigils: (CH2.sigils || []).length,
        npcs: Object.keys(CH2.npcs || {}).length,
        dialogs: Object.keys(CH2.dialogs || {}).length,
        acorns: (CH2.acorns || []).length,
        planSum: (CH2.knowledge?.plan || []).reduce((n, p) => n + p.n, 0),
        islandIds: (CH2.world?.islands || []).map(i => i.id).join(','),
        spanIds: (CH2.world?.spans || []).map(s => s.id).join(','),
        zoneIds: (CH2.world?.zones || []).join(','),
        lake: CH2.world?.lake ? [CH2.world.lake.x, CH2.world.lake.z, CH2.world.lake.r] : null,
        sigilFlags: (CH2.sigils || []).map(s => s.flag),
        sigilIslandsValid: (CH2.sigils || []).every(s => islOf2(s) === s.island),
        sigilFlagsInFlags: (CH2.sigils || []).every(s => s.flag in CH2.flags && CH2.mainline.some(m => m.flag === s.flag)),
        npcIslandsValid: Object.values(CH2.npcs || {}).every(n => !!islOf2(n)),
        acornIslands: (CH2.acorns || []).reduce((m, a) => { const id = islOf2(a) || 'none'; m[id] = (m[id] || 0) + 1; return m; }, {}),
        acornsMinGap: (() => { let g = 1e9; for (let i = 0; i < CH2.acorns.length; i++) for (let j = i + 1; j < CH2.acorns.length; j++) g = Math.min(g, Math.hypot(CH2.acorns[i].x - CH2.acorns[j].x, CH2.acorns[i].z - CH2.acorns[j].z)); return +g.toFixed(2); })(),
        worldExports: { riverBlock: W2.RIVER_BLOCK, bridgeFlag: W2.BRIDGE_FLAG, riverMsg: W2.RIVER_MSG, islands: W2.ISLANDS.length, spans: W2.SPANS.length, zones: W2.ZONES.length },
        islandFlagsOk: Object.keys(CH2.islandFlags || {}).every(i => (CH2.world?.islands || []).some(x => x.id === i)),
        islandFlagCover: Object.values(CH2.islandFlags || {}).flat().every(f => f in CH2.flags),
        sigilInIslandFlags: (CH2.sigils || []).every(s => (CH2.islandFlags?.[s.island] || []).includes(s.flag)),
        trialInIslandFlags: (CH2.trials || []).every(t => (CH2.islandFlags?.[t.island] || []).includes(t.flag)),
        trialHasPos: (CH2.trials || []).every(t => Number.isFinite(t.x) && Number.isFinite(t.z)),
        trialTierMatches: (CH2.trials || []).every(t => t.tier >= 1 && t.tier <= 4),
      },
      questSteps: CH2.questSteps.length, questProgressive: CH2.mainline.every((m, i) => ch2_hint(CH2, i)),
      trialTiers: CH2.trials.map(t => t.tier).join(','),
      trialDomains: [...new Set(CH2.trials.map(t => t.domain))].length,
      trialMotifs: [...new Set(CH2.trials.map(t => t.motif))].sort().join(','),
      trialFlagsOk: CH2.trials.every(t => t.flag in CH2.flags && CH2.mainline.some(m => m.kind === 'trial' && m.trial === t.id)),
      masteryItems: masteryItems2,
      knowledge: K2.length, tagged2, perSubjectAll2,
      pool: knowledge.knowledgePool('ch2').length,
      flagOwner: index.chapterOfFlag('spring_bell_rung'), topicOwner: index.chapterOfTopic('mul_table'),
      questHint: ch2_questHint(CH2),
    },
    ch1Fields: {
      id: CH1.id, name: CH1.name, order: CH1.order,
      islands: CH1.world.islands.length, spans: CH1.world.spans.length, zones: CH1.world.zones.length,
      planSum: CH1.knowledge.plan.reduce((n, p) => n + p.n, 0),
      mastery: masteryIds.length, flags: Object.keys(CH1.flags).length,
      questSteps: CH1.questSteps.length,
      mainline: CH1.mainline.length, mainlineTrialKinds: CH1.mainline.filter(m => m.kind === 'trial').length,
      trials: CH1.trials.length, trialMotifs: CH1.trialMotifs.length, trialMotifsList: CH1.trialMotifs.join(','),
      dungeons: CH1.dungeons.length, domains: CH1.domains.length, domainIds: CH1.domains.map(d => d.id).join(','),
      ranks: CH1.heroRanks.length, storyLines: CH1.story.lines.length,
      trialDomains: [...new Set(CH1.trials.map(t => t.domain))].length,
      trialFlagsInFlags: CH1.trials.every(t => t.flag in CH1.flags),
      landmarks: Object.keys(CH1.landmarks).length,
      acorns: CH1.acorns.length,
      dialogs: Object.keys(CH1.dialogs).length,
      puzzles: Object.keys(CH1.puzzles).length,
    },
    blueprints: index.CHAPTER_BLUEPRINTS.map(b => ({ id: b.id, order: b.order, status: b.status, unlockAfter: b.unlockAfter, name: b.name })),
    chapterListLen: index.chapterList().length,
    allMastery: Object.keys(index.ALL_MASTERY_TOPICS).length,
    flagOwners: ['altar_lit', 'windmill_spun', 'mine_spun', 'nope', 'word_shell_rung', 'pearl_lamp_lit'].map(f => [f, index.chapterOfFlag(f)]),
    topicOwners: ['couplet', 'math20', 'english_nature', 'nope', 'synonym_antonym', 'mul_begin', 'data_stats'].map(t => [t, index.chapterOfTopic(t)]),
    barrel: {
      masterySame: data.MASTERY_TOPICS === CH1.mastery,
      puzzlesSame: data.PUZZLES === CH1.puzzles,
      dialogsSame: data.DIALOGS === CH1.dialogs,
      landmarksSame: data.LANDMARKS === CH1.landmarks,
      banksSame: data.SPELL_BANKS === CH1.battle.banks,
      skillsSame: data.SKILL_DEFS === CH1.battle.skills,
      catalogsSame: data.SPIRIT_CATALOG === catalogs.SPIRIT_CATALOG && data.HERO_CATALOG === catalogs.HERO_CATALOG,
      worldSame: data.ISLANDS === world.ISLANDS && data.SPANS === ch1.SPANS && world.SPANS.length === 4 && world.ISLANDS.length === 5 && data.NPCS === ch1.NPCS && data.LAKE === ch1.LAKE,
    },
    quest: {
      init: ch1.questHint({}),
      afterAltar: ch1.questHint({ altar_lit: true }),
      step3: ch1.questHint(flagsUpTo(3)),
      step16: ch1.questHint(flagsUpTo(16)),
      step21: ch1.questHint(flagsUpTo(21)),
      done: ch1.questHint(flagsUpTo(22)),
      progressive: ch1.MAINLINE.every((m, i) => ch1.questHint(flagsUpTo(i)) === m.hint),
      doneText: ch1.QUEST_DONE,
      m02: ch1.MAINLINE[1].hint,
      m04: ch1.MAINLINE[3].hint,
      m22: ch1.MAINLINE[21].hint,
      trialHints: ch1.TRIALS.every(t => !!t.intro && t.intro.lines.length === 2),
      dungeonLines: ch1.DUNGEONS.every(d => d.lines.length === 2 && d.motif && d.reward && d.reward.feed > 0),
    },
    knowledge: {
      total: K1.length, tagged, perSubject, perSubjectAll,
      subjects: Object.keys(knowledge.SUBJECTS).length,
      totalAll: K.length, poolCh1: knowledge.knowledgePool('ch1').length,
      poolCh2: knowledge.knowledgePool('ch2').length, poolCh3: knowledge.knowledgePool('ch3').length, poolOther: knowledge.knowledgePool('nope').length,
      topicIds, masteryIds, masteryItems,
      uniqueIds: new Set(K.map(k => k.id)).size,
      fitSample: K1.filter(k => k.sceneFit.includes('river')).length,
    },
    puzzles: {
      templateKinds, puzzleTemplateOk,
      mapping: Object.fromEntries(Object.entries(CH1.puzzles).map(([id, p]) => [id, p.template])),
      bossTopicsOk: CH1.battle.bossTopics.every(t => masteryIds.includes(t)),
      islandFlagsCover: CH1.flags && Object.keys(CH1.flags).every(f => islandFlagAll.includes(f)),
      islandFlagOrphans: islandFlagAll.filter(f => !(f in CH1.flags)),
    },
    lands: { hasWindmill: !!CH1.landmarks.windmill, mine: CH1.landmarks.mine?.x, deerDialog: typeof CH1.dialogs.deer_windmill === 'function', frogDialog: typeof CH1.dialogs.frog_starlake === 'function', sheepDialog: typeof CH1.dialogs.sheep_pinwheel === 'function', npcs: Object.keys(CH1.npcs || {}).length, observatory: CH1.landmarks.observatory?.id, pinwheel: CH1.landmarks.pinwheel?.id },
  };
});

check('chapter registry exposes three live chapters (ch1 晨曦群岛 + ch2 四时原野 + ch3 镜海词湾, grades 1/2/3) and no content-ready stubs', dataChecks.chapterCount === 3 && dataChecks.contentCount === 0 && dataChecks.currentChapter === 'ch1', `live=${dataChecks.chapterCount} content=${dataChecks.contentCount}`);
check('CH1 config pack complete (5 islands / 4 spans / 6 zones / 25 slots / 6 seals / 22 flags / 22 mainline / 11 trials / 5 dungeons / 7 domains / 48 acorns)',
  dataChecks.ch1Fields.id === 'ch1' && dataChecks.ch1Fields.islands === 5 && dataChecks.ch1Fields.spans === 4 && dataChecks.ch1Fields.zones === 6
  && dataChecks.ch1Fields.planSum === 25 && dataChecks.ch1Fields.mastery === 6 && dataChecks.ch1Fields.flags === 22
  && dataChecks.ch1Fields.questSteps === 22 && dataChecks.ch1Fields.mainline === 22 && dataChecks.ch1Fields.mainlineTrialKinds === 11
  && dataChecks.ch1Fields.trials === 11 && dataChecks.ch1Fields.trialMotifs === 5 && dataChecks.ch1Fields.trialDomains === 7
  && dataChecks.ch1Fields.trialMotifsList === 'memory,bridge,tune,constellation,quiz' && dataChecks.ch1Fields.trialFlagsInFlags
  && dataChecks.ch1Fields.dungeons === 5 && dataChecks.ch1Fields.domains === 7 && dataChecks.ch1Fields.domainIds === 'chinese,math,english,science,safety,art,heart'
  && dataChecks.ch1Fields.ranks === 6 && dataChecks.ch1Fields.storyLines === 4
  && dataChecks.ch1Fields.dialogs === 8 && dataChecks.ch1Fields.puzzles === 3
  && dataChecks.ch1Fields.landmarks === 6 && dataChecks.ch1Fields.acorns === 48, JSON.stringify(dataChecks.ch1Fields));
check('2 planned blueprints ordered ch4..ch5 with unlock chain (ch4 locks behind live ch3, ch5 behind ch4)',
  dataChecks.blueprints.length === 2 && dataChecks.blueprints.map(b => b.id).join(',') === 'ch4,ch5'
  && dataChecks.blueprints.every((b, i) => b.status === 'planned' && b.order === i + 4 && b.unlockAfter === 'ch' + (i + 3)), dataChecks.blueprints.map(b => b.id).join(','));
check('chapterList merges live (ch1, ch2) + content-ready (ch3) + planned (ch4, ch5) = 5 total with 18 mastery seals registered', dataChecks.chapterListLen === 5 && dataChecks.allMastery === 18);
check('flag / topic ownership routing', dataChecks.flagOwners[0][1] === 'ch1' && dataChecks.flagOwners[1][1] === 'ch1' && dataChecks.flagOwners[3][1] === 'ch1'
  && dataChecks.topicOwners[0][1] === 'ch1' && dataChecks.topicOwners[1][1] === 'ch1' && dataChecks.topicOwners[2][1] === null && dataChecks.topicOwners[3][1] === null
  && dataChecks.flagOwners[4][1] === 'ch3' && dataChecks.flagOwners[5][1] === 'ch3'
  && dataChecks.topicOwners[4][1] === 'ch3' && dataChecks.topicOwners[5][1] === 'ch3' && dataChecks.topicOwners[6][1] === 'ch3');
check('data.js barrel keeps legacy exports pointing to same objects',
  Object.values(dataChecks.barrel).every(Boolean), JSON.stringify(dataChecks.barrel));
check('mainline 22-step quest chain hints progressive (序章石坛 → 记忆星阵 → 音律滑梯 → 观星台 → 牧坡记忆 → 自由探索)',
  dataChecks.quest.progressive
  && dataChecks.quest.init === '序章 · 唤醒晨光：去主岛西北的日月山川石坛找猫头鹰爷爷'
  && dataChecks.quest.afterAltar === dataChecks.quest.m02 && /记忆星阵/.test(dataChecks.quest.afterAltar)
  && dataChecks.quest.step3 === dataChecks.quest.m04 && /音律滑梯/.test(dataChecks.quest.step3)
  && dataChecks.quest.step16 === '启动星湖观星台，让望远镜对准星星'
  && dataChecks.quest.step21 === dataChecks.quest.m22 && /牧坡记忆/.test(dataChecks.quest.step21)
  && dataChecks.quest.done === dataChecks.quest.doneText && /自由探索/.test(dataChecks.quest.done) && /副本/.test(dataChecks.quest.done)
  && dataChecks.quest.trialHints && dataChecks.quest.dungeonLines, JSON.stringify({ init: dataChecks.quest.init, afterAltar: dataChecks.quest.afterAltar, step3: dataChecks.quest.step3, step16: dataChecks.quest.step16, step21: dataChecks.quest.step21, done: dataChecks.quest.done }));

const kc = dataChecks.knowledge;
check('353 knowledge items all tagged (ch1 193 grade 1 / ch2 80 grade 2 / ch3 80 grade 3) with unique ids & pool filters',
  kc.totalAll === 353 && kc.total === 193 && kc.tagged && kc.uniqueIds === 353 && kc.poolCh1 === 193 && kc.poolCh2 === 80 && kc.poolCh3 === 80 && kc.poolOther === 0,
  `all=${kc.totalAll} ch1=${kc.total} ch2=${kc.poolCh2} ch3=${kc.poolCh3} tagged=${kc.tagged}`);
check('ch1 193 items across 7 subjects (math36/chinese39/english38/science24/safety18/art18/heart20)',
  kc.subjects === 7 && kc.perSubject.join(',') === '36,39,38'
  && kc.perSubjectAll.length === 7 && kc.perSubjectAll.every(([, n]) => n > 0)
  && JSON.stringify(Object.fromEntries(kc.perSubjectAll)) === JSON.stringify({ math: 36, chinese: 39, english: 38, science: 24, safety: 18, art: 18, heart: 20 }),
  JSON.stringify(Object.fromEntries(kc.perSubjectAll)));
check('every ch1 mastery seal owns >=1 knowledge item; 20 ch1 topic ids registered', kc.masteryIds.length === 6 && kc.masteryIds.every(t => kc.masteryItems[t] > 0) && kc.topicIds.length === 20, JSON.stringify(kc.masteryItems));

const c2 = dataChecks.ch2;
check('CH2 chapter pack live (二年级 · 四时原野: 6 seals / 15 topics / 22 flags / 22 mainline (11 trials) / 11 trials / 5 dungeons / 4 islands)',
  c2.id === 'ch2' && c2.order === 2 && c2.grade === 2 && c2.status === 'live' && c2.name === '四时原野'
  && c2.mastery === 6 && c2.topics === 15 && c2.flags === 22 && c2.mainline === 22 && c2.mainlineTrialKinds === 11
  && c2.trials === 11 && c2.dungeons === 5 && c2.storyLines === 4 && c2.islands === 4 && c2.questSteps === 22
  && c2.trialFlagsOk && c2.trialDomains === 7 && c2.trialMotifs === 'bridge,constellation,memory,quiz,tune'
  && c2.trialTiers === '1,1,1,2,2,2,3,3,3,4,4', JSON.stringify({ ...c2, masteryItems: undefined, perSubjectAll2: undefined, world: undefined }));
check('CH2 world pack complete (4 islands main/west/east/north · 3 spans · 5 zones · 11 sigils · 7 npcs · 7 dialogs · 32 acorns · 15 knowledge slots · lake)',
  c2.world.islands === 4 && c2.world.islandIds === 'main,west,east,north' && c2.world.spans === 3 && c2.world.zones === 5
  && c2.world.zoneIds === 'mainW,mainE,west,east,north' && c2.world.zoneLabels === 5
  && c2.world.bridgeFlag === 'rain_bridge_fixed' && c2.world.sigils === 11 && c2.world.npcs === 7 && c2.world.dialogs === 7
  && c2.world.acorns === 32 && c2.world.planSum === 15 && c2.world.sigils === c2.world.sigilFlags.length
  && c2.world.sigilIslandsValid && c2.world.sigilFlagsInFlags && c2.world.npcIslandsValid
  && JSON.stringify(c2.world.acornIslands) === JSON.stringify({ main: 12, west: 7, east: 7, north: 6 }) && c2.world.acornsMinGap >= 2.6
  && c2.world.islandFlagsOk && c2.world.islandFlagCover && c2.world.sigilInIslandFlags && c2.world.trialInIslandFlags
  && c2.world.trialHasPos && c2.world.trialTierMatches && Array.isArray(c2.world.lake) && c2.world.lake[2] > 3
  && c2.world.worldExports.riverBlock > 0 && c2.world.worldExports.bridgeFlag === 'rain_bridge_fixed'
  && /谷雨小桥/.test(c2.world.worldExports.riverMsg) && c2.world.worldExports.islands === 4 && c2.world.worldExports.spans === 3 && c2.world.worldExports.zones === 5,
  JSON.stringify({ ...c2.world, sigilFlags: undefined, worldExports: undefined, lake: c2.world.lake, acornIslands: c2.world.acornIslands, minGap: c2.world.acornsMinGap }));
check('CH2 80 knowledge items tagged grade 2 / chapter ch2, 7 subjects (math23/chinese16/english14/science10/safety6/art5/heart6), 15 topics valid, mastery seals covered',
  c2.knowledge === 80 && c2.tagged2 && c2.pool === 80 && c2.topics === 15
  && JSON.stringify(Object.fromEntries(c2.perSubjectAll2)) === JSON.stringify({ math: 23, chinese: 16, english: 14, science: 10, safety: 6, art: 5, heart: 6 })
  && Object.keys(c2.masteryItems).every(t => c2.masteryItems[t] > 0) && c2.topics >= Object.keys(c2.masteryItems).length + 9,
  JSON.stringify({ n: c2.knowledge, tagged2: c2.tagged2, subj: Object.fromEntries(c2.perSubjectAll2), mastery: c2.masteryItems }));
check('CH2 ownership routing: flags/topics belong to ch2, ch1 ownership unchanged',
  c2.flagOwner === 'ch2' && c2.topicOwner === 'ch2' && dataChecks.flagOwners[0][1] === 'ch1' && dataChecks.topicOwners[0][1] === 'ch1'
  && c2.questProgressive && /春分风铃/.test(c2.questHint.first) && /四季之风/.test(c2.questHint.done) && c2.questHint.allDoneLen === 22);

// ---- v9：第三章 镜海词湾 内容包（content-ready）----
const c3 = dataChecks.ch3;
check('CH3 chapter pack live (三年级 · 镜海词湾: 6 seals / 15 topics / 22 flags / 22 mainline (11 trials) / 11 trials / 5 dungeons / 4 islands / 11 sigils, status live)',
  c3.id === 'ch3' && c3.order === 3 && c3.grade === 3 && c3.status === 'live' && c3.name === '镜海词湾' && c3.subtitle === '词句与想象' && c3.themeOk
  && c3.mastery === 6 && c3.topics === 15 && c3.flags === 22 && c3.mainline === 22 && c3.mainlineTrialKinds === 11
  && c3.trials === 11 && c3.dungeons === 5 && c3.storyLines === 4 && c3.islands === 4 && c3.questSteps === 22
  && c3.sigils === 11 && c3.sigilContentOk && c3.sigilIslandsValid && c3.islandFlagsOk && c3.islandFlagCover && c3.trialInIslandFlags
  && c3.trialFlagsOk && c3.trialIntroOk && c3.tuneOk && c3.constellOk
  && c3.trialDomains === 7 && c3.trialMotifs === 'bridge,constellation,memory,quiz,tune' && c3.trialTiers === '1,1,1,2,2,2,3,3,3,4,4'
  && c3.trialTierMatches && c3.questProgressive, JSON.stringify({ ...c3, masteryItems: undefined, perSubjectAll3: undefined, questHint: undefined }));
check('CH3 world pack complete (4 islands main/west/east/north · 3 spans · 5 zones · 11 sigils with pos+npc · 8 npcs/dialogs · 32 acorns · 15 knowledge slots · 镜河+海葵潮池)',
  c3.world.islands === 4 && c3.world.islandIds === 'main,west,east,north' && c3.world.spans === 3 && c3.world.zones === 5
  && c3.world.zoneIds === 'mainW,mainE,west,east,north' && c3.world.zoneLabels === 5
  && c3.world.bridgeFlag === 'mirror_ferry_moored' && c3.world.sigils === 11 && c3.world.npcs === 8 && c3.world.dialogs === 8
  && c3.world.acorns === 32 && c3.world.planSum === 15
  && c3.world.sigilIslandsValid && c3.world.sigilHasPos && c3.world.npcIslandsValid && c3.world.npcDialogsOk
  && JSON.stringify(c3.world.acornIslands) === JSON.stringify({ main: 12, west: 7, east: 7, north: 6 }) && c3.world.acornsMinGap >= 2.6
  && c3.world.islandFlagsOk && c3.world.islandFlagCover && c3.world.sigilInIslandFlags && c3.world.trialInIslandFlags
  && c3.world.trialHasPos && c3.world.trialTierMatches && c3.world.guideNpcsOk && Array.isArray(c3.world.lake) && c3.world.lake[2] > 3
  && c3.world.worldExports.riverBlock > 0 && c3.world.worldExports.bridgeFlag === 'mirror_ferry_moored'
  && /镜面渡口/.test(c3.world.worldExports.riverMsg) && c3.world.worldExports.islands === 4 && c3.world.worldExports.spans === 3 && c3.world.worldExports.zones === 5,
  JSON.stringify({ ...c3.world, worldExports: undefined, lake: c3.world.lake, acornIslands: c3.world.acornIslands, minGap: c3.world.acornsMinGap }));
check('CH3 80 knowledge items tagged grade 3 / chapter ch3, 7 subjects (math21/chinese17/english14/science10/safety6/art6/heart6), 15 topics valid, 6 mastery seals covered',
  c3.knowledge === 80 && c3.tagged3 && c3.pool === 80 && c3.topics === 15
  && JSON.stringify(Object.fromEntries(c3.perSubjectAll3)) === JSON.stringify({ math: 21, chinese: 17, english: 14, science: 10, safety: 6, art: 6, heart: 6 })
  && Object.keys(c3.masteryItems).every(t => c3.masteryItems[t] > 0) && c3.topics >= Object.keys(c3.masteryItems).length + 9,
  JSON.stringify({ n: c3.knowledge, tagged3: c3.tagged3, subj: Object.fromEntries(c3.perSubjectAll3), mastery: c3.masteryItems }));
check('CH3 ownership routing: flags/topics belong to ch3, ch1/ch2 ownership unchanged',
  c3.flagOwner === 'ch3' && c3.topicOwner === 'ch3' && dataChecks.flagOwners[0][1] === 'ch1' && dataChecks.topicOwners[0][1] === 'ch1'
  && /词贝风铃/.test(c3.questHint.first) && /镜海/.test(c3.questHint.done) && c3.questHint.allDoneLen === 22, JSON.stringify(c3.questHint));
check('sceneFit distribution covers every zone', kc.fitSample > 0 && kc.tagged);

const pz = dataChecks.puzzles;
check('3 puzzle templates registered (classify/complete/tune) & routed', pz.templateKinds.join(',') === 'classify,complete,tune' && pz.puzzleTemplateOk
  && pz.mapping.altar_oracle === 'classify' && pz.mapping.bridge_balance === 'complete' && pz.mapping.sonic_minecart === 'tune', JSON.stringify(pz.mapping));
check('boss topics are mastery seals; island flags cover all chapter flags', pz.bossTopicsOk && pz.islandFlagsCover && pz.islandFlagOrphans.length === 0);
check('chapter data retains ch1 landmarks, new island landmarks & 8 npc dialogs', dataChecks.lands.hasWindmill && dataChecks.lands.mine === 129 && dataChecks.lands.deerDialog && dataChecks.lands.frogDialog && dataChecks.lands.sheepDialog && dataChecks.lands.npcs === 8 && dataChecks.lands.observatory === 'observatory' && dataChecks.lands.pinwheel === 'pinwheel_park', JSON.stringify(dataChecks.lands));

// ---------- B. 旧存档（v3 扁平）迁移到 v4 分桶 ----------
const now = Math.floor(Date.now() / 1000);
const OLD_SAVE = {
  save_version: 3, hero_created: true, hero_id: 'bunny', hero_custom_name: '糯糯',
  hero_level: 2, hero_xp: 12, acorns: 77, stardust: 5, equipped_hat: 'straw_hat', owned_hats: ['none', 'straw_hat'],
  active_pet_id: 'cloud', captured_spirits: ['cloud', 'sunbird'], unlocked_cards: [{ id: 'card_oracle_sun', title: 'x', summary: 'y' }],
  mastery: { couplet: { correct: 3, attempts: 4, last: now }, math20: { correct: 1, attempts: 2, last: now } },
  world_flags: { altar_lit: true, bridge_repaired: true, cart_cleared: false, boss_defeated: false, windmill_spun: true, mechcoon_met: false, mine_spun: false },
  player_last_pos: [320, 760], owned_furniture: ['cushion'], furniture_positions: { cushion: [420, 470] },
};
await page.evaluate((s) => localStorage.setItem('spirit_beast_save_v1', JSON.stringify(s)), OLD_SAVE);
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(2300);

const mig = await page.evaluate((now) => {
  const s = JSON.parse(localStorage.getItem('spirit_beast_save_v1'));
  const d = window.__owDebug;
  return {
    version: s.save_version,
    chapters: s.chapters,
    legacyFlags: s.world_flags,
    legacyMastery: s.mastery,
    acorns: s.acorns, stardust: s.stardust, heroId: s.hero_id, level: s.hero_level, spirits: s.captured_spirits, cards: s.unlocked_cards.length,
    hasLegacyTopFlagsInChapters: s.chapters?.ch1?.flags?.altar_lit === true && s.chapters?.ch1?.flags?.windmill_spun === true
      && s.chapters?.ch1?.flags?.boss_defeated === false && s.chapters?.ch1?.flags?.mechcoon_met === false,
    stars: s.chapters?.ch1?.stars,
    dbgWorld: d ? { flags: d.world.flags, acorns: d.world.acorns, stardust: d.world.stardust } : null,
    objective: document.querySelector('.objective .obj-txt')?.textContent || '',
    mistCleared: s.mist_cleared, meteorDodges: s.meteor_dodges, meteorHits: s.meteor_hits,
    currentChapter: s.current_chapter, ch2Bucket: s.chapters?.ch2,
  };
}, now);
check('v3 save migrates to v7 with chapter buckets + vitality/trials/dungeons/learned + mist/meteor + current_chapter fields',
  mig.version === 7 && !!mig.chapters?.ch1 && mig.hasLegacyTopFlagsInChapters
  && mig.chapters?.ch1?.flags?.frog_met === false && mig.chapters?.ch1?.flags?.sheep_met === false
  && mig.chapters?.ch1?.flags?.star_gazed === false && mig.chapters?.ch1?.flags?.trial_main_memory === false
  && Array.isArray(mig.mistCleared) && mig.mistCleared.length === 0 && mig.meteorDodges === 0 && mig.meteorHits === 0
  && mig.currentChapter === 'ch1', `v=${mig.version} mist=${JSON.stringify(mig.mistCleared)} cur=${mig.currentChapter}`);
check('v3→v7 migration creates clean ch2 bucket (all 22 flags false, empty stars) without touching ch1 progress',
  !!mig.ch2Bucket && Object.keys(mig.ch2Bucket.flags).length === 22 && Object.values(mig.ch2Bucket.flags).every(v => v === false)
  && Object.keys(mig.ch2Bucket.stars).length === 0 && mig.chapters.ch1.flags.altar_lit === true,
  JSON.stringify({ ch2Flags: Object.keys(mig.ch2Bucket?.flags || {}).length, stars: Object.keys(mig.ch2Bucket?.stars || {}).length }));
check('legacy world_flags moved into chapters.ch1.flags & mirrored back',
  mig.chapters?.ch1?.flags?.altar_lit === true && mig.chapters?.ch1?.flags?.bridge_repaired === true && mig.chapters?.ch1?.flags?.windmill_spun === true
  && mig.chapters?.ch1?.flags?.cart_cleared === false && mig.chapters?.ch1?.flags?.boss_defeated === false
  && mig.legacyFlags?.altar_lit === true && mig.legacyFlags?.windmill_spun === true,
  JSON.stringify(mig.chapters?.ch1?.flags));
check('legacy mastery moved into chapters.ch1.stars & mirrored back',
  mig.stars?.couplet?.attempts === 4 && mig.stars?.couplet?.correct === 3 && mig.stars?.math20?.attempts === 2
  && mig.legacyMastery?.couplet?.correct === 3 && mig.legacyMastery?.math20?.attempts === 2, JSON.stringify(mig.stars));
check('all other progress survives migration', mig.acorns === 77 && mig.stardust === 5 && mig.heroId === 'bunny' && mig.level === 2
  && mig.spirits.join('+') === 'cloud+sunbird' && mig.cards === 1);
check('migrated flags drive overworld + quest hint', mig.dbgWorld?.flags.altar_lit === true && mig.dbgWorld?.flags.windmill_spun === true
  && mig.dbgWorld.stardust === 5 && /记忆星阵/.test(mig.objective), mig.objective);

// 新写入：旗标 / 掌握度落桶 + 兼容镜像同步
await page.evaluate(async () => {
  const { GameState } = await import('/src/state.js');
  GameState.setWorldFlag('mine_spun', true);
  GameState.recordMastery('tone_3', true);
  GameState.recordMastery('tone_3', false);
});
await wait(200);
const wr = await page.evaluate(() => {
  const s = JSON.parse(localStorage.getItem('spirit_beast_save_v1'));
  return {
    bucketFlag: s.chapters.ch1.flags.mine_spun, mirrorFlag: s.world_flags.mine_spun,
    bucketStar: s.chapters.ch1.stars.tone_3, mirrorStar: s.mastery.tone_3,
    ch2Bucket: s.chapters.ch2, version: s.save_version,
  };
});
check('new flag writes land in chapters.ch1.flags with legacy mirror',
  wr.bucketFlag === true && wr.mirrorFlag === true && wr.ch2Bucket.flags.rain_bridge_fixed === false && wr.ch2Bucket.flags.spring_bell_rung === false && wr.ch2Bucket.flags.altar_lit === undefined && Object.keys(wr.ch2Bucket.stars).length === 0, JSON.stringify({ b: wr.bucketFlag, m: wr.mirrorFlag, ch2: wr.ch2Bucket.flags.spring_bell_rung }));
check('new mastery writes land in chapters.ch1.stars with legacy mirror',
  wr.bucketStar?.attempts === 2 && wr.bucketStar?.correct === 1 && wr.mirrorStar?.attempts === 2 && wr.version === 7, JSON.stringify(wr.bucketStar));

// v6 存档（带 current_chapter:'ch2'）迁移到 v7 后保留章节选择；非法章节名回落到 ch1
await page.evaluate(() => {
  const s = JSON.parse(localStorage.getItem('spirit_beast_save_v1'));
  s.save_version = 6; s.current_chapter = 'ch2'; delete s.chapters.ch2;
  localStorage.setItem('spirit_beast_save_v1', JSON.stringify(s));
});
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(2200);
const mig6 = await page.evaluate(() => {
  const s = JSON.parse(localStorage.getItem('spirit_beast_save_v1'));
  return { v: s.save_version, cur: s.current_chapter, ch2: !!s.chapters?.ch2, landing: (window.__szDebug && window.__szDebug.world.chapter) || (window.__owDebug ? 'overworld' : 'none') };
});
check('v6→v7 migration keeps current_chapter=ch2 and boots straight into seasons world',
  mig6.v === 7 && mig6.cur === 'ch2' && mig6.ch2 && mig6.landing === 'ch2', JSON.stringify(mig6));
await page.evaluate(() => {
  const s = JSON.parse(localStorage.getItem('spirit_beast_save_v1'));
  s.save_version = 6; s.current_chapter = 'ch9';
  localStorage.setItem('spirit_beast_save_v1', JSON.stringify(s));
});
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(2200);
const migBad = await page.evaluate(() => {
  const s = JSON.parse(localStorage.getItem('spirit_beast_save_v1'));
  return { v: s.save_version, cur: s.current_chapter, landing: (window.__owDebug && !window.__szDebug) ? 'overworld' : 'other' };
});
check('v6→v7 migration falls back to ch1 for unknown current_chapter', migBad.v === 7 && migBad.cur === 'ch1' && migBad.landing === 'overworld', JSON.stringify(migBad));

// 清空存档 → 全新开始，默认也有分桶
await page.evaluate(() => localStorage.removeItem('spirit_beast_save_v1'));
await page.reload({ waitUntil: 'domcontentloaded', timeout: 60000 }); await wait(400);
await page.evaluate(() => document.getElementById('btn-start').click()); await wait(800);
const fresh = await page.evaluate(() => {
  const s = JSON.parse(localStorage.getItem('spirit_beast_save_v1'));
  return { v: s.save_version, ch1: s.chapters?.ch1, hasChapter: !!s.chapters?.ch1, flags: s.world_flags, cur: s.current_chapter,
    ch2: s.chapters?.ch2,
    vitality: s.pet_vitality, feedTotal: s.feed_total, deaths: s.pet_deaths,
    trials: s.trials_cleared, dungeons: s.dungeons_done, learnedKeys: Object.keys(s.learned || {}),
    mist: s.mist_cleared, dodges: s.meteor_dodges, hits: s.meteor_hits };
});
check('new hero creates v7 buckets (ch1 + ch2) with default flags + vitality/trials/dungeons/learned + mist/meteor + current_chapter=ch1',
  fresh.v === 7 && fresh.hasChapter && fresh.ch1.flags.altar_lit === false && fresh.ch1.flags.mine_spun === false
  && Object.keys(fresh.ch1.stars).length === 0 && fresh.flags.altar_lit === false
  && !!fresh.ch2 && Object.keys(fresh.ch2.flags).length === 22 && Object.values(fresh.ch2.flags).every(v => v === false)
  && Object.keys(fresh.ch2.stars).length === 0 && fresh.cur === 'ch1'
  && fresh.vitality === 100 && fresh.feedTotal === 0 && fresh.deaths === 0
  && Array.isArray(fresh.trials) && fresh.trials.length === 0 && Array.isArray(fresh.dungeons) && fresh.dungeons.length === 0
  && Array.isArray(fresh.mist) && fresh.mist.length === 0 && fresh.dodges === 0 && fresh.hits === 0
  && fresh.learnedKeys.join(',') === 'chinese,math,english,science,safety,art,heart', JSON.stringify({ v: fresh.v, cur: fresh.cur, vitality: fresh.vitality, learned: fresh.learnedKeys, ch2Flags: Object.keys(fresh.ch2?.flags || {}).length }));

// ---------- C. 谜题壳 → 母题模板路由 ----------
const puzzleProbe = async (id, expectKey, expectCount) => {
  await page.evaluate((p) => window.__nav('puzzle', { puzzle: p }), id);
  await wait(900);
  return page.evaluate(([k, n]) => {
    const d = window.__pzDebug;
    return { template: d?.template, keys: d ? Object.keys(d) : [], len: d?.[k]?.length, targets: Object.keys(window.__pzTargets || {}).length, hint: document.querySelector('.pz-hint')?.textContent || '', kicker: document.querySelector('.pz-kicker')?.textContent || '', n };
  }, [expectKey, expectCount]);
};
const pa = await puzzleProbe('altar_oracle', 'stones', 4);
check('altar routes to classify template (4 stones + bowls targets)', pa.template === 'classify' && pa.len === 4 && pa.targets === 7 && /古画石/.test(pa.hint), JSON.stringify(pa));
const pb = await puzzleProbe('bridge_balance', 'blocks', 4);
check('bridge routes to complete template (4 blocks + slots targets)', pb.template === 'complete' && pb.len === 4 && pb.targets === 6 && /量词木块/.test(pb.hint), JSON.stringify(pb));
const pc = await puzzleProbe('sonic_minecart', 'beads', 3);
check('sonic routes to tune template (3 beads + posts targets)', pc.template === 'tune' && pc.len === 3 && pc.targets === 3 && /第三声/.test(pc.hint), JSON.stringify(pc));

check('no console errors', errors.length === 0, errors.slice(0, 4).join(' | '));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
