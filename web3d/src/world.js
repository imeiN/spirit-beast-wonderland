// 灵兽奇境 3D · 章节世界几何与寻路引擎（多章节：第一章「晨曦群岛」/ 第二章「四时原野」/ 第三章「镜海词湾」）
// 地理数据（岛屿 / 吊桥 / 河流 / 分区）来自各章节配置包的 `world` 字段；
// 本文件只负责派生：吊桥向量、可行走域、地面高度、分区与跨区寻路。
// 物理边界、点击寻路、走步箭头、散落知识点撒点共用这一份世界数据。
// 旧代码仍可直接使用文件底部导出的第一章默认实例（ISLANDS / SPANS / walkable ...）。
import * as THREE from 'three';
import { CH1 } from './chapters/ch1.js';
import { CH2 } from './chapters/ch2.js';
import { CH3 } from './chapters/ch3.js';

// 河桥未修时的挡路提示（按章节可覆盖）
const DEFAULT_RIVER_MSG = '河水挡住啦，先帮河狸木匠修好木桥吧';

// 由一份章节 world 配置派生一整套世界 API（几何 + 寻路），各章节互不影响
export function createWorld(W) {
  const RIVER_BLOCK = W.riverBlock;
  const RIVER_HALF_LEN = W.riverHalfLen;
  const BRIDGE = W.bridge;
  const streamX = W.streamX;
  const LAKE = W.lake;
  const BRIDGE_FLAG = W.bridgeFlag || 'bridge_repaired';
  const RIVER_MSG = W.blockedMsg || DEFAULT_RIVER_MSG;

  // 浮空岛（章节配置原样导出）
  const ISLANDS = W.islands;
  const ISLAND = Object.fromEntries(ISLANDS.map(i => [i.id, i]));

  // 连岛吊桥：在章节配置的原始端点之上派生方向向量 / 长度 / 法线 / 主岛一侧的分区
  // mainZone = 吊桥 a 端（主岛端）落在河哪一侧：西岸 mainW / 东岸 mainE
  const SPANS = W.spans.map(s => {
    const [ax, az] = s.a, [bx, bz] = s.b;
    const dx = bx - ax, dz = bz - az, len = Math.hypot(dx, dz);
    const ux = dx / len, uz = dz / len;
    return {
      ...s, ax, az, bx, bz, len, ux, uz, nx: -uz, nz: ux,
      mainZone: (ax - streamX(az)) >= 0 ? 'mainE' : 'mainW',
    };
  });
  const SPAN = Object.fromEntries(SPANS.map(s => [s.id, s]));

  // 点是否落在吊桥桥面矩形内（沿桥向 ±0.45 容差，便于桥头衔接）
  function onSpan(x, z) {
    for (const s of SPANS) {
      const dx = x - s.ax, dz = z - s.az;
      const along = dx * s.ux + dz * s.uz;
      if (along < -0.45 || along > s.len + 0.45) continue;
      const lat = dx * s.nx + dz * s.nz;
      if (Math.abs(lat) <= s.half) return s;
    }
    return null;
  }

  function spanDeckY(s, x, z) {
    const along = (x - s.ax) * s.ux + (z - s.az) * s.uz;
    const u = Math.max(0, Math.min(1, along / s.len));
    return s.baseY + s.archY * Math.sin(Math.PI * u);
  }
  function spanGroundY(x, z) {
    const s = onSpan(x, z);
    return s ? spanDeckY(s, x, z) : null;
  }

  // 位于某座岛的可行走圆内（visual=true 用岛顶视觉半径，供点击判定）
  function islandAt(x, z, visual = false) {
    for (const is of ISLANDS) {
      // 1e-3 容差：引脚投影回岛缘时浮点误差恰好落在边界上，仍算在这座岛上
      if (Math.hypot(x - is.x, z - is.z) <= (visual ? is.r : is.edge) + 1e-3) return is;
    }
    return null;
  }

  // 可行走域 = 各岛的可站圆 ∪ 连岛吊桥桥面
  function walkable(x, z) {
    return !!islandAt(x, z, false) || !!onSpan(x, z);
  }

  // 出界时投影回可行走域并集边界上最近的点
  function nearestWalkable(x, z) {
    let bx = x, bz = z, bd = Infinity;
    for (const is of ISLANDS) {
      const dx = x - is.x, dz = z - is.z, d = Math.hypot(dx, dz);
      let px = x, pz = z;
      if (d > is.edge) {
        px = is.x + (dx / d) * is.edge;
        pz = is.z + (dz / d) * is.edge;
      }
      const dd = Math.hypot(px - x, pz - z);
      if (dd < bd) { bd = dd; bx = px; bz = pz; }
    }
    for (const s of SPANS) {
      const dx = x - s.ax, dz = z - s.az;
      const along = Math.max(0, Math.min(s.len, dx * s.ux + dz * s.uz));
      const lat = Math.max(-s.half, Math.min(s.half, dx * s.nx + dz * s.nz));
      const px = s.ax + s.ux * along + s.nx * lat, pz = s.az + s.uz * along + s.nz * lat;
      const dd = Math.hypot(px - x, pz - z);
      if (dd < bd) { bd = dd; bx = px; bz = pz; }
    }
    return [bx, bz];
  }

  function onMainBridgeRect(x, z) {
    const bx = streamX(BRIDGE.z);
    return Math.abs(x - bx) <= BRIDGE.halfLen && Math.abs(z - BRIDGE.z) <= BRIDGE.half;
  }

  // 分区：主岛西岸 / 主岛东岸 + 各卫星岛（顺序来自章节配置）
  const ZONES = W.zones;
  function zoneOf(x, z) {
    const is = islandAt(x, z, false);
    if (is && is.id !== 'main') return is.id;
    const s = onSpan(x, z);
    if (s) return s.mainZone;                        // 吊桥桥面归属主岛那一侧的岸
    return (x - streamX(z)) >= 0 ? 'mainE' : 'mainW';
  }
  const ZONE_LABEL = W.zoneLabels;

  // ---------- 分区图寻路（河桥 + 各吊桥组成的图，BFS 最短路）----------
  // 边：mainW ↔ mainE（河桥，修好后通行）；每座卫星岛 ↔ 它吊桥所落的主岛一侧（始终可走）
  function zoneEdges(flags) {
    const adj = {};
    const add = (a, b, e) => {
      (adj[a] = adj[a] || []).push({ to: b, e });
      (adj[b] = adj[b] || []).push({ to: a, e });
    };
    if (flags && flags[BRIDGE_FLAG]) add('mainW', 'mainE', { kind: 'river' });
    for (const s of SPANS) add(s.mainZone, s.id, { kind: 'span', span: s });
    return adj;
  }

  function bridgeHead(side) {
    const bx = streamX(BRIDGE.z), head = BRIDGE.halfLen + 0.35;
    return [side === 'mainE' ? bx + head : bx - head, BRIDGE.z];
  }

  // 从 u 分区跨一条边到 v 分区时的落脚折线（不含终点）：桥头 / 吊桥两端
  function edgeWaypoints(u, v, e) {
    if (e.kind === 'river') return [bridgeHead(u), bridgeHead(v)];
    const s = e.span;
    return u === s.mainZone ? [[s.ax, s.az], [s.bx, s.bz]] : [[s.bx, s.bz], [s.ax, s.az]];
  }

  function mainSideOf(zone) {
    if (zone === 'mainW' || zone === 'mainE') return zone;
    const s = SPANS.find(sp => sp.id === zone);
    return s ? s.mainZone : 'mainW';
  }

  function toVec(list) {
    return list.map(([x, z]) => new THREE.Vector3(x, 0, z));
  }

  // 分区图上的最短路（不含终点坐标）；无路可走（河桥未修）返回 null
  function zoneRoute(from, to, flags) {
    if (from === to) return [];
    const adj = zoneEdges(flags);
    const prev = { [from]: null };
    const q = [from];
    while (q.length) {
      const u = q.shift();
      for (const { to: v, e } of (adj[u] || [])) {
        if (v in prev) continue;
        prev[v] = { u, e };
        if (v === to) {
          const steps = [];
          let cur = v;
          while (prev[cur]) { steps.unshift({ from: prev[cur].u, to: cur, e: prev[cur].e }); cur = prev[cur].u; }
          const pts = [];
          for (const st of steps) pts.push(...edgeWaypoints(st.from, st.to, st.e));
          return pts;
        }
        q.push(v);
      }
    }
    return null;
  }

  // 跨岛寻路折线：同区直达；跨区沿分区图（河桥 / 连岛吊桥）走最短路。
  // 返回 { path: Vector3[] | null, blocked: string | null }
  function planRoute(fx, fz, tx, tz, flags) {
    const target = new THREE.Vector3(tx, 0, tz);
    const destZone = zoneOf(tx, tz);
    const curSpan = onSpan(fx, fz);
    if (curSpan) {
      if (onSpan(tx, tz) === curSpan) return { path: [target], blocked: null };
      // 站在吊桥上：目标在桥那头的岛就直接走到 b 端；否则回到 a 端再按分区图走
      if (destZone === curSpan.id) return { path: [new THREE.Vector3(curSpan.bx, 0, curSpan.bz), target], blocked: null };
      const rest = zoneRoute(curSpan.mainZone, destZone, flags);
      if (!rest) return { path: null, blocked: RIVER_MSG };
      return { path: [new THREE.Vector3(curSpan.ax, 0, curSpan.az), ...toVec(rest), target], blocked: null };
    }
    if (flags && flags[BRIDGE_FLAG] && onMainBridgeRect(fx, fz)) {
      // 站在河桥上：先走到目标那一侧的桥头，再按分区图走
      const bank = mainSideOf(destZone);
      const rest = zoneRoute(bank, destZone, flags);
      if (!rest) return { path: null, blocked: RIVER_MSG };
      return { path: [...toVec([bridgeHead(bank)]), ...toVec(rest), target], blocked: null };
    }
    const from = zoneOf(fx, fz);
    if (from === destZone) return { path: [target], blocked: null };
    const mid = zoneRoute(from, destZone, flags);
    if (!mid) return { path: null, blocked: RIVER_MSG };
    return { path: [...toVec(mid), target], blocked: null };
  }

  return {
    RIVER_BLOCK, RIVER_HALF_LEN, BRIDGE, streamX, LAKE, BRIDGE_FLAG, RIVER_MSG,
    ISLANDS, ISLAND, SPANS, SPAN, ZONES, ZONE_LABEL,
    onSpan, spanDeckY, spanGroundY, islandAt, walkable, nearestWalkable,
    onMainBridgeRect, zoneOf, planRoute,
  };
}

// 第一章默认实例（旧导出名逐字保留，等价于 v7 的 world.js）
const W1 = createWorld(CH1.world);
export const {
  RIVER_BLOCK, RIVER_HALF_LEN, BRIDGE, streamX, LAKE,
  ISLANDS, ISLAND, SPANS, SPAN, onSpan, spanDeckY, spanGroundY,
  islandAt, walkable, nearestWalkable, onMainBridgeRect, zoneOf, ZONES, ZONE_LABEL, planRoute,
} = W1;

// 按章节取世界 API（缓存）；未知章节回落到第一章
const WORLD_CACHE = new Map([[CH1.id, W1]]);
const WORLD_CFG = { [CH1.id]: CH1.world, [CH2.id]: CH2.world, [CH3.id]: CH3.world };
export function worldFor(chapterId) {
  if (!WORLD_CACHE.has(chapterId)) {
    const cfg = WORLD_CFG[chapterId] || CH1.world;
    WORLD_CACHE.set(chapterId, createWorld(cfg));
  }
  return WORLD_CACHE.get(chapterId);
}
