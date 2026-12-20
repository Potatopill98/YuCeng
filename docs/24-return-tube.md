# 24《退件口》｜单关开发预览

原项目里直接运行 [returntube/preview.tscn](../returntube/preview.tscn)。这是独立的单人入口，不在正式选关、连续剧情、存档、联机或已导出的包里。未改动旧关与总菜单。

## 操作与路线

- 走到中间的退件篮，按 **E / 手柄 X** 拿筒。看左手筒面，空圈对左边「验讫」，实心圆对右边「夜班」。面对投口，再按一次投入。不用长按，不靠颜色、密码或 HUD。
- 空筒投右边会沿上轨退回原篮，筒印仍是空圈。投左边，压头把圈压实，筒也落回原篮。再拿起它投右边，筒进入玻璃收筒仓，旁边的真卷门升起。误投和重复验讫都能回收，不卡死。不是三只同款模型分段显隐。
- 进交班通道，绕过后墙向左转，在总务处牌子下跨过三道白线。没有限时或必须盯着看的演出。
- WASD / 左摇杆或十字键移动，鼠标 / 右摇杆转向，空格 / A 跳，F / Y 手电，B / RB 切肩后，F1 / 右摇杆按下切换提示。Esc / Start 暂停；暂停内 F2 / Y 切画质，F3 / LB 切语言，R / A 从头，Q / 查看键回原菜单。通关后 R / A 重来、Q / B 返回。重新进入按启动参数重建，未写全局偏好。

## 只记录看见的事

现场：岭川市总务处退件室。旧钟指向 23:57。桌边留着一句「楼号撤了。检修单照送。」上游管子断着，住户投口明明标了停用。

可选观察：先去右端看两个空仓，记住住户口的两枚空夹。夜班筒进了左侧收筒仓，门已经开始升起。随后，断着的住户口吐出一张浅色纸，红印与玻璃里那只筒的折痕、短缺口一致。筒没动，纸不能取。玩家可立刻离开；是否记下异常只改变本关结尾的一行字。记录要求两处同时在视锥里、射线无遮挡，而且投递前、出纸后各持续至少 0.21 秒。不接管玩家镜头。

推测：退的是文件、投递地址还是一段记录，尚不能据此判断。不指认寄件人、住户或 047，不推进旧关时间线。

## 资源与约束

[离线烘焙](../returntube/freeze.gd)输出 [annex.scn](../returntube/annex.scn)，45,372 字节，SHA-256 为 ED3585C777954CC86DC345604F6890AD5543A948D0108BEB0353463356879B3E。2,528 件板件、954 件柱状件、8 片局部观察窗，合计 18 批，52 个碰撞体形状、11 个双语牌、12 盏无阴影灯，302 只封闭抽斗。场景进入时一次性上传每批实例；之后只更新必要的刚体、物件与状态。没有第二相机画面、实时折射或全长透明管。一次加载不是免绘制。

[投送规则](../returntube/level.gd)只保留一条归属链：退件篮、提取、手持、投放、沿轨、收筒仓。[装置](../returntube/hall.gd)用同一个 Carrier 物体执行所有阶段。卷门是单独的可动碰撞体，投口和篮的触发按玩家够得着、看得见的距离判定。过肩视角不能隔墙伸手。压印不是道具。

[声源](../returntube/soundbench.gd)是原创代码合成（非实录），10 段 22.05 kHz 单声道 PCM，原始负载 574,932 字节。滚动声跟随筒；压头、退篮、锁扣、卷门和纸簧各自发声。回菜单、重载与本关直接关窗先停声并给混音器一个短尾。实物音响、实际听感未验收。

## 复核记录

下列命令在项目根运行；本机的 Preview-Chapter24.cmd --verify 合并了绕路、错投、重开与菜单检查。

~~~text
godot --headless --path . -s res://returntube/test_rules.gd
godot --headless --path . -s res://returntube/test_asset.gd
godot --headless --fixed-fps 30 --path . -s res://returntube/test_route.gd -- --rt-test --rt-low --rt-close --rt-voices --trial --detour --retry --clean --exit --sound-probe
godot --headless --fixed-fps 60 --path . -s res://returntube/test_route.gd -- --rt-test --rt-close --rt-voices --pad --rt-en --clean --trial --retry --detour --exit --sound-probe
godot --headless --fixed-fps 60 --path . -s res://returntube/test_route.gd -- --rt-test --rt-close --rt-voices --rt-low --away --clean
godot --headless --fixed-fps 60 --path . -s res://returntube/test_route.gd -- --rt-test --rt-close --rt-voices --rt-low --close-now
~~~

- 规则 497,691/497,691，通过 15、20、24、30、45、60、90、120、144 Hz，最多 22 次连续误投与 5 次反复验讫。库存与碰撞 98,808/98,808，包括沿围墙、隔断、地坪与卷门开口的射线；不是这么多次玩家通关。
- 实输入回放用引擎键鼠、模拟手柄事件，不写角色坐标和关卡推进值。预览脚本 --verify 63/63、3,442 物理帧；英文模拟手柄 63/63、3,842 物理帧。含手持绕到后排、切视角返回、按住不连投、在途暂停、途中重开释放旧筒和声源、再验、门前跳跃、过门和返回原菜单。两趟各 117.72 米，包括重试与绕路。首次正确路线转身不看仍能交班，34/34、1,501 帧、43.04 米，未记下异常。投递中模拟本关 WM_CLOSE，4/4，10 声源释放，尾长 146 ms。这不是在图形界面点叉测试。
- 屏外 Windows，RTX 4060 Laptop，Vulkan Forward+，820×540 低档，入场比例约 0.778，30 固定更新 / 60 物理，Dummy 音频。初轮发现右手电挡住下方牌子，已把「住户投口·停用」移到出口上方。最终重新走完，2,143 物理帧、63.33 米、47/47；6 张复核图整帧 21–34 次绘制、122,286–125,154 个图元。02、09、10、11 位置相同，俯角约 −0.061；08 是输入回放主动抬头看实心筒走右轨。不能从固定更新回放推出硬件帧率或人类首玩时间。
- 通过真实菜单返回原 office.tscn；缩放恢复 1.0，AA、TAA、关窗策略恢复进关前值。等旧菜单正常装载 3.562 秒后 Esc、Enter，退出码 0，无残留警告。等待只在回放脚本中。早期不带 --sound-probe 的无头旧菜单曾报告 6 个 ObjectDB 实例警告；此处仅如实保留，没有改旧菜单代码。**未证明快速退出已修好。** 实体手柄、真实耳听、3050/3060、异地联机、正式串关均未测。
- 本地证据目录 returntube-0953。以 spot/ 下六张终检图和 spot.out 为准；proof/ 是移牌前的完整过程。verify、final-pad、final-away、final-wm-close 为对应测试日志；source.csv 记录 25 个本关文件的路径、字节数及 SHA-256。

## 创作参照

- [Skookum Arts《The Pedestrian》开发者商店页](https://store.steampowered.com/app/466630/The_Pedestrian/)：借鉴让公共标记与空间连通关系相互解释的思路。这里改为检修筒受印后走不同的物理轨道，不沿用对方的角色、关卡或资产。
- [后室中文维基 · Level 0](https://backrooms-wiki-cn.wikidot.com/level-0)：重复的单位设施与背景嗡鸣。这里用市政退件室的抽斗、管线和冷光做日常感。
- [SCP 中文站 · 关于基金会](https://scp-wiki-cn.wikidot.com/about-the-scp-foundation)与[本作世界观](worldbuilding.md)：把可复核的现象和未知原因分开，玩家可以径直走掉。
