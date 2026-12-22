# 数据驱动事件秘境与反证台 DSL · 拆除硬编码轨道契约

本契约用于替换 `godot3d/scripts/encounters.gd`、`dawn.gd` 的线性 3×22 硬编码，以及解决 `terrain.gd` 2.5D 单值高度图无法承载三层重叠秘境的底层工程冲突。

## 一、户外与室内三层秘境双空间子系统解耦

| 空间子系统 | 适用场景 | 地形与碰撞方案 | 导航与镜头避让方案 |
|---|---|---|---|
| 户外群岛子系统 | 晨曦、四时、镜海 13 岛及远航港湾 | 沿用 `terrain.gd` 单值高度网格与桥梁拱高解析函数 | 沿用跨桥分区图 BFS 加局部圆滑避障，保留树冠着色器透明避让 |
| 室内立体秘境子系统 | `RD01` 至 `RD08` 共八座多层连续秘境 | 独立 `.tscn` 分室模块化 3D 场景，`StaticBody3D` 真实网格碰撞支持垂直重叠三层 | Godot 原生分层 `NavigationRegion3D` 加电梯/虹吸梯/滑道连接点，相机改用弹簧臂射线检测室内墙体防穿模 |

切入秘境门廊时卸载户外高频植被网格释放显存，仅保留精简场景上下文，挂签返回时无损恢复户外坐标与朝向。

## 二、非线性任务与桥梁 DAG 前置表达式 DSL

所有主线节点、桥梁通行、偶遇、世界事件与职业工单均用同一套纯数据表达式判定开放状态，彻底消除 `dawn.gd` 硬锁东桥等死锁问题。

```json
{
  "id": "A14",
  "prereq": {
    "all": [
      { "flag": "A07_started" }
    ],
    "any": [
      { "flag": "east_bridge_open" },
      { "flag": "mine_entry_seen" }
    ]
  },
  "entries": [
    { "type": "inspect_object", "target": "mine_cart_scale" },
    { "type": "npc_talk", "npc": "beaver_workshop" },
    { "type": "companion_sense", "beast": "EC19" }
  ],
  "on_complete": [
    { "set_flag": "A14_done", "value": true },
    { "unlock_world_change": "mine_dual_ledger_stand" }
  ]
}
```

## 三、三层秘境拓扑、节拍首领与三步反证台数据契约

1. **秘境跨层信号表（`sanctuary_dsl`）。** 每座秘境以 JSON 定义房间列表、楼层号 `floor ∈ {1, 2, 3}`、双向门/单向滑道边、以及跨层联动信号（例如下层 `RD01_R15` 拨动开关触发 `emit: "upper_water_level_delta"`，若 `proxy_stake_room == "RD01_R05"` 则直接推送读数至右上剖面缩略卡）。
2. **统一棋盘战斗配置（`board_battle_dsl`）。** 首部 `05B` 配置为 `rows: 1, cols: 3`，第二部 `05I` 配置为 `rows: 3, cols: 4`，共用同一套 `BoardBattleEngine`。每个阶段声明 `waves[]`（波纹坐标公式或网格掩码）、`combo_triggers[]`（连携技 ID 与公用器械等价触发点）与 `core_workbench`（阶段三建模或反证台配置）。
3. **三步实验反证台契约（`counterexample_dsl`）。** 统一驱动 `WE01`、`WE02`、`EP05`、`EP06`、`MP02`、`MP03`、`MP04`、`OM01`、`OM04` 等全部证明场景。

```json
{
  "workbench_id": "WB_WE01_PARITY",
  "mode": "construct_or_disprove",
  "has_solution": false,
  "min_conflict_trials_before_disprove": 1,
  "evidence_cards": [
    { "id": "C1", "icon": "lamp_2beat", "audio": "wb_we01_c1.ogg", "text": "晨曦每2拍一亮，必占满全部奇拍或偶拍" },
    { "id": "C2", "icon": "pair_odd_even", "audio": "wb_we01_c2.ogg", "text": "环上任意连续两拍必为一奇一偶" },
    { "id": "D1", "icon": "ship_fog", "audio": "wb_we01_d1.ogg", "text": "三座灯塔总拍数合起来太大了", "distractor": true },
    { "id": "D2", "icon": "star_lake", "audio": "wb_we01_d2.ogg", "text": "星湖灯只要晚一拍就能避开", "distractor": true }
  ],
  "accepted_proof_sets": [
    ["C1", "C2"]
  ]
}
```
