// 灵兽奇境 3D · 音频层
// 1) 程序化合成的手工乐器音色：kalimba 拇指琴（非谐泛音 + 拨片瞬态 + 音高滑落 + 轻微随机失谐）
//    + 木质敲击（短促木鱼/木块），全部送进一层短房间混响；
// 2) 语音：固定台词全部预生成自然神经语音（public/voice/*.mp3，由 tools/gen_voice.mjs 产出），
//    预加载缓冲走 WebAudio 播放；动态/未收录文本才退回 Web Speech API。
import VOICE_MANIFEST from './voice-manifest.json';

const SR = 44100;
const PENTATONIC = [523.25, 587.33, 659.25, 783.99, 880.0];

function mulberry32(a) {
  return function () {
    a |= 0; a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// ---------- 离线渲染单音 ----------

// 拇指琴：基频 + 少量非谐泛音，高频衰减更快；起音带音高滑落、拨片高频擦击和琴体闷响
function renderKalimba(freq, dur, variant = 0) {
  const n = Math.max(1, Math.floor(Math.min(1.5, dur) * SR));
  const out = new Float32Array(n);
  const rnd = mulberry32(Math.round(freq * 13) + variant * 977 + 7);
  const detune = Math.pow(2, ((rnd() * 2 - 1) * 5) / 1200); // ±5 音分随机，避免电子感的死准
  const f = freq * detune;
  const decayScale = Math.pow(523.25 / Math.max(90, freq), 0.35); // 高音衰减更快
  const partials = [
    { r: 1.0, a: 1.0, d: 1.25 },
    { r: 2.0, a: 0.2, d: 0.62 },
    { r: 3.01, a: 0.085, d: 0.34 },
    { r: 5.42, a: 0.05, d: 0.17 },
    { r: 8.93, a: 0.018, d: 0.08 },
  ];
  const glide = 0.014 + rnd() * 0.006; // 起音瞬间略高，约 20ms 回稳
  let lp = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const attack = 1 - Math.exp(-t / 0.0016);
    const glidePhase = 2 * Math.PI * f * (t + glide * 0.02 * (1 - Math.exp(-t / 0.02)));
    let s = 0;
    for (const p of partials) {
      const g = Math.exp(-t * 6.9 / Math.max(0.04, p.d * decayScale));
      s += Math.sin(glidePhase * p.r) * p.a * g;
    }
    // 噪声：低频闷响（琴体）+ 高频擦击（拨片）
    const noise = rnd() * 2 - 1;
    lp += 0.18 * (noise - lp);
    const high = noise - lp;
    const click = high * 0.1 * Math.exp(-t / 0.0035);
    const thud = lp * 0.55 * Math.exp(-t / 0.012);
    out[i] = Math.tanh((s + click + thud) * attack * 0.7);
  }
  const fade = Math.min(n, Math.floor(0.02 * SR));
  for (let i = 0; i < fade; i++) out[n - 1 - i] *= i / fade;
  return out;
}

// 木质敲击：短促、偏木头的非谐共振 + 一撮撞击噪声
function renderWood(freq, dur, variant = 0) {
  const n = Math.max(1, Math.floor(Math.min(0.5, dur) * SR));
  const out = new Float32Array(n);
  const rnd = mulberry32(Math.round(freq * 17) + variant * 613 + 3);
  const f = freq * (1 + (rnd() * 2 - 1) * 0.035);
  const partials = [
    { r: 1.0, a: 1.0, d: 0.095 },
    { r: 2.71, a: 0.32, d: 0.055 },
    { r: 4.9, a: 0.13, d: 0.032 },
  ];
  let lp = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const attack = 1 - Math.exp(-t / 0.0012);
    let s = 0;
    for (const p of partials) {
      const g = Math.exp(-t * 6.9 / p.d);
      s += Math.sin(2 * Math.PI * f * p.r * t) * p.a * g;
    }
    const noise = rnd() * 2 - 1;
    lp += 0.2 * (noise - lp);
    s += lp * 0.9 * Math.exp(-t / 0.007);
    out[i] = Math.tanh(s * attack * 0.78);
  }
  const fade = Math.min(n, Math.floor(0.008 * SR));
  for (let i = 0; i < fade; i++) out[n - 1 - i] *= i / fade;
  return out;
}

// 短房间混响脉冲响应：预延迟 + 指数衰减的暖色噪声，左右去相关
function makeIR(ctx, seconds = 1.45) {
  const rate = ctx.sampleRate;
  const len = Math.floor(seconds * rate);
  const ir = ctx.createBuffer(2, len, rate);
  const pre = Math.floor(0.016 * rate);
  let peak = 0;
  for (let ch = 0; ch < 2; ch++) {
    const d = ir.getChannelData(ch);
    const rnd = mulberry32(101 + ch * 37);
    let lp1 = 0, lp2 = 0;
    for (let i = pre; i < len; i++) {
      const k = i - pre;
      const t = k / rate;
      const x = k / (len - pre);
      const env = Math.pow(1 - x, 2.4) * Math.exp(-t * 2.3);
      const w = rnd() * 2 - 1;
      lp1 += 0.42 * (w - lp1);
      lp2 += 0.18 * (lp1 - lp2);
      const v = lp2 * env;
      d[i] = v;
      if (Math.abs(v) > peak) peak = Math.abs(v);
    }
  }
  if (peak > 0) {
    const g = 0.55 / peak;
    for (let ch = 0; ch < 2; ch++) {
      const d = ir.getChannelData(ch);
      for (let i = 0; i < len; i++) d[i] *= g;
    }
  }
  return ir;
}

// 中文语音质量打分：优先神经网络/增强版/新版系统音色，尽量避开 espeak/老 compact
function scoreVoice(v) {
  const name = `${v.name || ''} ${v.voiceURI || ''}`;
  let s = 0;
  if (/^zh[-_]CN/i.test(v.lang) || /cmn|Chinese \(China\)|zh-Hans/i.test(name + ' ' + v.lang)) s += 12;
  else if (/^zh/i.test(v.lang)) s += 5;
  else return -999;
  if (/Google\s*(普通话|中文|Mandarin)/i.test(name) || /Google/i.test(name)) s += 9;
  if (/Xiaoxiao|Xiaoyi|Yunxi|Yunjian|Xiaohan|Natural|Neural/i.test(name)) s += 12;
  if (/Enhanced|Premium|Siri/i.test(name)) s += 9;
  if (/Tingting|Ting-Ting|婷婷/i.test(name)) s += 4;
  // macOS 的 Eddy/Flo/Grandma 一系“趣味/无障碍”嗓音非常机械，压低
  if (/Eddy|Flo|Grandma|Grandpa|Reed|Rocko|Sandy|Shelley|Junior|Kathy|Ralph|Fred/i.test(name)) s -= 40;
  if (/Mei-Jia|Meijia|Sin-ji|Sinji/i.test(name)) s -= 2;
  if (/espeak|compact|novelty|Albert|Bad News|Good News|Bells|Boing|Bubbles|Cellos|Whisper/i.test(name)) s -= 30;
  return s;
}

class AudioClass {
  constructor() {
    this.soundEnabled = true;
    this.voiceEnabled = true;
    this.ctx = null;
    this.zhVoice = null;
    this._bufCache = new Map();
    this._ir = null;
    this._voiceBufs = new Map();
    this._voiceSrc = null;
    this._speakSeq = 0;
    if ('speechSynthesis' in window) {
      this._pickVoice();
      window.speechSynthesis.onvoiceschanged = () => this._pickVoice();
    }
  }

  // ---------- 音频图 / 混响 ----------
  _ensureCtx() {
    if (!this.ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      this.ctx = new AC();
      try { this._buildGraph(); } catch (e) { console.warn('audio graph init failed', e); }
    }
    if (this.ctx.state === 'suspended') this.ctx.resume().catch(() => {});
    return this.ctx;
  }

  _buildGraph() {
    const ctx = this.ctx;
    // 主链：总线 → 低通柔化 → 轻压限 → 输出
    const tone = ctx.createBiquadFilter();
    tone.type = 'lowpass'; tone.frequency.value = 9600; tone.Q.value = 0.2;
    const comp = ctx.createDynamicsCompressor();
    comp.threshold.value = -15; comp.knee.value = 22; comp.ratio.value = 3;
    comp.attack.value = 0.004; comp.release.value = 0.24;
    this._out = ctx.createGain(); this._out.gain.value = 1.0;
    this._out.connect(tone).connect(comp).connect(ctx.destination);

    this._dry = ctx.createGain(); this._dry.gain.value = 1.0; this._dry.connect(this._out);

    const conv = ctx.createConvolver();
    conv.buffer = madeIRCache(ctx);
    this._wetIn = ctx.createGain(); this._wetIn.gain.value = 1.0;
    this._wetOut = ctx.createGain(); this._wetOut.gain.value = 0.55;
    this._wetIn.connect(conv).connect(this._wetOut).connect(this._out);
  }

  // ---------- 单音缓冲（带随机变体缓存） ----------
  _getBuf(ctx, kind, freq, dur) {
    const variant = Math.floor(Math.random() * 3);
    const key = `${kind}:${freq.toFixed(2)}:${dur}:${variant}`;
    let buf = this._bufCache.get(key);
    if (!buf) {
      const data = kind === 'wood' ? renderWood(freq, dur, variant) : renderKalimba(freq, dur, variant);
      buf = ctx.createBuffer(1, data.length, SR);
      buf.copyToChannel(data, 0);
      if (this._bufCache.size > 240) this._bufCache.clear();
      this._bufCache.set(key, buf);
    }
    return buf;
  }

  _voiceNote(kind, freq, dur, when, gain, pan, wetAmt) {
    const ctx = this.ctx;
    const src = ctx.createBufferSource();
    src.buffer = this._getBuf(ctx, kind, freq, dur);
    const g = ctx.createGain();
    g.gain.value = gain;
    let last = src.connect(g);
    if (ctx.createStereoPanner) {
      const p = ctx.createStereoPanner();
      p.pan.value = Math.max(-1, Math.min(1, pan || 0));
      last = last.connect(p);
    }
    last.connect(this._dry);
    if (wetAmt > 0) {
      const send = ctx.createGain();
      send.gain.value = wetAmt;
      last.connect(send).connect(this._wetIn);
    }
    src.start(Math.max(ctx.currentTime, when));
    src.onended = () => { try { src.disconnect(); g.disconnect(); } catch (e) { /* ignore */ } };
  }

  // events: [{ f, dur, at?, vel?, kind?: 'kalimba'|'wood', pan?, wet? }]
  _play(events, vol = 0.22, wet = 0.36) {
    if (!this.soundEnabled) return;
    const ctx = this._ensureCtx();
    if (!ctx) return;
    const t0 = ctx.currentTime + 0.02;
    for (const ev of events) {
      const jitter = (Math.random() - 0.5) * 0.006; // ±3ms 人性化起音
      const when = t0 + (ev.at || 0) + (ev.at ? jitter : 0);
      const vel = (ev.vel ?? 1) * (0.93 + Math.random() * 0.14);
      const pan = ev.pan ?? (Math.random() * 2 - 1) * 0.16;
      this._voiceNote(ev.kind || 'kalimba', ev.f, ev.dur, when, vel * vol, pan, (ev.wet ?? 1) * wet);
    }
  }

  // 兼容旧接口：顺序音列 [[freq, dur], ...]
  _kalimba(notes, vol = 0.22) {
    let at = 0;
    const evs = [];
    for (const [f, dur] of notes) {
      if (f > 10) evs.push({ f, dur: Math.max(dur, 0.5), at });
      at += dur;
    }
    this._play(evs, vol, 0.34);
  }

  // ---------- 语音 ----------
  _pickVoice() {
    if (!('speechSynthesis' in window)) return;
    const voices = window.speechSynthesis.getVoices() || [];
    let best = null, bestScore = -1e9;
    for (const v of voices) {
      const s = scoreVoice(v);
      if (s > bestScore) { bestScore = s; best = v; }
    }
    this.zhVoice = bestScore > 0 ? best : (voices.find(v => /^zh/i.test(v.lang)) || null);
  }

  // 从原文过滤符号和 emoji，只朗读温暖的中文（逐字迁移符号表）
  clean(text) {
    const strip = /[【】「」（）()·｜|→▶✕✓✅①②③④🎯💡🌅🌉🚂⚡🔥🌊🐾🌰📖🏡✨🎉⚠️🔮🆘🧭🛠️💬🔊🔄🏳️🌟🎩🪑🏅]/g;
    return String(text).replace(strip, '').trim();
  }

  speak(text) {
    if (!this.voiceEnabled) return;
    this.stopSpeech();
    const key = String(text);
    const clip = VOICE_MANIFEST[key];
    if (clip) {
      const seq = this._speakSeq;
      this._playVoiceClip(import.meta.env.BASE_URL + 'voice/' + clip, key, seq);
      return;
    }
    this._speakSystem(key);
  }

  async _playVoiceClip(url, raw, seq) {
    const ctx = this._ensureCtx();
    if (!ctx) { this._speakSystem(raw); return; }
    try {
      let buf = this._voiceBufs.get(url);
      if (!buf) {
        const res = await fetch(url);
        if (!res.ok) throw new Error('voice clip ' + res.status);
        const ab = await res.arrayBuffer();
        buf = await new Promise((resolve, reject) => ctx.decodeAudioData(ab, resolve, reject));
        this._voiceBufs.set(url, buf);
      }
      if (seq !== this._speakSeq) return; // 期间被新的朗读打断
      const src = ctx.createBufferSource();
      src.buffer = buf;
      const g = ctx.createGain();
      g.gain.value = 1.2;
      src.connect(g).connect(this._out || ctx.destination);
      this._voiceSrc = src;
      src.onended = () => {
        if (this._voiceSrc === src) this._voiceSrc = null;
        try { g.disconnect(); } catch (e) { /* ignore */ }
      };
      src.start();
    } catch (e) {
      if (seq === this._speakSeq) this._speakSystem(raw);
    }
  }

  _speakSystem(text) {
    if (!('speechSynthesis' in window)) return;
    const cleaned = this.clean(text);
    if (!cleaned) return;
    window.speechSynthesis.cancel();
    if (!this.zhVoice) this._pickVoice();
    const u = new SpeechSynthesisUtterance(cleaned);
    u.lang = 'zh-CN';
    u.rate = 0.93; u.pitch = 1.04; u.volume = 1.0;
    if (this.zhVoice) u.voice = this.zhVoice;
    window.speechSynthesis.speak(u);
  }

  stopSpeech() {
    this._speakSeq++;
    if (this._voiceSrc) {
      try { this._voiceSrc.stop(); } catch (e) { /* ignore */ }
      this._voiceSrc = null;
    }
    if ('speechSynthesis' in window) window.speechSynthesis.cancel();
  }

  // 预热：提前把全部配音解码进缓存，避免首次播放等网络/解码
  preloadVoices() {
    const ctx = this._ensureCtx();
    if (!ctx) return;
    for (const file of Object.values(VOICE_MANIFEST)) {
      const url = import.meta.env.BASE_URL + 'voice/' + file;
      if (this._voiceBufs.has(url)) continue;
      fetch(url)
        .then(r => r.arrayBuffer())
        .then(ab => new Promise((resolve, reject) => ctx.decodeAudioData(ab, resolve, reject)))
        .then(buf => { this._voiceBufs.set(url, buf); })
        .catch(() => {});
    }
  }

  // ---------- 游戏音效 ----------
  uiClick() {
    this._play([{ kind: 'wood', f: 470, dur: 0.1, vel: 0.95, wet: 0.4 }], 0.18, 0.26);
  }

  chime(idx = 0) {
    const f = PENTATONIC[((idx % 5) + 5) % 5];
    this._play([{ f, dur: 0.95, vel: 1 }], 0.26, 0.42);
  }

  errorGentle() {
    this._play([
      { f: 392.0, dur: 0.6, at: 0, vel: 0.9 },
      { f: 349.23, dur: 0.7, at: 0.14, vel: 0.8 },
    ], 0.2, 0.34);
  }

  magicCast() {
    this._play([
      { f: 523.25, dur: 0.7, at: 0, vel: 0.85 },
      { f: 659.25, dur: 0.75, at: 0.07, vel: 0.9 },
      { f: 783.99, dur: 0.85, at: 0.14, vel: 0.95 },
      { f: 1046.5, dur: 1.0, at: 0.22, vel: 1 },
      { f: 1567.98, dur: 0.7, at: 0.27, vel: 0.32, pan: 0.3 },
    ], 0.24, 0.46);
  }

  worldUnlock() {
    this._play([
      { f: 523.25, dur: 0.85, at: 0, vel: 0.9 },
      { f: 659.25, dur: 0.85, at: 0.09, vel: 0.92 },
      { f: 783.99, dur: 0.95, at: 0.18, vel: 0.96 },
      { f: 1046.5, dur: 1.15, at: 0.3, vel: 1 },
    ], 0.25, 0.44);
  }

  captureFanfare() {
    this._play([
      { f: 392.0, dur: 0.9, at: 0, vel: 0.6, pan: -0.2 },
      { f: 523.25, dur: 0.8, at: 0.02, vel: 0.88 },
      { f: 659.25, dur: 0.85, at: 0.13, vel: 0.92 },
      { f: 783.99, dur: 0.95, at: 0.24, vel: 0.96 },
      { f: 1046.5, dur: 1.25, at: 0.38, vel: 1 },
      { f: 1567.98, dur: 0.8, at: 0.46, vel: 0.3, pan: 0.25 },
    ], 0.26, 0.48);
  }

  happy() {
    this._play([
      { f: 659.25, dur: 0.7, at: 0, vel: 0.88 },
      { f: 880.0, dur: 0.75, at: 0.085, vel: 0.92 },
      { f: 1108.73, dur: 0.9, at: 0.17, vel: 0.95 },
    ], 0.22, 0.4);
  }

  // 落脚：极轻的软木点击，左右脚略不同音高，几乎不占混响
  step(side = 0) {
    this._play([{ kind: 'wood', f: side > 0 ? 148 : 126, dur: 0.1, vel: 1, wet: 0.3, pan: side > 0 ? 0.18 : -0.18 }], 0.085, 0.12);
  }
}

function madeIRCache(ctx) {
  const key = '__wb_ir';
  if (!ctx[key]) ctx[key] = makeIR(ctx);
  return ctx[key];
}

export const Audio = new AudioClass();
export { renderKalimba, renderWood, scoreVoice };
