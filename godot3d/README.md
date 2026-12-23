# 灵兽奇境 · Godot 4.8 3D 版

## 开始游戏

- Mac 双击「启动灵兽奇境3D.command」运行原生工程。也可用 Godot 导入本目录的 project.godot。
- iPad 横屏试玩时，在 Mac 双击「在 iPad 上试玩.command」，在同一私人 Wi-Fi 下用 Safari 打开终端显示的地址。服务已在运行时只需打开地址。保持 Mac 唤醒，Control+C 停止终端中的服务。脚本使用 en0 的私有 IPv4 和端口 5210，同网段其他设备也能访问导出文件。网络切换后需重启服务。防火墙或访客 Wi-Fi 的设备隔离可能影响连接。
- 左手摇杆移动，拖动画面转向，点金色任务条自动前往目标。移动摇杆可中断寻路。Mac 可使用 WASD、鼠标拖动、空格跳跃、E 寻路。
- 第一章点左上时钟，选择清晨、白天、黄昏或夜晚。05:56 和 17:56 两个选项会在约两秒后触发出门或收工。探索时每秒推进两分钟，完整一天约十二分钟。打开菜单、挑战或切到其他章节时暂停。时钟仅在本次游戏中保留，重新加载从早上九点开始。
- 点「村庄」自动绕开建筑前往本岛最近的木屋，在门口点「进入树屋」即可布置家具。各木屋共用已有树屋和存档，风车与灯塔是景观。点金色任务条或拨动摇杆可中止进村。
- 点角色名切换伙伴，点橡果进入副本，点星图切章。树屋中选中家具再点地板，成功放置时才支付橡果，已购家具可反复移动。
- 点「换装」可预览三顶帽子，确认购买时才扣橡果。已拥有的帽子可免费换戴，点「清爽原貌」可恢复默认造型。
- 点「学习册」按本章知识点自由练习。答错或超时的题库题目自动进入错题本，下一次独立答对后移除。每题只统计首次作答，练习不改变主线进度或发放橡果。星级按正确率、练习次数与距上次练习的时间计算。记忆翻牌、连星等操作不计入答题正确率。
- 原生进度保存在 user://dawn-v1.json。网页进度由当前浏览器和站点保存，换地址、清理网站数据或使用隐私模式可能读不到原进度。旧版、原生版和网页版各自独立。

## 主角成长与冒险

- 点「成长」查看主角和能力。初始 1 点，每升一级再得 1 点，最高 24 级。每项上限 6 点，用减号免费收回。三种造型共用成长进度，旧存档按已有经验计算等级和点数。
- 疾风步提高跑速与跳跃高度，守护心抵挡失误但保留错题记录，洞察力增加踏板提示、记忆预览时间并辅助预测水量，寻宝术扩大拾取范围并增加拾取经验。
- 金色任务条带你到现场。按提示靠近调查、交谈、唤醒机关、跳跃落地、持续蓄力、依序点亮星纹、合拍敲击或搜集星火。拾取橡果、到村口、跳跃三次、上桥或徒步 40 米可发现副本。提示消失后仍可点橡果进入副本。
- 在「主线」选中已完成的关卡，点「重玩」直接练习。重玩保留原有进度，不消耗资源，不重复发奖励。
- 推理关先按本轮规则组合踏板，再走向答案出口。主线末两道情境题用十位和个位输入结果。翻牌时主角跳向卡牌，声调关后段撤去拼音，矿车后段先推算轨道再显示星晶。

## 内容范围

三章各 22 个主线节点、5 个副本，共 353 道固定题，另有动态情境推理和水闸模拟。主角由 tools/heroes.js 创建，5 只灵兽和 16 种岛民由 tools/creatures.js 创建，家具来自原项目。地图、花草和光影在 Godot 内生成。三位主角共 12 套模型使用同一关节结构。头部下的 Smile 节点负责微笑，胸部下的 Mantle 节点控制披肩随跑跳摆动。scripts/motion.gd 根据位移计算步频和支撑脚位置，用两段逆向运动学控制膝盖与脚踝。轻推摇杆慢走，推到底跑步。急转时先减速再换脚。起跳后会保留水平惯性，空中可以小幅修正。靠近橡果即可自动拾取，入包动作不会打断移动。战斗和部分地标采用点选或题库挑战。开场、灵兽介绍、部分关卡和战斗题接入了原版录音。没有全程朗读。活力、天气、物理拖拽和其他引擎存档导入不在此版内。已有 Godot 3D 存档会自动补充新字段。Web 使用单线程兼容渲染器，无需 Xcode，未打包 iOS 应用。

## 地形与浅水

三章采用米制高度网格，人物、同伴、相机、植被、房屋和任务标记共用地表高度。scripts/terrain.gd 生成坡面、河床、远山，按三角形插值查询地面。world.river 的每行依次为 Z 和 X。第一章修桥后可涉水，其他章节保留涉水，角色经过浅水时会产生涟漪。桥头、房屋和任务点附近有平缓区域。镜头接近地形和村屋时缩短跟随距离，树冠和灌木另按视线处理。水流与风为着色器效果。

## 场景挑战与伙伴

三章共 19 个主线关卡采用拖放、连线或风铃，另有第一章第 2 关的森林引水和第 13 关的矿车挑战。完成现场动作后直接挑战或进入对话。点左上「伙伴提示」可以听示范或看线索，提示不消耗爱心，也不会替玩家提交答案。

- 晨曦群岛的石坛点亮后林地开花，唤醒云兽后雾散、西桥通行，右侧出现「金乌飞行」。金乌可前往已开放的岛屿。完成花谷问答、矿车、观星台后依次开放东桥、北桥、南桥。scripts/dawn.gd 复用主线标记恢复场景。
- 第二关「森林引水」沿用原第二关的存档标记。通过 8 轮调节水闸完成分配、补足、预留雨水、补偿蒸发、沿渠引水、倒推等差水位、找两种有效解及留水给动物。各轮使用独立的模拟条件。点「找线索」后该轮不计独立完成，不修改掌握度。主线全部完成后花圃开花。第一章「橡果 · 副本」内可直接试玩，试玩不改存档。
- 三章 36 个主线问答关按既有关卡等级出 4 至 7 题，先选本章题库中不同学科的题，末两题由 scripts/field_cases.gd 生成同一情境下的连续推理。改正后追加同知识点或同学科新题。主线问答不倒计时，限时副本超时会扣心并留在当前题。只有固定题库题目进入错题本，生成题仅统计知识点掌握度。
- 主线结算可选「前往下一站」直接寻路，也可返回自由探索。远距离自动寻路速度上限从每秒 4.9 米调到 6.35 米，接近目标后降速，手动摇杆速度保持不变。
- 在齿轮矿洞点左、中、右轨出发。键盘左右逐道变轨，下键回中，空格暂停。车头经过星晶时检查车身所在轨道，漏接扣一颗心，收集六颗星晶即可点亮矿灯。第一章「橡果 · 副本」底部可反复试玩，试玩不发奖励也不解锁桥。
- 古画石坛和修桥支持直接拖放，也可以先点选古画石或木板，再点金色目标。完成一轮就会点亮石碗或铺上一段桥板。第一章第二关位于出生点同岸，第三关完成后探索地图上的断桥会接通，自动寻路会带角色走过桥。
- 声调关轻敲风铃，比较不同音高的变化。音高由程序合成，不是朗读录音。
- 星图可以按顺序点星，也可以按住后连续划过星星。已点亮的星星不重复计分。
- 关卡沿用原有进度、错题与奖励系统。完成后平台旁会留下两枚星形标记。中途离开不会保留本次未完成的连线、搭桥等步骤。
- 伙伴页可查看所有灵兽的动态造型和故事，只有已结识的灵兽可以同行。岛民靠近时会转向角色并打招呼。
- 第一章主岛点「村庄」后可在屋前点「交谈」或按 F，花匠小鹿和果农小羊分别在两栋木屋前工作。点「进入树屋」仍可布置家具。
- 河狸修桥前送木料，修好后巡视桥头。结识小狸猫后，它会从原任务点转到矿洞检修矿车。交谈时只有进度匹配才会出现「一起帮忙」。点亮矿洞后可向它申请试玩。
- scripts/resident.gd 按移动距离驱动四位居民的脚步。角色离开工作区 24 米后暂停工作动作，回到附近继续。每天 06:00 和 18:00 由 scripts/day_cycle.gd 触发四位居民的上下班，路上继续移动。尚未结识的小狸猫仍在初遇点。夜里可照常点金色任务条推进主线。工作动作不写入存档，剧情变化读取原有通关标记。

`godot --headless --path . --script tests/field.gd` 检查 19 个关卡的操作、提示、退出、奖励与标记恢复。只更新灵兽和岛民时依次运行 `CREATURE_ONLY=1 node tools/convert.mjs` 和 `CREATURE_ONLY=1 godot --headless --path . --script tools/models.gd`。生成器与导入器共用身体、眼睛、左右附肢和尾饰五组基础支点，河狸、小狸猫、小鹿、小羊另有独立的左右脚。

## 光照与材质

近景使用同一盏方向光和两级阴影，覆盖相机前方约 32 米。角色、建筑、桥梁与树木投影，草地和溪水接收阴影。角色有额外的天空补光。木纹按构件长轴在局部坐标生成，随风车叶片转动。细纹在远景淡出，建筑单独混入远雾。窗户保留暖色，未增加逐窗动态灯光。

## 测试和重新导出

在本目录执行。需要 Godot 4.8 和匹配的单线程 Web 发布模板。更新网页构建后需重启局域网服务，服务启动时将构建文件压入内存。

```sh
godot --headless --import --path .
godot --headless --path . --script tests/run.gd --quit-after 5
godot --headless --path . --script tests/journey.gd --quit-after 600
godot --headless --path . --script tests/learning.gd --quit-after 160
godot --headless --path . --script tests/motion.gd --quit-after 90
godot --headless --path . --script tests/transitions.gd --quit-after 90
godot --headless --path . --script tests/growth.gd --quit-after 600
godot --headless --path . --script tests/density.gd --quit-after 600
godot --headless --path . --script tests/day_cycle.gd --quit-after 600
godot --headless --path . --script tests/residents.gd --quit-after 600
godot --headless --path . --script tests/dawn.gd --quit-after 600
godot --headless --path . --script tests/terrain.gd --quit-after 100
godot --headless --path . --script tests/save_v2_dag.gd --quit-after 30
godot --headless --path . --script tests/ui_fsm_hud.gd --quit-after 30
godot --headless --path . --script tests/perf_budget.gd --quit-after 60
godot --headless --path . --script tests/p1_vertical_slice.gd --quit-after 30
godot --headless --path . --script tests/playable_slices.gd --quit-after 30
godot --headless --path . --script tests/p2_expansion.gd --quit-after 30
godot --headless --path . --script tests/p2_vol1_campaign.gd --quit-after 30
godot --headless --path . --script tests/p2_vol2_expansion.gd --quit-after 30
godot --headless --path . --script tests/p2_vol3_expansion.gd --quit-after 30
godot --headless --path . --script tests/p2_vol4_finale.gd --quit-after 30
godot --headless --path . --script tests/polish_sensory_a11y.gd --quit-after 120
godot --headless --path . --script tests/p3_living_archipelago.gd --quit-after 120
godot --headless --path . --script tests/p3b_portfolio_studio.gd --quit-after 120
godot --headless --path . --script tests/p3c_world_integration.gd --quit-after 120
godot --headless --path . --script tests/p3d_tts_weather_pwa.gd --quit-after 120
godot --headless --path . --script tests/p4a_well_homestead_companions.gd --quit-after 120
godot --headless --path . --script tests/p4b_chronicle_guild.gd --quit-after 120
godot --headless --path . --script tests/p5_all_age_academy.gd --quit-after 120
mkdir -p build
touch build/.gdignore
godot --headless --path . --export-release Web build/index.html
python3 tools/serve.py
```

前五组测试应分别输出 PASS 66+15、PASS journey、PASS 50 topics、PASS motion 12 models 和 PASS transitions 30/60/120。动作检查覆盖手臂与腿部骨长、支撑、膝关节屈曲范围、跳跃落地、眨眼、挥手、笑容和披肩摆动。第五组使用三种模拟时间步长检查拾取、急转、空中惯性与菜单返回后的朝向，不代表设备实测帧率。第三组覆盖学习册、错题、换装与存档升级。第二组用独立测试存档，通过脚本操作角色和挑战，包含树屋消费和重载。地形测试应输出 PASS 13 islands, 10 spans, 3 creeks，覆盖三角面高度采样、相邻顶点高度差、主岛浅水和各岛桥面衔接。另开终端使用 Chrome 触控模拟验证实际网页。

```sh
GAME_URL="http://$(ipconfig getifaddr en0):5210/" SHOTS=/tmp/g3 node tests/web.mjs
GAME_URL="http://$(ipconfig getifaddr en0):5210/" node tests/web_v2_slices.mjs
GAME_URL="http://$(ipconfig getifaddr en0):5210/" node tests/web_vol4_e2e.mjs
GAME_URL="http://$(ipconfig getifaddr en0):5210/" node tests/web_p3_living_world.mjs
GAME_URL="http://$(ipconfig getifaddr en0):5210/" node tests/web_p3b_portfolio_studio.mjs
GAME_URL="http://$(ipconfig getifaddr en0):5210/" node tests/web_p3c_world_adventure.mjs
GAME_URL="http://$(ipconfig getifaddr en0):5210/" node tests/web_p3d_pwa_comfort.mjs
GAME_URL="http://$(ipconfig getifaddr en0):5210/" node tests/web_p4a_homestead_well.mjs
GAME_URL="http://$(ipconfig getifaddr en0):5210/" node tests/web_p4b_chronicle_guild.mjs
GAME_URL="http://$(ipconfig getifaddr en0):5210/" node tests/web_p5_all_age_academy.mjs
```

## 更新源素材

运行游戏仅需本工程。重新提取时需相邻 web3d 项目的 Node 依赖、Chrome 和 Godot。依次执行 node tools/convert.mjs、node tools/content.mjs、godot --headless --path . --script tools/models.gd。新增文字后用安装了 fonttools 的环境执行 sh tools/font.sh /路径/NotoSansSC可变字体.ttf 更新字体子集，再导入和打包。字体许可见 data/OFL.txt。

## 树木和镜头遮挡检查

scripts/tree.gd 为每章生成阔冠树、窄冠树、松树三套共享网格。scripts/land.gd 控制高度、树距和布置，scripts/tree.gdshader 控制树干与树冠的镜头避让，scripts/canopy.gdshader 处理灌木和低矮植被。

使用实际渲染窗口运行 `godot --path . --resolution 512x384 --script tests/trees.gd`。脚本在三章分别取八个方向和四种距离，包含站立和腾空姿势。每个视角固定人物和相机，比较显示或隐藏树木与灌木时角色的可见像素数。测试用纯色角色标记并关闭多重采样以隔离轮廓混色。出现 PASS forest visibility 表示采样点的最大损失不超过 0.5%。这项检查不覆盖所有地图坐标、建筑或其他道具。


使用实际渲染窗口运行 `godot --path . --resolution 512x384 --script tests/sunlight.gd`。脚本在第一章固定机位，对比主角和木屋仅投影与完全隐藏的两帧，检查地面的亮度变化。应显示 PASS sunlight，同时检查输出没有着色器编译错误。无头模式不适用。


仅重建主角时，在 godot3d 目录按顺序运行以下命令。第一步会更新中间资源，第二步只写入 12 个主角场景。旧版角色缺少笑容和披肩支点，需要同步更新模型与动作脚本。

```sh
HERO_ONLY=1 node tools/convert.mjs
HERO_ONLY=1 godot --headless --path . --script tools/models.gd
godot --headless --path . --script tests/motion.gd
```
