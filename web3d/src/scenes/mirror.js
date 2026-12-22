// 灵兽奇境 3D · 第三章「镜海词湾」探索世界（v10 接入：三年级 · 词句与想象）
// 四座主题浮空岛：镜海词湾（主岛，被镜河分成东西两岸）＋ 珊瑚浅湾（西）＋ 海风礁岸（东）＋ 星砂灯洲（北）；
// 三条连岛吊桥 + 镜面渡口（点亮「镜面渡口」镜海印记后浮桥出现，可跨过镜河）。
// 玩法循环与第一、二章同构（共用 seasons.js 的 createIslandScene 场景工厂）：
//   11 枚镜海印记（点击 → 对话 → 答对一小道本章题 → 落旗标）
//   ＋ 11 座试炼星门（记忆/石桥/音律/星图/问答五母题，按主线位置分四档难度）
//   ＋ 5 个闲逛副本（闲逛一会儿浮出信标）＋ 15 枚散落知识点（本章 80 条三年级题库）
//   ＋ 32 枚橡果 ＋ 8 位海洋小伙伴；主线 22 关，旗标写进 chapters.ch3.flags。
import { CH3, CH3_SIGILS, CH3_NPCS, CH3_DIALOGS, CH3_ACORNS, questHint3 } from '../data.js';
import { createIslandScene } from './seasons.js';

// 四岛主题调色板（植被 / 花色）
const CH3_SCENERY = {
  main: { trees: [[0x6FC7A8, 'round', 20], [0x86D6B4, 'round', 16], [0xF2B0C2, 'round', 8]], pine: 0, bush: 0x74C2A4, flowers: [0xFFB6C8, 0xFFE58A, 0xFFFFFF, 0xC9F0F2], nT: 18, nF: 32, nB: 8, nR: 4 },
  west: { trees: [[0xE8A8A0, 'round', 12], [0xF2BEB8, 'round', 8], [0x8FD8C8, 'round', 4]], pine: 0, bush: 0xE0A098, flowers: [0xFFC9D6, 0xFFE3B0, 0xFFFFFF], nT: 12, nF: 24, nB: 7, nR: 4 },
  east: { trees: [[0x6FBFB8, 'round', 16], [0x8FD2C8, 'round', 12], [0xD9C48C, 'round', 8]], pine: 0, bush: 0x7FC2B4, flowers: [0xFFF0C8, 0xFFC48A, 0xE0F4F8], nT: 14, nF: 24, nB: 6, nR: 5 },
  north: { trees: [[0x9AB6D8, 'pine', 10], [0xB6CDE6, 'round', 8]], pine: 4, bush: 0xA8BCD8, flowers: [0xFFFFFF, 0xE6F0FF, 0xD6E4FF], nT: 11, nF: 16, nB: 5, nR: 6 },
};
const CH3_HOUSES = [
  { x: 36, z: 4, rot: -0.35, wall: 0xF6E6C8, roof: 0x3F8FA8, island: 'main' },
  { x: -34, z: 6, rot: 0.4, wall: 0xFBF0D8, roof: 0xE07A5A, island: 'main' },
  { x: 8, z: 34, rot: -0.15, wall: 0xF8EAD2, roof: 0xE0A84A, island: 'main' },
  { x: -120, z: 36, rot: 0.2, wall: 0xF6DAD4, roof: 0xC9786E, island: 'west' },
  { x: 128, z: 36, rot: -0.3, wall: 0xE8F0E8, roof: 0x4A9A98, island: 'east' },
  { x: 22, z: -114, rot: 0.25, wall: 0xEEF3F6, roof: 0x7F8FC8, island: 'north' },
];

const CH3_SCENE = {
  chapter: CH3, sigils: CH3_SIGILS, npcs: CH3_NPCS, dialogs: CH3_DIALOGS, acorns: CH3_ACORNS,
  questHint: questHint3, sceneName: 'mirror',
  spawn: { x: -8, z: 26 }, cam: { y: 13.6, z: 25.5, lookY: 2.8, lookZ: -5.2 },
  gradeLabel: '三年级', sigilNoun: '镜海印记',
  storyLabel: '镜海词湾主线星旅', storyKicker: '第三章主线星旅 · 序章',
  hintText: '点击地面走路 · WASD 也能走 · 空格跳跃 · 点亮镜海印记和试炼星门，让镜海重新亮起来',
  storyNote: '镜海词湾是三年级的群岛世界：点亮 11 枚镜海印记（答对本章小题），通过 11 座试炼星门（记忆 / 石桥 / 音律 / 星图 / 问答，按主线位置分四档难度），中后期还有闲逛副本的镜海小故事。答对知识题、通关星门与副本都会喂养灵兽活力并记入七领域成长。',
  lakeMsg: '潮池里住着小海葵，绕岸边走吧',
  crossedMsg: '小脚丫不踩镜水，走镜面渡口过河呀',
  collapsePlace: '词湾入口',
  skyCloud: 0xF0FBFF,
  ribbonSand: 0xEFE3BE, ribbonWater: 0x5FCBE8,
  bridgePalette: { a: 0x6FB6C6, b: 0x5FA4B6, rail: 0x466E7E, post: 0x3E6474 },
  lakeStyle: 'tidepool',
  guideByIsland: { main: 'dolphin', west: 'coral', east: 'seahorse', north: 'starfish' },
  scenery: CH3_SCENERY, houses: CH3_HOUSES,
};

export const MirrorScene = createIslandScene(CH3_SCENE);
