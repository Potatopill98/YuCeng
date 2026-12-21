# 余层 · The Extra Floor

**0.19.0 · 联机测试 R12**　用 Godot 4.7.2 标准版打开 `project.godot`，首次导入完成后按 F5。主场景为 `office.tscn`。Windows 试玩包的按键、救援和逐关说明见[试玩说明](试玩说明.txt)。

主菜单按 **L** 选关。第 1–10 关开放单人和 2–4 人房间，第 12–30 关为单人开发试玩。关卡编号有跳号，完整列表见[章节目录](office/chapter_catalog.gd)。开发前请读[项目规则](AGENTS.md)、[接手手册](docs/START-HERE.md)与[代码分析与改进表](余层代码分析与改进表.md)。

## 和朋友一起玩

请全队核对主菜单右下角的 **R12**，使用同一份构建。**只有房主选关。** 房主创建后直接进场。队友在主菜单任意关卡位置点「加入房间」，不用提前选同一关。

| 场景 | 房主 | 队友 |
| --- | --- | --- |
| 异地 | 选公网，建房后按 Ctrl+C 复制 8 位房间号，Esc 可查看 | 同样选公网，按 Ctrl+V 粘贴房间号。显示「仅同网」时，异地队友需等公网注册恢复或换房主重开 |
| 同一 Wi-Fi、热点或有线网络 | 主菜单按 Tab 切换局域网，建房后按 Esc 查看 IPv4 | 切换局域网，输入和自己同网段的房主地址。按 F8 查看实际线路 |

局域网使用 UDP 28448，入房约 1.5 秒仍未连上会尝试同端口 TCP。两种线路可在同一房间共存。中途断线需要重新加入。房主退出会解散房间。请只在可信局域网使用该模式，无需把端口映射到公网。

公网房间号和局域网 IP 是两个入口。公网可尝试同网直连，但不会自动改走局域网 TCP。专属中继为[可选的自建方案](docs/guangzhou-relay.md)。[R12 联机记录](docs/wan-latency-0190.md)列出了同机多进程、导出包和模拟失败条件的结果。四台独立设备异地联机、弱网长测和十关连续通关仍待验证。

## 关卡与交接

| 关卡 | 关键玩法 |
| --- | --- |
| 01 留灯办公室 | 总台报灯位，依次关 A、B、C。开关声会引来值夜人，成功后也要离开原地。 |
| 02 负一层没有车 | 启泵、过柱廊、到收费亭。持续照脸逼退贴窗人，同时避开车道。 |
| 03 职工浴室 | 擦镜读符号、开隔间、按开门的逆序排汽，取 047 柜的车票。 |
| 04 末班回执 | 修好南闸两翼，按存根退后印票，遭追击后回南闸封窗。 |
| 05 借影场 | 对齐影子、穿过亮布、步行交回 047 工装。第二卷要避快门、跟移动轮廓。 |
| 06 早班已到 | 默认单人和兼容的局域网房间使用电话调度。公网保留交换机、回灯与青棚路线。 |
| 07 铃停以后 | 教室白圈内听点名，去 205 撤掉重号。违规者跑回操场白线，其他人原地等。 |
| 08 样本离位 | 复核 047 后全队逃生，翻越、滑行、开闸、冲板。参跑者被抓会触发全队失败。 |
| 09 [换气层](docs/chapter09-handoff.md) | 操作风机、穿过三塔。Alt 扶稳，落水按住空格上浮，队友用绞车救援。 |
| 10 [镜中加演](mirror_show/README.md) | 无地图。座席幕按 Tab 看票背，靠递增的罗马数字辨路，断电后开手电逃生。 |

第 8 关结算由房主确认继续，进入第 9 关时公网房间号会更新，掉队请用新号码。第 9 → 10 关沿用房间。第 10 关是当前联机终点。

**下方保留各版本的专题说明和测试入口。** 当前交付范围以[逐关记录](docs/campaign-audit-30.tsv)为准。

## 棉花美化包

主菜单按 C 或点击右下方「棉花包」，也可以在「值班设置」中切换「棉花美化包」。默认关闭，开关会保存在本机。
开启后，值夜兔、贴窗猫、泡泡獭和验票熊会穿上夜班制服。第八关的样本和掠影也有布偶外形。追逐、贴窗、拍镜和近景动作保留，灯光和音效更柔和。
联机时每位玩家独立选择自己的外观。游戏中按 Esc 再按 O 也可切换。

办公室与停车场采用预制场景。修改场景生成代码时，使用有图形设备的 Godot 依次执行 tools/freeze_office.gd 和 tools/freeze_garage.gd。

## 第四关「末班回执」

在南闸机打票，完成西侧配电和东侧倒序电报，再到 04 窗口取复核条。按 Tab 核对票号，沿齿孔侧路过去，熄灯蹲下揭掉重影，把后印的一张退到对应窗口。追逐开始后回南闸机封窗，等车到站，全员上车后按 E。

## 0.8 职工浴室

- 亮灯的镜子依次在中间、西侧和东侧。面向镜面按住 E 擦镜，认出符号就松手，回头推同符号的隔间门。Tab 纸图会记下已读出的符号。
- 松手后擦镜工停在原处。镜前按 R，或让队友对准红绳按 E 放蒸汽，能保留线索并逼退它。继续擦到它扑出时，擦镜人会原地倒下，前面已完成的轮次保留。柔和模式减弱光照变化和扑脸动作。
- 推对三扇门后找 047 号柜，取出 04 线车票。全员在更衣室南侧换乘门前集合，按 E 离开，结算时由房主按 Enter 继续进入车站。

## 0.7 负一层没有车

- 新增「贴窗人」。开泵后、沿轮印穿越柱廊时和抬杆后可能遭遇。听见敲窗声后按 F 打开手电，持续照脸逼退它。车道外也会受到追击。被抓会触发近距离惊吓，柔和模式降低动作和灯光强度。联机可互相掩护。
- 六关的实体、线索与应对方案见[夜班交接](docs/night-shift.md)。该文档保留原版线索背景；当前玩法以试玩说明为准。

- 车库从电梯开始。去东侧洗车间排水，沿轮印穿过西侧 04 门，北侧收费亭抬杆后等场内车辆归零。全员进入职工通道后按 E 离场。通过 04 门后团灭可从门后重试，退出房间后不保留进度。
- 车灯、喇叭、地面水痕和方向提示用于判断车道。跑步与手电都不会引车。联机中 Q 通报车位，E 阅读现场记录或扶起队友。关卡与车辆状态由房主同步，所有参与者应使用相同版本。
- 空车在约 21 米外只留下灯光和声音，接近后浮现半透明旧轿车，约 3 米内轮廓最清晰。显形由每位玩家的本地视角决定，危险范围和冲撞仍由原有车道判定控制。

## 世界观与制作参考

后续制作请先读 [《余层》世界观与制作参考](docs/worldbuilding.md)。项目以 [The Backrooms 中文维基](https://backrooms-wiki-cn.wikidot.com/) 的层级、实体和出入规则构思异常空间，以 [SCP 基金会中文站](https://scp-wiki-cn.wikidot.com/) 的异常调查、处置规程和事故记录构思岭川市总务处的工作。两站共同作为概念与背景参考，具体故事从岭川市的夜班记录展开。

## 0.4 夜班检修员

- 游戏中按住 Ctrl 潜行，按空格跳跃。值夜人醒来后会听见落地声。联机请所有人使用同一版。
- 主菜单按 V 或点「查看工装」预览角色。拖动或用左右键转身，滚轮拉近或拉远，空格切换站立、行走、奔跑、潜行和跳跃，F 开关手电，Esc 或 V 返回。
- 工装有 17 根骨骼。腿随位移摆动，抬手、呼吸、倒地和复起由程序混合。手电光源跟随队友的右腕，远端同步俯仰角和灯光开关。所有联机成员请使用同一版本。
- 第一人称手套和手电使用全身模型的同一套几何数据。低头能看见工装前襟、腰包、裤腿和鞋。移动速度、体力、碰撞和关卡规则沿用 0.3。
- 工程自带生成好的 GLB，在 Godot 中可以直接使用。修改造型后可在安装了 NumPy 的 Python 环境运行 `python tools/tailor.py`，然后在 Godot 中重新导入。动作在游戏脚本中计算，GLB 本身只保存模型和绑定。

## 既有场景和玩法

- 值夜人被唤醒时电压短暂下降，随后办公室维持低照度。房主判断追逐状态并同步时间，灯管和备用红灯同时响应。已关闭的日光灯保持断电。危险解除后约 1.65 秒过渡回暗场。标准模式切红约 0.12 秒，柔和模式延长至约 0.54 秒并取消首次骤暗和红光的明暗起伏。选项只影响本地表现。
- 主菜单改为总务处值班登记表，背景的电脑、风扇、红色电话和键盘均为三维场景。地图、结算和暂停延续纸质档案样式。操作提示在开局后淡出，按 H 可常显。主菜单点「值班设置」或暂停时按 O 可调亮度、灯光、画质、声音和灵敏度。
- 值夜人增加灯罩护笼、可摆动的标签和钥匙、工作服与接缝。追近时压低身体并抬手，脚步由实际位移控制。保留原寻路、听觉、速度和捕获规则。
- 设计参考了[《异形：隔离》团队的动作访谈](https://blog.playstation.com/archive/2014/10/07/creative-assembly-brought-iconic-monster-life-alien-isolation/)中不同速度的姿态变化，以及[《死亡空间》界面设计师访谈](https://inventinginteractive.com/2013/07/10/interview-dino-ignacio-dead-space/index.html)中对游戏环境和界面可读性的讨论。具体造型、材质、文案和界面均在本项目中制作。

## 设计

岭川市有一层没有登记的办公室。墙上的钟永远停在 23:57。值班人员在总台核对灯位，关灯声会引来值夜人。电脑上登记了一名值班员，实到两人。

- 区域使用编号、场景物件、标牌和纸面地图共同引导。灯控只有圆和三角，符号与颜色同时可见。
- 单人完成一次熄灯会自动得到下一区灯位。两人及以上时，每次都需有人回到总台或留守报信。通报由游戏完成，不依赖麦克风。每名玩家都能救援。
- 值夜人靠声音寻路。灯控会触发调查，按错会让它加速。它在约 15 米内听到奔跑后转向声源。普通走动也有近距离脚步声，潜行可降低暴露风险，近身接触仍会倒地。
- 联机由房主处理碰撞、交互和胜负，客机预测自己的移动并根据回执校正。没有房主迁移和内置语音。各线路的适用条件见上方联机说明。

## 代码入口

| 文件 | 作用 |
| --- | --- |
| interior.gd | 两章共享的材质、基础形状、碰撞、网格合批、灯光和声音工具 |
| office/level.gd、office/paper.gdshader | 隔断、办公家具、电梯、橱柜、指示牌、灯光分区和寻路网格。着色器读取 station.bin 的周期噪声，生成墙纸、天花板、地毯和木纹。 |
| office/game.gd、office/ui.gd | 值班表菜单、房间、操作、视角、声音、状态提示和地图 |
| office/round.gd | 房主模拟、输入与快照、灯控顺序、异常调查、救援、集结和重试 |
| garage/level.gd、garage/slab.gdshader | 车库建筑、设施、标线、积水与轮印 |
| garage/traffic.gd、garage/effects.gd、garage/haze.gdshader | 路线、车灯、交互、事故判定、检查点与声光演出 |
| garage/pursuit.gd、garage/window.gd、garage/visage.gdshader | 贴窗人寻路与手电判定、形体和面部表情、近景演出 |
| garage/sedan.gd、garage/ghost.gdshader、garage/contact.gdshader | 空车车身与车轮、半透明旧漆、地面接触阴影 |
| bath/level.gd、bath/tiles.gdshader、bath/mist.gdshader | 更衣室、淋浴区、雾气与潮湿瓷砖 |
| bath/ritual.gd | 房主判定擦镜、蒸汽、推门、取票和会合 |
| bath/reflection.gd、bath/glass.gdshader | 同场景反射相机、擦痕、倒影与手持抹布 |
| bath/cleaner.gd、bath/skin.gdshader | 擦镜工的面部网格、表情与贴脸动作 |
| rail/level.gd、rail/fixtures.gd | 新车站、候车室、窗口和卷帘，复用旧站设施 |
| rail/service.gd、rail/inspector.gd | 打票顺序、复核员、追逐和封窗 |
| rail/train.gd、rail/passenger.gdshader | 进站、候车人转头与窗外异象 |
| tools/rail_audio.py、tools/tailor.py --passenger | 生成车站声音和候车人工装 |
| tools/bath_audio.py | 生成六段浴室音效 |
| tools/garage_audio.py | 用 Python 标准库生成发动机、喇叭、超载铃及保洁车碰撞音效 |
| office/room_route.gd、office/lan_stream.gd | 房间类型与地址选择、局域网 TCP 备用连接 |
| office/internet.gd、office/invite_tunnel.gd、office/wire.gd | 房间号、直连与共享中继、邀请隧道和报文编码 |
| office/room_stream.gd、tools/room_relay.py | 可选专属中继客户端与独立服务端 |
| airwell/floodworks_dev_room.gd、mirror_show/room.gd | 换气层和镜中加演的房间接入、转场和退出 |
| office/props.gd、office/lighting.gd | 交互设备、主菜单三维物件、分区灯具和告警过渡 |
| office/figure.gd、office/keeper.gd | 灯罩头值夜人的分件模型、动作和脚步 |
| tools/tailor.py、office/models/ | 检修员工装、骨骼、蒙皮和手持模型源文件与成品 |
| office/worker.gd、office/workwear.gdshader | 全身动作、材质、队伍配色和手电照明 |
| office/kit.gd、office/fitting.gd | 第一人称手臂、低头视角和主菜单预览 |
| station.tscn、station.gd、hud.gd | 独立原型的车站布局、任务、复核员及两种结局。可单独 F6。 |
| tools/office_audio.py | 用 Python 标准库重新生成电话双铃、继电器切换声和镇流器底噪。原工程的 tools/synthesize.py 可生成其余声音和 station.bin。 |

## 本机回归

在项目目录执行。按本机路径调整引擎位置。运行前先导入资源。

~~~powershell
$engine = '..\godot_engine\Godot_v4.7.2-stable_win64_console.exe'
& $engine --headless --import --path .
& $engine --headless --path . --fixed-fps 60 -- --office-test
& $engine --headless --path . --fixed-fps 60 -- --garage-test
& $engine --path . --audio-driver Dummy -- --garage-view
& $engine --headless --path . --fixed-fps 60 -- --bath-test
& $engine --path . --audio-driver Dummy -- --bath-view
& $engine --headless --path . --fixed-fps 60 -- --rail-test
& $engine --path . --audio-driver Dummy -- --rail-view --original
& .\tests\run_coop.ps1 -Players 2
& .\tests\run_coop.ps1 -Players 4
& $engine --path . --audio-driver Dummy -- --office-view
~~~

- 办公室单人回归通过菜单及操作按键事件，按导航路径驱动角色移动，测试错灯、被捕、重开、三次正确熄灯和乘梯。测试期间不采用实际键鼠移动。
- 联机脚本只绑定回环地址 UDP 29451，开独立进程，核对远端输入、队员模型碰撞、报灯、救援、集结、重开及退出。为了隔离同步问题，房主在步骤间布置测试位置。该检查不覆盖跨电脑网络、真人走位及延迟压力。
- --office-view 将游戏画面存到工程同级 ExtraFloor_Dev/Office_0.4/shots，导出包运行会写到程序目录上一级的 shots。拍摄模式会布置测试机位与实体。
- --garage-test 通过物理移动验证通关路线，并检查撞倒、重试、档案阅读、房主判定和公网数据包。--garage-view 把布置机位的截图存到工程 .godot 目录。多人回归额外检查切换到车库、远端启泵与全员离场。
- --rail-test 实走退票、追逐、封窗和上车路线，检查失败恢复、全员集合、数据包和重玩。--rail-view 与 --bath-view 在工程 .godot 下保存定点画面。联机回归可加 --six 测试六关切换、远端擦镜和退票、队友封窗与全员上车。
- Windows 导出保留 *.bin 过滤器。分发时同时包含 ExtraFloor.exe、ExtraFloor.pck、试玩说明和 Godot_ThirdParty.txt。

## 原创与发行边界

新增场景、灯控规则、实体模型、文字、程序材质和合成声在本工程内制作。复用原工程的噪声、音效、镜头着色器和地铁站。字体使用系统提供的中文字体。未引入后室维基正文、第三方游戏地图或角色资产。中英文标题为内部暂名。商业发布前仍需核查商标、现有资产授权、发行地和平台要求。

## 0.18 声音与灯光

[各章配乐](audio/night_score.gd)按本机危险程度分层。原版为值夜人、贴窗人、擦镜工、检票员、家属院、木偶和 047 配有单独的扑击声，同伴听见的方向来自倒地位置。棉花包关掉新增的惊吓声部。[实验室警报灯](runout/dread.gd)按房主时钟明灭。柔和模式使用恒定照明，地面双标保持可见。
在项目根目录运行 `python tools/night_mix.py 原曲目录` 可重建新增素材。目录内需有下方后四首以曲名命名的 MP3，使用 Python、NumPy、SciPy、SoundFile 和带 libvorbis 的 FFmpeg。测试命令为 `godot --headless --max-fps 110 --script res://tests/night_mix.gd -- --sound-probe`。

音乐署名
“Anxiety” — Kevin MacLeod (incompetech.com)
https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1100328
“Volatile Reaction” — Kevin MacLeod (incompetech.com)
https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1400039
“The House of Leaves” — Kevin MacLeod (incompetech.com)
https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1100710
“Gathering Darkness” — Kevin MacLeod (incompetech.com)
https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1100849
“Right Behind You” — Kevin MacLeod (incompetech.com)
https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1100713
“Redletter” — Kevin MacLeod (incompetech.com)
https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1100714
六曲均按 Creative Commons Attribution 4.0 International (CC BY 4.0) 授权
https://creativecommons.org/licenses/by/4.0/
游戏对原曲进行节选、重排、交叉淡化和响度调整，转为 Ogg Vorbis，随追逐进程淡入淡出、循环播放并与环境声混音。
