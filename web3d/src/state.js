// 灵兽奇境 3D · 全局状态层（GameState 的 JS 等价实现）
// 存档 localStorage 替代 user:// 文件；掌握度公式、版本迁移、奖励逻辑逐字迁移。
// v4 起按章节分桶：chapters: { ch1: { flags, stars } }；顶层 world_flags / mastery 作为兼容镜像保留，
// 旧存档（v1~v3，扁平字段）读档时自动迁移进 ch1 桶，不丢进度。
// v5 加入灵兽活力 / 喂养 / 试炼与副本记录；v6 加入探索难关记录（拦路星雾驱散、星陨躲避/命中）；
// v7（v8 四时原野世界接入）加入 current_chapter（当前所在章节：ch1 晨曦群岛 / ch2 四时原野 / ch3 镜海词湾）。
// v10 起 ch3 并入 CHAPTERS：分桶由 defaultChapters() 自动补齐 chapters.ch3，旧 v7 存档读入不变。
import { HERO_CATALOG } from './core/catalogs.js';
import { KNOWLEDGE_CARDS, questHint } from './chapters/ch1.js';
import { CHAPTERS, CURRENT_CHAPTER, ALL_MASTERY_TOPICS, chapterOfFlag, chapterOfTopic } from './chapters/index.js';

const SAVE_KEY = 'spirit_beast_save_v1';
const SAVE_VERSION = 7;

function defaultChapters() {
  const out = {};
  for (const ch of CHAPTERS) out[ch.id] = { flags: { ...ch.flags }, stars: {} };
  return out;
}

function defaults() {
  return {
    hero_created: false,
    hero_id: 'fox',
    hero_custom_name: '阿墨',
    hero_level: 1,
    hero_xp: 0,
    acorns: 30,
    stardust: 0,
    equipped_hat: 'none',
    owned_hats: ['none'],
    active_pet_id: 'firefly',
    captured_spirits: ['firefly'],
    unlocked_cards: [],
    mastery: {},
    chapters: defaultChapters(),
    current_chapter: 'ch1',
    player_last_pos: [360, 560],
    owned_furniture: ['cushion'],
    furniture_positions: { cushion: [420, 470] },
    // v5：灵兽活力（靠知识喂养）、主线试炼 / 副本记录
    pet_vitality: 100,
    feed_total: 0,
    pet_deaths: 0,
    trials_cleared: [],
    dungeons_done: [],
    learned: { chinese: 0, math: 0, english: 0, science: 0, safety: 0, art: 0, heart: 0 },
    // v6：探索难关（拦路星雾驱散记录 / 星陨躲避与命中次数）
    mist_cleared: [],
    meteor_dodges: 0,
    meteor_hits: 0,
  };
}
const DOMAIN_IDS = ['chinese', 'math', 'english', 'science', 'safety', 'art', 'heart'];
function cleanLearned(raw) {
  const out = {};
  for (const k of DOMAIN_IDS) out[k] = Math.max(0, Math.floor(Number(raw && raw[k]) || 0));
  return out;
}

class GameStateClass {
  constructor() { this.data = defaults(); this.listeners = new Set(); }

  on(fn) { this.listeners.add(fn); return () => this.listeners.delete(fn); }
  emit() { this.listeners.forEach(fn => fn(this.data)); }

  // 顶层字段代理，方便按原写法访问 GameState.acorns 等
  get hero_created() { return this.data.hero_created; }
  get hero_id() { return this.data.hero_id; }
  get hero_custom_name() { return this.data.hero_custom_name; }
  get acorns() { return this.data.acorns; }
  set acorns(v) { this.data.acorns = v; }
  get stardust() { return this.data.stardust; }
  setStardust(v) { this.data.stardust = Math.max(0, v | 0); }
  // 兼容视图：第一章的旗标桶（读写都落在 chapters.ch1.flags 上）
  get world_flags() { return this.data.chapters[CURRENT_CHAPTER].flags; }
  get chapters() { return this.data.chapters; }
  // 当前所在章节（'ch1' 晨曦群岛 / 'ch2' 四时原野 / 'ch3' 镜海词湾）；只接受已落地章节
  get active_chapter() { return this.data.current_chapter || CURRENT_CHAPTER; }
  set active_chapter(id) {
    const next = CHAPTERS.some(c => c.id === id) ? id : CURRENT_CHAPTER;
    if (this.data.current_chapter === next) return;
    this.data.current_chapter = next;
    this.save(); this.emit();
  }
  flagsOf(chapterId) { return this.getChapterState(chapterId).flags; }
  get mastery() { return this.data.mastery; }
  get captured_spirits() { return this.data.captured_spirits; }
  get active_pet_id() { return this.data.active_pet_id; }
  set active_pet_id(v) { this.data.active_pet_id = v; }
  get equipped_hat() { return this.data.equipped_hat; }
  set equipped_hat(v) { this.data.equipped_hat = v; }
  get owned_hats() { return this.data.owned_hats; }
  get owned_furniture() { return this.data.owned_furniture; }
  get furniture_positions() { return this.data.furniture_positions; }
  get unlocked_cards() { return this.data.unlocked_cards; }
  get hero_level() { return this.data.hero_level; }
  get hero_xp() { return this.data.hero_xp; }
  get pet_vitality() { return this.data.pet_vitality; }
  set pet_vitality(v) { this.data.pet_vitality = Math.max(0, Math.min(100, Number.isFinite(+v) ? +v : 100)); }
  get feed_total() { return this.data.feed_total | 0; }
  get pet_deaths() { return this.data.pet_deaths | 0; }
  get trials_cleared() { return this.data.trials_cleared; }
  get dungeons_done() { return this.data.dungeons_done; }
  get mist_cleared() { return this.data.mist_cleared; }
  get meteor_dodges() { return this.data.meteor_dodges | 0; }
  get meteor_hits() { return this.data.meteor_hits | 0; }

  // 章节桶（缺省返回当前章节）：{ flags, stars }
  getChapterState(id = CURRENT_CHAPTER) {
    return this.data.chapters[id] || (this.data.chapters[id] = { flags: {}, stars: {} });
  }

  // 换人仅修改形象与名字，已获得的伙伴、装备、进度都留在当前旅程。
  changeHero(id, name) {
    if (!this.hero_created || !Object.hasOwn(HERO_CATALOG, id)) return;
    this.data.hero_id = id;
    this.data.hero_custom_name = name.trim() || HERO_CATALOG[id].name;
    this.save();
    this.emit();
  }

  createNewHero(chosenId, customName) {
    const meta = HERO_CATALOG[chosenId] || HERO_CATALOG.fox;
    const id = HERO_CATALOG[chosenId] ? chosenId : 'fox';
    const name = (customName || '').trim() || meta.name;
    Object.assign(this.data, {
      hero_created: true, hero_id: id, hero_custom_name: name,
      hero_level: 1, hero_xp: 0, acorns: 35, stardust: 0,
      equipped_hat: 'none', owned_hats: ['none'],
      active_pet_id: meta.starterPet, captured_spirits: [meta.starterPet],
      unlocked_cards: [], mastery: {},
      chapters: defaultChapters(),
      current_chapter: CURRENT_CHAPTER,
      player_last_pos: [320, 760],
      owned_furniture: ['cushion'], furniture_positions: { cushion: [420, 470] },
      pet_vitality: 100, feed_total: 0, pet_deaths: 0, trials_cleared: [], dungeons_done: [], learned: cleanLearned({}),
      mist_cleared: [], meteor_dodges: 0, meteor_hits: 0,
    });
    this.save(); this.emit();
  }

  // 知识喂养灵兽：答对知识问答 / 解谜 / 试炼星门 / 副本 / Boss 时补充活力，广播事件供当前场景播进食动画
  feedVitality(amount, source = 'knowledge') {
    const gain = Math.max(0, Math.round(+amount || 0));
    if (!gain) return 0;
    const cur = Math.max(0, Math.min(100, +(this.data.pet_vitality ?? 100)));
    const next = Math.min(100, cur + gain);
    const real = next - cur;
    this.data.pet_vitality = next;
    if (real > 0) this.data.feed_total = (this.data.feed_total | 0) + real;
    this.save(); this.emit();
    try { window.dispatchEvent(new CustomEvent('sbw:feed', { detail: { gain: real, want: gain, source, vitality: next } })); } catch (e) {}
    return real;
  }

  setVitality(v) {
    this.data.pet_vitality = Math.max(0, Math.min(100, Number.isFinite(+v) ? +v : 100));
    this.save(); this.emit();
    return this.data.pet_vitality;
  }

  // 活力耗尽（饥饿晕倒）：扣一半星尘结晶与 20% 橡果、活力回到 60；主线进度 / 星印 / 灵兽伙伴全部保留
  applyCollapse() {
    const dust = Math.max(0, this.data.stardust | 0), acorns = Math.max(0, this.data.acorns | 0);
    const lostDust = Math.floor(dust / 2), lostAcorns = Math.floor(acorns * 0.2);
    this.data.stardust = dust - lostDust;
    this.data.acorns = acorns - lostAcorns;
    this.data.pet_deaths = (this.data.pet_deaths | 0) + 1;
    this.data.pet_vitality = 60;
    this.save(); this.emit();
    return { lostDust, lostAcorns, deaths: this.data.pet_deaths, vitality: 60 };
  }

  // 七领域学习计数：答对知识题 / 通过星门 / 副本 / 谜题 / Boss 时累加（成长页与称号用）
  recordLearn(domain, n = 1) {
    if (!DOMAIN_IDS.includes(domain)) return 0;
    const add = Math.max(0, Math.round(+n || 0));
    if (!add) return this.data.learned[domain];
    this.data.learned[domain] = (this.data.learned[domain] | 0) + add;
    this.save(); this.emit();
    return this.data.learned[domain];
  }
  get learned() { return this.data.learned; }

  addTrialClear(id) {
    if (!id || this.data.trials_cleared.includes(id)) return false;
    this.data.trials_cleared.push(id);
    this.save(); this.emit();
    return true;
  }

  addDungeonDone(id) {
    if (!id || this.data.dungeons_done.includes(id)) return false;
    this.data.dungeons_done.push(id);
    this.save(); this.emit();
    return true;
  }

  // v6：驱散拦路星雾（每处只记一次）/ 星陨躲避与命中统计
  addMistCleared(id) {
    if (!id || this.data.mist_cleared.includes(id)) return false;
    this.data.mist_cleared.push(id);
    this.save(); this.emit();
    return true;
  }
  addMeteorDodge() {
    this.data.meteor_dodges = (this.data.meteor_dodges | 0) + 1;
    this.save(); this.emit();
    return this.data.meteor_dodges;
  }
  addMeteorHit() {
    this.data.meteor_hits = (this.data.meteor_hits | 0) + 1;
    this.save(); this.emit();
    return this.data.meteor_hits;
  }

  addRewards(acornGain, xpGain, cardId = null) {
    this.data.acorns += acornGain;
    this.data.hero_xp += xpGain;
    while (this.data.hero_xp >= this.data.hero_level * 50) {
      this.data.hero_xp -= this.data.hero_level * 50;
      this.data.hero_level += 1;
    }
    if (cardId && KNOWLEDGE_CARDS[cardId]) {
      const card = { ...KNOWLEDGE_CARDS[cardId] };
      if (!this.data.unlocked_cards.some(c => c.id === card.id)) this.data.unlocked_cards.push(card);
    }
    this.save(); this.emit();
  }

  // 答对散落知识小问答得到的收集物「星尘结晶」
  addStardust(n = 1) {
    const gain = Number.isFinite(+n) ? Math.floor(+n) : 1;
    this.data.stardust = Math.max(0, (this.data.stardust | 0) + gain);
    this.save(); this.emit();
    return this.data.stardust;
  }

  // 掌握度：写入星印所属章节桶 chapters[ch].stars，同时更新顶层兼容镜像 mastery
  recordMastery(topic, correct) {
    if (!(topic in ALL_MASTERY_TOPICS)) return;
    const chId = chapterOfTopic(topic) || CURRENT_CHAPTER;
    const bucket = this.data.chapters[chId] || (this.data.chapters[chId] = { flags: {}, stars: {} });
    const e = bucket.stars[topic] || { correct: 0, attempts: 0, last: 0 };
    e.attempts = (e.attempts | 0) + 1;
    if (correct) e.correct = (e.correct | 0) + 1;
    e.last = Math.floor(Date.now() / 1000);
    bucket.stars[topic] = e;
    this.data.mastery[topic] = e;
    this.save(); this.emit();
  }

  getMastery(topic) {
    const e = this.data.mastery[topic];
    if (!e) return 0;
    const attempts = Math.max(1, e.attempts | 0);
    const correct = Math.min(Math.max(e.correct | 0, 0), attempts);
    const accuracy = correct / attempts;
    const confidence = Math.min(Math.max(attempts / 4, 0), 1);
    let recency = 1;
    if (e.last > 0) {
      const days = Math.max(0, Math.floor(Date.now() / 1000) - e.last) / 86400;
      recency = Math.min(Math.max(1 - days * 0.08, 0.45), 1);
    }
    return Math.min(Math.max(accuracy * confidence * recency, 0), 1);
  }

  getMasteryStars(topic) {
    const m = this.getMastery(topic);
    if (m >= 0.8) return 3;
    if (m >= 0.5) return 2;
    if (m > 0) return 1;
    return 0;
  }

  masteryDamageMult(topic) { return 0.75 + this.getMastery(topic) * 0.6; }

  captureSpirit(id) {
    if (!this.data.captured_spirits.includes(id)) this.data.captured_spirits.push(id);
    this.data.active_pet_id = id;
    this.save(); this.emit();
  }

  // 结识新灵兽伙伴：只加入图鉴/伙伴列表，不强行替换当前出战宠物（返回是否为新伙伴）
  discoverSpirit(id) {
    if (this.data.captured_spirits.includes(id)) return false;
    this.data.captured_spirits.push(id);
    this.save(); this.emit();
    return true;
  }

  // 旗标写入所属章节桶（第一章旗标 → chapters.ch1.flags）
  setWorldFlag(flag, val = true, chapterId = null) {
    const chId = chapterId || chapterOfFlag(flag);
    const bucket = this.data.chapters[chId] || (this.data.chapters[chId] = { flags: {}, stars: {} });
    bucket.flags[flag] = val;
    this.save(); this.emit();
  }

  questHint() { return questHint(this.world_flags); }

  save() {
    try {
      // 兼容镜像：world_flags 始终等于第一章节桶的旗标，旧测试 / 旧存档可继续读取
      const payload = { save_version: SAVE_VERSION, ...this.data, world_flags: this.world_flags, mastery: this.data.mastery };
      localStorage.setItem(SAVE_KEY, JSON.stringify(payload));
    } catch (e) { /* 隐私模式下 localStorage 不可用，静默降级为内存存档 */ }
  }

  load() {
    let raw;
    try { raw = localStorage.getItem(SAVE_KEY); } catch (e) { return; }
    if (!raw) return;
    let parsed;
    try { parsed = JSON.parse(raw); } catch (e) { return; }
    if (!parsed || typeof parsed !== 'object') return;
    let version = Number(parsed.save_version ?? 1);
    if (!Number.isFinite(version) || version < 1) version = 1;
    if (version > SAVE_VERSION) version = SAVE_VERSION;
    const needsUpgrade = version < SAVE_VERSION;
    parsed = this.migrate(parsed, version);
    const d = defaults();
    const str = (v, f) => (typeof v === 'string' ? v : f);
    const int = (v, f) => (Number.isFinite(+v) ? Math.floor(+v) : f);
    const arr = (v, f) => (Array.isArray(v) && v.length ? v.map(String) : f.slice());

    // 1) 章节分桶：默认值 ← 新结构 parsed.chapters
    const chapters = defaultChapters();
    const rawCh = (parsed.chapters && typeof parsed.chapters === 'object') ? parsed.chapters : {};
    for (const ch of CHAPTERS) {
      const bucket = chapters[ch.id];
      const src = rawCh[ch.id];
      if (src && typeof src === 'object') {
        if (src.flags && typeof src.flags === 'object') {
          for (const k of Object.keys(bucket.flags)) if (k in src.flags) bucket.flags[k] = !!src.flags[k];
        }
        bucket.stars = this.safeStars(src.stars, ch.id);
      }
    }
    // 2) 旧存档 / 兼容镜像回填：扁平 world_flags → ch1.flags（旧存档迁移 & 外部注入都走这里）
    const legacyFlags = (parsed.world_flags && typeof parsed.world_flags === 'object') ? parsed.world_flags : {};
    const ch1Flags = chapters[CURRENT_CHAPTER].flags;
    for (const k of Object.keys(legacyFlags)) ch1Flags[k] = !!legacyFlags[k];
    // 3) 旧扁平 mastery → 对应章节桶的 stars
    const legacyStars = this.safeStars(parsed.mastery, null);
    for (const [topic, e] of Object.entries(legacyStars)) {
      const cid = chapterOfTopic(topic) || CURRENT_CHAPTER;
      if (!chapters[cid]) chapters[cid] = { flags: {}, stars: {} };
      chapters[cid].stars[topic] = e;
    }
    // 4) 顶层 mastery 镜像（跨章节聚合）
    const mastery = {};
    for (const bucket of Object.values(chapters)) {
      for (const [t, e] of Object.entries(bucket.stars || {})) mastery[t] = e;
    }

    this.data = {
      hero_created: !!parsed.hero_created,
      hero_id: str(parsed.hero_id, 'fox'),
      hero_custom_name: str(parsed.hero_custom_name, '阿墨'),
      hero_level: Math.max(1, int(parsed.hero_level, 1)),
      hero_xp: Math.max(0, int(parsed.hero_xp, 0)),
      acorns: Math.max(0, int(parsed.acorns, 30)),
      stardust: Math.max(0, int(parsed.stardust, 0)),
      equipped_hat: str(parsed.equipped_hat, 'none'),
      owned_hats: arr(parsed.owned_hats, ['none']),
      active_pet_id: str(parsed.active_pet_id, 'firefly'),
      captured_spirits: arr(parsed.captured_spirits, ['firefly']),
      unlocked_cards: Array.isArray(parsed.unlocked_cards) ? parsed.unlocked_cards.filter(c => c && typeof c === 'object') : [],
      mastery,
      chapters,
      current_chapter: CHAPTERS.some(c => c.id === parsed.current_chapter) ? parsed.current_chapter : CURRENT_CHAPTER,
      player_last_pos: Array.isArray(parsed.player_last_pos) && parsed.player_last_pos.length >= 2 ? parsed.player_last_pos : d.player_last_pos,
      owned_furniture: arr(parsed.owned_furniture, ['cushion']),
      furniture_positions: (parsed.furniture_positions && typeof parsed.furniture_positions === 'object') ? parsed.furniture_positions : d.furniture_positions,
      pet_vitality: Math.max(0, Math.min(100, Number.isFinite(+parsed.pet_vitality) ? +parsed.pet_vitality : 100)),
      feed_total: Math.max(0, int(parsed.feed_total, 0)),
      pet_deaths: Math.max(0, int(parsed.pet_deaths, 0)),
      trials_cleared: Array.isArray(parsed.trials_cleared) ? parsed.trials_cleared.map(String) : [],
      dungeons_done: Array.isArray(parsed.dungeons_done) ? parsed.dungeons_done.map(String) : [],
      learned: cleanLearned(parsed.learned),
      mist_cleared: Array.isArray(parsed.mist_cleared) ? parsed.mist_cleared.map(String) : [],
      meteor_dodges: Math.max(0, int(parsed.meteor_dodges, 0)),
      meteor_hits: Math.max(0, int(parsed.meteor_hits, 0)),
    };
    // 旧版本读档后立刻回写为当前格式（v3 → v4 分桶迁移落盘，避免下次再迁移）
    if (needsUpgrade) this.save();
  }

  migrate(data, fromVersion) {
    const r = { ...data };
    if (fromVersion <= 1 && !('save_version' in r)) r.save_version = 2;
    if (fromVersion <= 2 && !('mastery' in r)) r.mastery = {};
    if (fromVersion <= 3) {
      // v3 → v4：扁平 world_flags / mastery 搬进第一章桶（缺失时才建，已有 chapters 则保留）
      if (!r.chapters || typeof r.chapters !== 'object') {
        r.chapters = {
          [CURRENT_CHAPTER]: {
            flags: { ...(r.world_flags && typeof r.world_flags === 'object' ? r.world_flags : {}) },
            stars: { ...(r.mastery && typeof r.mastery === 'object' ? r.mastery : {}) },
          },
        };
      }
      r.save_version = 4;
    }
    if (fromVersion <= 4) {
      // v4 → v5：新增灵兽活力 / 喂养统计 / 试炼与副本记录（缺省走默认值）
      r.save_version = 5;
    }
    if (fromVersion <= 5) {
      // v5 → v6：新增探索难关记录（拦路星雾驱散 / 星陨躲避与命中；缺省走默认值）
      r.save_version = 6;
    }
    if (fromVersion <= 6) {
      // v6 → v7：新增当前章节（缺省回到第一章晨曦群岛）
      if (!CHAPTERS.some(c => c.id === r.current_chapter)) r.current_chapter = CURRENT_CHAPTER;
      r.save_version = 7;
    }
    return r;
  }

  // 校验掌握度记录；chapterId 非空时只保留归属该章节星印的条目
  safeStars(raw, chapterId = null) {
    if (!raw || typeof raw !== 'object') return {};
    const out = {};
    for (const k of Object.keys(raw)) {
      if (!(k in ALL_MASTERY_TOPICS)) continue;
      if (chapterId && chapterOfTopic(k) !== chapterId) continue;
      const e = raw[k];
      if (!e || typeof e !== 'object') continue;
      const attempts = Math.min(Math.max(Math.floor(+e.attempts || 0), 0), 100000);
      out[k] = {
        correct: Math.min(Math.max(Math.floor(+e.correct || 0), 0), attempts),
        attempts,
        last: Math.max(0, Math.floor(+e.last || 0)),
      };
    }
    return out;
  }

  reset() { this.data = defaults(); try { localStorage.removeItem(SAVE_KEY); } catch (e) {} this.emit(); }
}

export const GameState = new GameStateClass();
GameState.load();
