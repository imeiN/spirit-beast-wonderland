# 统一存档与学习证据 Schema · save-v2 工程契约

本契约取代 `godot3d/scripts/book.gd` 旧版线性单档结构（`dawn-v1.json`），明确多孩子隔离、只追加学习证据链、移除时间衰减扣分，以及针对 iOS Safari 七天站点清理策略的防丢档保活方案。

## 一、从 dawn-v1 到 save-v2 的无损迁移底线

1. **废弃线性进度推导。** 彻底移除 `book.gd` 以「首个缺失 `flag` 下标」计算 `progress` 的做法，改由 `world_flags` 字典与 `quest_states` 状态表驱动（对应 `23` DAG 评估器）。
2. **立即拆除掌握度时间衰减。** 删除 `book.gd` 中按间隔天数乘以 `1 - days * 0.08` 的旧公式，严格执行 `12`「长期未玩绝不扣减已获能力、只加待复核书签」原则。旧 `mastery` 星级仅转入 `legacy_placement_hint` 用于摸底推荐，不伪造独立迁移或复测证据。
3. **同人换装共享、多孩分档隔离。** 顶层由 `profiles[]` 管理多个孩子档案，切换阿墨/团团/糯糯外形仅改 `active_avatar` 字段，共用同一份 `learning_ledger` 与 `adventure` 进度。旧单档自动导入为 `profiles[0]` 并原样保留 `xp`、橡果、星尘、家具、帽子、天赋与 `world_flags`。

## 二、save-v2 顶层 JSON 结构规格

```json
{
  "schema_version": 2,
  "active_profile_id": "child_01",
  "profiles": {
    "child_01": {
      "display_name": "小禾",
      "active_avatar": "fox",
      "body_stage": "child",
      "accessibility": {
        "read_aloud": true,
        "left_handed": false,
        "reduced_motion": false,
        "step_by_step_boss": true
      },
      "adventure": {
        "level_xp": 1858,
        "talents": { "dash": 4, "guard": 4, "sight": 5, "treasure": 3 },
        "island_pickup_xp": { "ch1_main": 12 },
        "star_rank": 3,
        "acorns": 210,
        "stardust": 18,
        "badges": ["PR01_T4", "CX01_DONE"],
        "world_flags": { "altar_lit": true, "bridge_repaired": true },
        "memory_choices": {
          "A02": "main_channel",
          "A22": "white_circle",
          "B22": "zoned_clocks",
          "C20": "wait_quiet",
          "C22": "relay_lamps"
        },
        "quest_states": {
          "WJ01": "completed",
          "WE01": "stage_3_coordinating"
        },
        "professions": {
          "PR01": { "tier": 4, "works": ["O01", "O02", "O03", "CX01"] }
        }
      },
      "ecology": {
        "pacts": {
          "EC01": { "stage": "dual", "branch": "A", "nickname": "小星", "coops": 3 },
          "EC14": { "stage": "grown", "branch": "A", "nickname": "绕绕", "coops": 2 }
        },
        "active_squad": ["EC01", "EC07", "EC14"],
        "field_notes": { "EC09": { "clues": 2, "rejected_hypotheses": ["sweet_bag"] } }
      },
      "sanctuary_bookmarks": {
        "RD01": {
          "room_id": "RD01_R12",
          "proxy_stake_room": "RD01_R05",
          "proxy_stake_val": 3,
          "current_state": { "valves": [2, 3, 3] },
          "room_initial_state": { "valves": [0, 0, 0] },
          "opened_shortcuts": ["ladder_north"]
        }
      },
      "learning_ledger": {
        "clusters": {
          "MATH_MOD_CYCLE": {
            "state": "can_transfer",
            "recent_independent": ["Q_101", "Q_102", "Q_103", "Q_104", "Q_105"],
            "transfers_passed": ["TR_WE01", "TR_RD01"],
            "earliest_retest_utc": 1798512000,
            "needs_review_bookmark": false
          }
        },
        "evidence_log": [
          {
            "seq": 42,
            "utc": 1797907200,
            "behavior_id": "M08",
            "item_id": "RES_M08_F2_03",
            "family_id": "FAM_CYCLE_ALIGN",
            "exposure": "blind_reserved",
            "independent": true,
            "hint_level": "none",
            "disputed": false
          }
        ]
      }
    }
  }
}
```

## 三、损坏恢复与防 iOS Safari 七天清档协议

- **原子写入与双份镜像。** 原生端写 `user://save-v2.tmp` 校验 JSON 完整性后再替换 `user://save-v2.json`，并保留上一份成功快照 `user://save-v2.bak` 防断电损坏。
- **攻克 Safari ITP 七天回收风险。** iOS Safari 对非主屏幕网页可能清理超过七天未访问的本地存储，直接威胁 `12` 的 7/21/60 天延迟复测与跨周秘境挂签。Web 导出版本必须落实三项保活措施，一是在手册家长页角与树屋提供一键「导出本地备份文件（`.sbwsave.json`）」与「导入恢复」，二是在超过五天未备份且产生新进度时温和提示家长存一份至 iPad 文件应用，三是配置完整离线 PWA 清单支持「添加到主屏幕」以享受持久存储配额，终局推荐打包原生 iPad 应用彻底根除浏览器清理风险。
