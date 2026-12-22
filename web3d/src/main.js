// 灵兽奇境 3D · 主入口与场景路由
import * as THREE from 'three';
import './style.css';
import './ui/adventure.css';
import './ui/journey.css';
import './ui/encounter.css';
import './ui/trials.css';
import { GameState } from './state.js';
import { setupStage } from './toon.js';
import { clearUI } from './ui.js';
import { Audio } from './audio.js';
import { CharacterSelectScene } from './scenes/characterSelect.js';
import { OverworldScene } from './scenes/overworld.js';
import { BattleScene } from './scenes/battle.js';
import { PuzzleScene } from './scenes/puzzle.js';
import { HomeScene } from './scenes/home.js';
import { CompendiumScene } from './scenes/compendium.js';
import { TrialScene } from './scenes/trial.js';
import { SeasonsScene } from './scenes/seasons.js';
import { MirrorScene } from './scenes/mirror.js';

const canvas = document.getElementById('app');
const stage = setupStage(canvas);
const ctx = { stage, navigate, THREE, resume: () => navigate(chapterScene(GameState.active_chapter)) };

let current = null;
let raf = 0;
const clock = new THREE.Clock();

function disposeCurrent() {
  cancelAnimationFrame(raf);
  clearUI();
  if (current && current.dispose) current.dispose();
  // 只移除场景对象，保留全局灯光（scene.clear 会把灯光也删掉导致全黑）
  for (let i = stage.scene.children.length - 1; i >= 0; i--) {
    const child = stage.scene.children[i];
    if (child.isLight) continue;
    stage.scene.remove(child);
  }
  stage.particles.items.forEach(p => { stage.scene.remove(p.sp); p.sp.material.dispose(); });
  stage.particles.items.length = 0;
}

function navigate(name, params = {}) {
  Audio.stopSpeech();
  disposeCurrent();
  const factory = {
    select: CharacterSelectScene,
    overworld: OverworldScene,
    battle: BattleScene,
    puzzle: PuzzleScene,
    home: HomeScene,
    compendium: CompendiumScene,
    trial: TrialScene,
    seasons: SeasonsScene,
    mirror: MirrorScene,
  }[name] || CharacterSelectScene;
  current = factory(ctx, params);
  current.start && current.start();
  clock.start();
  function frame() {
    raf = requestAnimationFrame(frame);
    const dt = Math.min(clock.getDelta(), 0.05);
    const t = clock.elapsedTime;
    current.update && current.update(dt, t);
    stage.particles.update(dt);
    stage.renderer.render(stage.scene, stage.camera);
  }
  frame();
}

window.__nav = navigate; // 便于调试与自动化测试
window.__THREE = THREE;
window.__stage = stage;
function chapterScene(id) { return id === 'ch2' ? 'seasons' : id === 'ch3' ? 'mirror' : 'overworld'; }
navigate(GameState.hero_created ? chapterScene(GameState.active_chapter) : 'select');
// 有空就预热语音素材（首次手势后 AudioContext 会 resume）
setTimeout(() => Audio.preloadVoices(), 300);
