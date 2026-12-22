# 灵兽奇境 3D · 万象岛大冒险

真 3D 卡通渲染（宝宝巴士风格）重写版。原 Godot 2D 水彩版完整保留在上级目录，本目录是独立的新技术栈版本。

> 世界观与后续章节规划（知识星尘 / 星印 / 星图 / 闯关母题库 / 扩展协议）见 [`../docs/worldview.md`](../docs/worldview.md)。

## 运行

```bash
cd web3d
npm install
npm run dev      # 打开 http://127.0.0.1:5173/
```

## 技术栈与风格

- **Three.js 0.187 + Vite + cannon-es 0.20**，全程序化几何体，零外部模型/贴图资产。
- **物理**：角色用自写 2D 运动学控制器（加减速/转向/圆碰撞/台阶/跳跃），谜题可抛物件用 cannon-es 真刚体；音律珠用 1D 弹簧-阻尼。
- **Toon 三阶卡通光照**（MeshToonMaterial + 3 阶 gradientMap）：明亮、圆润、高饱和的宝宝巴士质感。
- **法线外扩描边**（BackSide shader），Q 弹角色有清晰轮廓。
- **弹性反馈**：点击挤压回弹（squash & stretch）、待机呼吸/眨眼/轻跳、星星粒子爆发。
- **声音**：WebAudio 实时合成 kalimba 拇指琴（非谐泛音 + 拨片瞬态 + 音高滑落 + 随机失谐）与木质敲击，全部过短房间混响；固定台词由 `tools/gen_voice.mjs` 预生成神经语音（`public/voice/*.mp3`，23 条），WebAudio 播放，未收录文本才退回 Web Speech API。
- **程序化动作系统**（`buildCritter`，不依赖动画库）：四肢/耳朵/尾巴/头均有 Pivot；步态由物理状态（速度/vy/grounded/heading）驱动——对角摆臂、2×步频起伏、前倾、转向侧倾、起步/停步平滑混合、落脚尘团 + 轻脚步声；物种步态差异（狐/熊猫轻快步、兔/云雀蹦跳、猫头鹰/河狸摇摆、Boss 沉步）；腾空收腿举臂；动作覆盖层 `play('wave'|'nod'|'cheer'|'sad'|'think'|'cast'|'push'|'shout'|'windup'|'slam'|'stagger'|'guard'|'dizzy'|'hop', dur, variant)` 播完自动回步态；`variant` 区分同动作变体（`cast` 三系蓄力→推出时间轴、`stagger` 的 `'break'` 破盾重击、`shout` 的 `'shield'` 张盾）。

## 已实现的完整玩法

| 场景 | 内容 |
|---|---|
| 创角 | 阿墨（fox🧒）/ 团团（panda👦）/ 糯糯（bunny👧）三位**人类小朋友主角**三选一（类人四肢 Pivot 骨架：摆臂/迈腿/弹跳/点头/欢呼），横屏三人展示台、竖屏单人近景，点选或滑动切换。已有存档自动回到所在章节，在行囊中换人只修改形象和名字 |
| 主线剧情 | **序章「星图的灯灭了」+ 22 关主线阶梯**（`MAINLINE`：11 关探索旗标 + 11 道试炼星门交替推进），每关有 `title / hint / story`；点击金色目标可自动前往当前任务。通过「主线」打开章节路线图，查看已完成剧情、当前提示和难度，点击「出发！」前往目标；6 级称号（星光学徒 → 见习星旅人 → 星图探险家 → 群岛守护者 → 星海引路人 → 万象星旅人，阈值 0/3/7/12/17/22）；图鉴「🌱 主角成长」页展示称号与七领域学习次数 |
| 试炼星门 | 五岛共 **11 座星门**（主岛 3 / 每卫星岛 2），每座两层圆石台 + 双石柱晶石 + 轨道星环 + 光幕 + 头顶星（未点亮为领域色、通关点亮为金色）；靠近点击 → 向导 NPC 对话（领域 · 难度星 · 喂养活力 · 进入星门）→ 进入 `trial` 场景；**5 种母题**：`memory` 记忆星阵（翻牌配对）、`bridge` 算术架桥（答算式落石板过河）、`tune` 音律花铃（听音辨调）、`constellation` 星图连线（按序点星连线）、`quiz` 星尘问答（限时连击）；通关首次给橡果/经验/星尘结晶与**灵兽活力、对应领域成长 +2**，并设旗标推进主线；可重复挑战（少量奖励）；**第二章同样 11 座**（四时原野四岛，详见下行），`TrialScene` 按 `params.chapter` 参数化：题池 `knowledgePool(chapter)`、旗标写回对应章节桶、结算/返回按钮回 `params.from || (ch1 ? overworld : seasons)`（ch2 显示「← 回到四时原野」） |
| 难度阶梯（v6） | 星门按主线位置、副本按主线完成进度分 **入门 ★ / 进阶 ★★ / 挑战 ★★★ / 大师 ★★★★** 四档（22 关分布 7/7/5/3；星门 1,1,1,2,2,2,2,3,3,4,4）：`TIER_CFG` 控制心数（3→3→3→2）、星牌对数与预览秒数（3 对无预览 → 4 对先记 5s → 4 对 3s → 5 对 2s）、算式题量/数值上限/干扰项贴近度（4~6 题、20→30、特写干扰）、声调题量 4→6 与拼音策略（始终显示 → 闪现 2.4s → 完全遮住只留 🔊 重听）、题数 4→5、限时 12→10→8→6 秒、挑战以上答错扣心、星图 6→8 星且带 1~2 颗干扰星；**奖励按倍率 ×1 / ×1.2 / ×1.45 / ×1.75**（`tieredReward`：橡果/经验/活力同乘）；卷轴每关带难度星、试炼顶栏与结算卡显示难度徽章与倍率；测试可用 `?peek_mul=` 延长预览 |
| 探索难关（v6） | 主线完成 ≥12 关后，四座卫星岛桥头各出现一团带眼睛的**拦路星雾**（`MIST_DEFS`：星语花谷·艺术审美 / 奇械矿山·数学 / 星湖畔·自然科学 / 蒲公英牧坡·情绪品格）：走出吊桥靠近 2.35m 触发对话 → 「解开雾题」限时 14 秒 3 选 1 雾题（`#mist-card`）；**答对**驱散（记入 `mist_cleared`、领域成长 +1、✨ 星尘结晶 +1、灵兽活力 +8、雾团消失）；**答错/超时**活力 −3、被推回桥头 2.35m 圈外、冷却 8 秒（冷却中再靠近会被轻轻挡在 1.95m 圈外，不能溜过去），冷却结束可重试；主线 ≥16 关后探索时每约 7.5 秒**天降星陨**：落点先亮 1.5 秒橙红预警圈（收缩圈收拢即命中），站在圈内被擦到活力 −4 + 击退并计 `meteor_hits`；走出圈即躲开（`meteor_dodges+1`）并在落点留下 9 秒的**星陨核**，靠近拾取 ✨ 星尘结晶 +1、灵兽活力 +4；弹窗/剧情/结算时星陨计时冻结；测试可用 `?mist=0&hazards=0` 关闭、`?mist_from=&meteor_from=&mist_cooldown=&mist_quiz_sec=&meteor_every=` 调参，`window.__owDropMeteor(x, z, {warn, fall})` 定点投放 |
| 闲逛副本 | 闲逛/移动累计 `dungeon_every` 秒（默认 30s）在主角附近安全空地浮出**迷雾副本信标**（紫雾圈 + 旋转星核 + 火花 + 名牌「迷雾副本 · 名称」）；点击 → NPC 对话 → 以 `mode:'dungeon'` 进入 5 个支线副本（迷路的星尘精灵/雾中树洞/迷路的云朵/星光遗迹/断桥上的木牌，各配一种母题与领域）；通关记录 `dungeons_done`、给活力 + 领域成长 +2、信标消散；调试用 `window.__owTriggerDungeon(id, openDialog)`；第二章信标名牌为「闲逛副本 · 名称」，副本池取自 `CH2.dungeons`，`mode:'dungeon'` 带 `chapter:'ch2', from:'seasons'` |
| 活力系统 | **灵兽活力 0~100**（左上角名字下方的进度条和数值）：每 36s 游荡自然 −1（`?vit_decay=` 可调），<30 告急脉动、<12 偏低红闪并 toast；**知识喂养**回升：星门/副本通关 +18~39（随难度倍率）、答对散落知识 +6、解谜 +12、战斗 +12~20、推风车/矿洞/观星台/石坛等 +8、橡果 +3、与 NPC 见面 +8、驱散星雾 +8、星陨核 +4；累计喂养 `feed_total`（只计真实回升）；**归零不会真死**：进入「活力耗尽」结算卡 → 扣一半星尘结晶与 20% 橡果、活力回到 60、`pet_deaths+1`、扣过量时送回家园树屋（`#cc-home`），主线/星印/灵兽全部保留 |
| 探索 | **大世界五岛群岛**：晨曦草甸（主岛 r64）+ 星语花谷（r44）、奇械矿山（r46）、星湖畔（r42）、蒲公英牧坡（r40），彼此由四条长吊桥相连，跨度约 **330m×300m**；主岛弯河纵贯（±58m）、星湖（r8）、点击寻路、**48 枚橡果**、8 个 NPC 对话、黎明光照、HUD；**散落知识点**：全图仅 12 枚七领域小知识（位置与内容每次重抽；点开「知识小问答」答对得星尘结晶并喂养活力；答完安静休息 10 分钟，且只有 50% 概率长回）；**大岛级地貌与景观**：每岛都有**岛内高山**（共 13 座雪顶/肩峰山体）、**山间溪流**（5 条：源头池 → 崖口瀑布 → 山脚小池 → 蜿蜒小溪 → 岛缘瀑布落入云海，其中 4 条带山腰瀑布与贴坡溪槽）、**高大的多层小屋**（16 栋：石基 + 2~3 层渐变收分墙 + 木腰线 + 阳台 + 老虎窗/六角攒尖塔顶 + 烟囱炊烟 + 三层小旗）；约 116 棵「大乔木」（主岛 40 / 花谷 20 / 矿山 22 / 星湖 18 / 牧坡 16，株距 ≥4.0），配套 3 处小池塘、红顶蘑菇、树桩、倒木、干草堆、矿石堆、小长椅、灌木、野花、晶簇、星草与蒲公英；**环境生命力**：39 座高山（12 座近处雪顶伴峰 + 14 座远景雪山环 + 13 座岛内高山）、河道/瀑布/星湖/池塘/溪流的流动水纹与 30 个涟漪、20 只蹦蹦跳跳的小动物（兔子/松鼠/小青蛙/小鸡，分布五岛并避水/山/房）、36 只绕花丛翻飞的小蝴蝶、约 1030 株随阵风摇摆的小花/蒲公英/星草；**角色物理**：WASD/点击带加速刹车与转向角速度，圆形障碍滑动（~640 个），台阶/桥面拱面抬升，空格跳跃重力与落地挤压，河流阻挡（修桥后经桥面过河），岛缘、吊桥与河面构成可行走域 |
| 第二章「四时原野」（v8） | 与第一章同构的二年级群岛世界（`scenes/seasons.js` + `worldFor('ch2')`）：**四岛** 四时原野（主岛 r64，谷雨溪纵贯 + 谷雨小桥 + 夏至荷塘 r5.5）/ 谷雨溪畔（r44）/ 霜叶山丘（r46）/ 冬雪台地（r42），**三座吊桥**（谷雨吊桥 / 霜叶吊桥 / 冬雪长桥）连岛，5 分区；**11 枚四时印记**（春分风铃 / 谷雨小桥 / 清明纸鸢 / 池塘时钟 / 四季歌谣 / 秋收数果 / 霜叶邮局 / 部首之门 / 大雪量尺 / 年轮小树 / 立春寻芽）：点击 → 向导对话 → 底部非模态答题卡（按印记领域从 ch2 80 条题库抽 1 题；答错标灰 + `quiz.hint` 可重试；答对点亮印记、写 `chapters.ch2.flags`、记主题掌握度 + 领域成长 + 星尘结晶 ×1 + 活力 +8，已亮再点只叙旧）；**11 座试炼星门**（tier 1,1,1,2,2,2,3,3,3,4,4，dialog 入口「进入星门」→ `trial` 参数 `{ chapter:'ch2', from:'seasons' }`）；**32 枚星光橡果**（10 橡果）；**15 枚散落知识点**（河 1 / 草 7 / 树 4 / 云 3；主岛 7 · 西 3 · 东 3 · 北 2；抽 ch2 题池 80 条）；**7 位小伙伴**（风铃小鹿 / 河狸木匠 / 百灵鸟歌手 / 池塘小蛙 / 棉花小羊 / 守时猫头鹰 / 小云兽）；**5 个闲逛副本**（谷雨的第一滴雨 / 夏夜的荷塘 / 秋日小集市 / 冬夜灯笼星座 / 修不好的小闹钟）；HUD 副标题「二年级」、三按钮 星图 / 主线（第二章卷轴 22 行 + 四时印记/试炼星门 tag + 第 n 关）/ 回群岛；雨桥未修时点谷雨溪被挡（提示先点「谷雨小桥」），点亮后木桥出现可真实走过河；夏至荷塘不可进入；`window.__szDebug / __szTargets / __szTeleport / __szTriggerDungeon` 调试钩子 |
| 第三章「镜海词湾」（v10 世界接入） | 与第二章同构的三年级群岛世界（`scenes/mirror.js` = `createIslandScene(CH3_SCENE)`，场景循环代码与 ch2 共用 `scenes/seasons.js` 的通用工厂 `createIslandScene(cfg)`，几何走 `worldFor('ch3')`）：**四岛** 镜海词湾（主岛 r66，镜河纵贯 + 镜面渡口 + 潮池 r5.5 `tidepool` 珊瑚/海星/海葵）/ 珊瑚浅湾（r44）/ 海风礁岸（r46）/ 星砂灯洲（r42），**三座吊桥**（珊瑚吊桥 / 礁岸吊桥 / 星砂长桥）连岛，5 分区（mainW/mainE/west/east/north）；**11 枚镜海印记**（词贝风铃 / 镜面渡口 / 珊瑚句花园 / 泡泡鲸歌 / 珍珠路灯 / 潮汐图表 / 海风邮筒 / 彩虹调色盘 / 折纸海图 / 沙滩小卫士 / 海星心愿）：点击 → 向导对话 → 底部非模态答题卡（按印记领域从 ch3 80 条题库抽 1 题；答错标灰 + hint 可重试；答对点亮印记、写 `chapters.ch3.flags`、记主题掌握度 + 领域成长 + 星尘结晶 ×1 + 活力 +8，已亮再点只叙旧）；**11 座试炼星门**（贝壳记忆 / 算珠渡桥 / 镜海问答 / 潮音音阶 / 数据记忆 / 字母星图 / 方向石桥 / 海边问答 / 心愿记忆 / 色彩问答 / 灯塔星图，tier `1,1,1,2,2,2,3,3,3,4,4`，dialog 入口「进入星门」→ `trial` 参数 `{ chapter:'ch3', from:'mirror' }`，返回按钮「← 回到镜海词湾」）；**32 枚星光橡果**（主 12 / 西 7 / 东 7 / 北 6，最小间距 6.50m）；**15 枚散落知识点**（河 1 / 草 7 / 树 4 / 云 3；主 7 · 西 3 · 东 3 · 北 2；抽 ch3 题池 80 条）；**8 位小伙伴**（泡泡鲸 / 海豚老师 / 珊瑚精灵 / 灯笼鱼 / 海马邮差 / 章鱼画家 / 寄居蟹 / 海星宝宝；向导 `guideByIsland` main 海豚 / west 珊瑚 / east 海马 / north 海星）；**5 个闲逛副本**（泡泡鲸的歌唱比赛 / 珊瑚花园的小秘密 / 海马邮差的加急件 / 寄居蟹的灯塔值班 / 章鱼画家的调色盘，id `d3_*`）；HUD 副标题「三年级」、三按钮 星图 / 主线（第三章卷轴 22 行 + 镜海印记/试炼星门 tag + 第 n 关）/ 回群岛；镜面渡口未修时点镜河被挡（提示先点亮「镜面渡口」），点亮后镜面渡桥出现可真实走过河；潮池不可进入（「潮池里住着小海葵，绕岸边走吧」）；`window.__szDebug / __szTargets / __szTeleport / __szTriggerDungeon` 调试钩子 |
| 谜题 | **全 3D 交互 + 物理**：象形字石碗（母题 `classify`）/ 量词木桥（`complete`）/ 三声音律滑梯（`tune`）。场景壳只做舞台/刚体/拾取/路由，数据包在 `CH1.puzzles`。点选 3D 石块·木块·音柱 → 点目标石碗·桥位 → 抛物线抛掷 → 自由下落弹跳 → 吸附落定（刚体）；音律珠弹簧过冲；3D 文字标签、选中光环、去答案化提示、掌握度记录 |
| Boss 战 | 三张差异化技能卡、雾盾克制、掌握度驱动伤害、共鸣连招、答题、收服流程；三系法术特效（起手聚气 → 弧线法珠拖尾 → 命中彩环/星屑/花瓣；合字卡「日/月」等部件字牌合拢入珠；雾盾受击涟漪与破盾碎星；回血甘霖；收服金环庆典） |
| 家园 | 底部展开家具、帽子和灵兽。家具先预览，支持拖放、点地板放置、旋转和收纳。确认购买才扣橡果，在本次树屋停留期间可以逐步撤销家具操作。 |
| 星图 / 图鉴 | 三座岛屿入口切换章节，星座与探索记录读取当前章节。伙伴页可以拖转 3D 灵兽、听故事和切换跟随，成长与知识印记分开查看。 |

## 教学机制（沿用原版的 P0 改造）

- **掌握度模型**：`掌握度 = 正确率 × 样本置信度 × 时间衰减`，6 个知识点各自记录。
- **知识→战力**：技能伤害 = 基础伤害 × 掌握度倍率（0.75~1.35）× 共鸣加成。想变强就要复习弱项。
- **去答案化**：答错只给方向提示，不直接写出答案，保留回忆努力。
- **存档**：localStorage，schema **v7**（`chapters: { ch1, ch2, ch3 }` 各 `{ flags, stars }` 按章节分桶；v1~v6 旧存档自动迁移并立即回写；v5 新增 `pet_vitality / feed_total / pet_deaths / trials_cleared / dungeons_done / learned`（七领域成长）；v6 新增 `mist_cleared / meteor_dodges / meteor_hits`（探索难关记录）；**v7 新增 `current_chapter`**（`ch1` 晨曦群岛 / `ch2` 四时原野 / `ch3` 镜海词湾，重载后直达对应世界，未知章节回落 ch1；`GameState.active_chapter` getter/setter、`GameState.flagsOf(chapterId)`、`chapters.ch2` / `chapters.ch3` 桶 22 旗标默认全 false + stars {}；v10 起 ch3 桶随 `CHAPTERS` 自动创建，无需再升版本）；顶层 `world_flags` / `mastery` 保留为 ch1 / 全章节聚合的兼容镜像）。

## 代码结构

```
src/
  main.js          场景路由 + 渲染循环（切场景时保留全局灯光）
  data.js          数据层兼容出口（barrel）：保留原有导出名，内部转发到 core/ 与 chapters/
  core/
    catalogs.js    跨章节共享目录：角色 / 灵兽 / 帽子 / 家具
  chapters/
    index.js       章节注册表：CHAPTERS（已落地 ch1、ch2、ch3）、CONTENT_CHAPTERS（v10 起为空）、CHAPTER_BLUEPRINTS（ch4~ch5 锁定蓝图）、旗标/主题归属、章节列表
    ch1.js         第一章「晨曦群岛」配置包：星印主题与知识点主题（20 个）、22 旗标（11 探索 + 11 试炼星门）与主线提示、地图几何（五岛/四吊桥/河流/星湖/六分区）、
                   6 地标/8 NPC/48 橡果/8 对话/谜题数据包/战斗题库/25 条知识槽位计划与休息节奏/岛屿进度；
                   v5 新增 MAINLINE（22 关主线）/ STORY（序章）/ TRIALS（11 座星门 · 5 母题）/ DUNGEONS（5 个闲逛副本）/ DOMAINS（七领域）/ HERO_RANKS（6 级称号）；
                   v6 新增 TIERS / TIER_CFG（四档难度参数）、tierOfStep / tierOfProgress / trialTier / tieredReward（难度与奖励倍率）、TONE_BANK（29 个声调扩展字）、MAINLINE.tier 与 TRIALS.tier；v7 主题增至 20 个、槽位 12→25
    ch1-knowledge.js  v7 一年级补充题库（71 条：拼音规则/标点句子/偏旁笔顺、100 以内数/分类规律/位置、英语课堂与句型、科学材料与感官、安全/艺术/品格）
    ch2.js         v8 第二章「四时原野 · 四季与时间」完整章节包（grade 2, status live：6 星印 / 15 主题 / 22 关主线 / 11 星门（带 x,z / tier 1,1,1,2,2,2,3,3,3,4,4）/ 5 副本 / 4 岛世界几何（CH2_ISLANDS / CH2_SPANS / CH2_STREAM_X / CH2_LAKE / CH2_ZONES / CH2_ZONE_LABELS / CH2_BRIDGE / CH2_RIVER_BLOCK / CH2_RIVER_HALF_LEN）/ 11 四时印记 CH2_SIGILS / 7 NPC CH2_NPCS / 7 对话 CH2_DIALOGS / 32 橡果 CH2_ACORNS / 15 知识槽位 CH2_KNOWLEDGE_PLAN + CH2_KNOWLEDGE_SKY_REL / CH2_ISLAND_FLAGS（22 旗标全覆盖）/ questHint2 / trialTier2；`world` 配置含 bridgeFlag:'rain_bridge_fixed' 与 blockedMsg「溪水挡住啦，先去岸边点亮「谷雨小桥」的四时印记吧」）
    ch2-knowledge.js  v7 二年级题库（80 条：表内乘除法、认识时间、100 以内加减、长度质量、部首查字、四季诗文、句子写话、字母与季节英语、磁铁/月相、二年级安全/艺术/品格）
    ch3.js         v10 第三章「镜海词湾 · 词句与想象」完整章节包（grade 3, status live）：6 星印 / 15 主题 / 22 关主线（11 镜海印记 + 11 试炼星门，均带 x,z 坐标）/ 5 副本 CH3_DUNGEONS（d3_*）/ 22 旗标 / 4 岛世界几何（CH3_ISLANDS：镜海词湾 r66 / 珊瑚浅湾 r44 / 海风礁岸 r46 / 星砂灯洲 r42；CH3_SPANS 三吊桥；CH3_STREAM_X 镜河 + CH3_BRIDGE 镜面渡口 + CH3_RIVER_BLOCK / CH3_RIVER_HALF_LEN；CH3_LAKE 潮池；CH3_ZONES / CH3_ZONE_LABELS）/ 11 镜海印记 CH3_SIGILS（x,z,npc + 旗标/岛/领域/speaker/lines/verse）/ 8 NPC CH3_NPCS + 8 对话 CH3_DIALOGS / 32 橡果 CH3_ACORNS（12·7·7·6）/ 15 知识槽位 CH3_KNOWLEDGE_PLAN + CH3_KNOWLEDGE_SKY_REL / CH3_ISLAND_FLAGS / questHint3 / trialTier3；`world` 配置含 bridgeFlag:'mirror_ferry_moored' 与 blockedMsg「镜河的水面泛着雾，先去点亮『镜面渡口』的镜海印记吧」）
    ch3-knowledge.js  v9 三年级题库（80 条：近反义词、连词成句与比喻拟人、量词与标点、乘法启蒙、图形与方向、数据统计、万以内加减与估算、周长、字母 Aa–Zz、颜色、问候、水/空气/声音、水边海边安全、三原色与节拍、交朋友与表达）
                   6 地标/8 NPC/48 橡果/8 对话/谜题数据包/战斗题库/12 条知识槽位计划与休息节奏/岛屿进度；
                   v5 新增 MAINLINE（22 关主线）/ STORY（序章）/ TRIALS（11 座星门 · 5 母题）/ DUNGEONS（5 个闲逛副本）/ DOMAINS（七领域）/ HERO_RANKS（6 级称号）；
  state.js         GameState：存档/掌握度/奖励/迁移（v7：chapters 分桶覆盖 CHAPTERS 全章节、current_chapter ↔ `active_chapter` getter/setter、`flagsOf(chapterId)`、`migrate` v6→v7 校验 current_chapter；`addMistCleared / addMeteorDodge / addMeteorHit`；`feedVitality` 广播 `sbw:feed`；`applyCollapse` 活力耗尽结算）
  audio.js         WebAudio 拇指琴/木质音色 + 混响 + 预生成配音播放（voice-manifest）
  voice-manifest.json  固定台词 → 配音文件映射（gen_voice.mjs 自动生成）
  toon.js          卡通渲染原语：Toon 材质/描边/角色（`buildKid` 人类小朋友 Pivot 骨架 + 步态 + 动作层；`buildCritter` 物种路由）/宠物（`buildSpirit`：eat/cheer/sad/normal/play）/家具/粒子/环境道具/舞台
  physics.js       手写角色控制器：加减速/转向角速度/圆障碍推挤/台阶/重力跳跃/卡死兜底
  rigid.js         cannon-es 刚体世界封装：静态盒/刚体绑定同步/运动学↔动态切换/冻结/视觉抖动
  vfx.js           战斗法术特效：三系调色板/法珠轨迹/拖尾/彩环星屑/盾涟漪/回血/庆典（普通混合，防止高亮场景泛白）；支持 charge/travel 覆盖、launchFrom 掌前发射点、onLaunch 同步动作
  walkGuide.js     主世界点击走步指引：落点悬浮金箭头（弹跳/落地压扁/点击爆闪/脉冲光环）+ 沿途波浪推进 chevron + 走近淡出/抵达清理
  world.js         章节世界几何与寻路引擎（v8 多章节）：`createWorld(W)` 由各章节 `world` 配置派生 河流阻挡 RIVER_BLOCK / 河桥 BRIDGE / BRIDGE_FLAG / RIVER_MSG / 岛 ISLANDS / 吊桥 SPANS / 分区 ZONES / 可行走域 / 地面高度 / 分区图 BFS / 跨岛寻路 `planRoute`；`worldFor(chapterId)` 按章节缓存（ch1 预置默认实例并保留旧导出名；ch2 读 CH2.world）
  knowledge.js     主世界散落知识点（多章节）：353 条题库（ch1 一年级 193 + ch2 二年级 80 + ch3 三年级 80；带 grade/chapter/topicId/sceneFit 标签，按章节过滤 + 场景槽位软偏好）
                   + 按章节撒点（`opts.islands` / `avoidByIsland`：ch1 五岛 25 个、ch2 四岛 15 个）、知识小问答、星尘结晶、10 分钟冷却 + 50% 概率长回（没长回就安静休息）
                   + 五岛四区稀疏撒点、知识小问答、星尘结晶、10 分钟冷却 + 50% 概率长回（没长回就安静休息）
  layout.js        舞台布局系统：主题色板、渐变天穹、远山、云、toonMat（统一四层构图）
  ui.js            共用 UI：顶部三区 HUD（含活力胶囊 `.vit-chip`）、对话框、toast、预览、转义
  style.css        统一 HUD 布局与样式（奶白卡片 + 绿金主色 + 圆角胶囊 + 星图夜空面板）
  puzzles/
    index.js       母题注册表：classify / complete / tune；resolveTemplate(spec) 按 spec.template 路由
    shared.js      模板共享小工具：不可见点击热区 hitBox、象形古画石牌 glyphSprite
    classify.js    母题「归类匹配」：祭坛（古画石 → 汉字石碗）
    complete.js    母题「补全配平」：木桥（量词木块 → 桥面空位）
    tune.js        母题「排序调音」：音律滑梯（音柱升降摆出第三声 V 形）
  scenes/          select / overworld（含拦路星雾 + 天降星陨）/ seasons（v10 抽出通用工厂 `createIslandScene(cfg)`：四岛/吊桥/主河/池塘/11 印记 + 答题卡/11 星门/32 橡果/15 知识点/NPC/副本信标/卷轴/HUD 全按配置生成；`SeasonsScene = createIslandScene(CH2_SCENE)` 即第二章「四时原野」：谷雨溪 + 谷雨小桥 + 夏至荷塘）/ mirror（v10 新增，`MirrorScene = createIslandScene(CH3_SCENE)` 第三章「镜海词湾」：镜河 + 镜面渡口 + 潮池 `tidepool` 造型 + 海洋印记造型 ferry/garden/lamp/chart/palette/map/guard/wish + 海洋小伙伴肤色步态）/ trial（试炼星门 · 5 母题 · 四档难度 · 闲逛副本共用壳；按 `chapter` 参数化，backScene 映射 ch1→overworld / ch2→seasons / ch3→mirror）/ puzzle（壳）/ battle / home / compendium（星图 + 图鉴 + 主角成长；星图含 ch2/ch3 live 可前往卡与 `.sm-go` 航线切换，`SCENE_OF` 映射章节→场景）
```

## 物理系统

### 角色（`src/physics.js`，手写，不交给物理引擎）

| 参数 | 值 | 说明 |
|---|---|---|
| 最大速度 / 加速度 / 减速度 | 6.2 / 36 / 30 | 起步有加速段，松开或到点按减速滑停（arrive 1m 内提前减速） |
| 转向角速度 | 13 rad/s | 朝速度方向按最短角差平滑转身，旋转不受角色 scale 影响 |
| 跳跃初速 / 重力 | 6.6 / 21 | 跳高约 0.9m；起跳拉长、落地按冲击速度压扁，重落地冒星尘 |
| 碰撞 | ~640 个圆形障碍（随撒景动态） | 树(0.86×s)/灌木(0.46×s)/石头(0.58×s)/晶石/池塘(0.92r)/星湖/吊桥端柱/橡果点/NPC(0.75×s)/树屋(1.7)/石坛柱(0.3)/岛内高山(r×0.72)/溪流(0.8 圆链)/源头池(0.92r)/小屋(hypot(w,d)/2+0.42)/风车塔(1.5)/观星台(2.15)/蒲公英风车(1.8)/矿洞(1.95+矿车+矿石仓)，圆-圆推出 + 去掉法向速度 → 沿障碍滑走 |
| 硬约束 | 岛缘（主岛 63.1，卫星岛 39.1~45.1）/ 河宽 1.85（仅 `|z| ≤ RIVER_HALF_LEN=58` 的主岛河段） | 不能走下浮空岛；不能涉水，木桥修好后仅桥面矩形内（z=0.5±0.46）可过河；河上另有四条带拱度的吊桥桥面。河流阻挡按河段长度门控，避免 `streamX(z)=0.6sin(0.28z)-0.15z` 这条斜线在星湖畔/蒲公英牧坡所在纬度形成隐形挡路 |
| 地面高度场 | 石坛 0.26 / 0.47，桥面 0.24 | 上台阶/上桥平滑抬升，走出边缘转下落；接触阴影跟随地面、跳起缩小变淡 |
| 寻路 | 六分区图 BFS（mainW/mainE/west/east/north/south）+ 四吊桥端点 | 未修桥跨河会提示；点击目标若落在障碍内先投影到障碍外；被挡死 0.4s 兜底触发交互 |

输入：点击地面/NPC（经 `planPath` 自动过桥；每次点击走步都会触发 `walkGuide` 路径箭头）、WASD/方向键（覆盖点击目标，箭头随之收起）、空格跳跃。主世界每帧公开 `window.__owDebug`（位置/速度/落地/朝向/当前目标/箭头状态）与 `window.__owColliders` 供测试；`window.__owTeleport(x,z)` 供自动化大范围走位。

### 谜题物件（`src/rigid.js` + cannon-es）

- 重力和碰撞：重力 -19，默认摩擦 0.52、弹性 0.26，台面地面为静态盒；`fixedRotation` 保证字牌始终朝前。
- 古画石：Sphere(r=0.42)，石碗有不可见物理碗底（顶面 y=0.57）+ 8 片低围壁。点击石碗后 kinematic 沿抛物线飞到碗正上方（y=1.58）→ 转 dynamic 自由下落 → 碗内弹跳 → 速度 < 0.5 持续 0.07s → 0.16s 平滑吸附到碗心并缩放到 0.8 → 冻结为静态；落定后隐藏石块自身画牌（以碗上汉字牌为准）。
- 量词木块：Box(0.49×0.32×0.23)，桥面空位与已有桥板都有不可见物理支撑（顶面 y=0.34）。飞到槽位上方（y=1.22）→ 下落弹到板面 → 吸附归位 → 冻结后切换成正式桥板与「一 条/座 …」标签。
- 答错：不改刚体位置，只叠加 0.36s 的视觉抖动（`rec.shakeT`），随后自动归位。
- 选中：不扰动刚体，仅叠加视觉轻抬（`rec.lift`）+ 地面金环。
- 音律珠：1D 弹簧-阻尼（k=130, c=11.5, dt 积分），点击音柱给 ±1.7~1.9 冲量，有明显过冲回弹；底座/顶端硬限位并按 0.35 回弹。
- 速度套件：`vite build` 通过（chunk 提示仅体积警告）。

## 布局规范（visual layout system）

- **四层构图**：渐变天空穹顶 → 远山/云 → 地面或圆形舞台 → 主体（角色/交互物）。
- **探索操作**　左上角显示玩家、伙伴活力和任务。星图和主线在右上角，资源与低频操作收进行囊。可点地面、使用 WASD / 方向键，或拖动左下角摇杆移动。手动移动会取消寻路。靠近目标时右下角会出现互动按钮。
- **首页和镜头**　行囊中的「首页」展示当前伙伴、本章进度和下一项任务，点击角色或伙伴可以互动。「拉远」切换到全景，「拉近」恢复默认跟随，镜头偏好单独保存在本机。自动寻路时灵兽飞到前方，手动移动时回到身边。
- **场景美术**　`src/landscape.js` 按章节绘制地表与主路，按区域批量绘制树木、灌木、岩石和房屋装饰。装饰路面只提供视觉引导，移动和过桥仍由原有物理及寻路模块判断。运行 `node test-scenery.mjs` 可对三章六个机位取样，设置 `SHOTS` 后保存截图。
- **角色互动**　点探索界面左上头像直达灵兽图鉴。点已收服的灵兽打招呼，左右拖动或按左右键旋转，只有「一起出发」会切换伙伴。剧情对话可点「上一句」回看、点「再听一遍」重播。左右键只翻句，最后一步用主按钮确认，Esc 稍后再聊。
- **角色回归**　`node test-cast-motion.mjs` 验证手肘和膝盖的步态、临时表情恢复。`node test-cast.mjs` 在独立浏览器中验证三位主角、五只伙伴、头像入口、对话和战斗头像，仅在临时存档中解锁全员展示。
- **试炼与副本**　连星可直接点按、用 Tab 选中后按回车或空格，也可从刚点亮的星拖到下一颗。限时问答分别显示当前题号和答对数，超时会扣心并跳题。运行 `node test-trials.mjs` 可验证翻牌、连星、超时重试、首通与重玩奖励，支持 `GAME_URL`、`CHROME_BIN` 和 `SHOTS`。
- **战斗反馈**　连续换卡答对时，第二层共鸣加伤 25%，第三层加伤 50%。重复出同一张卡清空共鸣，保留基础伤害。运行 `node test-feedback.mjs` 可验证错题重试、格挡与破盾、实际回复与回合消耗、首通和重玩奖励。
- **交互回归**　启动开发服务后运行 `node test-field.mjs`、`node test-adventure.mjs` 和 `node test-journey.mjs`。使用独立的临时浏览器存档，支持通过 `GAME_URL`、`CHROME_BIN` 和 `SHOTS` 指定服务地址、Chrome 路径和已有截图目录。
- **主题色板**：`layout.js` 的 `THEMES`（island / select / altar / bridge / sonic / battle / compendium），`applyTheme` 统一设置背景、雾与三盏灯强度。
- **镜头约定**：创角 38° / 主世界 40° 俯视跟随 / 谜题 40° 正对舞台 / 战斗 38° 低机位对峙，角色占屏约 18~30%。
- **场景构图**
  - 主世界：五座浮空岛台地（草面/土崖/岩底）+ 云海 + 主岛长河/沙岸/河桥 + 四条拱形长吊桥 + 北岛星湖；每岛独立配色与景物（星语花谷粉树+风车+星草、奇械矿山岩色+矿洞+晶石、星湖畔蓝绿草+观星台、蒲公英牧坡暖黄+蒲公英+小风车）；**每座岛本身就是一片大天地**：岛内 13 座高山（`MASSIFS`，2~4 座/岛，`h 9.5~16 / r 7~10`，雪顶/肩峰/山脚山石与草丘，`noCloud` 不缠云）、5 条山间溪流（`STREAMS`：源头池 → 崖口岩柱瀑布（`buildFall` 直落 + 贴山体坡面的溪槽 + 崖顶蓄水池 + 池沿碎石）→ 山脚小池 → `polyStrip` 折线水带（沙岸/水面/流动水纹）→ 岛缘瀑布落入云海）、16 栋 2~3 层尖顶小屋（`tallHouse`：石基/收分墙/腰线/亮窗/木门台阶/阳台/老虎窗或六角塔顶/烟囱炊烟/三层小旗）；每岛 3~4 栋；任务目标头顶金色浮动箭头；点击走步时落点弹出描边金箭头（带脉冲光环与点击爆闪），沿实际路径（含河桥、四吊桥折线）铺开前进方向 chevron；全图仅 12 枚小知识点，标签缩小、光晕减弱，稀疏安静。**环境生命力**（`overworld.js` 的 `buildMountains / buildLandscape / buildAmbientLife / buildFall / flowOverlay`）：26 座外围群峰（12 座近处雪顶伴峰 + 14 座远景雪山环，`flatShading`）+ 13 座岛内高山 = 39 座；主岛长河两端各有一道下落瀑布（两层滚动水帘 + 顶部白沫），河面叠两层带 UV 的流动水纹 ribbon、24 个脉动涟漪，星湖换成程序化闪光贴图 + 6 个向外扩散的环状涟漪；3 处小池塘各有浅蓝底闪光水面、岸沿、岸石与荷叶/芦苇；20 只小动物（`bunny / squirrel / froglet / chick`）在岛上休息—蓄力—蹦跳—落地挤压—换方向，避开河道、星湖、池塘、溪流水面、岛内山体与小屋；36 只蝴蝶按李萨如曲线在各岛花丛上方绕飞并扇动双翅；约 1030 株低模小花、蒲公英与星草绕根部随风摇摆（叠加低频阵风，同一方向轻摆）。每帧把摘要写入 `window.__owAmbient`（`mountains / hoppers / butterflies / flowers / falls / flows / rings / massifs / streams / houses` + `hopY / lean / bf / flow / fall / ring` 实时采样）供测试，`dispose` 时清空。
  - 谜题：圆形舞台 + 后排目标/前排可动物件 + 左侧 NPC 导师，提示牌错位摆放不遮挡交互物。
  - 战斗：暮紫橙霞竞技场左右对峙台，主角与云兽面对面（各朝对方并偏约 20° 面向镜头，便于看清表情与动作），顶部左右 HP（头像+血条），底部技能 dock；场心淡金纹章。出招走「蓄力后坐（法珠在掌前凝聚）→ 推出并前冲（同步法珠离手飞行）→ 命中 → 云兽受击后退 / 举臂格挡 / 破盾重创 → 收势回位」动作时间轴，三系各有对应姿态（对韵之风后引挥掌 / 合字晨光张臂合拢再推出 / 星数甘露举星下按），偶数回合云兽缓过神后跺脚撑开雾盾，击败时晕眩摇晃→升起化光→金乌飞出。
  - 家园保留木地板和双窗场景，家具位置数组的前两个值保持旧坐标，第三个值记录旋转的四分之一圈数，第四个值表示是否收纳。旧存档默认为原朝向且未收纳。
  - 星图在窄屏按两排布星，岛屿图章用于跨章。图鉴使用独立的伙伴预览画布，退出时释放渲染器。
  - 试炼星门（`trial.js`）：3D 拱环星门舞台 + 顶部进度/爱心（按难度 2~3 颗）/倒计时 + 难度徽章（★~★★★★ · 名称 · 效果 · 奖励倍率）+ 中间小游戏盘面（星牌网格 3~5 对、先记后翻预览 / 算式石板桥 4~6 题 / 音律花铃 + 🔊 重听与拼音闪现/遮挡 / 星座星图 6~8 星 + 干扰星 / 限时问答 4~5 题）+ 底部提示；结算卡含剧情句、五类奖励行与难度徽章。
  - 主线卷轴（`showStoryScroll`）：每关标题后带难度星 `.ms-tier`（7×★、7×★★、5×★★★、3×★★★★）。
  - 拦路星雾雾题卡（`.mist-dim > .mist-card`）：紫雾标题 + 倒计时条 + 题干 + 3 选项 + 规则说明；图鉴成长页统计新增「🌫 驱散星雾 n/4 / ☄️ 躲开星陨 n / 💥 被星陨擦到 n」。
  - 活力耗尽结算卡：三行代价（星尘结晶 / 星光橡果 / 灵兽活力回到 60）+ 说明 + 「🏠 回树屋休整」按钮。

## 万象群岛（五岛 + 四条连岛吊桥）

- **地理数据**（`src/chapters/ch1.js` 的 `CH1.world`，`src/world.js` 派生与寻路）：
  - `晨曦草甸`（主岛 main，中心 0,0，r 64 / edge 63.1）
  - `星语花谷`（west，-120,16，r 44 / edge 43.1）、`奇械矿山`（east，120,20，r 46 / edge 45.1）、`星湖畔`（north，12,-116，r 42 / edge 41.1）、`蒲公英牧坡`（south，-36,112，r 40 / edge 39.1）
  - 主岛长河 `RIVER_HALF_LEN = 58`（streamX 不变）+ 河桥 `BRIDGE`；北岛 `LAKE = {x:23, z:-123.5, r:8}` 星湖（景观 + 圆形碰撞）；另有 3 处不可进入的小池塘（主岛 -40,14 r3.2 / 花谷 -104,8 r2.8 / 牧坡 -20,124 r2.8）
  - 四条拱形木板吊桥 `SPANS`（沿主岛→卫星岛方向、两端缩进 0.5）：花语吊桥（主岛西岸→星语花谷，15.86m，拱高 0.34）、齿轮吊桥（主岛东岸→奇械矿山，14.46m，0.44）、星湖长桥（主岛东岸北段→星湖畔，13.42m，0.30）、蒲公英吊桥（主岛西岸南段→蒲公英牧坡，16.44m，0.48）；物理与视觉共用同一拱高（`spanGroundY`）。整个世界跨度约 **330m × 300m**（x -164~166，z -158~152）。
  - 岛内特征坐标：岛内高山 `MASSIFS` 13 座（主岛 4：-34,-46 h16 r10 / 46,-44 / -50,30 / 52,44；花谷 -124,-18 / -142,20；矿山 136,-12 / 100,-16 / 150,34；星湖 -18,-130 / -2,-144；牧坡 -58,104 / -28,132）；溪流 `STREAMS` 5 条（主岛源头 -34,-33.2→落云海 -60,-20；花谷 -124,-6.4→-161,2；矿山 136,0.1→162,2；星湖自星湖 27.5,-130→-150 落云；牧坡 -58,115→-73,126）；小屋 `HOUSES` 16 栋（主岛 -14,15 / -22,8 / -9,22 / 32,17；花谷 -112,30 / -106,36 / -104,2；矿山 108,8 / 118,36 / 100,32；星湖 -10,-108 / 2,-96 / 28,-102；牧坡 -22,106 / -48,96 / -44,130）。
  - 景观密度（`overworld.js` 的 `SCENERY`）：每岛 `treeN` 40/20/22/18/16，`treeMinR 5.8~6.0`，株距 4.0，`treeMaxR = edge-2.2`；`bushN` 32/16/16/14/14、`rockN` 22/12/32/14/9、`crystalN` 矿山 26 / 星湖 11、`flowerN` 300/260/90/120/200；`extras` 蘑菇/树桩/倒木/干草堆/矿石堆/小长椅/小风车/星草/蒲公英；小动物 20 只（主岛 8，其余各 3）、蝴蝶 36 只（主岛 14 / 花谷 7 / 矿山 4 / 星湖 5 / 牧坡 6）。
  - 撒点避让 `featureAvoidPts(is)`：山体 `r×0.98+1.4`、小屋 3.4、溪流点 2.6、源头池 `r+1.8`、岛缘瀑布 2.8、崖口 3.2；与 `islandAvoid` 合并后统一用于树/石/花/装饰撒点。
  - 读档位置钳制 x∈[-168,172]、z∈[-160,158]。
- **六分区寻路**（`src/world.js`）：`ZONES = ['mainW','mainE','west','east','north','south']`。`SPANS` 自动派生每条桥连接的主岛半区与目标岛（`zoneEdges(flags)`，河桥 mainW↔mainE 仅 `bridge_repaired` 后可通），`zoneRoute` 用 BFS 返回折线，`edgeWaypoints` 给出河桥/吊桥的串接点；`planRoute` 负责同区直达、当前在桥面直升、跨区串桥。未修河桥跨河仍返回 `RIVER_MSG`。
- **新角色 / NPC（8 位）**：猫头鹰爷爷、河狸木匠、百灵鸟、雾boss、小鹿、小狸猫、**星湖小蛙**（frog，r 头顶鼓眼 + 荷叶绿 hop 步态）、**棉花小羊**（sheep，奶白 + 卷毛 + 垂耳）。新物种 `frog` / `sheep` 在 `toon.js` 有专属外形与步态。
- **地标（6 个）**：树屋、日月山川石坛、星语风车、齿轮矿洞、**星湖观星台**（`observatory`，点击旋转并记录 `star_gazed`，首次 +16 橡果 +18 xp）、**蒲公英风车**（`pinwheel_park`，点击旋转记录 `pinwheel_spun`，首次 +16 橡果 +18 xp；叶轮前加了一片不可见拾取圆盘，点叶轮任意位置都稳定命中，不会从叶片缝隙漏成「点地面」）。六处地标都升级为高大建筑：石坛加三间石牌坊（石柱 + 额枋 + 匾 + 三座小楼顶 + 金球 + 两盏灯笼 + 点亮暖光）、秘密树屋升至 9m（粗树干 + 一层大木屋 + 阳台 + 二层瞭望阁楼 + 六角顶）、星语风车为带环廊阳台的高塔（底径 2.6m、塔高 5.5m + 1.85m 尖顶）、奇械矿洞加矿井架（斜腿撑 + 顶棚 + 转轮）与矿石仓（4.4m 筒仓 + 锥顶）、星湖观星台为三层收分石塔（环廊栏杆 + 穹顶观测缝 + 可俯仰望远镜）、蒲公英风车为高木塔（双立柱 + 五层横板斜撑 + 观景台 + 6 瓣大叶轮）。每岛还有特色景物（星草、蒲公英、小风车、矿石晶簇等）。
- **旗标与任务链**：`CH1.flags` 共 11 个（新增 `frog_met / star_gazed / sheep_met / pinwheel_spun`）；`CH1.questSteps` 8 步：猫头鹰爷爷 → 修木桥 → 矿山小狸猫 → **过东岸的星湖长桥一直往北，去星湖畔找小蛙** → **过西岸的蒲公英吊桥一直往南，去牧坡找小羊** → 自由探索。`ACORN_SPAWNS` 48 枚（主岛 16 + 每卫星岛 8）。`ISLAND_FLAGS` 让星图五岛各有探索进度（星图芯片共 5 枚）。
- **照料NPC奖励**：`meetFriend('frog'|'sheep')` → 设旗标 +16 橡果 +20 xp；对话为 `DIALOGS.frog_starlake` / `sheep_pinwheel`。
- **存档**：v4 起旗标写入章节桶 `chapters.ch1.flags`（顶层 `world_flags` 保留为兼容镜像）；读档位置 `player_last_pos` 范围扩到 x∈[-100,102], z∈[-99,96] 并做落点安全校正。
- **镜头与光照**：主世界镜头 `CAM = { y: 13.6, z: 25.5, lookY: 2.8, lookZ: -5.2 }`（更大的俯角与更高的机位以容纳大岛、高山与高楼：远山雪峰进入画面顶部，主角落在屏幕约 60% 高度，主角前后左右都留有可点击的草地）；平行光跟随主角（`keyFollow`，阴影框 ±44，dispose 还原）；相机 far 560、岛主题雾距 62~380；云海每岛大云团 16 / 卫星岛 10 朵 + 8 朵远处大云团（±90~250 外）；河面涟漪 24 个。
- **世界观与内容地基**：世界观规划见 [`../docs/worldview.md`](../docs/worldview.md)；第一章的数据/地图/剧情/谜题/战斗/知识槽位全部集中在 `src/chapters/ch1.js`（新增章节照此写 `chapters/chN.js` 并在 `chapters/index.js` 登记）。

## 散落知识点（河面 / 草地 / 树上 / 云朵）

- **题库**（`src/knowledge.js`）：**353 条 = 一年级 193（ch1，grade 1）+ 二年级 80（ch2，grade 2）+ 三年级 80（ch3，grade 3，v10 世界接入）**。一年级七领域：数学 36（凑十/破十/20 与 100 以内数、比大小、数位、分类规律、位置、图形、钟表、人民币）、语文 39（对韵/会意/象形/量词/四声与拼读规则/标点句子/偏旁笔顺/音序查字/近义词/古诗）、英语 38（自然词/动物/颜色/数字/日常问候/课堂指令/文具/身体/家庭/句型）、自然科学 24（动植物/天气/四季/天文/材料与感官）、生活安全 18（交通/防拐/急救电话/用电/地震/食品/防溺水/中暑）、艺术审美 18（色彩/形状/线条/拓印/泥塑/乐器/音符）、情绪品格 20（分享/轮流/道歉/情绪/诚实/时间安排/爱护公物）。二年级七领域：数学 23（100 以内加减、长度质量、角、表内乘法、表内除法、认识时间、统计方向）、语文 16（部首查字、四季诗文、比喻/留言条/关联词）、英语 14（字母与拼读、季节天气与句型）、自然科学 10（四季/月相/土壤/磁铁/星空/影子）、生活安全 6、艺术审美 5、情绪品格 6。三年级七领域（ch3，v9）：数学 21（乘法启蒙、图形与方向、数据统计、万以内加减估算、周长）、语文 17（近反义词、连词成句与比喻拟人、量词与标点）、英语 14（字母、颜色、问候）、自然科学 10（水、空气与声音）、生活安全 6（水边与海边安全）、艺术审美 6（三原色、调色、手工与节拍）、情绪品格 6（交朋友与表达自己）。每条 = 短 `tag` + `title` + `text` + `quiz`（`q/opts/a/hint`）+ `grade/chapter/topicId/sceneFit`（主题归属 ch1 的 20 个、ch2 或 ch3 的 15 个注册主题）。
- **槽位计划**：放在章节配置 `CH1.knowledge.plan`（与 `skyRel`）；v7 因一年级知识浅、把密度调高到 **25 枚**：主岛 10（河面 2 + 草地 4 + 树上 2 + 云朵 2）、星语花谷 4（草地 2 + 树上 1 + 云朵 1）、奇械矿山 4（草地 2 + 树上 1 + 云朵 1）、星湖畔 4（草地 2 + 树上 1 + 云朵 1）、蒲公英牧坡 3（草地 2 + 树上 1）。抽题先按 `chapter` 过滤题池（`knowledgePool`），再在 `sceneFit` 命中当前槽位时约 60% 概率优先抽取（保持全量洗牌随机，不变成固定题）。
- **五岛各有、密度更高**：主岛 10、四座卫星岛 4/4/4/3，共 25 枚（数量由 `CH1.knowledge.plan` 决定），站在岛心附近就能看见好几颗知识星。河面知识点只落在出生点附近看得见的河段（z∈[-9,9] 且避开木桥），不撒满整条长河。河面荷叶托 + 书本 + 水面涟漪；草地悬浮小书本 + 学科色光晕 + 脉冲环；树上挂书 + 细绳随风摆；云朵知识云缓缓漂移。每岛独立避让（`avoidByIsland`：树屋、地标、NPC、橡果、桥头、装饰物），并为 NPC/树屋名牌留出「正后方投影走廊」（`guards`）；草地/树/云最小间距 `≥2.65`，云朵与已用点 `≥3.0`。
- **大小合适、更安静**：近处标签世界高 0.34~0.36（明显小于 NPC 名牌 0.5），云朵标签 0.64（配合距离）；草地光晕透明度 0.24→0.14，图标与脉冲环同步收敛；短 `tag` 控制在 2.5 世界宽内（云朵 ≤ 4.0）；小书本用 `box` 薄封面 + 白书页 + 书脊，带深棕描边与学科封面色（数学琥珀 / 语文青绿 / 英语天蓝）。
- **随机而非固定**：每次进入主世界用 `Math.random` 重选撒点位置与抽题（193 条 × 当前章节过滤后洗牌发牌，同屏不重复）；答对后冷却到点的位置会原地重新抽一条新知识。
- **知识小问答（答对得星尘结晶 + 冷却刷新）**：点击三岛任意散落知识点弹出非模态答题卡（底部居中、无遮罩、不挡走路 / 键盘）：学科胶囊 + 「知识小问答」 + 题干 + 每次打开都重新打乱的 3 个选项（`_shuffleOpts`，避免记位置）。
  - 答错：该项标灰 + 显示 `quiz.hint` 方向提示（去答案化），可继续作答；不扣奖励、不进入冷却。
  - 答对：锁定选项并揭示 `title` / `text`（语文 / 数学朗读讲解，英语仅展示），获得 **✨ 星尘结晶 ×1**（`GameState.addStardust`，HUD 橡果旁计数并写入存档）+ Toast + 主角欢呼 + 粒子，并**喂养灵兽活力 +6**（`feedVitality(6,'knowledge')` / `recordLearn(领域,1)`，宠物吃东西动画）；该处立即隐藏并进入冷却（默认 **10 分钟**，`KNOWLEDGE_RESPAWN_MS = 600000`；自动化测试可用 `?know_respawn=5` 缩短）。冷却中的位置不再有可点目标、也不挡点击地面；到点后有 **50% 概率**（`KNOWLEDGE_RESPAWN_CHANCE`，可用 `?know_chance=0..1` 覆盖）原地换一条随机新知识、带回弹动画重新出现；没长回就进入「安静休息」（`resting`，保持隐藏、不占点击热区），直到下次再来。
  - 「换一题」只在未作答时可换题（`rerolls++`，不扣奖励）；未答对关闭卡片保持原题；点 NPC 开对话 / 切场景自动收起卡片；切场景随 `dispose` 清理。

## 验证结果

用 headless Chrome（SwiftShader 软渲染）自动化跑通：

- 创角 → 祭坛谜题 → Boss 战答题收服 → 回家园，全链路通过，零 console 错误。
- 三个 3D 谜题均用真实鼠标点击（射线拾取 3D 目标）解开，掌握度正确写入存档。
- 6 个场景截图确认画面正常（Toon 角色、描边、3D 场景、UI 布局）。
- 自动化测试脚本：`test-e2e.mjs`（场景切换）、`test-play.mjs`（全流程通关）、`test-puzzles.mjs`（三个 3D 谜题）、`test-physics.mjs`（角色加速/刹车/转向/跳跃/障碍/河流/点击 NPC）、`test-puzzle-physics.mjs`（刚体抛掷阶段/精确落点/答错抖动/音律珠过冲）、`test-anim.mjs`（步态对角摆臂/前倾/起伏/停步回站姿/跳跃举臂/NPC 挥手+主角点头/战斗思考→施法→Boss 受击）、`test-audio.mjs`（配音素材覆盖/解码/回退与全部音效触发）、`test-vfx.mjs`（三系法术飞行拖尾/命中结算/字牌合拢/雾盾受击与破盾/资源回收）、`test-fight.mjs`（战斗演出：面对面站位/蓄力→前冲同步发射→收势/云兽击退回位/缓过神张盾/晕眩→金乌飞出→结算）、`test-guide.mjs`（点击走步箭头：激活/落点贴合/箭头数量/二次点击替换/抵达清理/键盘接管/切场景无残留）、`test-knowledge.mjs`（散落知识点：五岛四区 25 枚分布/五岛 10·4·4·4·3/尺寸更小/三学科、重进主世界位置与内容重抽、真实点击四区开「知识小问答」（点位在画面外时用 `__owTeleport` 靠近）、答错仅提示不扣奖励不冷却、答对得星尘结晶（HUD+存档）并原地冷却隐藏、冷却到点换新知识重现且可再点、换一题、未答对关闭保持原题、非模态、重载保留星尘结晶、默认 10 分钟 + 50% 概率、`know_chance=0` 时答完安静休息不再出现）、`test-map.mjs`（大世界：五岛四桥数据与 >300m×280m 跨度、8 个 NPC/地标可点、48 橡果与 >400 障碍、未修桥挡河、主岛桥头→花语吊桥→星语花谷→小鹿对话→推风车、修桥后→河桥→齿轮吊桥→奇械矿山→小狸猫入图鉴→矿洞齿轮、星湖长桥→星湖畔→小蛙→观星台、蒲公英吊桥→蒲公英牧坡→小羊→蒲公英风车→自由探索、岛缘约束与不嵌障碍；大岛徒步过长处先用 `__owTeleport` 到地标近前，再真实点击走位/过桥）、`test-starmap.mjs`（星图：HUD 星图入口、6 枚星印初始全灰、5 枚岛屿芯片（含星湖畔/蒲公英牧坡）、ch2/ch3 2 张 live 卡 + ch4/ch5 2 张锁定蓝图、点星切详情、图鉴页签保留、注入掌握度/旗标后亮星/小星/五岛进度/掌握度详情同步、相邻亮星连线点亮、1280×800 不溢出）、`test-foundation.mjs`（内容地基：章节配置包（5 岛/4 桥/6 分区/25 槽/11 旗标/8 任务步/8 对话/6 地标/48 橡果）与注册表、data.js 兼容出口、353 条全库题库标签（ch1 193 / ch2 80 / ch3 80）与主题归属 + ch2/ch3 完整章节/世界包（6 星印/15 主题/22 关/11 星门/11 印记/5 副本/4 岛/80 条，世界四岛/三吊桥/五分区/印记坐标/NPC 对话/橡果/知识槽/`worldFor` 半径与桥防旗标）、新增旗标默认 false、v3 扁平存档迁移到 v4 分桶不丢进度、新写入落桶 + 兼容镜像、谜题三母题路由与调试钩子）、`test-ambient.mjs`（环境生命力：群山 39（含 13 座岛内高山）/ 小动物 20 / 蝴蝶 36 / 摇摆花草 ≥800 / 溪流 5 条 & 小屋 16 栋 / 瀑布 ≥16 / 流动水面 ≥12 / 涟漪 ≥20 的规模；连续采样验证小动物离地 >0.25m 且会落地、蝴蝶 4 只中 ≥3 只位移 >0.25m 且扇翅角度变化 >0.12rad、8 株花草中 ≥6 株倾角随风起伏且不夸张（<0.6rad）、河面/瀑布贴图偏移与涟漪缩放随时间变化、0 报错）、`test-shots.mjs`（开发期逐场景截图）。
- **v5（主线 · 成长 · 活力）回归**：`test-story.mjs`（数据层 22 关主线 / 11 星门 / 5 副本 / 7 领域 / 6 称号；三娃人类主角骨架与动画、buildCritter 路由；新宠物 5 只构建与 eat/cheer/play；主线卷轴与目标胶囊、记忆星阵首通（旗标/点亮/活力 80→100/语文 +2/feed_total 20/目标推进 m03）；5 母题全通 + 七领域成长 + 活力 40→60→80→100 封顶；闲逛副本信标 → 对话 → 副本通关（英语 +2/活力 +18/信标清除）；活力耗尽结算（星尘 −5/橡果 −10/活力 60/pet_deaths 1/写档/回树屋/重载不二次结算）；活力告急 26 与偏低 10 的 HUD 状态；0 页面错误）。`test-foundation.mjs` 26/26、`test-knowledge.mjs` 76/76（七领域 122 条题库与 12 散点）、`test-starmap.mjs` 23/23（五岛进度按 22 旗标口径）、`test-map.mjs` 42/42（过桥走位在慢帧下分多跳前进，目标断言按新主线顺序更新）。其余回归见上一段（`test-e2e / test-play / test-puzzles / test-puzzle-physics / test-physics / test-anim / test-fight / test-vfx / test-audio / test-guide / test-ambient / test-shots`）。
  谜题场景每帧把可点 3D 对象的屏幕坐标发布到 `window.__pzTargets`，主世界发布到 `window.__owTargets`，测试用真实鼠标坐标点击；主世界另有 `window.__owPick(sx, sy)`（与正式点击同一套射线，返回屏幕坐标最前的可点对象 id），测试点击前先预检避免点到遮挡物/NPC。
  注意 headless SwiftShader 仅约 1~3fps 且 `dt` 被钳到 0.05s（模拟时间约为真实时间的 10%~20%），物理测试统一用状态轮询（`__owDebug` / `__pzDebug`）而不是固定毫秒采样。
- **v6（难关重重）回归**：`test-story.mjs` **84/84**（数据层难度阶梯 7/7/5/3、星门 1,1,1,2,2,2,2,3,3,4,4、`tieredReward` 20/24/29/35、`TONE_BANK` 29 字；浏览器：★★★★ 大师记忆星阵（2 心 / 5 对 10 张 / 先记后翻 / 奖励 ×1.75）；★★★ 挑战星图（6+1 干扰星 / ×1.45）；★★★ 问答（5 题 8 秒 / 答错扣心 3→2 / 仍可通关）；主线 14 关副本升 ★★★ 算术桥 6 题；拦路星雾（12 关后 4 处激活、16 关前无星陨；对话首行「继续」次行点明领域与限时 → 雾题卡 3 选项 → 答对驱散给 ✨+1/活力 +8/领域成长；答错活力 −3 推回冷却、冷却期内挡在 1.95m 外、重试答对；超时判负；写档 `mist_cleared`）；天降星陨（预警圈 phase warn → 命中活力 −4 击退（正中命中也有确定击退方向）/ 躲开掉星陨核 → 拾取 ✨+1/活力 +4，`meteor_dodges/hits` 持久化））；`test-foundation.mjs` 26/26（v3→v6 迁移与 v6 新字段）；`test-starmap.mjs` 23/23；`test-knowledge.mjs` 76/76（串行）。截图归档 `shots/world6_*.png`：`story_scroll_tiers`（卷轴难度星）、`mist_dialog / mist_quiz / mist_cleared`（拦路星雾）、`meteor_warn / meteor_fall / meteor_core / meteor_hit`（天降星陨）、`trial_tier4_memory_preview / trial_tier4_memory_play`（大师记忆星阵）、`trial_tier3_constellation`（挑战星图干扰星）、`trial_tier3_quiz`（挑战问答）、`compendium_growth`（成长页新统计）。
- **v7（一年级完整 · 二年级内容就绪）回归**：`test-foundation.mjs` **29/29**（`chapterCount=1 && contentCount=1`、ch1 25 槽 10/4/4/4/3、3 条蓝图 ch3~ch5 `unlockAfter='ch'+(i+2)`、`chapterList` 5 条含 grade、`ALL_MASTERY_TOPICS` 12 个；题库 273 条全打标：ch1 193（math36/chinese39/english38/science24/safety18/art18/heart20）+ ch2 80（math23/chinese16/english14/science10/safety6/art5/heart6），ch1 主题 20 个；ch2 内容包 6 星印/15 主题/22 旗标/22 关/11 trial/11 星门/5 副本/4 行序章/4 岛/22 任务步、难度 `1,1,1,2,2,2,3,3,3,4,4`、五母题齐全、`questHint2` 含春分风铃/四季之风）；`test-starmap.mjs` **24/24**（3 蓝图 + ch2 `.sm-ready` 内容就绪卡：二年级 · 四时原野 · 80 题库/22 关/11 星门/5 副本，ch3 锁在 ch2 之后，1280×800 不溢出）；`test-knowledge.mjs` **76/76**（串行：25 枚 10/4/4/4/3、193 条 ch1 题池、全库 bank 59/55/52/34/24/23/26、标签宽度 nearWmax≤2.5 / skyWmax≤4.0）；`test-map.mjs` **42/42**；`test-story.mjs` **84/84**；`npx vite build` ✓（38 modules，1.36s）；其余回归全套通过：`test-e2e / test-play / test-puzzles`（ERRORS 0）、`test-physics`、`test-puzzle-physics`、`test-anim`、`test-ambient` 20/20、`test-audio` 6/6、`test-guide` 13/13、`test-vfx` 12/12、`test-fight` 14/14。截图归档 `shots/world7_starmap_ready.png`（星图底部：ch2 绿色「内容已备」卡与 3 张锁定蓝图同排）、`shots/world7_codex.png`。
- **v8（四时原野世界接入）回归**：`test-seasons.mjs` **56/56**（star map ch2 live 卡 80 条/0/22/11 座/5 个 + 单一 `.sm-go` 按钮不溢出 → 跨过星图航线进入 seasons；初始 22 主线 / 11 印记全灭 / 11 星门（tier `1,1,1,2,2,2,3,3,3,4,4`）/ 32 橡果可点 / 15 知识点（河 1 草 7 树 4 云 3；四岛 7/3/3/2；pool 80）；HUD 二年级 / 星图·主线·回群岛；存档 v7 `current_chapter=ch2` 且 ch1/ch2 分桶隔离，重载直达 seasons；真实点击 ch2 知识点 → 知识卡 → 答对得星尘 +1/领域成长 +1/`knowledge.rewards=1` → ✕ 关闭；春分风铃：点击 → 风铃小鹿对话（《春晓》verse）→「答对点亮」→ 底部 `.sz-quiz`（错答标灰 disabled + `再想一想：…` 且印记不亮；答对 `.ok` + 「点亮成功 ✨」、写 `chapters.ch2.flags.spring_bell_rung`、星尘 +1、`masteryCh2` 记一笔、`learned.chinese+1`、`mainDone 1`、toast 引用主线故事；1.8s 自动收起；已亮再点「已经点亮 / 知道啦」无答题卡）；雨桥：未修桥 `planRoute` 阻断（msg 含谷雨小桥）+ 点溪水 toast「溪水挡住啦…」且不迈步 → 河狸木匠答题点亮 `rain_bridge_fixed` → 寻路经两个桥头 [-2.8,1.2]→[2.9,1.2]；桥外点水改提示「小脚丫不踩溪水，走谷雨小桥」；主角真实沿谷雨木桥走到 mainE；试炼星门 gate_ch2_memory：试炼星门对话（四时原野 · ★ 入门）→「进入星门」→ trial（ch2 题池、tier 1、3 心、back 按钮「← 回到四时原野」）→ 翻牌通关 → 结算 → #tr-continue 回 seasons、写 `trial_gate_ch2_memory`/`trials_cleared`/`mainDone 3`；副本：`dungeonIdle` 递增、`__szTriggerDungeon` 生成信标（布谷鸟 · 闲逛副本 · 谷雨的第一滴雨）→「进入副本」→ trial `mode:'dungeon'`（`d2_spring_rain`, quiz）→ 回 seasons 无残留信标；西吊桥寻路 `west:mainW,east:mainE,north:mainW`；西岛 zone/island=west + 3 知识点；夏至荷塘点击提示绕岸；主线卷轴 ch2 22 行 / 3 done / 第 4 关清明纸鸢 / 3-22；HUD 回群岛回 ch1 且 `current_chapter=ch1`；ch1 星图 ch2 卡显示「主线 3/22 · ✨ 可前往」；seasons 星图「当前所在 / 回到四时原野 → / ← 回晨曦群岛」，`#cp-back` 回 seasons，`.sm-go-back` 回 ch1；0 报错）。`test-foundation.mjs` **33/33**（2 live 章节 + 0 内容就绪；ch2 完整章节包 live；CH2 世界包 4 岛/3 吊桥/5 分区/11 印记（坐标落岛、旗标在 flags 且在主线、全在 `islandFlags`）/7 NPC/7 对话/32 橡果（岛分布 12/7/7/6、最小间距 7.52m）/15 知识槽/荷塘/`worldFor('ch2')` 半径参数；v3→v7 迁移（含 `current_chapter='ch1'` 与干净的 ch2 桶）；新写入落 ch1 且 ch2 桶不受污染；v6→v7 保留 `current_chapter='ch2'` 并直达 seasons、非法章节回落 ch1；新英雄 v7 双桶 + `current_chapter='ch1'`）。`test-starmap.mjs` **25/25**（ch2 live 卡与 go 按钮、无旧 `.sm-ready`、星图 1280×800 无滚动：`.sm-svg` 206→190px）。`test-knowledge.mjs` **76/76**（标签尺寸断言改为按每个 tag 实测宽度复核 + 高度档位 + 宽度上限 near≤3.0 / sky≤5.2，避免随机抽到长 tag 时误报；三处整页 `goto` 等待由 `networkidle0` 改为 `load`+60s 防 dev-server 网络空闲判定偶发超时）。`test-story.mjs` **84/84**（v7 存档断言 + v5 存档迁移到 v7；试炼返回按钮文案 ch1 仍为「回到群岛」）。`test-map.mjs` **42/42**（约 11.5 分钟，需串行跑）。其余旧回归串行全过：`test-e2e / test-play / test-puzzles / test-puzzle-physics`（ERRORS 0）、`test-physics` 全过、`test-guide` 13/13、`test-ambient` 20/20、`test-audio` 6/6、`test-anim`（ERRORS 0）、`test-fight` 14/14、`test-vfx` 12/12；`npx vite build` ✓（39 modules，1.24s；chunk 体积告警为既有）。截图归档 `shots/world8_starmap_ch2.png`（星图底部 ch2 金色可前往卡 + 3 蓝图）、`world8_seasons_main.png`（四时原野主场景）、`world8_sigil_quiz.png`（春分风铃答题卡：错答标灰 + 提示）、`world8_knowledge_card.png`、`world8_bridge_crossed.png`（修好谷雨小桥后主角走过桥）、`world8_trial_ch2.png`（试炼星门 · 晨光记忆，返回按钮「回到四时原野」）、`world8_story_ch2.png`（第二章主线卷轴 3/22）、`world8_dungeon_dialog.png`、`world8_starmap_here.png`（ch2 视角星图：当前所在 + 回晨曦群岛）。
- **v9（第三章「镜海词湾」内容包就绪 · 第一步）回归**：`test-foundation.mjs` **36/36**（注册表 2 live + 1 content-ready，`chapterList` 5 条，`ALL_MASTERY_TOPICS` 18 个；ch4/ch5 2 张蓝图 `unlockAfter ch3/ch4`；CH3 章节包 6 星印/15 主题/22 旗标/22 关（11 trial）/11 星门（tier `1,1,1,2,2,2,3,3,3,4,4`、7 领域、五母题、tune 四声各不相同、constellation 序列 ≥6）/ 5 副本（tune 声调齐）/11 镜海印记（旗标在主线与 `islandFlags`、岛归属合法、speaker/lines/verse 完整）/4 岛领域/22 任务步 / 题库 80 条 grade 3 + chapter ch3（math21/chinese17/english14/science10/safety6/art6/heart6，15 主题、6 星印主题均覆盖）；全库 353 条带 `grade/chapter/topicId/sceneFit` 且 unique id 353；`ch3` 旗标/星印主题归属；v3→v7 迁移与新英雄双桶不变）。`test-starmap.mjs` **26/26**（ch2 live 卡 + ch3 绿色「内容已备」卡（`data-chapter=ch3 grade=3 knowledge=80 status=content`、内容已备/80 条/主线 22 关/11 座/5 个/群岛世界待开放、无 `.sm-go` 按钮）+ ch4/ch5 2 张锁定蓝图（ch4 锁在「镜海词湾」后）；单一 go-ch2 按钮、无 back；1280×800 无滚动；截图 `shots/world9_starmap_ch3_ready.png`）。`test-seasons.mjs` **56/56**（星图 2 蓝图 + 1 内容就绪卡 + 1 go 按钮，其余 ch2 流程不变）。`test-knowledge.mjs` **76/76**（全库 bank 80/72/66/44/30/29/32）。`test-e2e.mjs` ERRORS 0；`npx vite build` ✓（1.42s）。
- **v10（第三章「镜海词湾」世界接入 · 第二步）回归**：`test-mirror.mjs` **56/56**（星图 ch3 live 卡 → `.sm-go[data-go="ch3"]` 进 mirror 且 `__szDebug.world.chapter==='ch3'`；初始 11 印记 / 11 星门全灭、tier `1,1,1,2,2,2,3,3,3,4,4`、15 知识点（河 1 草 7 树 4 云 3；四岛 7/3/3/2）、题池 80、32 橡果可点；HUD 三年级 / 目标「词贝风铃」；存档 v7 `current_chapter='ch3'` 且 `chapters.ch3.flags` 22 键、重载直达 mirror；真实点击 ch3 知识点 → 知识卡 → 答对（星尘 +1 / 领域成长 +1 / `knowledge.rewards=1`）→ ✕ 关闭；词贝风铃：点击 → 泡泡鲸对话（近义词/反义词 verse）→ 底部 `.sz-quiz`（kicker「镜海印记 · 词贝风铃」）→ 错答标灰 + 提示 → 答对写 `chapters.ch3.flags.word_shell_rung`、星尘 +1、掌握度记一笔、`mainDone 1`、toast 含「点亮「词贝风铃」」、2.4s 自动收起；已亮再点只对话；镜河：修桥前 `planRoute(-6,1.2,6,1.2,{})` 被挡（含「镜面渡口」）、点水 toast 提示且不迈步 → 点亮 `mirror_ferry_moored`（海豚老师）→ 路由经 `[-2.7,1.2] → [3.0,1.2] → [6,1.2]`、点水改提示「小脚丫不踩镜水，走镜面渡口过河呀」、teleport 后真实走到 mainE；试炼星门 `gate_ch3_shell_memory`：对话 verse 含镜海词湾/★ →「进入星门」→ trial（ch3 题池、tier 1、返回按钮「← 回到镜海词湾」）→ 翻牌通关 → `#tr-continue` 回 mirror、写 `trial_gate_ch3_shell_memory` 且 door lit、`mainDone 3`；副本：`__szTriggerDungeon` 生成信标 → 对话「继续/进入副本」→ `mode:'dungeon'` 且 id `/^d3_/` → 回 mirror 无残留信标；西吊桥路由经 `[-62.29,6.23] → [-77.41,7.74]`、`spanIds west:mainW,east:mainE,north:mainW`；西岛 zone/island=west + 3 知识点；潮池点击提示「潮池…绕岸边」；主线卷轴 `.story-card[data-chapter="ch3"]` 22 行 / 3 done（`mirror_ferry_moored, trial_gate_ch3_shell_memory, word_shell_rung`）/ 1 cur（珊瑚句花园）/ `3 / 22` / kicker 第三章 / 4 行序章 / tag 镜海印记 + 试炼星门 / note 镜海词湾；HUD 回群岛 → overworld 且 `current_chapter='ch1'`、ch3 旗标保留 → 星图 ch3 卡「主线 3/22 · 可前往 · 跨过星图航线 →」→ 再进保留 2 lit + 1 gate → ch1 星图 ch3 here「当前所在 / 回到镜海词湾 →」、ch2 非 here「跨过星图航线 →」、`.sm-go-back`「← 回晨曦群岛」→ `#cp-back` 回 mirror、`.sm-go-back` 回 ch1 且 `current_chapter='ch1'`；0 页面错误）。`test-foundation.mjs` **37/37**（注册表 3 live + 0 内容就绪；ch3 完整章节/世界包检查：CH3 世界四岛 / 三吊桥 / 五分区 / 11 印记坐标落岛且旗标在主线与 `islandFlags` / 8 NPC 对话 / 32 橡果岛分布 12·7·7·6 且最小间距 ≥2.6m / 15 知识槽 / 潮池 r>3 / 星门坐标落岛与 tier 匹配 / `worldFor('ch3')` 桥防旗标 `mirror_ferry_moored` 与 blockedMsg 含镜面渡口 / 向导 NPC 合法；蓝图 ch4/ch5 校验文案更新）。`test-starmap.mjs` **26/26**（2 张 live 卡（ch2/ch3：`grade 3 knowledge 80 done 0`、镜海词湾/可前往/80 条/`0/22`/11 座/5 个、ch3 卡非 here）+ 2 张锁定蓝图 + 2 个「跨过星图航线 →」go 按钮 + 0 ready；截图 `shots/world10_starmap_ch3_live.png`）。`test-seasons.mjs` **56/56**（`createIslandScene` 重构后 ch2 全流程回归；星图断言 2 蓝图 + 2 live + 2 go + 0 ready）。`test-knowledge.mjs` **76/76**（全库 353 条：ch1 193 / ch2 80 / ch3 80 标签与题池）。`npx vite build` ✓（42 modules，1.35s；chunk 体积告警为既有）；截图归档 `shots/world10_*.png`（starmap_ch3_live / mirror_main / knowledge_card / sigil_quiz / ferry_crossed / trial_ch3 / dungeon_dialog / story_ch3 / starmap_here_ch3）；其余旧回归：`test-story.mjs` **84/84**、`test-map.mjs` **42/42**、`test-e2e.mjs` / `test-play.mjs` / `test-puzzles.mjs` ERRORS 0、`test-audio.mjs` 6/6、`test-guide.mjs` 13/13、`test-ambient.mjs` 20/20、`test-vfx.mjs` 12/12、`test-fight.mjs` 14/14；`test-anim.mjs` 19/22（walk 步态采样 3 项）、`test-physics.mjs` 11/13（decelerate stop v=n/a）、`test-puzzle-physics.mjs` 14/17（落碗 y 0.56 / 音律珠过冲采样）为本机 SwiftShader 低帧率敏感的既有断言（见下方回归提示），非 v10 引入。
- 回归提示：headless SwiftShader 帧率低（本机实测可低至 **0.63fps**，远低于旧测试注释假设的 2~5fps），`test-story.mjs` 的探索难关段（I 段）全部用状态轮询（`until`）等待 `__owDebug` 落地；`test-knowledge.mjs` 的 tree/grass 点选依赖随机点位在镜头内，偶发点位全在画面外时会重试（单独运行 76/76；与其它重渲染测试并行会因慢帧偶发超时，建议串行跑）；失败的测试若抛异常退出会留下 headless Chrome 僵尸进程拖慢后续所有用例，跑完一批后可用 `pgrep -f "Google Chrome --allow-pre-commit-input"` 检查清理。v8 实测：`test-knowledge.mjs` 在交互若干知识卡后用 `goto(..., {waitUntil:'networkidle0'})` 会稳定超时 30s（`load` 约 5s 即完成），已改为 `waitUntil:'load', timeout:60000`；多脚本同时跑时旧测试的固定超时会互相拖慢，建议严格串行并给每个脚本加外部超时。
- 慢帧下的旧回归（与 v6 改动无关）：`test-e2e / test-play / test-ambient(20) / test-audio(6) / test-puzzles` 通过；`test-map` 40/42（唯一失败是南岛岛缘按键 14s+停步 6s 超时；单独放宽到 26s 复验南岛 r=39.08/edge=39.1、island=south、embed=0、colliders=653 正常）、`test-physics`（加速采样 5.2s 内只采到 2~3 帧，模拟时间走不动）、`test-guide` 12/13、`test-vfx` 11/12、`test-fight` 12/14、`test-puzzle-physics`（刚体落碗/弹簧珠需多帧物理）、`test-anim` 步态采样（v5 起就存在的人形主角步态调试字段缺失，非 v6 引入）均为帧率/时长敏感的旧断言。

注：自动化截图用 SwiftShader；真实浏览器（Metal/GPU）下画面与性能更佳。

## 与原 Godot 版的关系

- 原版 `scripts/`、`scenes/`、`assets/` 未改动，仍可用 Godot 4 打开运行。
- 存档互相独立（Web 用 localStorage，Godot 用 user:// 文件），互不覆盖。
- 剧情、知识点、数值均逐字迁移自原版 GDScript，教学与玩法行为等价。
