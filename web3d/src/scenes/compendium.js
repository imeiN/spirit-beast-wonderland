// 星图 / 图鉴：双页画册面板
// - 星图（默认）：当前章节星座（6 枚星印亮暗 + 掌握度详情）、岛屿探索进度、云海更远处的章节锁定提示
// - 图鉴：灵兽伙伴卡册 + 学习成长 + 知识印记
import { GameState } from '../state.js';
import { Audio } from '../audio.js';
import { SPIRIT_CATALOG, DOMAINS, heroRank } from '../data.js';
import { islandSeal, spiritViewer } from '../ui/atlas.js';
import { CHAPTERS, CONTENT_CHAPTERS, CHAPTER_BLUEPRINTS, chapterList } from '../chapters/index.js';

// 已落地章节 → 场景路由（ch1 为 overworld，其余走群岛场景）
const SCENE_OF = { ch1: 'overworld', ch2: 'seasons', ch3: 'mirror' };
const sceneOf = (id) => SCENE_OF[id] || 'overworld';
import { knowledgePool } from '../knowledge.js';
import { applyTheme } from '../layout.js';
import { clearUI, uiRoot } from '../ui.js';


const ISLAND_ICON = { main: '🌿', west: '🌸', east: '⚙️', north: '💧', south: '🌼' };
const CN_NUM = ['零', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
const LOCKED_HINT = [
  '听说它提着小灯笼，住在林间小路旁。',
  '它最爱看别人修桥盖房子，说不定就在河边。',
  '软乎乎的云朵精灵，喜欢听好听的句子。',
  '森林北边迷雾里藏着一位会发光的朋友。',
  '矿山前哨站传来齿轮声，那儿有位算术高手。',
];

// 第一章星座的星位（viewBox 720×272 内的折线星座：左低右高，像一串连起来的星星）
const STAR_POS = {
  oracle_shape: [104, 196],
  compound_char: [220, 100],
  measure_word: [338, 176],
  couplet: [452, 88],
  tone_3: [566, 174],
  math20: [662, 92],
};

function cnOrder(n) { return CN_NUM[n] || String(n); }
function shortTopic(label) { return String(label || '').split(' · ')[0]; }

export function CompendiumScene(ctx, params = {}) {
  const { stage, navigate } = ctx;
  let card;
  let activeTab = 'star';
  let viewer, mapObserver;
  const chapter = CHAPTERS.find(ch => ch.id === GameState.active_chapter) || CHAPTERS[0];
  const { mainline: MAINLINE, trials: TRIALS, dungeons: DUNGEONS } = chapter;

  function build() {
    applyTheme(stage, 'compendium');
    stage.camera.position.set(0, 5, 12); stage.camera.lookAt(0, 1.5, 0);
    clearUI();

    const captured = GameState.captured_spirits.length;
    const total = Object.keys(SPIRIT_CATALOG).length;
    const markCount = GameState.unlocked_cards.length;
    const topicKeys = Object.keys(chapter.mastery);
    const starPositions = Object.values(STAR_POS);
    const starsOf = (k) => GameState.getMasteryStars(k);
    const litCount = topicKeys.filter(k => starsOf(k) > 0).length;
    const starSum = topicKeys.reduce((n, k) => n + starsOf(k), 0);
    const flagKeys = chapter.mainline.map(m => m.flag);
    const doneFlags = flagKeys.filter(f => !!(GameState.getChapterState(chapter.id).flags || {})[f]).length;

    card = document.createElement('div');
    card.className = 'compendium starmap';
    card.innerHTML = `
      <div class="cp-head">
        <div class="cp-title"><span class="cp-title-main"></span><small class="cp-sub"></small></div>
        <div class="cp-head-right">
          <div class="cp-tabs" role="tablist" aria-label="星图与图鉴">
            <button class="cp-tab" data-tab="star" role="tab">星图</button>
            <button class="cp-tab" data-tab="codex" role="tab">图鉴</button>
          </div>
          <button class="btn ghost" id="cp-back">回到群岛</button>
        </div>
      </div>
      <div class="cp-panels">
        <div class="sm-wrap" data-panel="star"></div>
        <div class="cp-body" data-panel="codex" hidden></div>
      </div>`;
    uiRoot().appendChild(card);
    card.querySelector('#cp-back').onclick = () => { Audio.uiClick(); navigate(sceneOf(GameState.active_chapter)); };

    const mainEl = card.querySelector('.cp-title-main');
    const subEl = card.querySelector('.cp-sub');
    const starPanel = card.querySelector('[data-panel="star"]');
    const codexPanel = card.querySelector('[data-panel="codex"]');

    // ================= 星图页 =================
    const stars = topicKeys.map((k,i) => ({ k, label: chapter.mastery[k], n: starsOf(k), pos: STAR_POS[k] || starPositions[i] }));
    const bgDots = Array.from({ length: 30 }, (_, i) => {
      const x = ((i * 137 + 43) % 700) + 10;
      const y = ((i * 83 + 29) % 240) + 12;
      const r = 0.8 + ((i * 7) % 3) * 0.5;
      return `<circle class="sm-bgdot" cx="${x}" cy="${y}" r="${r}"></circle>`;
    }).join('');
    const segs = stars.slice(1).map((star,i) =>
      `<line class="sm-seg${stars[i].n && star.n ? ' lit' : ''}"></line>`);
    const starNodes = stars.map(({ k, label, n }) => {
      const lit = n > 0;
      const pips = '★'.repeat(n) + '☆'.repeat(3 - n);
      return `<g class="sm-star${lit ? ' lit' : ''}" data-topic="${k}" data-lit="${lit ? 1 : 0}" data-stars="${n}"
          tabindex="0" role="button" aria-label="${label}">
        <circle class="sm-glow" r="32"></circle>
        <circle class="sm-ring" r="14"></circle>
        <text class="sm-glyph" text-anchor="middle" dy="7">${lit ? '★' : '☆'}</text>
        <text class="sm-name" text-anchor="middle" y="41">${shortTopic(label)}</text>
        <text class="sm-pips" text-anchor="middle" y="58">${pips}</text>
      </g>`;
    }).join('');

    const islands = chapter.world.islands.map(is => {
      const fl = (chapter.islandFlags && chapter.islandFlags[is.id]) || [];
      const done = fl.filter(f => !!GameState.getChapterState(chapter.id).flags[f]).length;
      const full = fl.length > 0 && done === fl.length;
      return `<span class="sm-island${full ? ' done' : ''}" data-island="${is.id}" data-done="${done}" data-total="${fl.length}">
        ${chapter.id === 'ch1' ? ISLAND_ICON[is.id] : '◆'} ${is.name}<b>${done}/${fl.length}</b></span>`;
    }).join('');

    const allChapters = chapterList();
    const ch1Name = CHAPTERS[0].name;
    const liveCards = CHAPTERS.map(ch => {
      const kn = knowledgePool(ch.id).length;
      const flags = GameState.flagsOf(ch.id);
      const done = ch.mainline.filter(m => flags[m.flag]).length;
      const here = ch === chapter;
      const home = ch.id === 'ch1';
      const label = here ? '回到' + ch.name + ' →' : home ? '← 回晨曦群岛' : '跨过星图航线 →';
      return `<div class="port-card ${home ? 'sm-origin' : 'sm-live'}${here ? ' here' : ''}" data-chapter="${ch.id}" data-grade="${ch.grade || 1}" data-knowledge="${kn}" data-done="${done}">
        <div class="island-port">
          ${islandSeal(ch.id)}
          <div><small>第${cnOrder(ch.order)}章 · ${done}/${ch.mainline.length}</small>
          <strong>${ch.name}</strong>
          <button type="button" class="${home && here ? 'port-return' : 'sm-go'} ${!here && home ? 'sm-go-back' : ''}" data-go="${ch.id}" aria-label="${ch.name}，${label}">${label}</button></div>
        </div>
        <details><summary>岛屿介绍</summary><p>${ch.blurb}</p>
        <p><span class="sm-live-tag">${here ? '当前所在' : '可前往'}</span> · 主线 ${done}/${ch.mainline.length} 关 · ${ch.grade || 1} 年级 · 题库 ${kn} 条 · 星门 ${ch.trials.length} 座 · 副本 ${ch.dungeons.length} 个</p></details>
      </div>`;
    }).join('');
    // 内容就绪但世界待开放的章节（v9：第三章 镜海词湾）：绿框「内容已备」卡，暂不可前往
    const readyCards = CONTENT_CHAPTERS.map(ch => {
      const kn = knowledgePool(ch.id).length;
      return `<div class="sm-ready" data-chapter="${ch.id}" data-grade="${ch.grade}" data-knowledge="${kn}" data-status="content">
        <div class="sm-bp-top"><span class="sm-bp-order">第${cnOrder(ch.order)}章 · ${ch.grade} 年级</span><span class="sm-ready-tag">内容已备</span></div>
        <div class="sm-bp-name">${ch.name}<small>${ch.subtitle}</small></div>
        <div class="sm-bp-blurb">${ch.blurb}</div>
        <div class="sm-ready-hint">题库 ${kn} 条 · 主线 ${ch.mainline.length} 关 · 星门 ${ch.trials.length} 座 · 副本 ${ch.dungeons.length} 个<br>群岛世界待开放</div>
      </div>`;
    }).join('');
    const bpCards = CHAPTER_BLUEPRINTS.map(bp => {
      const prev = allChapters.find(c => c.id === bp.unlockAfter);
      const prevName = prev ? prev.name : ch1Name;
      return `<div class="sm-bp locked" data-chapter="${bp.id}" data-locked="1">
        <div class="sm-bp-top"><span class="sm-bp-order">第${cnOrder(bp.order)}章</span><span class="sm-bp-lock">🔒 尚未点亮</span></div>
        <div class="sm-bp-name">${bp.name}<small>${bp.subtitle}</small></div>
        <div class="sm-bp-blurb">${bp.blurb}</div>
        <div class="sm-bp-hint">完成「${prevName}」的星座后，这片云海会浮出新的群岛</div>
      </div>`;
    }).join('');

    starPanel.innerHTML = `
      <div class="island-route">${liveCards}</div>
      <div class="sm-top">
        <div class="sm-chapter live" data-chapter="${chapter.id}">
          <div class="sm-ch-kicker">第${cnOrder(chapter.order)}章 · ${chapter.subtitle}</div>
          <div class="sm-ch-name">${chapter.name}</div>
          <div class="sm-ch-blurb">${chapter.blurb}</div>
          <div class="sm-ch-stats">
            <span>星印 <b class="sm-lit">${litCount}</b>/${topicKeys.length}</span>
            <span>小星 <b>${starSum}</b>/${topicKeys.length * 3}</span>
            <span>探索 <b class="sm-explore">${doneFlags}</b>/${flagKeys.length}</span>
            <span>星尘 ✨ <b>${GameState.stardust}</b></span>
          </div>
          <div class="sm-islands">${islands}</div>

        </div>
        <details class="sm-legend"><summary>怎么看星图？</summary>
          <div class="lg-row"><span class="lg-dot lit"></span>亮起的星＝已经想明白的知识点主题</div>
          <div class="lg-row"><span class="lg-dot"></span>灰色虚星＝还没点亮，去岛上的机关或知识小问答找找它</div>
          <div class="lg-row"><span class="lg-dot pip"></span>每颗星最多 3 枚小星，代表掌握得有多稳</div>
        </details>
      </div>
      <div class="sm-sky">
        <div class="sm-sky-cap">天穹 · 万象星图 <span>点一颗星看看掌握得怎么样</span></div>
        <svg class="sm-svg" viewBox="0 0 720 272" role="group" aria-label="${chapter.name}星座">
          ${bgDots}
          ${segs.join('')}
          ${starNodes}
        </svg>
      </div>
      <div class="sm-detail">
        <div class="sd-main">
          <span class="sd-dot"></span>
          <span class="sd-name"></span>
          <span class="sd-stars"></span>
          <span class="sd-state"></span>
        </div>
        <div class="sd-meta"></div>
      </div>
      <details class="sm-next"><summary>云海更远处 · 待开放章节</summary>
        <div class="sm-bp-list">${readyCards}${bpCards}</div>
      </details>`;

    // 小屏按两排布星，切换横竖屏时保留选中的主题。
    const sky = starPanel.querySelector('.sm-svg');
    const nodes = [...sky.querySelectorAll('.sm-star')];
    const links = [...sky.querySelectorAll('.sm-seg')];
    const compactPositions = [[66,48],[205,38],[344,48],[344,166],[205,183],[66,166]];
    function layoutStars() {
      const compact = sky.clientWidth < 530;
      const positions = compact ? compactPositions : stars.map(s => s.pos);
      sky.classList.toggle('compact', compact);
      sky.setAttribute('viewBox', compact ? '0 0 410 255' : '0 0 720 272');
      positions.forEach(([x,y],i) => {
        nodes[i].setAttribute('transform', `translate(${x},${y})`);
        if (i === 0) return;
        const [x1,y1] = positions[i-1];
        for (const [attr,v] of Object.entries({ x1, y1, x2:x, y2:y })) links[i-1].setAttribute(attr, v);
      });
    }
    layoutStars();
    mapObserver = new ResizeObserver(layoutStars);
    mapObserver.observe(sky);

    starPanel.querySelectorAll('[data-go]').forEach(btn => {
      btn.onclick = () => {
        const go = btn.dataset.go;
        Audio.worldUnlock();
        GameState.active_chapter = go;
        navigate(sceneOf(go));
      };
    });

    const detailEl = starPanel.querySelector('.sm-detail');
    function renderDetail(key) {

      starPanel.querySelectorAll('.sm-star').forEach(g => g.classList.toggle('sel', g.dataset.topic === key));
      const label = chapter.mastery[key] || '';
      const m = GameState.getMastery(key);
      const n = starsOf(key);
      const rec = ((GameState.getChapterState(chapter.id).stars || {})[key]) || null;
      detailEl.dataset.topic = key;
      detailEl.dataset.lit = n > 0 ? '1' : '0';
      detailEl.querySelector('.sd-name').textContent = label;
      detailEl.querySelector('.sd-stars').textContent = '★'.repeat(n) + '☆'.repeat(3 - n);
      detailEl.querySelector('.sd-state').textContent = n > 0 ? `已点亮 · 掌握度 ${Math.round(m * 100)}%` : '还没点亮';
      detailEl.querySelector('.sd-meta').textContent = rec && rec.attempts
        ? `练过 ${rec.attempts} 次 · 答对 ${rec.correct} 次`
        : '去群岛上的机关或知识小问答里遇见它';
    }
    starPanel.querySelectorAll('.sm-star').forEach(g => {
      g.onclick = () => { Audio.chime(1); renderDetail(g.dataset.topic); };
      g.onkeydown = (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); Audio.chime(1); renderDetail(g.dataset.topic); } };
    });
    renderDetail((stars.find(s => s.n > 0) || stars[0]).k);

    // ================= 图鉴页 =================
    const chFlags = GameState.getChapterState(chapter.id).flags || {};
    const doneMain = MAINLINE.filter(m => !!chFlags[m.flag]).length;
    const rank = heroRank(doneMain);
    const trialsDone = TRIALS.filter(t => GameState.trials_cleared.includes(t.id)).length;
    const dungeonsDone = DUNGEONS.filter(d => GameState.dungeons_done.includes(d.id)).length;
    const mistDone = (GameState.mist_cleared || []).length;
    const meteorDodges = GameState.meteor_dodges | 0;
    const meteorHits = GameState.meteor_hits | 0;
    const learned = GameState.learned || {};
    const domainRows = DOMAINS.map(d => {
      const n = Math.max(0, learned[d.id] | 0);
      const pct = Math.min(100, Math.round((n / 12) * 100));
      return `<div class="cg-domain" data-domain="${d.id}" data-count="${n}" data-pct="${pct}">
        <span class="cg-d-ico" style="background:${d.color}22;color:${d.color}">${d.icon}</span>
        <div class="cg-d-main">
          <div class="cg-d-head"><span class="cg-d-name">${d.name}</span><span class="cg-d-count">${n} 次学习</span></div>
          <div class="cg-d-bar"><span style="width:${pct}%;background:${d.color}"></span></div>
          <div class="cg-d-blurb">${d.blurb}</div>
        </div>
      </div>`;
    }).join('');

    codexPanel.innerHTML = `
      <div class="book-index"><button data-page="friends">灵兽伙伴</button><button data-page="growth">主角成长</button><button data-page="marks">知识印记</button></div>
      <section data-sheet="growth" class="cp-growth">
        <div class="sec-title">🌱 主角成长<span>${rank.icon} ${rank.name} · 主线 ${doneMain}/${MAINLINE.length} 关</span></div>
        <div class="cg-top">
          <div class="cg-rank">
            <span class="cg-rank-ico">${rank.icon}</span>
            <div><div class="cg-rank-name">${rank.name}</div>
              <div class="cg-rank-sub">Lv.${GameState.hero_level} · 主线 ${doneMain}/${MAINLINE.length} · 灵兽活力 ${GameState.pet_vitality}</div></div>
          </div>
          <div class="cg-mini">
            <span>⛩ 试炼星门 <b>${trialsDone}/${TRIALS.length}</b></span>
            <span>🌫 闲逛副本 <b>${dungeonsDone}/${DUNGEONS.length}</b></span>
            <span>🍚 累计喂养 <b>${GameState.feed_total | 0}</b></span>
            <span>😵 活力耗尽 <b>${GameState.pet_deaths | 0}</b></span>
            ${chapter.id === 'ch1' ? `<span>🌫 驱散星雾 <b>${mistDone}/4</b></span>
            <span>☄️ 躲开星陨 <b>${meteorDodges}</b></span>
            <span>💥 被星陨擦到 <b>${meteorHits}</b></span>` : ''}
          </div>
        </div>
        <div class="cg-domains">${domainRows}</div>
        <div class="cg-note">主线、星门和副本展示${chapter.name}的进度。七个领域记录所有章节的学习次数，答对知识题可以为灵兽补充活力。</div>
      </section>
      <section data-sheet="friends"><div class="cp-spirits" id="cp-spirits"></div></section>
      <section data-sheet="marks">
        <div class="sec-title">📚 学习成长<span>${topicKeys.length} 个课本知识点</span></div>
        <div id="cp-mastery"></div>
        <div class="sec-title" style="margin-top:16px">🏅 知识印记<span>${markCount} 枚</span></div>
        <div class="cp-cards" id="cp-cards"></div>
      </section>`;

    viewer = spiritViewer(codexPanel.querySelector('[data-sheet="friends"]'), LOCKED_HINT);
    function sheet(page) {
      Audio.stopSpeech();
      codexPanel.querySelectorAll('[data-sheet]').forEach(el => el.hidden = el.dataset.sheet !== page);
      codexPanel.querySelectorAll('[data-page]').forEach(el => el.setAttribute('aria-pressed', String(el.dataset.page === page)));
      codexPanel.scrollTop = 0;
      if (activeTab === 'codex' && page === 'friends') viewer.open();
    }
    codexPanel.querySelectorAll('[data-page]').forEach(el => el.onclick = () => sheet(el.dataset.page));
    sheet('friends');

    const mBox = codexPanel.querySelector('#cp-mastery');
    Object.entries(chapter.mastery).forEach(([key, label]) => {
      const n = starsOf(key);
      const row = document.createElement('div'); row.className = 'mastery-row';
      row.innerHTML = `<span>${label}</span><span class="stars">${'★'.repeat(n)}${'☆'.repeat(3 - n)}</span>`;
      mBox.appendChild(row);
    });

    const cBox = codexPanel.querySelector('#cp-cards');
    if (!GameState.unlocked_cards.length) {
      const empty = document.createElement('div'); empty.className = 'ci-empty';
      empty.textContent = '还没有收集到知识印记。去森林里解开谜题，第一枚印记就会出现在这里。';
      cBox.appendChild(empty);
    } else {
      GameState.unlocked_cards.forEach(c => {
        const el = document.createElement('div'); el.className = 'card-item';
        el.innerHTML = `<div class="ci-title"></div><div class="ci-sum"></div>
          <button class="btn ghost sm" style="margin-top:7px">🔊 朗读</button>`;
        el.querySelector('.ci-title').textContent = '🏅 ' + c.title;
        el.querySelector('.ci-sum').textContent = c.summary;
        el.querySelector('button').onclick = () => { Audio.chime(2); Audio.speak(c.summary); };
        cBox.appendChild(el);
      });
    }

    // ================= 页签切换 =================
    function applyTab(tab) {
      activeTab = tab === 'codex' ? 'codex' : 'star';
      card.dataset.tab = activeTab;
      card.querySelectorAll('.cp-tab').forEach(b => {
        const on = b.dataset.tab === activeTab;
        b.classList.toggle('on', on);
        b.setAttribute('aria-selected', on ? 'true' : 'false');
      });
      starPanel.hidden = activeTab !== 'star';
      codexPanel.hidden = activeTab !== 'codex';
      if (activeTab === 'star') {
        mainEl.textContent = '万象星图';
        Audio.stopSpeech();
        subEl.textContent = `第${cnOrder(chapter.order)}章 · ${chapter.name} · 星印 ${litCount}/${topicKeys.length} · 星尘结晶 ${GameState.stardust}`;
      } else {
        viewer.open();
        mainEl.textContent = '灵兽与知识图鉴';
        subEl.textContent = `伙伴 ${captured}/${total} · 知识印记 ${markCount} 枚 · 三颗星表示已经掌握`;
      }
    }
    card.querySelectorAll('.cp-tab').forEach(b => {
      b.onclick = () => { Audio.uiClick(); applyTab(b.dataset.tab); };
    });
    applyTab(params.tab || 'star');
  }

  return { start: build, update(dt,t) { if (activeTab === 'codex') viewer.update(dt,t); }, dispose() { mapObserver?.disconnect(); viewer?.dispose(); clearUI(); } };
}
