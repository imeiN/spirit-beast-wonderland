import { starArena } from './starArena.js';
import { portrait } from '../ui/portraits.js';
// Boss 战：暮色竞技场 —— 左右对峙构图
// 顶部左右 HP 条（头像+血条），底部居中技能 dock，中间留空给 3D 对峙角色；
// 三张差异化技能卡 + 雾盾克制 + 掌握度伤害 + 共鸣连招 + 收服。
// 演出：主角与云兽面对面站位；出招走「蓄力 → 推出前冲(同步法珠发射) → 命中 → 云兽格挡/受击/破盾 → 收势」时间轴，
// 三系法术各有对应的蓄力与推出姿态（对韵之风后引挥掌 / 合字晨光双掌合拢再推开 / 星数甘露举星下按）。
import * as THREE from 'three';
import { GameState } from '../state.js';
import { Audio } from '../audio.js';
import { SKILL_DEFS, SPELL_BANKS, BOSS_MAX_HP, HERO_MAX_HP } from '../data.js';
import { buildCritter, buildSpirit } from '../toon.js';
import { buildBackdrop, toonMat } from '../layout.js';
import { runeDrag } from '../ui/runeDrag.js';
import { BattleVFX } from '../vfx.js';
import { uiRoot, clearUI, heroTint } from '../ui.js';

const SKILL_ICON = {
  fire_couplet: '<path d="M5 27Q1 7 29 4Q31 32 5 27Z" fill="#c3ef89"/><path d="M3 30 22 12M13 20v-7m0 7h7"/>',
  water_huiyi: '<path fill="#ffe482" d="M16 1l5 10 10 5-10 5-5 10-5-10-10-5 10-5z"/><circle cx="16" cy="16" r="4" fill="white"/>',
  thunder_math: '<path fill="#89e9ff" d="M16 2Q4 15 5 21a11 10 0 0 0 22 0Q28 15 16 2Z"/><path d="M16 14v11m-5-5h10"/>',
};

// 舞台常量：面对面站位（各偏 20° 朝向镜头，形成 3/4 对峙）
const HERO_HOME = new THREE.Vector3(-4.1, 0.31, 0.05);
const BOSS_HOME = new THREE.Vector3(4.1, 0.31, -0.05);
const HERO_FACE = Math.PI / 2 - 0.34;
const BOSS_FACE = -Math.PI / 2 + 0.34;
const HERO_FWD = new THREE.Vector3(Math.sin(HERO_FACE), 0, Math.cos(HERO_FACE));
const BOSS_FWD = new THREE.Vector3(Math.sin(BOSS_FACE), 0, Math.cos(BOSS_FACE));
const CAST_W = 0.52;      // 蓄力时长（与 toon.js cast 时间轴一致）
const CAST_T = 0.66;      // 推出 + 收势时长
const TRAVEL = 0.42;      // 法珠飞行时长
const LUNGE = 0.88;       // 主角前冲距离
const KNOCK = 0.52;       // 云兽受击后退距离
const CAM_BASE = new THREE.Vector3(0, 3.28, 12.5);
const CAM_LOOK = new THREE.Vector3(0, 2.06, 0);

export function BattleScene(ctx) {
  const { stage, navigate } = ctx;
  let hero, boss, pet, sunbird, shieldRing;
  let heroHp = HERO_MAX_HP, bossHp = BOSS_MAX_HP, bossShield = false;
  let round = 0, resonance = 0, lastSkill = '', casting = false;
  let activeSkill = '', slots = [], runes = [], selected = -1, spellQ = '', spellHint = '';
  let arena = {}, hurtFlash = 0, captureAnim = 0;
  let modal = null, vfx = null, spellParts = [], camKick = 0;
  let pendingShield = 0, bossOut = -1, disposed = false;
  let victoryAt = 0, victoryPhase = -1; // -1 未胜利；0 晕眩 → 1 升起化光 → 2 金乌飞出 → 3 结算面板
  let sunHome = new THREE.Vector3();
  const V_DIZZY = 0.52, V_RISE = 0.30, V_PANEL = 1.30; // 胜利演出时间点（秒）

  let prize = 0, fed = 0, best = 0, hits = 0, misses = 0;
  let stageArt, castTimer, hitTimer;
  const reduced = matchMedia('(prefers-reduced-motion: reduce)');
  const bonus = level => Math.max(0,level-1)*25;
  const viewTarget = CAM_LOOK.clone();
  function frameArena() {
    stage.camera.fov = Math.max(38, 2 * Math.atan(.54 * innerHeight / innerWidth) * 180 / Math.PI);
    viewTarget.y = innerHeight < 540 ? 1.45 : CAM_LOOK.y;
    stage.camera.updateProjectionMatrix();
  }

  function build() {
    buildBackdrop(stage, 'battle', { hillR: 64, hillCount: 18, cloudR: 50, ground: false });
    frameArena();
    addEventListener('resize', frameArena);
    stage.camera.position.copy(CAM_BASE);
    stage.camera.lookAt(viewTarget);

    // 圆形竞技场（顶面 y≈0）
    const ground = new THREE.Mesh(new THREE.CylinderGeometry(8.0, 8.5, 0.6, 64), toonMat(0x495285));
    ground.position.y = -0.28; ground.receiveShadow = true; stage.scene.add(ground);
    const inner = new THREE.Mesh(new THREE.CylinderGeometry(6.6, 6.6, 0.05, 64), toonMat(0x596395));
    inner.position.y = 0.03; inner.receiveShadow = true; stage.scene.add(inner);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(7.9, 0.16, 8, 72), toonMat(0xe0ad74));
    rim.rotation.x = Math.PI / 2; rim.position.y = 0.03; stage.scene.add(rim);
    stageArt = starArena(stage.scene);

    // 左右对峙台座
    const peds = [[-4.1, 0xEDE0C6, 0xFFD36A, 'hero'], [4.1, 0xD6CAEE, 0xC3ACEE, 'boss']];
    peds.forEach(([x, cBase, cRim, kind]) => {
      const ped = new THREE.Mesh(new THREE.CylinderGeometry(2.05, 2.2, 0.34, 48), toonMat(cBase));
      ped.position.set(x, 0.13, 0); ped.castShadow = true; ped.receiveShadow = true; stage.scene.add(ped);
      const ring = new THREE.Mesh(new THREE.TorusGeometry(2.04, 0.07, 8, 56), toonMat(cRim));
      ring.rotation.x = Math.PI / 2; ring.position.set(x, 0.31, 0); ring.castShadow = true; stage.scene.add(ring);
      if (kind === 'boss') {
        shieldRing = new THREE.Mesh(new THREE.TorusGeometry(2.2, 0.08, 10, 48), new THREE.MeshBasicMaterial({ color: 0xA9CDF0, transparent: true, opacity: 0.8 }));
        shieldRing.rotation.x = Math.PI / 2; shieldRing.position.set(x, 1.9, 0); shieldRing.visible = false; stage.scene.add(shieldRing);
      }
    });

    // 主角与云兽面对面：主角朝右、云兽朝左（各偏 20° 面向镜头）
    hero = buildCritter(GameState.hero_id, { hat: GameState.equipped_hat, scale: 1.06 });
    hero.root.position.copy(HERO_HOME); hero.root.rotation.y = HERO_FACE; stage.scene.add(hero.root);
    pet = buildSpirit(GameState.active_pet_id, 0.62);
    pet.root.position.set(-5.85, 2.05, 0.85); stage.scene.add(pet.root);
    boss = buildCritter('boss', { scale: 1.36 });
    boss.root.position.copy(BOSS_HOME); boss.root.rotation.y = BOSS_FACE; stage.scene.add(boss.root);
    boss.play('shout', 1.4); // 开场张盾示威
    sunbird = buildSpirit('sunbird', 0.95);
    sunbird.root.position.set(4.1, 2.6, 0.1); sunbird.root.visible = false; stage.scene.add(sunbird.root);

    vfx = new BattleVFX(stage.scene);
    buildUI();
    Audio.speak('小云兽睡迷糊了，选一张魔法卡唤醒它吧。');
  }

  function buildUI() {
    clearUI();
    const top = document.createElement('div'); top.className = 'b-top';
    top.innerHTML = `
      <div class="hpbox side-hero">
        <div class="hp-ava"></div>
        <div class="hp-main"><div class="hpname" id="h-name"></div><div class="hpbar"><div class="hpfill" id="h-hp"></div></div></div>
      </div>
      <div class="hpbox side-boss">
        <div class="hp-ava"></div>
        <div class="hp-main"><div class="hpname">迷糊云兽<span class="shield-tag" id="b-shield"></span></div><div class="hpbar"><div class="hpfill boss" id="b-hp"></div></div></div>
      </div>`;
    const flee = document.createElement('button'); flee.className = 'btn ghost sm b-flee'; flee.id = 'b-flee'; flee.textContent = '返回';
    flee.onclick = () => { Audio.uiClick(); navigate('overworld'); };
    const bottom = document.createElement('div'); bottom.className = 'b-bottom';
    bottom.innerHTML = `
      <div class="b-status">
        <div class="battle-log" id="b-log" role="status">选一张魔法卡，唤醒小云兽</div>
        <span class="b-reso" id="b-reso">共鸣 ×0</span>
      </div>
      <div class="b-dock panel"><div class="skill-row" id="b-skills"></div></div>`;
    top.querySelector('.side-hero .hp-ava').append(portrait(hero, GameState.equipped_hat, heroTint(GameState.hero_id)));
    top.querySelector('.side-boss .hp-ava').append(portrait(boss, 'boss', 0xeee7fa));
    const feedback = document.createElement('div');
    feedback.className = 'battle-feedback';
    feedback.innerHTML = `<div class="spell-call" hidden><strong></strong><span></span></div>
      <div class="hit-number" hidden></div><div class="heal-number" hidden></div>`;
    for (const hp of top.querySelectorAll('.hp-main')) {
      hp.querySelector('.hpbar').setAttribute('role','meter');
      hp.appendChild(document.createElement('b')).className = 'hp-points';
    }
    uiRoot().append(top, flee, bottom, feedback);

    arena = {
      name: top.querySelector('#h-name'), hHp: top.querySelector('#h-hp'),
      bHp: top.querySelector('#b-hp'), log: bottom.querySelector('#b-log'),
      shield: top.querySelector('#b-shield'), reso: bottom.querySelector('#b-reso'),
      skills: bottom.querySelector('#b-skills'),
      call: feedback.querySelector('.spell-call'), hit: feedback.querySelector('.hit-number'),
      heal: feedback.querySelector('.heal-number'),
    };
    arena.name.textContent = `${GameState.hero_custom_name} · Lv.${GameState.hero_level}`;
    renderSkills(); refreshHP();
  }

  function renderSkills() {
    arena.skills.innerHTML = '';
    Object.entries(SKILL_DEFS).forEach(([id, def]) => {
      const b = document.createElement('button'); b.className = 'skill-card';
      b.dataset.skill = id;
      b.disabled = casting;
      b.style.background = `linear-gradient(160deg, ${def.color}, ${shade(def.color, -18)})`;
      b.innerHTML = `<div class="sc-ico"><svg aria-hidden="true" viewBox="0 0 32 32" width="31" height="31" fill="none" stroke="#234659" stroke-linejoin="round" stroke-width="2">${SKILL_ICON[id]}</svg></div>
        <div class="sc-txt"><div class="st">${def.title}</div><div class="ss">${def.sub}</div></div>`;
      b.onclick = () => openSpell(id);
      arena.skills.appendChild(b);
    });
  }

  function shade(hex, amt) {
    const n = parseInt(hex.slice(1), 16);
    const r = Math.max(0, Math.min(255, (n >> 16) + amt));
    const g = Math.max(0, Math.min(255, ((n >> 8) & 255) + amt));
    const b = Math.max(0, Math.min(255, (n & 255) + amt));
    return `#${((r << 16) | (g << 8) | b).toString(16).padStart(6, '0')}`;
  }

  function refreshHP() {
    arena.hHp.style.width = Math.max(0, heroHp / HERO_MAX_HP * 100) + '%';
    arena.bHp.style.width = Math.max(0, bossHp / BOSS_MAX_HP * 100) + '%';
    for (const [el,value,max,name] of [[arena.hHp,heroHp,HERO_MAX_HP,'主角体力'],[arena.bHp,bossHp,BOSS_MAX_HP,'云兽体力']]) {
      const meter = el.parentElement;
      meter.setAttribute('aria-label',name);
      meter.setAttribute('aria-valuemin','0');
      meter.setAttribute('aria-valuemax',max);
      meter.setAttribute('aria-valuenow',value);
      meter.nextElementSibling.textContent = value + ' / ' + max;
    }
    arena.shield.textContent = bossShield ? '雾盾' : '';
    for (const b of arena.skills.children) {
      const def = SKILL_DEFS[b.dataset.skill];
      b.disabled = casting || bossHp <= 0;
      b.classList.toggle('counter', bossShield && def.breakShield);
      const repeat = b.dataset.skill === lastSkill;
      b.querySelector('.ss').textContent = bossShield && def.breakShield ? '双倍伤害 · 破盾' :
        repeat && resonance ? '再用会中断共鸣' : def.sub;
    }
    arena.reso.innerHTML = '共鸣 ' + [1,2,3].map(i => `<i class="${i<=resonance?'lit':''}">✦</i>`).join('') +
      (bonus(resonance) ? ' +'+bonus(resonance)+'%' : '');
    arena.reso.setAttribute('aria-label',`共鸣 ${resonance} 层，伤害加成 ${bonus(resonance)}%`);
  }

  // 伤害计算（纯函数，与 GDScript compute_spell_damage 等价 + 共鸣加成）
  function computeDamage(skillId, shield, reso) {
    const def = SKILL_DEFS[skillId];
    let dmg = Math.round(def.baseDmg * GameState.masteryDamageMult(def.topic));
    dmg = Math.round(dmg * (1 + bonus(reso) / 100));
    let note = '', breaks = false;
    if (shield) {
      if (def.breakShield) { dmg = Math.round(dmg * 2); note = ' 破盾！'; breaks = true; }
      else { dmg = Math.max(1, Math.round(dmg * 0.45)); note = '（雾盾减伤，换对韵之风可破盾）'; }
    }
    return { dmg, heal: def.heal, note, breaks, role: def.role };
  }

  function openSpell(skillId) {
    if (modal || casting || victoryAt > 0) return;
    Audio.chime(2);
    hero.play('think'); // 托腮思考：持续姿态，出招/取消时被覆盖
    arena.hit.hidden = arena.heal.hidden = true;
    activeSkill = skillId; selected = -1; slots = []; runes = [];
    const bank = SPELL_BANKS[skillId];
    const p = bank[round % bank.length];
    spellQ = p.q; spellHint = p.hint;
    const answers = p.a1 !== undefined ? [p.a1, p.a2] : [p.ans];
    spellParts = p.a1 !== undefined ? [p.a1, p.a2] : []; // 合字卡的两个部件字牌（日+月 / 亻+木 / 小+大）
    const labels = skillId === 'fire_couplet'
      ? spellQ.split('：').pop().split('，').map(part=>part.split('【')[0])
      : skillId === 'water_huiyi' ? ['第一部分','第二部分'] : ['缺少的数'];
    answers.forEach((ans,i) => slots.push({ ans, label:labels[i], filled:null }));
    p.pool.forEach((w, i) => runes.push({ text: w, slot: -1 }));
    showSpellModal();
    Audio.speak(spellQ);
  }

  function showSpellModal() {
    modal = document.createElement('div');
    modal.className = 'spell-layer';
    uiRoot().querySelector('.b-bottom').inert = true;
    uiRoot().querySelector('#b-flee').inert = true;
    modal.innerHTML = `<div class="dim"></div>
      <div class="center-card panel spell-sheet" role="dialog" aria-labelledby="s-q">
        <div class="spell-kind"><span></span><b id="s-progress"></b></div>
        <div class="modal-head"><div class="modal-title" id="s-q"></div><button class="btn ghost sm" id="s-cancel">换一张卡</button></div>
        <div class="spell-help"><button id="s-read">听题</button>把符文拖进空格，也可以依次点选</div>
        <div class="workbench"><div class="rosette" id="s-slots" style="width:100%"></div><div class="rosette" id="s-runes" style="width:100%"></div></div>
        <div class="hint-line" role="status" id="s-hint"></div>
      </div>`;
    uiRoot().appendChild(modal);
    modal.querySelector('.spell-kind span').textContent = SKILL_DEFS[activeSkill].title;
    modal.querySelector('#s-q').textContent = spellQ;
    modal.querySelector('#s-read').onclick = () => Audio.speak(spellQ);
    modal.querySelector('#s-cancel').onclick = () => { if (casting) return; Audio.uiClick(); hero.play(null); closeModal(); };
    renderSpell();
    modal.querySelector('.tile').focus({preventScroll:true});
    modal.onkeydown = e => {
      if (e.key === 'Escape') modal.querySelector('#s-cancel').click();
    };
  }

  function renderSpell() {
    if (!modal) return;
    const sh = modal.querySelector('#s-slots'), rh = modal.querySelector('#s-runes');
    modal.querySelector('.rune-ghost')?.remove();
    modal.querySelector('#s-progress').textContent = '已放对 ' + slots.filter(s=>s.filled!==null).length + ' / ' + slots.length;
    sh.innerHTML = ''; rh.innerHTML = '';
    slots.forEach((s, i) => {
      const el = document.createElement('button'); el.className = 'slot' + (s.filled !== null ? '' : (selected >= 0 ? ' wait' : ''));
      el.textContent = s.filled !== null ? runes[s.filled].text : '？';
      el.onclick = () => {
        if (selected >= 0 && s.filled === null) place(selected, i);
        else modal.querySelector('#s-hint').textContent = '先选下方的符文，再点这个空格';
      };
      el.dataset.slot = i;
      el.dataset.label = s.label;
      el.disabled = s.filled !== null;
      el.setAttribute('aria-label', s.label + ' ' + el.textContent);
      sh.appendChild(el);
    });
    runes.forEach((r, i) => {
      const el = document.createElement('button'); el.className = 'tile' + (i === selected ? ' sel' : '');
      el.textContent = r.text;
      el.disabled = r.slot >= 0;
      el.setAttribute('aria-pressed', String(i === selected));
      runeDrag(el, si => place(i,si));
      el.onclick = () => {
        if (casting) return;
        Audio.chime(2);
        selected = selected === i ? -1 : i;
        renderSpell();
        const hint = modal.querySelector('#s-hint');
        hint.dataset.result = '';
        hint.textContent = selected<0 ? '' : '选中了「'+r.text+'」，点上方的空格放进去';
        (selected<0 ? rh.children[i] : sh.querySelector('.slot:enabled')).focus({preventScroll:true});
      };
      rh.appendChild(el);
    });
  }

  function place(ri, si) {
    if (disposed || !modal || casting || slots[si].filled !== null || runes[ri].slot >= 0) return;
    if (runes[ri].text === slots[si].ans) {
      runes[ri].slot = si; slots[si].filled = ri; selected = -1;
      Audio.chime(si + 2);
      GameState.recordMastery(SKILL_DEFS[activeSkill].topic, true);
      renderSpell();
      hits++;
      const complete = slots.every(s=>s.filled!==null);
      const hint = modal.querySelector('#s-hint');
      hint.dataset.result = 'good';
      hint.textContent = complete ? '✓ '+spellHint : '✓ 放对啦！再找下一块';
      modal.querySelectorAll('.slot')[si].classList.add('matched');
      if (complete) fireSpell();
      else modal.querySelector('.tile:enabled').focus({preventScroll:true});
    } else {
      Audio.errorGentle();
      GameState.recordMastery(SKILL_DEFS[activeSkill].topic, false);
      const prompt = activeSkill === 'fire_couplet' ? '再想想「'+slots[si].label+'什么」' : '再想想';
      modal.querySelector('#s-hint').textContent = prompt + ' · ' + SKILL_DEFS[activeSkill].nudge;
      misses++;
      selected = -1;
      renderSpell();
      modal.querySelector('#s-hint').dataset.result = 'retry';
      modal.querySelectorAll('.slot')[si].classList.add('retry');
      modal.querySelectorAll('.tile')[ri].focus({preventScroll:true});
    }
  }

  function closeModal() {
    if (!modal) return;
    Audio.stopSpeech();
    modal.remove();
    modal = null;
    uiRoot().querySelector('.b-bottom').inert = false;
    uiRoot().querySelector('#b-flee').inert = false;
    if (!casting) arena.skills.querySelector('[data-skill='+activeSkill+']').focus({preventScroll:true});
  }

  function fireSpell() {
    casting = true;
    const skillId = activeSkill;
    // 留一小拍让最后一枚符文落位，再进入蓄力
    modal.querySelector('.spell-sheet').inert = true;
    castTimer = setTimeout(() => {
      if (disposed) return;
      closeModal();
      round++;
      // 共鸣：换不同卡且答对 → +1（最多3）；重复卡 → 清零
      if (skillId !== lastSkill) resonance = Math.min(3, resonance + 1);
      else resonance = 0;
      best = Math.max(best,resonance);
      lastSkill = skillId;
      arena.call.querySelector('strong').textContent = SKILL_DEFS[skillId].title;
      arena.call.querySelector('span').textContent = spellHint;
      arena.call.hidden = false;
      pet.cheer(.85);
      Audio.magicCast();
      const res = computeDamage(skillId, bossShield, resonance);
      const hadShield = bossShield;
      // 主角：蓄力(0.52s) → 推出前冲(0.26s) → 收势回位；三系姿态各异
      boss.play(null);
      hero.play('cast', CAST_W + CAST_T, skillId);
      arena.log.textContent = '答对啦，正在蓄力！';
      refreshHP();
      // 法珠：在掌前凝聚 → 推出瞬间移到掌前发射点 → 飞向云兽
      const gather = new THREE.Vector3(-3.48, 1.92, 0.56);
      const launch = new THREE.Vector3(-2.64, 1.74, 0.7);
      const to = new THREE.Vector3(3.02, 2.26, 0.36);
      vfx.cast(skillId, gather, to, {
        charge: CAST_W, travel: TRAVEL, launchFrom: launch,
        glyphs: skillId === 'water_huiyi' ? spellParts : null,
        shielded: hadShield && !res.breaks,
        shieldBroken: hadShield && !!res.breaks,
        onLaunch: () => { arena.log.textContent = SKILL_DEFS[skillId].title+' · 法术飞出！'; },
        onImpact: () => applySpellHit(res, hadShield),
      });
    }, 480);
  }

  function applySpellHit(res, hadShield) {
    camKick = reduced.matches ? 0 : 1;
    arena.call.hidden = true;
    const damage = Math.min(bossHp,res.dmg);
    const gain = Math.min(HERO_MAX_HP-heroHp,res.heal);
    arena.hit.textContent = (res.breaks?'破盾！ ':hadShield?'雾盾抵挡 ':'')+'−'+damage;
    arena.hit.hidden = false;
    arena.heal.textContent = '体力 +'+gain;
    arena.heal.hidden = !gain;
    clearTimeout(hitTimer);
    hitTimer = setTimeout(()=>{ arena.hit.hidden = arena.heal.hidden = true; },1400);
    if (res.breaks) bossShield = false;
    if (res.heal > 0) heroHp = Math.min(HERO_MAX_HP, heroHp + res.heal);
    bossHp = Math.max(0, bossHp - res.dmg);
    hurtFlash = res.breaks ? 1.2 : 1;
    casting = false;
    refreshHP();
    arena.log.textContent = `命中 −${damage}${res.note}` + (resonance<3 && !hadShield ? ' · 换张卡积累共鸣' : '');
    if (bossHp <= 0) return victory();

    const blocked = hadShield && !res.breaks;
    if (blocked) {
      boss.play('guard', 0.6); // 雾盾挡下：双臂架在身前硬抗，只被推退一点
      Audio.speak('雾盾挡下了一部分，换对韵之风可以破盾哦。');
    } else {
      boss.play('stagger', res.breaks ? 0.9 : 0.62, res.breaks ? 'break' : ''); // 破盾重击 / 普通受击后仰
    }
    // 每 2 回合云兽重新张盾：先吃下这一击，从硬直里缓过来再撑起雾盾
    if (round > 0 && round % 2 === 0) {
      bossShield = true;
      pendingShield = res.breaks ? 0.82 : 0.52;
      arena.log.textContent = '雾盾升起，选「对韵之风」破盾';
    }
    const cost = Math.min(5, Math.max(0, heroHp - 30));
    heroHp -= cost;
    if (gain && cost) {
      const detail = document.createElement('small');
      detail.textContent = '本回合消耗 −' + cost;
      arena.heal.append(detail);
    }
    refreshHP();
  }

  function victory() {
    const first = !GameState.world_flags.boss_defeated;
    GameState.setWorldFlag('boss_defeated', true);
    GameState.captureSpirit('sunbird');
    prize = first ? 50 : 20;
    GameState.addRewards(prize, 80, 'card_boss_sunbird');
    // 战胜迷糊云兽：用对韵与合字知识喂养灵兽伙伴，并记入学习成长
    GameState.recordLearn('chinese', first ? 2 : 1);
    fed = GameState.feedVitality(first ? 20 : 12, 'battle');
    pendingShield = 0;
    bossShield = false;
    casting = true;
    uiRoot().querySelector('#b-flee').hidden = true;
    refreshHP();
    victoryAt = performance.now();
    victoryPhase = 0;
    bossOut = -1;
    boss.play('dizzy', 1.05);
    boss.squash(0.72);
    arena.log.textContent = '小云兽晃了晃脑袋，迷雾散开啦…';
    Audio.speak('小云兽晃了晃脑袋，迷雾散开啦！');
  }

  function showVictoryPanel() {
    const panel = document.createElement('dialog');
    panel.className = 'battle-prize';
    panel.setAttribute('aria-label','冒险结算');
    panel.innerHTML = `<div class="prize-star"></div>
      <div class="prize-info"><small>第 ${round} 回合 · 最高共鸣 ${best} 层</small>
      <h2>小云兽醒来啦！</h2>
      <p>日曜小金乌陪你继续冒险</p>
      <div class="prize-items"><b>橡果 +${prize}</b><b>经验 +80</b>${fed ? '<b>活力 +'+fed+'</b>' : ''}</div>
      <p class="prize-recap">正确放入 ${hits} 枚符文 · ${misses ? '重试 '+misses+' 次' : '全部一次答对'}</p>
      <button class="btn sage big" id="v-back">带着小金乌回森林</button></div>`;
    panel.querySelector('.prize-star').append(portrait(sunbird,'pet',0xffedb7));
    uiRoot().appendChild(panel);
    panel.showModal();
    panel.oncancel = e => e.preventDefault();
    panel.querySelector('#v-back').onclick = () => {
      Audio.worldUnlock();
      navigate('overworld', { victory: '日曜小金乌跟在你身后啦！' });
    };
    Audio.speak('小云兽醒来啦，日曜小金乌成为你的伙伴了。');
  }

  // ---------- 根运动：前冲 / 击退 / 震颤 ----------
  function updatePoses(dt, t) {
    // 主角：与 cast 时间轴同步（蓄力微后坐 → 推出前冲 → 收势回位）
    let ho = 0;
    const ha = hero.state.action;
    if (ha && ha.name === 'cast') {
      const tIn = Math.min(1, ha.t / 0.2);
      const back = -0.16 * tIn;
      const out = 1 - Math.pow(1 - Math.max(0, Math.min(1, (ha.t - CAST_W) / 0.26)), 3);
      const ret = Math.max(0, Math.min(1, (ha.t - (CAST_W + 0.42)) / 0.5));
      ho = (back + (LUNGE - back) * out) * (1 - ret * ret);
    }
    hero.root.position.copy(HERO_HOME).addScaledVector(HERO_FWD, ho);
    hero.root.position.y = HERO_HOME.y;

    // 云兽：受击后退 / 格挡后坐 / 眩晕摇摆
    let bo = 0;
    const ba = boss.state.action;
    if (ba && ba.dur > 0 && (ba.name === 'stagger' || ba.name === 'guard')) {
      const k = Math.min(1, ba.t / ba.dur);
      const hit = Math.min(1, ba.t / 0.11);
      const settle = Math.max(0, (k - 0.45) / 0.55);
      if (ba.name === 'stagger') {
        const strong = ba.variant === 'break' ? 1.55 : 1;
        bo = -(KNOCK * strong) * hit * (1 - settle * (2 - settle));
      } else {
        bo = -0.14 * Math.sin(k * Math.PI);
      }
    } else if (ba && ba.name === 'dizzy' && ba.dur > 0) {
      bo = Math.sin(ba.t * 5.5) * 0.12 * Math.sin(Math.min(1, ba.t / ba.dur) * Math.PI);
    }
    boss.root.position.copy(BOSS_HOME).addScaledVector(BOSS_FWD, bo);
    boss.root.position.y = BOSS_HOME.y;
    // 受击震颤
    if (hurtFlash > 0) {
      hurtFlash = Math.max(0, hurtFlash - dt * 2.5);
      const sh = hurtFlash * 0.08;
      boss.root.position.x += Math.sin(t * 46) * sh;
      boss.root.position.z += Math.cos(t * 41) * sh * 0.6;
    }
  }

  function update(dt, t) {
    hero.update(dt, t); boss.update(dt, t); pet.update(dt, t); sunbird.update(dt, t);
    updatePoses(dt, t);
    // 宠物飘在主角侧后上方
    pet.root.position.set(hero.root.position.x - 0.95, 2.05 + Math.sin(t * 2.4) * 0.14, hero.root.position.z + 0.8);

    // 云兽缓过来后重新张盾
    if (pendingShield > 0) {
      pendingShield -= dt;
      if (pendingShield <= 0) {
        pendingShield = 0;
        if (bossHp > 0 && bossOut < 0) {
          boss.play('shout', 1.05, 'shield');
          vfx.shieldRaise(new THREE.Vector3(boss.root.position.x - 0.25, 2.0, boss.root.position.z + 0.5));
        }
      }
    }
    // 成功演出（真实时钟驱动，和帧率无关）：晕眩 → 升起化金光 → 金乌飞出 → 结算面板
    if (victoryAt > 0 && victoryPhase < 3) {
      const vt = (performance.now() - victoryAt) / 1000;
      if (victoryPhase === 0 && vt >= V_DIZZY) { victoryPhase = 1; bossOut = 0; }
      if (victoryPhase === 1) {
        bossOut = Math.min(1, (vt - V_DIZZY) / V_RISE);
        const e = bossOut * bossOut;
        boss.root.position.y = BOSS_HOME.y + e * 0.62;
        boss.root.scale.setScalar(1.36 * (1 - e * 0.3));
        if (bossOut >= 1) {
          victoryPhase = 2;
          const bp = boss.root.position;
          boss.root.visible = false;
          sunHome.set(bp.x - 0.15, 2.55, bp.z + 0.15);
          sunbird.root.visible = true;
          sunbird.root.position.copy(sunHome);
          captureAnim = 0;
          vfx.celebrate(new THREE.Vector3(bp.x - 0.15, 3.1, bp.z + 0.5));
          Audio.captureFanfare();
          hero.play('cheer', 1.6);
          arena.log.textContent = '迷雾散去，日曜小金乌飞出来啦';
        }
      }
      if (victoryPhase === 2 && vt >= V_PANEL) { victoryPhase = 3; showVictoryPanel(); }
    }
    if (sunbird.root.visible) {
      captureAnim = Math.min(1, captureAnim + dt * 1.5);
      const ce = 1 - Math.pow(1 - captureAnim, 3);
      sunbird.root.position.y = sunHome.y + ce * 0.45 + Math.sin(t * 2.7) * 0.14;
      sunbird.root.position.x = sunHome.x + Math.sin(t * 1.3) * 0.24;
      sunbird.root.position.z = sunHome.z + Math.sin(t * 1.9) * 0.14;
    }
    if (shieldRing) {
      shieldRing.visible = bossShield && boss.root.visible;
      shieldRing.rotation.z += dt * 0.8;
      shieldRing.position.y = 1.9 + Math.sin(t * 2.2) * 0.12;
      shieldRing.scale.setScalar(1 + Math.sin(t * 3) * 0.05);
    }
    stageArt.update(dt,t,casting && victoryAt===0);
    if (vfx) vfx.update(dt, t);
    // 命中瞬间极轻微的镜头顿挫（幅度很小，不喧宾夺主）
    if (camKick > 0) {
      camKick = Math.max(0, camKick - dt * 5.2);
      const k = camKick * camKick * 0.07;
      stage.camera.position.set(Math.sin(t * 68) * k, CAM_BASE.y + Math.sin(t * 59) * k * 0.55, CAM_BASE.z);
    } else if (stage.camera.position.x !== CAM_BASE.x || stage.camera.position.y !== CAM_BASE.y || stage.camera.position.z !== CAM_BASE.z) {
      stage.camera.position.copy(CAM_BASE);
    }
    stage.camera.lookAt(viewTarget);
    window.__battleDebug = {
      hero: hero.pose(), boss: boss.pose(), casting, vfx: vfx ? vfx.stats() : null, camKick,
      heroPos: [+hero.root.position.x.toFixed(3), +hero.root.position.z.toFixed(3)],
      bossPos: [+boss.root.position.x.toFixed(3), +boss.root.position.z.toFixed(3)],
      faceHero: hero.root.rotation.y, faceBoss: boss.root.rotation.y,
      shield: bossShield, pendingShield, victoryPhase, bossOut, sunbirdVisible: sunbird.root.visible,
    };
  }

  function dispose() {
    disposed = true;
    clearTimeout(hitTimer);
    clearTimeout(castTimer);
    stageArt.dispose();
    removeEventListener('resize', frameArena);
    if (vfx) { vfx.dispose(); vfx = null; }
    window.__battleDebug = null;
    clearUI();
  }

  return { start: build, update, dispose };
}
