# 灵兽奇境 · 万象群岛 — 世界观与内容承载规划

> 版本 v1.10 · 2026-12-19 · 适用范围：`web3d/` 3D 版（主实现），叙事与命名兼容 Godot 2D 版
> 状态标记：✅ 已落地　🧭 规划中　·　v1.4 更新：**岛本身就是一片大天地**——五岛再放大（约 330m×300m，主岛 r64 / 卫星岛 r40~46），每岛新增岛内高山（13 座）、山间溪流与崖口瀑布（5 条溪 / 4 处山腰瀑布 / 5 处岛缘瀑布）、2~3 层尖顶小屋（16 栋）；六处地标升级为高大建筑；环境生命力再扩容（39 峰 / 20 小动物 / 36 蝴蝶 / ~1030 花草 / 48 橡果）
> v1.5 更新：**主线 + 成长 + 活力**——主角改为三位人类小朋友（阿墨/团团/糯糯，类人四肢骨架）并保留动物岛民；新增序章与 22 关主线阶梯（11 探索 + 11 试炼星门交替）、11 座试炼星门（5 种小游戏母题）、5 个闲逛副本、灵兽活力系统（七领域知识喂养，归零温和回城但有代价）、七领域知识（122 条题库）与 6 级称号、图鉴「主角成长」页；存档 v5
> v1.6 更新：**难关重重**——试炼按主线位置分四档难度（入门★/进阶★★/挑战★★★/大师★★★★：心数、题量、限时、干扰项、奖励倍率随之变化）；主线 ≥12 关后四座卫星岛桥头出现**拦路星雾**（限时雾题，答对驱散得奖励，答错/超时扣活力并推回、冷却重试）；主线 ≥16 关后探索中**天降星陨**（预警圈→落下，命中扣活力击退，躲开掉「星陨核」可拾取）；存档 v6
> v1.7 更新：**一年级完整 + 二年级内容就绪**——第一章题库补齐到 193 条（拼音规则/标点句子/偏旁笔顺/100 以内数/分类规律/英语课堂/科学材料/安全扩展等），槽位密度 12→25；新建第二章「四时原野 · 四季与时间」内容包与 80 条二年级题库（表内乘除、认识时间、100 以内加减、长度质量、部首查字、四季诗文、句子写话、字母与英语句型等），注册为内容就绪章节（星图显示「内容已备」）；旧章节（ch1）玩法与存档不变
> v1.8 更新：**四时原野世界接入**——第二章升为 live 并入 `CHAPTERS`：四岛三吊桥、谷雨溪与谷雨小桥、夏至荷塘、11 枚四时印记（答对点亮）、11 座试炼星门（tier 1,1,1,2,2,2,3,3,3,4,4）、5 个闲逛副本、32 枚橡果、15 枚知识点、7 位小伙伴；抽出通用世界引擎 `createWorld / worldFor(id)`；存档 v7（`current_chapter` + `chapters.ch2` 独立桶）；星图第二章改为金色可前往 live 卡，试炼返回按钮按章节显示「回到四时原野」；详见 §12
> v1.9 更新（第一步）：**第三章「镜海词湾」内容就绪**——新建三年级内容包（6 星印 / 15 主题 / 22 关主线（11 镜海印记 + 11 试炼星门）/ 5 个闲逛副本 / 4 岛领域）与 80 条三年级题库（全库 353 条），以 `status:'content'` 注册进 `CONTENT_CHAPTERS`，星图新增绿色「内容已备」卡（ch4/ch5 仍为锁定蓝图）；群岛世界几何 / 坐标 / NPC / 橡果待第二步「世界接入」；详见 §13
> v1.10 更新（第二步）：**第三章「镜海词湾」世界接入**——`chapters/ch3.js` 补齐四岛几何 / 三座吊桥 / 镜河与镜面渡口 / 潮池、11 枚镜海印记坐标与造型、11 座试炼星门坐标、8 位海洋小伙伴与对话、32 枚橡果、15 个知识槽位；`status:'content'` → `'live'` 并入 `CHAPTERS`（`CONTENT_CHAPTERS` 清空），存档仍 v7 自动多出 `chapters.ch3` 桶、`current_chapter` 可为 `ch3`；把 `scenes/seasons.js` 重构为通用群岛场景工厂 `createIslandScene(cfg)`，新增 `scenes/mirror.js`（`MirrorScene = createIslandScene(CH3_SCENE)`），`main.js` 增 `mirror` 路由，`compendium.js` 星图第三章升金色可前往 live 卡，`trial.js` 返回「回到镜海词湾」；详见 §14

**一句话世界观**：云海之上，每一座岛都是一颗还没被完全读懂的星星。孩子和灵兽伙伴一起，把散落在风里的知识星尘捡回来、把迷糊的云雾想明白，让头顶的万象星图重新亮起来。

---

## 0. 先讲原理：世界观是「承载层」，不是背景故事

当知识点从 42 条涨到 400 条、闯关从 3 个涨到 30 个时，真正会撞上的不是渲染或性能，而是三个内容问题：

| 问题 | 没有世界观规划时 | 有世界观规划时 |
|---|---|---|
| 场景从哪来 | 每个知识点定制一个场景，代码/美术线性膨胀 | 世界观给出「母题」，新关卡 = 母题模板 × 数据包 |
| 知识放哪 | 全挤在同一张地图，或强行平均分 | 按「环境语义槽位」自然散落，数量可配、密度可控 |
| 为什么在这 | 关卡与知识靠贴标签，孩子感觉是「做题」 | 地标、NPC、机关、迷雾都是知识状态的化身，玩就是学 |
| 如何持续更新 | 每章改一次主世界，越改越脆 | 章节 = 配置包，新增章节不改旧章节代码 |

所以这份规划不是设定集，而是三层约定：

1. **语义约定**：世界里的每个名词都对应一个教学/玩法概念（§1.2 对照表）。
2. **容量约定**：一章装多少岛、多少关、多少知识、多少星印（§2 预算）。
3. **扩展约定**：新增一章 / 一岛 / 一关 / 一批知识，只改哪几处（§6）。

四条设计公理：

- **知识即光**：世界的亮与暗只由「是否弄懂」决定，不由打败谁决定。
- **迷雾非恶**：所有冲突都是「还没想明白」，Boss 被驱散后化为伙伴而非消灭。
- **三科共栖**：一座岛讲一个完整的情境主题，语文 / 数学 / 英语为这个主题服务。
- **场景可复用**：能被世界观复用的场景，才允许做成独立关卡。

---

## 1. 世界设定

### 1.1 世界结构（四层垂直空间）

| 层 | 名称 | 是什么 | 承载什么 | 对应实现 |
|---|---|---|---|---|
| 天穹 | 万象星图 | 由「知星」连成的星座图 | 课程图谱与章节进度 | `compendium.js` 星图页（✅ 默认页签）+ HUD「星图」入口 |
| 云海 | 知识云与迷糊云雾 | 未想通的知识念头凝成的云 | 散落知识（知识云）、Boss 与迷雾 | `KnowledgeField` sky 槽位 / `battle.js` 雾盾 |
| 浮岛 | 章节群岛 | 悬在云海上的岛，一座岛一颗「星印」 | 地图、探索、地标、NPC、关卡入口 | `world.js` ISLANDS/SPANS、`overworld.js` |
| 家 | 秘密树屋 | 星旅人的落脚处，浮在群岛之间 | 家园、图鉴、换装、宠物 | `home.js` / `compendium.js` |

群岛的浮力来自岛心的「星印」：星印蒙尘 → 岛屿褪色、道路断开、灵兽躲起来；星印点亮 → 桥修好、风车转起来、矿洞亮灯、新岛从云海里浮出来。

现有第一章的 `altar_lit → bridge_repaired → cart_cleared → boss_defeated` 是「点亮主岛星印」的四步；`windmill_spun / mechcoon_met / mine_spun` 是两座卫星岛的星印碎片。

### 1.2 核心名词对照（叙事 ↔ 教学/玩法 ↔ 代码）

| 世界观名词 | 孩子看到的样子 | 教学/玩法本质 | 现有承载（✅） |
|---|---|---|---|
| 星旅人 | 孩子扮演的**人类小朋友**主角（阿墨/团团/糯糯） | 学习者身份；三种探索风格：观察发现 / 动手建造 / 聆听表达 | `HERO_CATALOG`、`toon.js` `buildKid`（类人 Pivot 骨架） |
| 灵兽 | 跟在身后的伙伴、可收集的图鉴成员 | 陪伴与奖励；掌握度的情感化伙伴；需要「知识喂养」的活力 | `SPIRIT_CATALOG`、`buildSpirit`、`captured_spirits`、`pet_vitality` |
| 知识星尘 | 河面/草地/树上/云朵上飘着的小书和短标签 | 轻量、随机、无压力的知识点曝光 | `knowledge.js` 七领域 122 条题库、12 个散点 |
| 知识小问答 | 点开星尘弹出的答题卡：题干 + 三个选项 | 主动回忆式微学习：答错给方向提示，答对揭示讲解并朗读 | `KNOWLEDGE_BANK[].quiz`、`.know-card` |
| 星尘结晶 | 答对后掉落的 ✨ 小结晶，计数显示在 HUD 橡果旁 | 答题奖励的收集物（也用于星门 / 副本奖励与活力耗尽代价） | `GameState.stardust`、HUD |
| 灵兽活力 | HUD 顶部心形胶囊 + 进度条 + 百分比（0~100） | 成长节律：游荡自然下降，靠知识喂养回升；归零温和回城有代价 | `pet_vitality`、`feed_total`、`pet_deaths`、`applyCollapse` |
| 七领域成长 | 图鉴「🌱 主角成长」页：7 个领域的学习次数与掌握度 | 把「学习」本身变成可见的成长维度（语文/数学/英语/自然科学/生活安全/艺术审美/情绪品格） | `learned`、`DOMAINS`、`recordLearn` |
| 星印 | 点亮后镶在图鉴/星图上的小徽记 | 一个被掌握的知识点主题 | `chapters/ch1.js` 的 `mastery`（6 枚）、存档 `chapters.ch1.stars` |
| 迷雾 | 遮住岛色、挡住道路的灰雾 | 尚未掌握 / 不熟练造成的困惑 | 雾盾、`boss_defeated` 旗标、Boss 本体 |
| 迷糊云雾兽 | 圆滚滚的云团 Boss，不凶只是迷糊 | 一组知识点的综合检验；驱散 = 想明白 | `battle.js`、战斗题库 |
| 万象星图 | 夜空里逐渐点亮的星座 | 整门课程的掌握度总览；家长可见的进度 | `compendium.js` 星图页（✅：星座亮暗/掌握度详情/岛屿进度/锁定章节提示） |
| 星光橡果 | 路边捡的货币 | 探索与闯关的正反馈 | `acorns`、`ACORN_SPAWNS` |
| 试炼星门 | 岛上两层圆石台 + 石柱晶石 + 轨道星环 + 光幕的高门，未亮为领域色、通关点亮为金色 | 短小复习关：5 种母题（记忆星阵/算术架桥/音律花铃/星图连线/星尘问答），通关推进主线并喂养灵兽 | ✅ 五岛 11 座（主岛 3 + 每卫星岛 2）、`scenes/trial.js`、`TRIALS` |
| 闲逛副本 | 闲逛时在附近浮出的紫雾星核信标「迷雾副本 · 名称」 | 游离于主线之外的支线小故事：5 个副本各配 1 种母题，通关记 `dungeons_done` | ✅ 信标 `spawnDungeonBeacon`、`DUNGEONS`、`scenes/trial.js`（`mode:'dungeon'`） |
| 主线卷轴 | HUD「📜 主线」/ 点当前目标胶囊打开：序章 + 22 关阶梯 + 当前称号 | 剧情主线：探索关与试炼关交替推进，孩子随时看得到「我在哪、下一步去哪」 | ✅ `MAINLINE`、`STORY`、`HERO_RANKS`、`showStoryScroll` |

### 1.3 冲突与基调

- **没有坏人**：迷糊云雾兽只是被「没想通的问号」裹成了一团云；驱散它靠把它不懂的题想明白，它会把吸收的光还给你（日曜小金乌 / 新伙伴）。
- **失败无惩罚**：答错只给方向提示（去答案化），可以一直重试。
- **整体气质**：清晨、暖光、毛绒、圆润；冒险感来自「发现与点亮」，不是「战斗与征服」。

### 1.4 核心循环（一章）

```
抵达新岛 → 认识引路 NPC → 捡知识星尘（随机复习）→ 解主线机关（新授/应用）
→ 点亮岛上地标（桥/风车/矿灯）→ 驱散云雾 Boss（综合闯关）→ 点亮星印/星座
→ 新岛或新路从云海浮出 → 回树屋/星图看成长
```

每一步都有对应机制：`questHint` 主线目标 → NPC 对话 / 机关 → 旗标 → 奖励 → `mastery` 更新 → 图鉴星级。

---

## 2. 承载结构：五级容器 + 两个索引

### 2.1 五级容器

| 层级 | 名称 | 作用 | 配置 / 实现位置 | 规模预算 |
|---|---|---|---|---|
| L0 | 星域（学段） | 按年级段划分的大星图，不是实体场景 | 题库 `grade` 字段 + 课程表（🧭） | 1~2 个星域 / 整套产品 |
| L1 | 章节群岛 | 一次完整的主题冒险，对应一片星座 | `CH1` 配置包（✅ `src/chapters/ch1.js`）+ 注册表 `chapters/index.js` | 每章 3~4 座岛 |
| L2 | 岛屿 | 一个情境舞台（主岛 + 卫星岛） | `ISLANDS`/`SPANS`、岛屿主题装饰 | 每岛 1 地标 + 2~3 关卡入口 + 1~2 NPC |
| L3 | 关卡 | 独立玩法场景（机关 / 试炼 / Boss） | 谜题模板、`battle.js`、星门（🧭） | 每章 3~4 主线 + 2~3/岛 星门 + 1 Boss |
| L4 | 星尘槽位 | 地图上的散落知识点 | `KnowledgeField` + `CH1.knowledge.plan`（✅） | 每岛 5~10 条，随机抽取 |

### 2.2 两个索引

- **空间索引**：星图 → 章节星座 → 岛 → 地标 / 关卡入口。回答「我在哪、下一步去哪」。
- **学习索引**：知识点 → 主题 `topicId` → 星印 `mastery` → 星图 / 图鉴。回答「我学会了什么、哪里还薄弱」。

### 2.3 容量测算（以当前 6 枚星印 / 42 条题库为起点）

| 维度 | 第一章（现状 ✅） | 每新增一章 | 五章累计 |
|---|---|---|---|
| 浮岛 | 3（主 + 2 卫星） | +3~4 | ~15~18 |
| 关卡母题实例 | 3 个谜题 + 1 Boss + 2 个地图互动 | +3~4 谜题 + 1 Boss + 2~3 星门 | 20+ |
| 星印（主题） | 6 | +4~6 | 26~36 |
| 知识池 | 42 条 | +40~60 | ~240 |
| 散落点 | 20 | +15~25 | ~100 |
| 灵兽 | 5 只（3 初始 + 2 章节） | +1~2 | 10~15 |

关键结论：**关卡增长靠母题模板 × 数据包，知识增长靠题库 × 槽位配置**。代码只随母题种类（6~8 种）缓慢增长，不随知识点数量增长。

---

## 3. 地图规划：章节路线图

### 3.1 第一章「晨曦群岛 · 启程季」✅（已落地）

> 由 2D 版第一章「晨曦森友岛」扩展而来：主岛「晨曦草甸」（0,0，r 64）居中，四周四座主题卫星岛——「星语花谷」（-120,16，r 44）「奇械矿山」（120,20，r 46）「星湖畔」（12,-116，r 42）「蒲公英牧坡」（-36,112，r 40），由四条拱形长吊桥（15.86 / 14.46 / 13.42 / 16.44m）相连。六分区寻路：`mainW / mainE / west / east / north / south`。群岛跨度约 **330m × 300m**（x -164~166，z -158~152）。
> 2026-12-17 两轮扩容：① 第一轮五岛放大（约 +78%）+ 降树密补景观（90 棵乔木、池塘/蘑菇/树桩/倒木/干草堆/矿石堆/长椅）；② 第二轮「从一块小草坪到一片大天地」：主岛 r40→64、卫星岛 r24~28→40~46、河长 39.2→58、星湖 r5→8；**每岛都有自己的高山、流水、瀑布与成片小屋**——13 座岛内高山（主岛 4 / 花谷 2 / 矿山 3 / 星湖 2 / 牧坡 2，带雪顶、肩峰与山脚山石草丘）、5 条山间溪流（源头池 → 崖口岩柱瀑布 → 山脚小池 → 折线溪带 → 岛缘瀑布入云海；星湖溪自星湖流出）、16 栋 2~3 层小屋（石基/收分墙/腰线/亮窗/阳台/塔顶/烟囱炊烟/小旗）；六处地标同步高大化（三间石牌坊、9m 二层树屋、带环廊阳台的高塔风车、矿井架+矿石仓、三层石塔观星台、高木塔蒲公英风车）。全岛大乔木调整为 116 棵（株距 4.0），橡果 48 枚，小动物 20 只、蝴蝶 36 只、摇摆花草约 1030 株。

| 岛 | 主题 | 主要承载 | 地标 / NPC | 知识点与关卡 | 旗标 |
|---|---|---|---|---|---|
| 晨曦草甸（main） | 晨光启蒙 | 象形字、量词、三声、对韵、会意、20 以内加减 | 树屋、日月古祭坛（猫头鹰爷爷）、断木桥（河狸木匠）、矿车（百灵鸟歌手）、迷糊云兽 | 祭坛谜题、木桥谜题、音律谜题、Boss 战；散点 5 | `altar_lit` / `bridge_repaired` / `cart_cleared` / `boss_defeated` |
| 星语花谷（west） | 风与声律 | 语文韵律、英语自然词、数学观察 | 风铃小鹿、星语风车 | 轻互动：推风车（旋转加速 + 奖励）；散点 2 | `windmill_spun` |
| 奇械矿山（east） | 齿轮与算理 | 数学运算、英语数词 | 发条小狸猫、齿轮矿洞 | 轻互动：矿洞齿轮；对话结识新灵兽（图鉴入册，不强换宠物）；散点 2 | `mechcoon_met` / `mine_spun` |
| 星湖畔（north） | 星光与想象 | 古诗、联想、问候 | 星湖小蛙、星湖观星台（星湖在岛心） | 结识小蛙；轻互动：观星台旋转（首次奖励）；散点 2 | `frog_met` / `star_gazed` |
| 蒲公英牧坡（south） | 风与生长 | 自然词汇、观察、加减 | 棉花小羊、蒲公英风车 | 结识小羊；轻互动：风车旋转（首次奖励）；散点 1 | `sheep_met` / `pinwheel_spun` |

- 知识池：数学 / 语文 / 英语各 14 条；散落槽位**全图仅 12 枚**：主岛 5（河 1 / 草 2 / 树 1 / 云 1）+ 星语花谷 2（草 1 / 树 1）+ 奇械矿山 2（草 1 / 树 1）+ 星湖畔 2（草 1 / 云 1）+ 蒲公英牧坡 1（草 1）。
- 过关链：祭坛 → 断桥 → 矿车 → Boss → 星湖畔小蛙 → 蒲公英牧坡小羊 → 自由探索（西岛风车、东岛小狸猫与矿山仍可随时探索）。
- 桥：花语吊桥（主岛西岸→星语花谷，15.86m）、齿轮吊桥（主岛东岸→奇械矿山，14.46m）、星湖长桥（主岛东岸北段→星湖畔，13.42m）、蒲公英吊桥（主岛西岸南段→蒲公英牧坡，16.44m）。全岛橡果 48 枚（主岛 16 + 每卫星岛 8）。
- 环境生命力（让世界「活」起来，不增加认知负担）：外围与远天一圈共 **26 座低多边形高山雪峰**（12 座近处带雪顶/肩峰/山脚云，14 座远景雪山环成天际线）+ **13 座岛内高山** = 39 座；主岛长河两端各一道**瀑布**，另有 5 条山间溪流（其中 4 条自崖口岩柱上的蓄水池直落，再顺贴坡溪槽流入山脚小池、沿折线溪带蜿蜒出岛、从岛缘落入云海）；河面/溪流/瀑布/星湖/三处池塘都有流动水纹与 30 个涟漪；岛上 **20 只小动物**（兔 / 松鼠 / 小蛙 / 小鸡，五岛皆有）休息—蹦跳—落地—换方向并避开水面/山体/小屋； **36 只蝴蝶**绕飞扇翅；约 **1030 株小花 / 蒲公英 / 星草**随阵风摇摆（低模 + 不投影）。全部为纯装饰（水面、山体与小屋有圆形碰撞防踩入/穿模），无文字标签，不影响寻路与点击。

### 3.2 后续章节蓝图 🧭

| 章 | 章节群岛 | 主题 | 课程承载（示例） | 新增闯关母题 | 新灵兽 / NPC 伙伴 | 状态 |
|---|---|---|---|---|---|---|
| 二 | 四时原野 | 四季与时间 | 语文：部首查字、四季诗文、比喻/留言条/关联词；数学：100 以内加减、表内乘除、认识时间、长度质量与角、统计方向；英语：字母与拼读、季节天气与句型；自然科学：四季/月相/土壤/磁铁/星空；安全、艺术、品格 | 观察找不同、排序/接龙、翻牌配对 | 节气类灵兽（如春芽小鹿） | ✅ 已接入（v1.8，见 §12；题库 80 条 + 22 关主线 + 11 星门 + 5 副本） |
| 三 | 镜海词湾 | 词句与想象 | 语文：近反义词、连词成句、比喻/拟人、量词与标点；数学：乘法启蒙、图形与方向、数据统计、万以内加减估算、周长；英语：字母 Aa–Zz、颜色、问候；自然科学：水、空气与声音；安全：水边与海边安全；艺术：三原色与节拍；品格：交朋友与表达 | 连线配对、翻牌记忆、算式搭桥、听音调号、星座连线、限时问答（沿用 5 母题） | 泡泡鲸、珊瑚精灵、海豚老师、海马邮差、寄居蟹、灯笼鱼、海星宝宝、章鱼画家 | ✅ 已接入（v1.10 第二步，见 §14；题库 80 条 + 22 关主线 + 11 星门 + 5 副本 + 11 镜海印记 + 四岛三吊桥世界） |
| 四 | 云上集市 | 生活与实践 | 数学：人民币/购物、长度测量、时间安排、统计；语文：看图说话要素、应用表达、谜语；英语：数字/购物/日常对话 | 观察找不同、买卖兑换、多步计算连锁 | 云上店主（猫掌柜）、小账房 | 🧭 |
| 五 | 星图高塔 | 复习与综合 | 前四章低掌握度主题的变式；古诗积累、综合应用 | 综合连闯（多母题串联）、Boss 连战、试炼星门 | 星图守护兽 | 🧭 |
| 活 | 节日活动岛 | 节日 / 假期主题 | 单主题小知识包（5~15 条） | 复用已有母题 | 限时灵兽 | 🧭 |

章节之间由「星图航线」连接：通关上一章 Boss 后，天上亮起下一片星座，云海对岸浮出新群岛；旧章节随时可从星图传回。

### 3.3 课程编排原则

1. **主题统整 · 三科共栖**：每个岛是一个孩子能说出名字的情境（启蒙、四季、词海、集市），不是「数学岛 / 语文岛」。
2. **三次见面**：每个知识点至少安排三次不同层次的相遇——散落星尘（随机复习，轻）→ 主线机关（新授/应用，中）→ Boss 或试炼星门（综合，强）。以第一章「量词」为例：木桥机关「一条小河 / 一座木桥」（主线）→ 草地上随机飘到量词知识小问答（星尘）→ Boss 题盘中的相关题（综合）。
3. **学段可叠加**：题库按 `grade` + `chapter` 标注；升年级只在新星域追加章节，不改旧章节的内容与存档。

---

## 4. 关卡规划：闯关母题库（场景再多也不怕）

一个关卡 = **母题模板（代码） + 数据包（题干 / 槽位 / 答案 / 提示 / 背景主题 / NPC / 奖励）**。模板只写一次；新章节只产数据。

| 母题 | 现有实例 | 适合的知识点 | 交互动作 | 新关只需提供 | 状态 |
|---|---|---|---|---|---|
| 归类匹配 | 日月古祭坛 | 象形字/会意字、词性、词语归类、图形分类、单词归类 | 点选物件 → 点入对应槽位 | 物件（图示/字牌）、槽位、对应表 | ✅ |
| 补全配平 | 东岸断木桥 | 量词、选词填空、凑十/破十、等式、单位、时态 | 选件入槽；双侧配平 | 空位文案、候选件、正确件、配平规则 | ✅ |
| 排序调音 | 回音音律矿车 | 拼音声调、句子排序、数字/字母顺序、古诗接龙 | 调节参数到目标形态（珠高 / 坡度 / 顺序） | 初始值、目标值、步进规则 | ✅ |
| 机械连锁 | 齿轮矿洞（轻量互动） | 口算、数位、钟表、人民币 | 转动齿轮 / 拨指针 / 投币使连锁成立 | 轮盘数值、联动关系、目标数 | 🧭 升格为独立关卡 |
| 观察找不同 | — | 形近字、错别字、大小写、看图识词 | 在场景中找出 / 点出目标 | 场景布置、目标集合、干扰项 | 🧭 |
| 配对翻牌 | — | 单词↔图片、反义词、古诗上下句、算式↔答案 | 翻牌 / 连线配对 | 卡面集合、匹配关系 | 🧭 |
| 路径迷宫 | — | 方向、路线规划、规律填数 | 铺设 / 选择路径穿越障碍 | 网格、规则、目标 | 🧭 |
| 综合连闯 | — | 低掌握度主题变式 | 连续 3~5 小关，每关一个母题 | 题包（由星门规则生成） | 🧭 |

关卡的三档强度：

| 档位 | 入口 | 时长 | 内容来源 | 失败 | 奖励 |
|---|---|---|---|---|---|
| 主线机关 | 地标（`LANDMARKS`） | 3~8 分钟 | 固定教学点 | 提示重试 | 必得旗标 + 星印 + 橡果 |
| 试炼星门 | 岛上星门（🧭） | 1~3 分钟 | 按掌握度从题库生成变式 | 无惩罚，可退出 | 橡果 + 掌握度刷新 |
| 区域 Boss | 地图 Boss 地标 | 5~10 分钟 | 本章主题综合题盘 | 提示重试 | 新灵兽 + 章节星座 |

---

## 5. 知识承载：星尘怎么撒、怎么抽、怎么长

### 5.1 条目数据模型

现在（✅）：`{ id, subject, tag, title, text }`（数学 / 语文 / 英语各 14 条）。

规划（🧭）只加字段，不改既有字段：

```js
{
  id: 'math_0', subject: 'math', grade: 1,
  chapter: 'ch1', topicId: 'math20',      // 对应一枚星印
  tag: '7 + 5 = ?', title: '凑十法', text: '…',
  sceneFit: ['river', 'grass'],           // 适合出现的环境槽位
  variants: ['8 + 7 = ?'],                // 星门变式（可缺省）
}
```

### 5.2 环境语义槽位（散布规则）

| 槽位 | 语义 | 适合的内容 | 第一章（✅） | 后续章节可扩展的槽位（🧭） |
|---|---|---|---|---|
| river / 水面 | 流动、顺序、变化 | 声调、排序、时态、流水意象 | 荷叶小舟 | 镜海：贝壳、浪花、礁石；四时：雨滴 |
| grass / 草地 | 生长、数量、日常 | 加减、量词、自然词汇 | 悬浮小书 | 四时：花丛；集市：摊位 |
| tree / 树上 | 结构、归类、积累 | 字形结构、分类、单词拼写 | 挂书 | 四时：果树；镜海：珊瑚 |
| sky / 云朵 | 想象、联系、问候 | 古诗、反义词、联想、问候语 | 知识云 | 星图：星座挂饰 |
| （新增） | 机械、规则 | 计算、单位、时间 | 矿洞齿轮旁（🧭） | 集市：算盘 / 货架 |

约束（保持「不密集、不扎堆」）：新版大世界**全图仅 12 枚**（主岛 5，四座卫星岛 2/2/2/1）；同类槽位间距 `≥2.6` 世界单位；云朵与已用点间距 `≥3.0`；避开地标 / NPC / 树屋 / 橡果 / 桥头与名牌投影走廊；河面知识点只落在出生点附近看得见的河段（z∈[-9,9]，避开木桥）。数量写在章节配置的 `CH1.knowledge.plan` 里，不写死在逻辑里。标签与光晕收敛（近处标签世界高 0.34~0.36、云朵 0.64、草地光晕透明度 0.14），让知识星在大世界里显得稀疏、安静、被偶遇。

### 5.3 抽取与复习规则

- 每次进入主世界重新洗牌撒点与抽题；点开「知识小问答」：答错只给方向提示（去答案化，可继续作答，不扣奖励）；答对得 1 个星尘结晶（`stardust`），该处原地隐藏并进入冷却（默认 **10 分钟**，`KNOWLEDGE_RESPAWN_MS = 600000`）；冷却到点后只有 **50% 概率**（`KNOWLEDGE_RESPAWN_CHANCE = 0.5`）原地换一条随机新知识刷新；没长回则进入「安静休息」（`resting`，继续隐藏、不占点击热区），不给孩子造成频繁刷新的焦虑；同屏不重复。（自动化测试可用 `?know_respawn=秒&know_chance=0..1` 覆盖节奏。）
- 章节过滤（✅）：只从当前章节题库抽（`knowledgePool(chapterId)`；第一章 = 42 条）；结合 `sceneFit` 做环境槽位软偏好（约 60% 优先抽适合当前槽位的条目，其余保持全量随机）。
- 题库打标（✅）：每条知识带 `grade / chapter / topicId / sceneFit`；`topicId` 归属章节 `topics` 注册表（6 枚星印主题 + 3 个拓展主题），一条知识只归属一个 `topicId`。
- 弱项加权（🧭）：抽取时给当前 `mastery` 最低的 1~2 个主题约 25% 的额外权重，让「常飘到眼前的」恰好是孩子薄弱的知识。
- 星门题包（🧭）：由低掌握度主题（准确率 < 0.8 或超过 7 天未练）生成 3~5 题，题型从该主题的母题中轮换。

### 5.4 知识 → 星印 → 星图

- 每章新增 4~6 个 `MASTERY_TOPICS`；第一章 6 个：象形字 / 量词 / 第三声 / 对韵歌 / 会意字 / 20 以内加减。
- 掌握度公式保持不变：`正确率 × 样本置信度 × 时间衰减`。
- 星图页（✅）：第一章星座按 6 枚星印排成折线星座，亮星 / 灰星 + 每颗 3 枚小星的掌握度；点击星节点看掌握度、练过次数与答对次数；同时展示五岛探索进度与云海更远处的 4 个锁定章节提示（未解锁不泄露题目）。原图鉴内容保留为「📖 图鉴」页签。

---

## 6. 扩展协议：新增一章 / 一岛 / 一关改什么

### 6.1 现有代码承载点 vs 扩章后的形态

| 文件 | M2 前 | M2 已落地形态（✅） / 剩余（🧭） |
|---|---|---|
| `src/world.js` | 硬编码三岛 + 两条 SPAN + 四区链 `ZONES` | ✅ 几何数据移入 `chapters/ch1.js` 的 `CH1.world`（现为五岛 + 四条 SPAN + 六分区 `ZONES`），`world.js` 做分区图 BFS 寻路（`zoneRoute` / `planRoute`）；🧭 多章不同地图的通用寻路图 |
| `src/scenes/overworld.js` | 三岛地形、装饰、地标、NPC 写在单场景 | 部分 ✅：`LANDMARKS / NPCS / ACORN_SPAWNS / DIALOGS / 知识槽位` 已读章节配置，五岛地形由通用 `buildIslandMesh` + 每岛 `SCENERY` 调色板/`scatterIsland` 生成；🧭 扩章时按 `theme` 选构建器 |
| `src/data.js` | 全部对话 / 谜题 / 题库 / 地标 / 橡果集中 | ✅ 拆为 `src/chapters/ch1.js`（章节配置包）+ `src/core/catalogs.js`（共享目录）+ `chapters/index.js`（注册表）；`data.js` 保留为兼容出口，旧 import 全部可用 |
| `src/knowledge.js` | 42 条题库 + 固定 `ZONE_PLAN` / `SKY_REL` | ✅ 题库打标（`grade/chapter/topicId/sceneFit`）、按 `chapter` 过滤、槽位计划/云朵位置读章节配置、`sceneFit` 软偏好；🧭 新增槽位类型（贝壳/花丛等） |
| `src/state.js` | 扁平 `world_flags` + 6 星印 | ✅ `chapters: { ch1: { flags, stars } }` 分桶，v3→v4 自动迁移并回写；顶层 `world_flags`/`mastery` 保留兼容镜像 |
| `src/scenes/puzzle.js` | 三个谜题写在一个场景 | ✅ 壳（舞台/刚体/拾取/物理步进/UI/路由）+ 母题模板 `src/puzzles/{classify,complete,tune}.js`；数据包 `template` 字段路由 |

### 6.2 章节配置形态（✅ 已按此落地，见 `src/chapters/ch1.js`）

```js
// src/chapters/ch1.js（实际导出，节选）
export const CH1 = {
  id: 'ch1', order: 1, name: '晨曦群岛', subtitle: '启程季', theme: 'dawn', status: 'live',
  mastery: MASTERY_TOPICS,            // 6 枚星印主题
  topics: KNOWLEDGE_TOPICS,           // 知识点主题注册表（星印 + 拓展主题）
  flags: CH1_FLAGS,                   // 7 个旗标默认值
  questSteps: QUEST_STEPS, questDone: QUEST_DONE,
  islandFlags: ISLAND_FLAGS,          // 每岛对应的探索旗标（星图进度）
  world: { islands, spans, zones, zoneLabels, riverBlock, bridge, streamX },
  knowledge: { plan: KNOWLEDGE_PLAN, skyRel: KNOWLEDGE_SKY_REL, slots: ['river','grass','tree','sky'] },
  cards, landmarks, acorns, dialogs, puzzles,   // 印记/地标/橡果/对话/谜题数据包
  battle: { skills, banks, bossHp, heroHp, bossTopics },
};
// src/chapters/index.js：CHAPTERS、CHAPTER_BLUEPRINTS（ch2~ch5 锁定蓝图）、getChapter / chapterOfFlag / chapterOfTopic
// 谜题数据包用 template 选母题：{ id: 'altar_oracle', template: 'classify', topic: 'oracle_shape', ... }
```

### 6.3 新增一关的最短路径（checklist）

1. 选母题模板（§4）→ 填数据包：题干 / 槽位 / 候选 / 提示文案 / 主题 NPC / 奖励与旗标。
2. 在章节配置 `puzzles` 里登记入口地标坐标与 `topicId`。
3. 在 `MASTERY_TOPICS` 注册（若是新主题）并补 3~5 条星门变式。
4. 若需要新场景气质：只加主题配色 + 2~3 个装饰物，不改交互逻辑。
5. 跑 `test-map` / `test-knowledge` / 对应谜题测试；只新增断言，不改旧断言。

### 6.4 三条硬约束（防膨胀）

1. **一条知识只属于一个 `topicId`**：星印 / 掌握度不重复计数。
2. **新章节不复制场景代码**：只提供配置 + 少量主题装饰函数；母题模板是只读的。
3. **旗标只增不改，存档分桶迁移**：`world_flags` 的旧语义永久保留，新增旗标写在对应章节桶里。

---

## 7. 落地路线（建议）

| 阶段 | 内容 | 验收 |
|---|---|---|
| M1 星图先行 | 图鉴升级「星图」页：第一章星座 + 6 枚星印亮暗 + 章节锁定提示；主线 HUD 加星图入口 | ✅ 已落地：`compendium.js` 星图/图鉴双页签、HUD「🌌 星图」、`test-starmap.mjs` 23 项全过；截图 `web3d/shots/starmap*.png` |
| M2 内容地基 | 拆 `chapters/ch1.js`、题库打标（grade/topic/sceneFit）、`state` 分桶 + 迁移、`puzzle` 母题模板化 | ✅ 已落地：`chapters/ch1.js` + `core/catalogs.js` + `puzzles/*`；存档 v4 分桶（v3 自动迁移）；`test-foundation.mjs` 26 项全过；既有回归全绿 |
| M3 第二章「四时原野」 | 3 座新岛 + 新母题（观察 / 翻牌）+ 1 Boss + 4~6 星印 + 40 条题库 | `test-ch2` 通过；一章可独立通关 |
| M4 试炼星门 | 按掌握度生成复习关 + 弱项加权抽取 + 活动岛挂载点 | 星门题包命中低掌握度主题 |

---

## 8. 待拍板的三件事

| # | 议题 | 选项 | 推荐 | 对后续的影响 |
|---|---|---|---|---|
| 1 | 章节扩展形态 | A. 分章群岛 + 活动岛（每章独立群岛，星图航线连接）　B. 一张无缝大地图持续外扩　C. 只做活动岛轻量更新 | **A** | A 可隔离复杂度、旧章不动；B 需要通用图寻路与分块加载；C 无法承载系统化课程 |
| 2 | 学科编排 | A. 主题统整·三科共栖（一岛一情境，融合语数英）　B. 学科专岛（数学岛 / 语文岛 / 英语岛） | **A** | B 更直白但割裂、场景重复；A 延续第一章做法，需要按主题组织题库 |
| 3 | 闯关强度 | A. 三段式（星尘 + 主线机关 + 试炼星门 / Boss）　B. 纯探索为主、轻闯关　C. 选关制（关卡列表 / 关卡树） | **A** | C 会削弱浮岛世界的沉浸感；B 复习量不够 |

---

## 9. v1.5 落地：主线剧情 · 试炼星门 · 闲逛副本 · 活力喂养（2026-12-18）

### 9.1 叙事升级：从「小动物主角」到「背着书包的人类小朋友 + 灵兽伙伴」

- 三娃（阿墨 fox🧒 / 团团 panda👦 / 糯糯 bunny👧）改为**人类小朋友**外观（`toon.js` `buildKid`：圆头大眼、上衣/短裤/背带/小书包/袜子/鞋子，四肢 Pivot 骨架 2 臂 2 腿，步态/摆臂/弹跳/点头/欢呼/难过全套动作）；三个旧动物形象保留为岛上的 NPC / 岛民（猫头鹰爷爷、河狸木匠、百灵鸟、小鹿、小狸猫、小蛙、小羊…）。
- 序章「星图的灯灭了」：群岛星印一颗接一颗暗下，灵兽伙伴饿得没力气飞；**知识的光就是灵兽的食物** → 天然解释了「学习 = 喂养灵兽 = 点亮世界」的核心循环。
- 灵兽伙伴（流萤星灵 / 竹笋团子 / 云朵绵绵 等）重做建模（`buildSpirit`）：大眼高光 + 腮红 + 微笑 + 翅膀/光晕，带 `eat / cheer / sad / normal / play` 动作与 `setMood` 情绪。

### 9.2 主线阶梯：22 关「探索 + 试炼」交替（`MAINLINE` / `STORY` / `HERO_RANKS`）

| 阶段 | 关卡 | 说明 |
|---|---|---|
| 主岛 | m01 唤醒晨光 → m02 记忆星阵 → m03 修好木桥 → m04 音律滑梯 → m05 算术架桥 → m06 驱散迷糊云兽 → m07 星图连线 | 探索旗标与星门试炼交替，猫头鹰 / 河狸 / 百灵鸟 / 云兽的故事串联 |
| 西岛 | m08 星语风车 → m09 音律花铃 → m10 星尘问答 | 小鹿导师（音律 / 英语问答） |
| 东岛 | m11 发条小狸猫 → m12 算术矿道 → m13 齿轮矿洞 → m14 齿轮配对 | 小狸猫导师（算术 / 记忆配对） |
| 北岛 | m15 星湖小蛙 → m16 湖畔星图 → m17 观星台 → m18 星湖问答 | 小蛙导师（星图连线 / 安全自然问答） |
| 南岛 | m19 棉花小羊 → m20 牧坡牧笛 → m21 蒲公英风车 → m22 牧坡记忆 | 小羊导师（音律 / 情绪品格配对） |

- 每关含 `title / hint / story`：`questHint(flags)` 永远给出「第一条未完成主线」的指引，HUD 目标胶囊与主线卷轴实时同步；`story` 在通关试炼后的结算卡上出现，形成剧情连续感。
- 6 级称号 `HERO_RANKS`：星光学徒(0) → 见习星旅人(3) → 星图探险家(7) → 群岛守护者(12) → 星海引路人(17) → 万象星旅人(22)，按已完成主线关数计算，HUD 副标题与图鉴成长页显示。

### 9.3 试炼星门：11 座门 × 5 种小游戏母题（`TRIALS` / `TRIAL_MOTIFS` / `scenes/trial.js`）

| 母题 | 玩法 | 星门 |
|---|---|---|
| `memory` 记忆星阵 | 翻开星牌，把题目卡与答案卡配成对（3~4 对） | 记忆星阵（主岛）、齿轮配对（东岛）、牧坡记忆（南岛） |
| `bridge` 算术架桥 | 每答对一道算式，落下一块数字石板，一步步铺到对岸 | 算术架桥（主岛）、算术矿道（东岛） |
| `tune` 音律花铃 | 看汉字与拼音，点出正确的声调形状（四声 V 形） | 音律花铃（西岛）、牧坡牧笛（南岛） |
| `constellation` 星图连线 | 按顺序点亮星星，把断开的星座连起来 | 星图连线（主岛）、湖畔星图（北岛） |
| `quiz` 星尘问答 | 限时 12 秒连击答题，3 颗心，答错扣心换题 | 星尘问答（西岛）、星湖问答（北岛） |

- 进入方式：靠近星门点门 → 向导 NPC（按岛分配：owl/deer/mechcoon/frog/sheep）对话 → 「进入星门」→ `trial` 场景。首次通关给橡果 + 经验 + 星尘结晶 + **灵兽活力 +18~22** + **对应领域成长 +2**，并设 `trial_*` 旗标推进主线；重复挑战给少量奖励（`first=false` 结算文案提示）。
- 场景形态：3D 舞台（星门拱环 + 光幕 + 漂浮星核 + 主盘面 + 顶部进度/爱心/倒计时），主角与宠物站在舞台两侧（不遮挡盘面）。

### 9.4 闲逛副本（`DUNGEONS`）

- 触发：`dungeon_every` 秒（默认 30s，按移动时间加权累计）后，在主角周围 4.2~10.4m 找一块安全空地（避桥、水、山、房、星门、NPC、碰撞体）浮出紫雾信标；同一时间最多 1 个。
- 5 个副本：迷路的星尘精灵（quiz/英语）、雾中树洞（memory/科学）、迷路的云朵（tune/语文·艺术）、星光遗迹（constellation/数学）、断桥上的木牌（bridge/数学）；各配 NPC 台词与 2 句小故事。
- 通关记录 `dungeons_done`，给活力 + 领域成长 +2；以 `mode:'dungeon'` 进入同一个试炼场景壳，结算标题为「副本完成 · 名称」。

### 9.5 灵兽活力系统与七领域知识喂养

| 项目 | 规则 |
|---|---|
| 活力范围 | 0~100（`pet_vitality`），HUD 顶部 `.vit-chip` 心形胶囊 + 进度条 + 百分比；`<30` 告急脉动（warn）、`<12` 偏低（low）并 toast 提示 |
| 自然衰减 | 每 36 秒 −1（`?vit_decay=` 秒/点，可调），游荡时累积；跨阈值时触发「咕咕叫 / 告急」toast |
| 知识喂养（回升来源） | 试炼星门/闲逛副本首次通关 +18~22、答对星门内题目（按关卡步进）随通关结算、答对散落知识小问答 +6、3D 谜题通关 +12、Boss 战胜利 +20/+12、推风车/矿洞/观星台/石坛/蒲公英风车 +8、拾橡果 +3、与岛民见面 +8；每次喂养触发 `sbw:feed` 事件（宠物吃东西动画 + 粒子 + 主角欢呼 + HUD 刷新）；累计喂养 `feed_total` |
| 耗尽（归零） | **温和回城但有代价**：进入「活力耗尽」结算卡（不倒计时、不弹窗轰炸），扣 **一半星尘结晶**（向下取整）与 **20% 橡果**，活力回到 60，`pet_deaths +1`；主线进度 / 星印 / 灵兽 / 星门 / 副本记录全部保留；点「🏠 回树屋休整」回家园；结算立即写入存档 |
| 七领域 | 语文 23 / 数学 22 / 英语 23 / 自然科学 16 / 生活安全 12 / 艺术审美 12 / 情绪品格 14，共 **122 条**题库；每条答题/谜题/星门/副本通关都会 `recordLearn(domain, n)` 累计 `learned`，图鉴「🌱 主角成长」页按领域展示学习次数与掌握度条（`min(100, n/12)`） |
| 存档 v5 | 新增 `pet_vitality / feed_total / pet_deaths / trials_cleared / dungeons_done / learned{7}`；v1~v4 自动迁移并回写 |

### 9.6 验证（headless Chrome / SwiftShader）

- `test-foundation.mjs` 26/26、`test-knowledge.mjs` 76/76、`test-starmap.mjs` 23/23、`test-map.mjs`（大世界徒步过桥，见 §9.7）。
- 新增 `test-story.mjs`：数据层（22 关主线 / 11 星门 / 5 副本 / 7 领域 / 6 称号）、人类主角与宠物建模、主线卷轴与目标推进、记忆星阵首通、5 母题通关与七领域成长、活力喂养 40→60→100 封顶、闲逛副本信标→对话→通关、活力耗尽结算与持久化、活力告急/偏低 HUD。全部通过。
- 截图见 `web3d/shots/world5_*.png`。

### 9.7 与既有内容的兼容说明

- 主线加入试炼星门后，旧 `test-map.mjs` 里的 HUD 目标断言按新主线顺序更新（大世界徒步流程本身不变，仍会真实过四座吊桥、解谜、打 Boss）；「自由探索」文案仅在 22 关全部完成后出现（`QUEST_DONE`）。
- 星图五岛探索进度 `ISLAND_FLAGS` 扩为 11+11 个旗标（含星门），`test-starmap.mjs` 的进度断言按实际旗标数更新（main 4/7、west 1/3、east/north/south 0/4…）。

---

## 10. v1.6 落地：四档难度 · 拦路星雾 · 天降星陨（2026-12-18）

### 10.1 设计意图：成长有重量，探索有风险

v1.5 的主线虽然有了 22 关，但所有星门难度一致、闲逛几乎没有风险——「越往后越难」只停留在叙事上。v1.6 用两层压力补上：**关卡内**用四档难度阶梯让后面的星门真正变难；**关卡外**用星雾与星陨让闲逛也需要观察、反应和知识储备。二者都遵守「失败有代价但不毁进度」的底线：扣活力、推回、冷却重试，归零只走温和回城。

### 10.2 四档难度阶梯（`TIERS` / `TIER_CFG` / `tierOfStep` / `tierOfProgress` / `tieredReward`，`chapters/ch1.js`）

| 档位 | 名称 | 适用主线关（`no`） | 适用副本进度（已完成主线数） | 心数 | 记忆/连线/算桥/音律/问答 题量 | 特色 |
|---|---|---|---|---|---|---|
| ★ | 入门 | 1~7（7 关） | 0~6 | 3 | 3 对 / 4 桥 / 4 音 / 4 星 / 4 问（12s） | 无干扰，拼音常显 |
| ★★ | 进阶 | 8~14（7 关） | 7~13 | 3 | 4 对（预览 5s）/ 5 桥 / 5 音 / 4+0 星 / 4 问（10s） | 记忆先记后翻、星阵收尾更紧、奖励 ×1.2 |
| ★★★ | 挑战 | 15~19（5 关） | 14~18 | 3 | 4 对（预览 3s）/ 6 桥（30 内加减、近值干扰）/ 6 音（拼音闪现 2.4s 后遮成 ?）/ 6+1 干扰星 / 5 问（8s） | 答错问答扣 1 心，奖励 ×1.45 |
| ★★★★ | 大师 | 20~22（3 关） | ≥19（含后期副本） | 2 | 5 对（预览 2s）/ 6 桥 / 6 音（拼音不显示、可点 🔊 重听）/ 6+2 干扰星 / 5 问（6s） | 容错极低，奖励 ×1.75 |

- 档位归属：星门按 `tierOfStep(no)`；闲逛副本按 `tierOfProgress(mainDoneCount())`（11 座星门档位序列 1,1,1,2,2,2,2,3,3,4,4；22 关 7/7/5/3）。
- 奖励倍率 `tieredReward(reward, tier)` 只放大 `acorns / xp / feed`（四舍五入取整，至少 1），星尘结晶不变。
- 呈现：主线卷轴每行难度星 `.ms-tier` + `data-tier` 着色；试炼顶栏 `.tr-tier` 徽章（星 + 名称 + 说明 + 奖励倍率）与按 `maxHearts` 渲染的心；结算卡 `.tr-res-tier` 再提示一次难度与倍率。
- 玩法细节：`memory` 在 `memPeek>0` 时开局所有牌正面朝上 `peeked` 预览，期间不可翻牌，到期翻回；`pinyinMode='peek'` 时拼音先显示 `tunePeek` 秒后遮成 `? ? ?`（`.masked`）；`'never'` 直接遮挡；音律题新增 🔊 重听；字母/数字星座用 `decoyLabels` 生成 `decoy` 干扰星，点错扣 1 心；问答在 ★★★ 起 `quizWrongHeart=true`（答错扣 1 心并换题）。
- 调试：`__trDebug` 增 `tier / tierName / tierStars / maxHearts / peeked / masked / pinyinMode / decoys / quizSec`，`stars[]` 带 `decoy`；URL `?peek_mul=` 可延长预览/闪现用于自动化测试。

### 10.3 拦路星雾（`scenes/overworld.js` `buildMists / openMistChallenge / startMistQuiz / answerMist / failMist`）

| 项目 | 规则 |
|---|---|
| 出现条件 | `mainDoneCount() >= mist_from`（默认 12 关）；`?mist=0` 关闭 |
| 位置 | 四座卫星岛桥头外侧约 2.7m：`mist_west` 星语花谷（艺术·语文）、`mist_east` 奇械矿山（数学）、`mist_north` 星湖畔（自然科学）、`mist_south` 蒲公英牧坡（情绪品格）；每处星雾对应一个领域 |
| 外观 | 紫色雾球团 + 带瞳孔的眼睛 + 旋转雾环 + 地面圈 + 领域描边名牌「拦路星雾 · 岛名」；已驱散后缩小消失 |
| 触发 | 主角靠近 2.35m 且非对话/弹窗/卷轴 → 向导对话（speaker「拦路星雾 · 岛名」，verse 显示已驱散 n/4）→「解开雾题」 |
| 雾题 | `knowledgePool('ch1').filter(k=>k.subject===domain)` 抽 1 题，限时 14s（`?mist_quiz_sec=` 可调），3~4 选项卡 `#mist-card`（顶栏倒计时条，≤ 阈值 `.low` 告急） |
| 答对 | `addMistCleared(id)`、`recordLearn(domain, 1)`、`feedVitality(8,'mist')`、星尘结晶 +1、粒子/欢呼、toast「💫 雾散开了！」；对话中直接提示剩余未驱散数量 |
| 答错/超时 | `setVitality(-3)`、沿远离星雾方向推退到 1.95m 外并给速度、进入冷却 8s（`?mist_cooldown=` 可调），toast 说明；活力 ≤0 触发温和回城 |
| 冷却 | 冷却中星雾不弹对话，且主角若被推回后在 1.95m 内持续被推到圈外（不能趁冷却硬闯）；冷却结束后可重试（重新抽题） |

### 10.4 天降星陨与星陨核（`meteorOn / spawnMeteorAt / updateMeteors / impactMeteor / spawnCore / updateCores`）

| 项目 | 规则 |
|---|---|
| 出现条件 | `mainDoneCount() >= meteor_from`（默认 16 关）；`?hazards=0` 关闭 |
| 节奏 | 探索时每 7.5s（`?meteor_every=`）在主角周围 2.6~6.8m 找一块可站立空地（避开桥、水、湖、池、溪、房屋、山体与悬空处）投放；对话/弹窗/卷轴/雾题期间暂停并顺延 |
| 预警→落下 | 地面预警圈（外环 + 内面 + 收缩环）1.5s 从 2.2m 收至 1.0m `warnRing`；随后橙金陨石 0.42s 沿抛物线落下 `rock`（先隐藏）；落点即预警圈中心 |
| 命中 | 落下时主角距落点 ≤1.75m：`addMeteorHit()`、`setVitality(-4)`、沿远离落点方向推退 2.2m + 速度、主角难过动作、toast「☄️ 被星陨擦到了！…」；活力 ≤0 触发温和回城 |
| 躲开 | 主角在圈外：`addMeteorDodge()`、清脆提示音、toast「☄️ 星陨落空啦…」，并在落点生成一枚星陨核 |
| 星陨核 | 金环 + 八面体 + 光晕，存活 9s（最后 2.2s 闪烁），场上至多 3 枚；主角 1.35m 内拾取：星尘结晶 +1、`feedVitality(4,'meteor')`、toast「✨ 捡到星陨核：…」 |
| 调试 | `window.__owDropMeteor(x, z, {warn, fall, auto})` 可在指定位置投放；`__owDebug` 增 `mist[] / mistQuiz / hazards{meteor[], cores[], dodged, hits}` |

### 10.5 存档 v6（`src/state.js`）

| 字段 | 说明 |
|---|---|
| `mist_cleared: string[]` | 已驱散星雾的 id（`mist_west / mist_east / mist_north / mist_south`），`addMistCleared(id)` 返回是否首次 |
| `meteor_dodges: number` | 累计躲开星陨次数，`addMeteorDodge()` |
| `meteor_hits: number` | 累计被星陨擦到次数，`addMeteorHit()` |
| 迁移 | `SAVE_VERSION = 6`；v1~v5 自动迁移：`fromVersion <= 5` → `save_version = 6` 并补默认值；`createNewHero` 同步重置 |

- 图鉴「主角成长」页 `.cg-mini` 增三枚胶囊：`🌫 驱散星雾 n/4`、`☄️ 躲开星陨 n`、`💥 被星陨擦到 n`；说明文案补充更高档喂养范围（+18~39）与星雾/星陨。
- 回归：`test-foundation` 26/26（迁移 v3→v6 与新档字段）、`test-story` 新增 H 段（四档难度与倍率、tier4 记忆/预览、tier3 音律闪现遮挡、tier3 干扰星、tier3 问答扣心、14 关副本 ★★★）与 I 段（四处星雾激活、驱散/答错推回冷却/超时、星陨命中/躲开/星陨核拾取、存档 v6 持久化）；`test-map` 用 `?mist=0&hazards=0` 保持徒步流程稳定。

---

## 11. v1.7 落地：一年级完整 · 二年级内容就绪（2026-12-18）

### 11.1 一年级补齐（`chapters/ch1-knowledge.js` + `chapters/ch1.js`）

按「一年级上/下核心知识点」逐项对照后补 71 条，ch1 题库 122 → **193 条**（全部 `grade:1 / chapter:'ch1'`）：

| 领域 | 新增 | 补上的缺口 |
|---|---|---|
| 语文 23→39（+16） | 拼音规则 4 / 标点句子 3 / 偏旁笔顺 3 / 古诗与近义词 3 / 量词 1 / 会意字 1 / 象形字 1 | 完整拼音规则（j q x 与 ü 去两点、整体认读音节、标调规则、音序查字法）、标点符号、连词成句、笔顺、三点水/草字头、近义词、《小池》《春晓》 |
| 数学 22→36（+14） | 100 以内数 6 / 分类与规律 3 / 生活数学 3 / 20 以内 2 | 整十数加减、两位数加减一位数、数的组成与比大小、找规律、分类、元角换算、位置（上下前后左右）、圆、10 以内减法 |
| 英语 23→38（+15） | 校园与生活 9 / 日常用语 4 / 自然 2 | 课堂指令（Stand up / Sit down）、文具（pen / pencil）、身体（hand / eye）、家庭（mother）、句型（I like / I have）、颜色（yellow / green）、Good night / How are you、duck / pig |
| 自然科学 16→24（+8） | 材料与观察 8 | 软硬、沉浮、放大镜、眼耳鼻手观察、用尺子测量、叶子的组成、蜗牛、天气观察 |
| 生活安全 12→18（+6） | 用电 / 地震 / 食品 / 防走失 / 乘车 / 防中暑 | — |
| 艺术审美 12→18（+6） | 冷暖色 / 线条 / 拓印 / 泥塑 / 民族乐器 / 音符 | — |
| 情绪品格 14→20（+6） | 认识自己 / 商量 / 时间安排 / 诚实 / 爱护公物 / 礼貌用语 | — |

- 新增 7 个拓展主题（`pinyin_rule / sentence_punct / radical_stroke / math100 / math_pattern / english_school / science_material`），ch1 主题 13 → **20 个**（星印仍 6 枚，不变）。
- **槽位密度 12 → 25**（用户反馈「一年级知识比较简单，可以密一些」）：主岛 10（河 2 / 草 4 / 树 2 / 云 2）、星语花谷 4、奇械矿山 4、星湖畔 4、蒲公英牧坡 3（补了 `south` 的云朵相对位置）；抽题池 193 条，最小间距仍 ≥ 2.65。
- 旧存档 v6 完整兼容（无新增存档字段）。

### 11.2 二年级内容包（`chapters/ch2.js` + `chapters/ch2-knowledge.js`）

- **CH2「四时原野」**（`grade:2`；v1.7 先以 `status:'content'` 内容包形式就绪，v1.8 起升为 `status:'live'` 并接入 `CHAPTERS`，见 §12）：6 枚星印（表内乘法、表内除法、认识时间、部首查字、四季诗文、句子与写话）、15 个主题、22 关主线（11 探索 + 11 试炼星门，4 座岛屿蓝图）、11 座星门（5 母题，tier 1,1,1,2,2,2,3,3,3,4,4）、5 个闲逛副本、4 行序章；`questHint2 / trialTier2`；难度阶梯沿用 `TIERS / TIER_CFG`。
- **题库 80 条**（全部 `grade:2 / chapter:'ch2'`）：语文 16（部首查字法 4、四季诗文 7、句子写话 5）、数学 23（100 以内加减 4、长度质量与角 4、统计方向 3、表内乘法 4、表内除法 4、认识时间 4）、英语 14（字母与拼读 7、季节与生活句型 7）、自然科学 10（四季/月相/土壤/磁铁/星空/影子/天气/冬眠）、生活安全 6、艺术审美 5、情绪品格 6。
- **注册表**（`chapters/index.js`）：新增 `CONTENT_CHAPTERS = [CH2]`；`CHAPTER_BLUEPRINTS` 只留 ch3~ch5；`ALL_MASTERY_TOPICS` 6 → 12、`ALL_TOPICS` 20 + 15 个、旗标/主题归属同时覆盖 ch1 与 ch2；`chapterList()` 输出「已落地 + 内容就绪 + 规划中」共 5 条。
- **星图**（`scenes/compendium.js`）：`.sm-bp-list` 同排显示 ch2「内容已备」卡（`data-chapter="ch2" data-grade="2" data-knowledge="80"`，题目 80 条 / 主线 22 关 / 星门 11 座 / 副本 5 个 / 群岛世界待开放），ch3~ch5 仍为锁定蓝图；面板高度不变（仍无纵向滚动）。
- **后续（已于 v1.8 落地，见 §12）**：第二章群岛世界（地图、关卡入口、试炼/副本接入、存档桶 `chapters.ch2`）已全部接入；`knowledgePool('ch2')` 可直接抽题。

### 11.3 验证

- `test-foundation.mjs` **29/29**（273 条全部打标、ch1 193 / ch2 80、各领域数量、主题注册、ch2 内容包 22 关 / 11 星门 / 5 副本 / 4 岛、归属路由）。
- `test-starmap.mjs` **24/24**（ch3~ch5 锁定、ch2 内容就绪卡、面板无溢出）。
- `test-knowledge.mjs` **76/76**（25 个槽位分布 10/4/4/4/3、pool 193、题库总数）。
- 其余回归与 `vite build` 见 README「验证结果」。

---

## 12. v1.8 落地：第二章「四时原野」世界接入（2026-12-18）

### 12.1 目标与总体思路

v1.7 把二年级的题库 / 主线 / 星门 / 副本做成了「内容就绪包」，v1.8 把它变成**能真实走进去玩的第二个群岛世界**，并与第一章共用同一套引擎：

- **章节世界化**：`CH2` 由 `status:'content'` 升为 `'live'`，`chapters/index.js` 改为 `CHAPTERS = [CH1, CH2]`、`CONTENT_CHAPTERS = []`（下一章接入前留空）；`CURRENT_CHAPTER='ch1'` 不变（第一章仍是默认起点）。
- **通用世界引擎**：`world.js` 重写为 `createWorld(W)`，从章节的 `world` 配置派生 河流阻挡 / 河桥 / 岛 / 吊桥 / 分区 / 可行走域 / 地面高度 / 分区图寻路 `planRoute`；`worldFor(chapterId)` 按章节缓存（ch1 预置实例并保留全部旧导出名，`overworld.js` 一行未动）。
- **独立世界场景**：新增 `scenes/seasons.js`（第二章四时原野），结构与 `overworld.js` 同构（主角 + 灵兽 + CharacterController + WalkGuide + KnowledgeField + HUD + 点击寻路 + 主线卷轴 + 调试钩子），但只服务 ch2，避免改动 3400 行 ch1 世界。
- **试炼星门参数化**：`TrialScene` 读取 `params.chapter` / `params.from`，题池走 `knowledgePool(chapter)`、旗标写回对应章节桶、返回按钮与 `#tr-continue` 回到 `from || (ch1 ? overworld : seasons)`（ch2 显示「← 回到四时原野」）。
- **存档 v7 与章节切换**：`chapters.ch2` 独立分桶（22 旗标 + stars）、新增 `current_chapter`（重载直达所在章节）；星图 ch2「内容已备」卡升级为**可前往 live 卡**（「跨过星图航线 →」/「回到四时原野 →」/「← 回晨曦群岛」），`#cp-back` 按所在章节返回；HUD 提供「🛤️ 回群岛」。

### 12.2 第二章世界几何（`ch2.js` + `worldFor('ch2')`）

| 项 | 配置 |
|---|---|
| 四岛 | `main` 四时原野（0,0, r64 / edge63.1）、`west` 谷雨溪畔（-118,14, r44）、`east` 霜叶山丘（118,18, r46）、`north` 冬雪台地（10,-114, r42） |
| 谷雨溪 | `CH2_STREAM_X = z => 0.55*sin(z*0.26) - 0.13*z`（主岛纵贯 ±56m，`CH2_RIVER_HALF_LEN=56`），阻挡半径 `CH2_RIVER_BLOCK=1.75`；未修桥提示 `blockedMsg`：「溪水挡住啦，先去岸边点亮「谷雨小桥」的四时印记吧」 |
| 谷雨小桥 | `CH2_BRIDGE = { z:1.2, half:0.46, halfLen:2.5 }`，`bridgeFlag:'rain_bridge_fixed'`：未修时点溪水被挡，点亮「谷雨小桥」印记后木桥出现（`thisBridge.visible=true`），可行走 + 寻路跨河 |
| 三吊桥 | `west` 谷雨吊桥 a[-62.16,7.38]→b[-75.1,8.9]（mainW↔west）、`east` 霜叶吊桥 a[62.16,9.44]→b[73.9,11.27]（mainE↔east）、`north` 冬雪长桥 a[5.47,-62.36]→b[6.45,-73.55]（mainW↔north）；始终可走 |
| 分区 | `mainW / mainE / west / east / north`（`CH2_ZONES` + `CH2_ZONE_LABELS`） |
| 夏至荷塘 | `CH2_LAKE = { x:27, z:-26, r:5.5 }`：不可进入（constrain 推回岸边；点水面提示「荷塘里开满了荷花，绕岸边走吧」） |

已用脚本校验：11 枚印记坐标均落在各自岛内、避开溪/荷塘/桥头且彼此间距 ≥ 5m；32 枚橡果避开一切固定点/桥头/溪/荷塘，最小间距 7.52m，四岛分布 12 / 7 / 7 / 6；`CH2.mainline` 22 关旗标 = 11 印记 ∪ 11 星门；`CH2_ISLAND_FLAGS` 覆盖全部 22 旗标。

### 12.3 四时印记（11 枚，`CH2_SIGILS`）

| # | 旗标 | 标题 | 岛 | 坐标 | 领域 | 造型 |
|---|---|---|---|---|---|---|
| 1 | `spring_bell_rung` | 春分风铃 | main | (-14,16) | chinese | bell |
| 2 | `rain_bridge_fixed` | 谷雨小桥 | main | (-3.4,-1.8) | math | bridge |
| 3 | `kite_untangled` | 清明纸鸢 | main | (16,8) | chinese | kite |
| 4 | `pond_clock_set` | 池塘时钟 | main | (18.5,-24.5) | math | clock |
| 5 | `season_song_learned` | 四季歌谣 | west | (-111,6) | english | song |
| 6 | `harvest_counted` | 秋收数果 | west | (-127,21) | math | harvest |
| 7 | `leaf_postbox` | 霜叶邮局 | east | (114,11) | chinese | postbox |
| 8 | `radical_gate_open` | 部首之门 | east | (125,26) | chinese | gate |
| 9 | `snow_gauge_read` | 大雪量尺 | north | (16,-109.5) | science | ruler |
| 10 | `year_tree_planted` | 年轮小树 | north | (4,-120) | science | tree |
| 11 | `spring_found` | 立春寻芽 | north | (17,-122) | science | spring |

每枚印记 = 造型 + 地面光环 + 名牌 + 透明拾取球（r 1.2）。流程：点击图腾（或走近）→ 向导对话（`speaker/lines/verse`，`actionLabel:'答对点亮'`）→ 底部**非模态**答题卡 `.sz-quiz`（按印记 `domain` 从 ch2 80 条题库抽 1 题，选项洗牌；错答 `.bad` 置灰 + `再想一想：${quiz.hint}`，可继续选；答对 `.ok` + 「点亮成功 ✨」，`recordMastery(topicId,true)`、`setWorldFlag(flag,true,'ch2')`、星尘结晶 +1、`recordLearn(domain,1)`、`feedVitality(8,'sigil')`、印记变金色/名牌加 `✓`、toast 带主线 `story`，`rain_bridge_fixed` 时放行木桥；约 1.8s 自动收起）；已亮再点只叙旧（`已经点亮` / 知道啦）。

### 12.4 星门 / 副本 / 知识点 / 小伙伴 / 橡果 / HUD

- **试炼星门 11 座**（`x,z,tier` 已入 `CH2_TRIALS`，tier 序列 `1,1,1,2,2,2,3,3,3,4,4`）：`gate_ch2_memory`(26,30 main ★) / `gate_ch2_bridge`(-24,-22 main ★) / `gate_ch2_quiz`(40,-8 main ★) / `gate_ch2_tune`(-104,24 west ★★) / `gate_ch2_harvest`(-132,6 west ★★) / `gate_ch2_frost_stars`(132,4 east ★★) / `gate_ch2_measure_bridge`(105,30 east ★★★) / `gate_ch2_snow_quiz`(-4,-124 north ★★★) / `gate_ch2_clock_memory`(22,-100 north ★★★) / `gate_ch2_art_quiz`(-44,26 main ★★★★) / `gate_ch2_star_tower`(16,-48 main ★★★★)。点击 → `TRIAL_GUIDE2` 向导对话（领域 · 四时原野 · 难度星）→「进入星门」→ `navigate('trial', { trial, chapter:'ch2', from:'seasons' })`；通关写 `trial_gate_ch2_*` 与 `trials_cleared`，结算「继续冒险」回 seasons。
- **闲逛副本 5 个**：`d2_spring_rain` / `d2_summer_pond` / `d2_autumn_market` / `d2_winter_lantern` / `d2_clock_repair`（见 `CH2_DUNGEONS`）；信标逻辑同 ch1（`dungeonIdle` 计时 + `__szTriggerDungeon(id, openDialog)`，紫雾圈 + 星核 + 名牌「闲逛副本 · 名称」），点击 → 对话「进入副本」→ `navigate('trial', { mode:'dungeon', trial, chapter:'ch2', from:'seasons' })`。
- **知识点 15 枚**（`CH2_KNOWLEDGE_PLAN`）：主岛 7（河面 1 / 草地 3 / 树上 1 / 云朵 2）、谷雨溪畔 3（草 1 / 树 1 / 云 1）、霜叶山丘 3（草 2 / 树 1）、冬雪台地 2（草 1 / 树 1）；`KnowledgeField` 构造器新增 `opts.islands`（默认取 `chapter.world.islands`），全部槽位 / 云朵 / 撒点 / 题目从 ch2 题库抽（`pool 80`）。
- **小伙伴 7 位**（`CH2_NPCS` + `CH2_DIALOGS` 随旗标变化）：`deer` 风铃小鹿(-19,12) / `beaver` 河狸木匠(-5.2,3.6) / `lark` 百灵鸟歌手(-101,16) / `frog` 池塘小蛙(21.5,-32.5) / `sheep` 棉花小羊(113,34) / `owl` 守时猫头鹰(0,-107) / `boss` 清醒的小云兽(14,-40)。
- **星光橡果 32 枚**（`CH2_ACORNS` 12/7/7/6；透明拾取球 r 0.85）。
- **HUD / 主线卷轴**：`buildTopHud` 副标题「Lv.n · 称号 · 二年级」；右上 `hud-star`（星图，`{tab:'star', from:'seasons'}`）/ `hud-story`（第二章主线卷轴：序章 + 称号 + `主线 n/22` + 当前关 + 22 行 `试炼星门 / 四时印记 · 岛名` 与难度星）/ `hud-back`（回群岛：`active_chapter='ch1'` → overworld）；目标胶囊 `questHint2(flags())`；地面目标星标指当前关。

### 12.5 存档 v7 与导航（`state.js` / `main.js` / `compendium.js` / `style.css`）

- `SAVE_VERSION = 7`：`chapters: { ch1, ch2 }`（`defaultChapters()` 遍历 `CHAPTERS`，ch2 桶 22 旗标默认 false、stars {}）；`current_chapter` 默认 `'ch1'`；`active_chapter` getter/setter（只接受 `CHAPTERS` 内 id，未知回落 `CURRENT_CHAPTER`，变更即写档，`window.dispatchEvent(new CustomEvent('sbw:chapter'))`）；`flagsOf(chapterId)`；`createNewHero` 重置 `current_chapter`；`load()` 校验并回填；`migrate` 增 `if (fromVersion <= 6) { 校验 current_chapter; save_version = 7 }`；旧 `world_flags / mastery` 仍作 ch1 / 聚合镜像。
- `main.js`：`seasons` 路由；启动落点按 `hero_created ? (active_chapter === 'ch2' ? 'seasons' : 'overworld') : 'select'`（重载直达所在章节）。
- `compendium.js`：star 页 `.sm-bp-list` = `liveCards`（`CHAPTERS` 中除 ch1 外的 live 章节，`data-chapter / data-grade / data-knowledge / data-done`，`✨ 可前往` / `当前所在`，按钮 `.sm-go[data-go]`）+ `bpCards`（3 张锁定蓝图）；当 `active_chapter !== 'ch1'` 时 `.sm-top` 左卡追加 `.sm-go-back[data-go="ch1"]`；`#cp-back` 按 `active_chapter` 回 overworld / seasons；`style.css` 追加 `.sm-live*` / `.sm-go*` / `.sz-quiz` 等样式，`.sm-svg` 高度 206→190px 保证 1280×800 不出现纵向滚动（旧 `.sm-ready*` 样式清理）。
- `knowledge.js`：`this.islands` 跟随章节（`opts.islands → chapter.world.islands → 默认 ch1 五岛`），`avoidByIsland` / `_island()` / `stats().islands` 改用之；其余逻辑不变。

### 12.6 验证

- `test-seasons.mjs` **56/56**（星图往返 / 印记答题 / 知识卡 / 雨桥与真实过桥 / ch2 星门通关返回 / 副本信标 / 西岛与吊桥 / 卷轴 / 存档重载直达 / 章节切换）。
- `test-foundation.mjs` **33/33**、`test-starmap.mjs` **25/25**、`test-knowledge.mjs` **76/76**、`test-map.mjs` **42/42**、`test-story.mjs` **84/84**；其余旧回归串行全过；`npx vite build` ✓（39 modules，1.24s）。
- 截图：`shots/world8_*.png`（星图 ch2 可前往卡 / ch2 视角星图 / 四时原野主场景 / 印记答题卡 / 知识卡 / 过谷雨小桥 / ch2 星门 / 主线卷轴 / 副本信使）。
- 已知取舍：a) 全屏 UI 与 ch2 场景同构但独立实现（`seasons.js` 约 1400 行），后续第三章可按同一模板复制并改 `world` 配置；b) 截图/测试在 headless SwiftShader 下帧率低，`test-map.mjs` 全程约 11 分钟；`test-knowledge.mjs` 三处整页 `goto` 由 `networkidle0` 改为 `load` 以避开 dev-server 网络空闲判定偶发超时。

---

## 13. v1.9 第一步：第三章「镜海词湾」内容包就绪（2026-12-19）

### 13.1 目标与边界

按 v8 的节奏把第三章做成与 ch1 / ch2 同构的**内容就绪包**（`chapters/ch3.js` + `chapters/ch3-knowledge.js`，`status:'content'`）：题库 / 星印 / 主题 / 22 关主线 / 11 座试炼星门 / 5 个闲逛副本 / 11 枚镜海印记 / 4 岛领域一次备齐，注册进 `CONTENT_CHAPTERS`，星图显示绿色「内容已备」卡；**不改存档结构（仍 v7，共 2 个 live 桶）**，不新增可进入的世界。世界几何、坐标、NPC 对话、橡果、知识点槽位与专属场景留到第二步「世界接入」。

### 13.2 章节配置（`chapters/ch3.js`）

- 标识：`id:'ch3' · order:3 · grade:3 · name:'镜海词湾' · subtitle:'词句与想象' · theme:'mirror-sea' · status:'content'`；序章 4 行（哑雾漫进镜海、泡泡鲸与找回词语 / 字母 / 数字）。
- **6 星印（掌握度主题）**：`synonym_antonym` 近义词与反义词 · 词语搭配、`sentence_build` 连词成句 · 比喻与拟人、`measure_word3` 量词与标点 · 引号与冒号、`mul_begin` 乘法启蒙 · 倍的认识与整十数乘法、`shape_direction` 图形与方向 · 平移旋转与东南西北、`data_stats` 数据统计 · 分类整理与统计表。
- **15 知识主题** = 6 星印 + 9 拓展（`math_calc3` 万以内加减与估算、`math_perimeter` 周长与长度单位、`english_letters` 字母 Aa–Zz 与元音、`english_colors` 颜色动物数字、`english_hello` 问候与自我介绍、`science_water` 水空气与声音、`safety_sea` 水边与海边安全、`art_ocean` 海洋色彩手工与节拍、`heart_friend` 交朋友与表达自己）。
- **22 关主线**（与 ch2 同序：11 印记 + 11 试炼交替，`main` 7 步 / `west` 4 步 / `east` 4 步 / `north` 7 步）：
  - 11 枚**镜海印记**（`CH3_SIGILS`，内容层含 `flag/no/title/island/kind/color/speaker/domain/lines/verse`）：词贝风铃（1, main, chinese）· 镜面渡口（3, main, chinese）· 珊瑚句花园（4, main, chinese）· 泡泡鲸歌（6, main, chinese）· 珍珠路灯（8, west, math）· 潮汐图表（10, west, math）· 海风邮筒（12, east, english）· 彩虹调色盘（14, east, art）· 折纸海图（16, north, math）· 沙滩小卫士（18, north, safety）· 海星心愿（20, north, heart）。
  - 11 座**试炼星门**（`CH3_TRIALS`，`x/z` 待世界接入；tier 序列 `1,1,1,2,2,2,3,3,3,4,4`，7 领域、五母题齐全）：贝壳记忆（memory, main, chinese）· 算珠渡桥（bridge, main, math）· 镜海问答（quiz, main, science）· 潮音音阶（tune, west, chinese，四声 海3/风1/浪4/潮2）· 数据记忆（memory, west, math）· 字母星图（constellation, east, english，A–F）· 方向石桥（bridge, east, math）· 海边问答（quiz, north, safety）· 心愿记忆（memory, north, heart）· 色彩问答（quiz, north, art）· 灯塔星图（constellation, north, science，1–8）。
- **5 个闲逛副本**（`CH3_DUNGEONS`，motif / domain / speaker / npc / lines×2 / reward）：`d3_bubble_whale_song` 泡泡鲸的歌唱比赛（quiz / science / 泡泡鲸）· `d3_coral_garden` 珊瑚花园的小秘密（memory / chinese / 珊瑚精灵）· `d3_seahorse_post` 海马邮差的加急件（constellation / english / 海马邮差，1–6）· `d3_crab_lighthouse` 寄居蟹的灯塔值班（bridge / math / 寄居蟹）· `d3_octopus_painter` 章鱼画家的调色盘（tune / art / 章鱼画家，红2/海3/绿4/帆1）。
- **四岛领域**（`CH3_TERRITORY`，几何待接入）：`main` 镜海词湾 r66 · `west` 珊瑚浅湾 r44 · `east` 海风礁岸 r46 · `north` 星砂灯洲 r42；`CH3_ISLAND_FLAGS` 把 22 旗标按岛归好（main 7 / west 4 / east 4 / north 7，与主线一致）；`questHint3 / trialTier3 / CH3_QUEST_DONE`；难度阶梯沿用 `TIERS / TIER_CFG / TRIAL_MOTIFS`。

### 13.3 三年级题库（`chapters/ch3-knowledge.js`，80 条）

- 七领域：数学 21（乘法启蒙 6、图形与方向 5、数据统计 5、万以内加减与估算 3、周长 2）、语文 17（近反义词 5、连词成句与修辞 6、量词与标点 6）、英语 14（字母 5、颜色 5、问候 4）、自然科学 10（水 / 空气 / 声音 / 溶解 / 热空气）、生活安全 6（防溺水 / 危险水域 / 呼救 110 / 救生衣 / 不喝生水 / 涨潮）、艺术审美 6（三原色 / 调色 / 冷暖色 / 对称剪纸 / 二拍子）、情绪品格 6（交朋友 / 关心朋友 / 道歉 / 接纳被拒绝 / 倾听 / 求助）。
- `knowledge.js` 合并循环追加 `[KNOWLEDGE_G3, 3, 'ch3']`：全库 **353 条**（ch1 193 / ch2 80 / ch3 80），每条带 `grade=3 · chapter='ch3' · subject · id`，`knowledgePool('ch3')` 返回 80 条；主题归属 ch3 的 15 个。

### 13.4 注册表 / 星图 / 数据出口

- `chapters/index.js`：`CHAPTERS=[CH1, CH2]`；`CONTENT_CHAPTERS=[CH3]`；`CHAPTER_BLUEPRINTS` 只留 ch4（`unlockAfter:'ch3'`）与 ch5（`unlockAfter:'ch4'`）；`ALL_MASTERY_TOPICS` 12→18；`chapterList()` 5 条（live 2 + content 1 + planned 2）；`chapterOfFlag / chapterOfTopic` 自动覆盖 ch3。
- `data.js` 兼容出口追加 CH3 系列导出；`state.js` 不变（`chapters` 仍只遍历 `CHAPTERS`，ch3 无存档桶，存档仍 v7）。
- `scenes/compendium.js`：`CONTENT_CHAPTERS` 生成 `.sm-ready` 绿色「内容已备」卡（`data-chapter / data-grade / data-knowledge / data-status="content"`；第X章 · N 年级 + 内容已备 + 题库 80 条 · 主线 22 关 · 星门 11 座 · 副本 5 个 + 群岛世界待开放，无前往按钮）；`.sm-bp-list` = `liveCards`（ch2 金色可前往）+ `readyCards`（ch3 绿框）+ `bpCards`（ch4/ch5 锁定）同排 4 列；`style.css` 追加 `.sm-ready / .sm-ready-tag / .sm-ready-hint` 等（与 `.sm-live` 同形，卡行高度由 live 卡决定，1280×800 仍无纵向滚动）。

### 13.5 验证（第一步）

- `test-foundation.mjs` **36/36**：注册表 2 live + 1 content、`chapterList` 5、`ALL_MASTERY_TOPICS` 18、蓝图 ch4/ch5；CH3 内容包（6/15/22/11/11/5/4/11 印记、tier 序列、7 领域、五母题、tune 四声互异、constellation 序列、印记旗标与岛归属、islandFlags 全覆盖）；题库 80 条 grade 3 + chapter ch3、分领域 21/17/14/10/6/6/6、6 星印主题均覆盖；全库 353 条唯一 id；归属路由；v3→v7 / 新英雄均不变。
- `test-starmap.mjs` **26/26**：ch2 live 卡 + ch3 绿色「内容已备」卡（无 `.sm-go`）+ ch4/ch5 2 张锁定蓝图（ch4 锁在「镜海词湾」后）；1280×800 无滚动；截图 `shots/world9_starmap_ch3_ready.png`。
- `test-seasons.mjs` **56/56**（星图 2 蓝图 + 1 内容卡 + 1 go 按钮，ch2 全流程不变）；`test-knowledge.mjs` **76/76**（全库 bank 80/72/66/44/30/29/32）；`test-e2e.mjs` ERRORS 0；`npx vite build` ✓（1.42s）。
- 已知取舍 / 下一步：a) 内容层 `CH3_SIGILS` 暂不带 `x/z` 与 `kind` 造型实现，`CH3_TRIALS` 暂无坐标，待世界接入时与四岛几何一起定；b) 世界接入可复用 ch2 的通用引擎 `createWorld` 与「群岛场景模板」；c) 存档 v7 不需要变动，ch3 升 live 时再进 `CHAPTERS`（`defaultChapters` 自动多出 ch3 桶）。

---

## 14. v1.10 第二步：第三章「镜海词湾」世界接入（2026-12-19）

### 14.1 目标与总体思路

v1.9 把三年级做成了内容就绪包；v1.10 把它变成**第三个能真实走进去玩的群岛世界**，并让 ch2 与 ch3 共用同一份场景代码：

- **场景工厂**：把原 `scenes/seasons.js`（只服务 ch2）重构为 `export function createIslandScene(cfg)`，函数体开头 `const W = worldFor(chapter.id)` 解构该章世界几何（ISLANDS / SPANS / BRIDGE / RIVER_BLOCK / RIVER_HALF_LEN / streamX / LAKE / onSpan / spanGroundY / islandAt / walkable / nearestWalkable / zoneOf / planRoute / onMainBridgeRect / BRIDGE_FLAG），所有章节差异（印记/NPC/对话/橡果/文案/造型/桥色/湖型/向导映射）走 `cfg`。`SeasonsScene = createIslandScene(CH2_SCENE)` 保持 ch2 原样；新文件 `scenes/mirror.js` 仅提供 `CH3_SCENERY / CH3_HOUSES / CH3_SCENE` → `MirrorScene = createIslandScene(CH3_SCENE)`。
- **配置字段**：`chapter, sigils, npcs, dialogs, acorns, questHint, sceneName, spawn, cam, gradeLabel, sigilNoun, storyLabel, storyKicker, hintText, storyNote, lakeMsg, crossedMsg, collapsePlace, skyCloud, ribbonSand, ribbonWater, bridgePalette:{a,b,rail,post}, lakeStyle:'pond'|'tidepool', guideByIsland, scenery, houses`。
- **玩法循环零复制**：印记答题卡、星门对话、副本信标、知识点、寻路约束、主线卷轴、HUD 与调试钩子（`__szDebug / __szTargets / __szTeleport / __szTriggerDungeon`）全部由工厂生成；ch3 只提供数据与造型。

### 14.2 第三章世界几何（`chapters/ch3.js` · `worldFor('ch3')`）

| 项 | 值 |
|---|---|
| 四岛 | `main` 镜海词湾 (0, 0, r66, edge 65.1) · `west` 珊瑚浅湾 (-120, 12, r44, 43.1) · `east` 海风礁岸 (120, 16, r46, 45.1) · `north` 星砂灯洲 (8, -116, r42, 41.1) |
| 镜河 | `CH3_STREAM_X = (z) => 0.5*sin(z*0.24+0.4) - 0.11*z`；`CH3_RIVER_BLOCK=1.75`；`CH3_RIVER_HALF_LEN=56` |
| 镜面渡口 | `CH3_BRIDGE = { z:1.2, half:0.46, halfLen:2.5 }`；`bridgeFlag:'mirror_ferry_moored'`；`blockedMsg` 提示先去点亮「镜面渡口」 |
| 潮池 | `CH3_LAKE = { x:26, z:-28, r:5.5 }`，`lakeStyle:'tidepool'`（珊瑚丛 / 小海星 / 海葵，不可进入） |
| 三吊桥 | `west` 珊瑚吊桥 a[-62.29,6.23]→b[-77.41,7.74]（mainW）；`east` 礁岸吊桥 a[62.05,8.27]→b[75.79,10.11]（mainE）；`north` 星砂长桥 a[4.31,-62.45]→b[5.23,-75.9]（mainW）；half 0.95、baseY 0.14、archY 0.34/0.42/0.36 |
| 分区 | `CH3_ZONES = [mainW, mainE, west, east, north]` + `CH3_ZONE_LABELS` |

- 修桥前 `planRoute(-6,1.2,6,1.2,{})` 被挡（提示镜面渡口）；点亮 `mirror_ferry_moored` 后经 `[-2.7,1.2] → [3.0,1.2] → [6,1.2]` 过河；点河 toast「小脚丫不踩镜水，走镜面渡口过河呀」，潮池提示「潮池里住着小海葵，绕岸边走吧」。
- 桥栏配色 `bridgePalette {a:0x6FB6C6, b:0x5FA4B6, rail:0x466E7E, post:0x3E6474}`；`sigilOrnament` 新增 8 种海洋造型 `ferry / garden / lamp / chart / palette / map / guard / wish`。

### 14.3 镜海印记（11 枚，`CH3_SIGILS` 带 x,z,npc）与星门（11 座，`CH3_TRIALS` 带 x,z）

| # | 镜海印记 | flag | 坐标 (x,z) | 岛/向导 NPC | 领域 |
|---|---|---|---|---|---|
| 1 | 词贝风铃 | `word_shell_rung` | (-14, 16) | main · 泡泡鲸 whale | 语文 |
| 2 | 镜面渡口 | `mirror_ferry_moored` | (-3.2, -2.2) | main · 海豚老师 dolphin | 语文 |
| 3 | 珊瑚句花园 | `coral_sentence_bloom` | (16, 10) | main · 珊瑚精灵 coral | 语文 |
| 4 | 泡泡鲸歌 | `whale_song_learned` | (-22, -16) | main · 海豚老师 dolphin | 语文 |
| 5 | 珍珠路灯 | `pearl_lamp_lit` | (-118, -4) | west · 灯笼鱼 lanternfish | 数学 |
| 6 | 潮汐图表 | `tide_chart_read` | (-138, 22) | west · 珊瑚精灵 coral | 数学 |
| 7 | 海风邮筒 | `sea_postbox_open` | (114, 8) | east · 海马邮差 seahorse | 英语 |
| 8 | 彩虹调色盘 | `rainbow_palette_mixed` | (130, 28) | east · 章鱼画家 octopus | 艺术 |
| 9 | 折纸海图 | `island_map_folded` | (14, -107.5) | north · 寄居蟹 crab | 数学 |
| 10 | 沙滩小卫士 | `sand_safety_guard` | (0, -129) | north · 海星宝宝 starfish | 安全 |
| 11 | 海星心愿 | `starfish_wish` | (20, -131) | north · 海星宝宝 starfish | 品格 |

| 星门 | id / 母题 | 坐标 (x,z) | 岛 | tier |
|---|---|---|---|---|
| 贝壳记忆 | `gate_ch3_shell_memory` / memory | (26, 30) | main | 1 |
| 算珠渡桥 | `gate_ch3_calc_bridge` / bridge | (-24, -22) | main | 1 |
| 镜海问答 | `gate_ch3_mirror_quiz` / quiz | (40, -8) | main | 1 |
| 潮音音阶 | `gate_ch3_tide_tune` / tune（海3/风1/浪4/潮2） | (-104, 22) | west | 2 |
| 数据记忆 | `gate_ch3_data_memory` / memory | (-134, 0) | west | 2 |
| 字母星图 | `gate_ch3_letter_stars` / constellation（A–F） | (133, 2) | east | 2 |
| 方向石桥 | `gate_ch3_direction_bridge` / bridge | (104, 30) | east | 3 |
| 海边问答 | `gate_ch3_sea_quiz` / quiz | (-4, -121) | north | 3 |
| 心愿记忆 | `gate_ch3_wish_memory` / memory | (24, -99) | north | 3 |
| 色彩问答 | `gate_ch3_art_quiz` / quiz | (0, -105) | north | 4 |
| 灯塔星图 | `gate_ch3_lighthouse` / constellation（1–8） | (8, -139) | north | 4 |

### 14.4 小伙伴 / 橡果 / 知识点 / 副本

- **8 位 NPC**（`CH3_NPCS` + 各 8 条随旗标变化台词的 `CH3_DIALOGS`）：泡泡鲸 (-10,-42)、海豚老师 (-8,6)、珊瑚精灵 (-112,14)、灯笼鱼 (-125,1)、海马邮差 (116,18)、章鱼画家 (128,20)、寄居蟹 (20,-104)、海星宝宝 (12,-126)；`guideByIsland = { main:'dolphin', west:'coral', east:'seahorse', north:'starfish' }`。`toon.js` 的 `FUR / GAIT` 新增 whale / dolphin / coral / lanternfish / seahorse / octopus / crab / starfish 色板与步态（沿用圆润小动物通用体型）。
- **32 枚橡果** `CH3_ACORNS`：main 12 / west 7 / east 7 / north 6，最小间距 6.50m。
- **15 个知识槽** `CH3_KNOWLEDGE_PLAN`：main（河 1 / 草 3 / 树 1 / 云 2）、west（草 1 / 树 1 / 云 1）、east（草 2 / 树 1）、north（草 1 / 树 1），合计 河 1 / 草 7 / 树 4 / 云 3；`CH3_KNOWLEDGE_SKY_REL { main:[[-30,0.55,0.42,-36],[26,0.55,0.42,-38]], west:[[-24,0.62,0.38,-32]] }`；抽 ch3 题池 80 条。
- **5 个闲逛副本**：`d3_bubble_whale_song / d3_coral_garden / d3_seahorse_post / d3_crab_lighthouse / d3_octopus_painter`（与 ch2 共用 `trial.js` 的 `mode:'dungeon'` 壳）。

### 14.5 注册表 / 存档 / 路由

- `chapters/index.js`：`CHAPTERS = [CH1, CH2, CH3]`、`CONTENT_CHAPTERS = []`、蓝图仅剩 ch4（unlockAfter ch3）/ ch5（ch4）；`CH3.status = 'live'`。
- `world.js`：`WORLD_CFG` 增 `[CH3.id]: CH3.world`；`data.js` 追加 CH3 世界常量导出。
- `state.js`：存档仍 **v7**，`defaultChapters()` 遍历 `CHAPTERS` 自动生成 `chapters.ch3`（22 旗标默认 false + stars {}）；`current_chapter` 可为 `'ch3'`，重载直达 mirror。
- `main.js`：`import { MirrorScene } from './scenes/mirror.js'`，路由表加 `mirror`，`chapterScene(id) = id==='ch2' ? 'seasons' : id==='ch3' ? 'mirror' : 'overworld'`。
- `compendium.js`：`SCENE_OF = { ch1:'overworld', ch2:'seasons', ch3:'mirror' }`，`#cp-back` 与 `.sm-go` 按章节回对应场景；第三章卡为金色 live 卡（可前往 / 当前所在，按钮「跨过星图航线 →」或「回到镜海词湾 →」）。
- `scenes/trial.js`：`backScene = params.from || (ch1 ? 'overworld' : ch2 ? 'seasons' : 'mirror')`；`backLabel`：ch1「回到群岛」、其余 `回到${CH.name}`（ch3「回到镜海词湾」）。

### 14.6 验证（v1.10）

- `test-mirror.mjs` **56/56**：星图 ch3 live 卡 → 进 mirror（HUD 三年级 / 初始 11 印记 + 11 星门全灭 / tier 1,1,1,2,2,2,3,3,3,4,4 / 15 知识点 7·3·3·2 / 32 橡果 / 存档 v7 `current_chapter='ch3'` + `chapters.ch3.flags` 22 键 / 重载直达）；知识点卡答对；词贝风铃答题卡错答→答对点亮写旗标；镜河修桥前阻断、点亮 `mirror_ferry_moored` 后过河；星门 `gate_ch3_shell_memory` 进入 trial 并通关回 mirror；副本信标 `d3_*` 往返无残留；西吊桥寻路、西岛 zone/island、潮池提示；主线卷轴 `[data-chapter="ch3"]` 22 行 3/22；回群岛后进度保留、星图 ch3「当前所在」与 ch2 的卡片状态；0 报错。截图 `shots/world10_*.png`（9 张）。
- `test-foundation.mjs` **37/37**（3 live + 0 内容就绪；CH3 完整章节/世界包检查）；`test-starmap.mjs` **26/26**（2 live + 2 蓝图 + 2 go）；`test-seasons.mjs` **56/56**（ch2 在工厂重构后全量回归）；`test-knowledge.mjs` **76/76**（全库 353 条）；`test-story.mjs` **84/84**、`test-map.mjs` **42/42**、`test-e2e.mjs / test-play.mjs / test-puzzles.mjs` ERRORS 0、`test-audio.mjs` 6/6、`test-guide.mjs` 13/13、`test-ambient.mjs` 20/20、`test-vfx.mjs` 12/12、`test-fight.mjs` 14/14；`test-anim.mjs` 19/22、`test-physics.mjs` 11/13、`test-puzzle-physics.mjs` 14/17 为既有的 SwiftShader 低帧率敏感断言（步态采样 / 刹车停步 / 落碗与音律珠过冲），非本次改动引入；`npx vite build` ✓（42 modules，1.35s）。

### 14.7 取舍与下一步

- 取舍：存档不升版本（分桶随 `CHAPTERS` 自动扩展）；海洋 NPC 沿用圆润通用体型 + 新色板/步态，未做专属海洋生物模型；潮池仅阻挡无惩罚；ch3 副本 id 前缀 `d3_`，通关记录仍写全局 `trials_cleared / dungeons_done`；`__szDebug.world.masteryCh2` 仅 ch2 保留，新增通用 `mastery`。
- 下一步候选：a) 第二章难度调优（二年级 22 关 / 11 星门按实测通过率微调）；b) 第二章节气专属机制（在通用工厂上加 ch2 专属变体，验证 `createIslandScene` 扩展点）；c) 第四章「云上集市」内容包（应用题 / 人民币 / 购物母题）；d) 第三章专属机制（潮汐时段 / 海洋小伙伴专属互动）。

---

**术语速查**：星尘 = 散落知识点；知识小问答 = 星尘答题卡；星尘结晶 = 答对星尘掉落的收集物；星印 = 掌握度主题；星图 = 课程图谱；星门 = 按掌握度生成的复习关；母题 = 关卡模板；活力 = 灵兽的成长节律（知识喂养、归零回城）；七领域 = 语文/数学/英语/自然科学/生活安全/艺术审美/情绪品格；难度阶梯 = 试炼四档（入门/进阶/挑战/大师）；拦路星雾 = 卫星岛桥头的限时雾题关卡；星陨 = 探索时天降的落点攻击；星陨核 = 躲开星陨后掉落的可拾取奖励；已落地章节 = 题库/主线/星门/副本与群岛世界都已接入、可在星图前往的章节（ch1 晨曦群岛、ch2 四时原野、ch3 镜海词湾）；四时印记 = 第二章非星门主线旗标的场景探索点（答对本章小题即点亮）；内容就绪章节 = 题库/主线/星门/副本已备、群岛世界待接入的章节（v1.9 为 ch3 镜海词湾；v1.10 起暂无）；镜海印记 = 第三章非星门主线旗标的场景探索点（答对本章小题即点亮）；群岛场景工厂 = `createIslandScene(cfg)`，一份配置生成整套四岛探索玩法场景（ch2 与 ch3 共用）。
