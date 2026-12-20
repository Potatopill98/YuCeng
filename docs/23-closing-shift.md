# 第二十三关 · 闭馆铃

岭川市地下商场，23:57。刚过试铃，表铺和裁缝铺都放下了卷帘。你要穿过灯市口，赶去总务处交班。有人踩着你的脚步跟了上来。

**独立单人开发关，非发行版。** 原工程 0.18.5 内运行 [mall.tscn](../closingshift/mall.tscn)，或双击本地测试区的 Preview-Chapter23.cmd。尚未登记到选关、战役或联机。没有改旧关、旧菜单、旧存档、发布包。下方有一个返回旧菜单后马上退出的已知测试边界。

## 怎么玩

入场时先听试铃。门额上三格橙灯从右向左熄灭，卷帘随后落下。试铃不会引来追赶，等门自己抬起就能过去。

在三道红线前站多久都可以。越线后，身后出现一道暗影。长按 Shift 或 LB 冲刺，追逐时没有体力限制。每段有两个柜台，需要找准哪一侧是会落闸的铺面、哪一侧有通行净空。看得见卷帘、柜台和门楣，不靠声音或识别颜色也能跑。路线不随机，没有指路箭头。

**闸下不是休息区。** 人在门槛上，卷帘会停住；过了门内两条白线，这一段才结束。影子不再跟，下一次越红线前都能休息。走进死巷、停住或兜圈太久被追上，只重来当前一段。没有强制转头、闪白或一整关重置。

| 柜台地标 | 第一次过柜台 | 第二次过柜台 |
| --- | --- | --- |
| 钟表廊，铜圈大钟 | 左 | 右 |
| 裁缝街，红衣人台 | 右 | 左；直走是挂着护栏的库房 |
| 灯市口，三盏吊灯 | 左 | 右 |

灯市口出去能看到寄修柜。盘里搁着拆下的发条，瓷猫背朝外，牌子写着“打烊”。它转过身来，牌子翻到“欢迎光临”，猫爪招了两下。发条仍在盘里。没有说明是谁让它动的，或它在招呼谁。只有亲眼看到动作开始前和转身招手两个阶段，结尾才会提这件事。也可以直接从右侧交班口跨过三道白线，不等演出。

| 动作 | 键鼠 | 手柄 |
| --- | --- | --- |
| 移动、转头 | WASD、鼠标 | 左摇杆或十字键、右摇杆 |
| 追逐时冲刺 | 按住 Shift | 按住 LB |
| 跳、手电、工装视角 | 空格、F、B | A、Y、RB |
| 提示、暂停 | F1、Esc | 按下右摇杆、Start |
| 画质、语言 | F2、F3 | 暂停时 Y、LB |
| 重来、返回原菜单 | 暂停或交班后 R、Q | 暂停或交班后 A、查看键；交班后也可按 B |

回到原版主菜单后，退出游戏使用键盘 Esc 选中“退出游戏”，再按 Enter。原菜单的输入处理未改动。

## 场景和性能边界

- [规则](../closingshift/level.gd)和[角色](../closingshift/runner.gd)分开。三段各有两扇侧闸和一扇隔断闸，另有一扇试铃闸。卷帘的实体碰撞和下沿共用同一个活动体。隔断闸在人通过前保留至少 2.394 米净空；过闸后再退回来，门槛有人时制动。白线的远边在门轴内侧 0.7925 米，判定线在 0.797 米。接近时不再有容易和双白线混淆的三道青线。
- 追赶从玩家身后约 6 米起步，三段初速依次为 5.59、5.86、6.18 米/秒。循实际跑过的路线追赶，折返相遇时还查实体遮挡。第 8.5 秒以后才渐渐加速，避免无限绕圈；没有按固定秒数关死通路。直线走约 3.97 米/秒，追逐冲刺约 7.38 米/秒。
- [柜台和道具](../closingshift/counter.gd)、[商场](../closingshift/arcade.gd)由 [freeze.gd](../closingshift/freeze.gd) 离线烘焙成 [mall.scn](../closingshift/mall.scn)，82,968 字节。[装配](../closingshift/hall.gd)在入场时将 3,533 个板件、1,459 段管件、172 个曲面体装进 39 组实例。196 个物理形状、55 处双语标牌、19 盏无阴影点光。未引入第二视口或全屏反射。[材质](../closingshift/enamel.gdshader)使用已有纹理，动态材料只改十座门头的灯和门框。固定资源不等于零渲染成本。
- [音色](../closingshift/soundbench.gd)离线合成 16 段单声道、22,050 Hz、16 位资源，原始 PCM 641,480 字节，落盘 575,675 字节。[声音](../closingshift/roomtone.gd)的门铃、落闸、追赶者鞋跟和玩家鞋底分开定位。暂停时冻结。直接关闭本关窗口时停止本关声源，给混音线程约 139 毫秒释放尾音；切回其他场景会交还原来的窗口关闭策略。

## 复验

Godot 4.7.2，GodotPhysics3D。测试设置 USERPROFILE、APPDATA、LOCALAPPDATA、TEMP、TMP 指向 E 盘独立目录。无须重做烘焙或修改工程设置。预览入口加 --verify 可走键鼠故意走错三次、重开、返回原菜单及退出的无头测试。

~~~
godot --headless --path . -s res://closingshift/test_rules.gd
godot --headless --path . -s res://closingshift/test_asset.gd -- --cs-test --cs-low
godot --headless --path . --fixed-fps 15 -s res://closingshift/test_route.gd -- --cs-test --cs-low --exit --sound-probe
godot --headless --path . --fixed-fps 15 -s res://closingshift/test_route.gd -- --cs-test --cs-low --challenge --exit --sound-probe
godot --headless --path . --fixed-fps 15 -s res://closingshift/test_route.gd -- --cs-test --cs-low --cs-en --challenge --pad --clear --exit --sound-probe
godot --headless --path . --fixed-fps 60 -s res://closingshift/test_route.gd -- --cs-test --cs-en --pad --clear --away --exit --sound-probe
~~~

- [规则测试](../closingshift/test_rules.gd)：15、20、30、45、60、90、120 Hz 共 42,128 项。初检发现整齐接缝上的射线会穿过地面，扩查后共 50 处。保持顶面高度不变，相邻短箱各多覆盖 3 毫米。[最终库存和几何检查](../closingshift/test_asset.gd) 21,588/21,588，含 775 条接缝射线和 4,660 条沿程地面射线。
- [输入回放](../closingshift/test_route.gd)走真实运动、摄像和碰撞，不写人物坐标或推进状态。低档 15 更新/60 物理键鼠直通 54/54，标准档 60/60 键鼠直通同样 54/54。路线约 175.905 米，含冲刺 132.471 米；顺路三段各约 5.98 秒，不是新玩家耗时或硬限时。预览 --verify 82/82，模拟手柄英文关提示 83/83（追逐 1,680 帧无提示），故意走错、挡闸、退回、停下被追上，三次均在 95 个物理帧后退到本段。背对柜台不看演出也能离开，50/50，视线命中 0 次。
- 图形复核：RTX 4060 Laptop，Vulkan Forward+，820×540，低档比例约 0.778，固定 15 更新/60 物理，Dummy 音频。本地证据目录 closingshift-0921，首轮 proof/low；修后看 proof/final 中 J 接近、J2 门下、J3 已过线、M 库房双支架、R/T/U 同一机位的发条、猫与翻牌。J3 脚下白线已在画幅下方，位置由日志复核：门轴在 52 米，判定线 52.797 米，J2 在 52.258 米，J3 在 53.516 米。七个取样整帧 33–86 次绘制、51,690–166,492 个图元；不代表整程上限或硬件帧率。
- 实际声卡听感、实体手柄、3050/3060 和联机均未验收。完整图形复测不截图，76/76，3,549 个物理样本，236.796 米，三次局部重来，门下制动 28 帧。R 重开，Esc/Q 退回原菜单，3D 缩放恢复 1.0、默认关窗恢复 true。原菜单稳定 3.553 秒后 Esc、Enter，进程退出码 0，无残留进程或资源引用警告。单关关窗诊断原有 fan.res 引用警告，修正后 CS_DRAIN 139ms、退出码 0、无本章资源残留。证据 diag_singleFixed 和 diag_full。

**仍待隔离的边界：** 先前两次离屏截图走测都记录到原菜单已恢复，但回到旧菜单后立即退出，进程均在 115 秒后仍未退出，只结束了各自的测试进程（low-timeout.log、render-timeout.log）。一次是自动结束脚本，一次是按旧菜单 Esc/Enter 后已经打印 CS_FINALIZE。没有证据能把根因归给截图、驱动、音频或引擎中的某一项。等旧菜单充分加载后正常退出不代表迅速退出已修复。直接运行原版旧菜单和由本章返回它的两次短诊断，均曾出现相同的 air.wav、ballast.wav、pulse.wav 退出引用警告且退出码为 0；仅作原版对照，不改旧文件。若后续要登记选关或发行，需在目标便携版单独重测快速退出。测试脚本在旧菜单等待的时间没有写进游戏。

## 设计出处

- [任天堂制作组《Metroid Dread Report Vol. 2》](https://www.nintendo.com/au/news-and-articles/metroid-dread-report-vol-2-researching-the-emmi/)：把高压限制在特定空间，把重试点设近。这里改写成三段有明确边界的抢闸与短暂安静，不使用对方的角色、资产或地图。
- [后室中文维基 · Level 0](https://backrooms-wiki-cn.wikidot.com/level-0)：重复的空间和背景声先建立日常感。用三类市井柜台作可学习的地标。
- [SCP 中文站 · 关于基金会](https://scp-wiki-cn.wikidot.com/about-the-scp-foundation)和[本作世界观](worldbuilding.md)：交班记录只写观察得到的事，不给影子和瓷猫安上未经证实的身份。
