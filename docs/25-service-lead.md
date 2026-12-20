# 25《多出来的一段》｜人防廊单人开发预览

直接在原工程运行 [servicelead/preview.tscn](../servicelead/preview.tscn)。本机独立入口为 `E:\GodotProjects\Backroom_Chapter09_QA\servicelead-1017\Preview-Chapter25.cmd`，带 `--verify` 运行无头回放。仅单人预览，尚未接正式选关、连续剧情、存档、联机或已发行包。未改原菜单或旧关。

## 走法

1. 面前是红色线盘。按 E / 手柄 X 取下三角标记的巡检灯，转身，走到另一头的同形灯座。黄线会沿黑色护圈贴住柱面。朝灯座走时，从甲柱左侧、乙柱右侧穿过去最省线。
2. 绕远了可以沿原路退回，线会逐段从柱上松开。线绷紧时有止动声和短提示，不能向外硬拽。进了交灯范围仍短线时，灯座卡扣弹回，显示到灯座还差多少。按 R / LB 把灯沿现有线从远处收回；走回红盘可重拿。没有伤害、扣分、强制回出生点或隐藏计时。
3. 按 E / X 交回灯后走右侧卷门，绕过背墙，按右转口平视可见的「交班」牌走过白线。玻璃柜不用按键，不必等演出。
4. WASD / 左摇杆或十字键移动，鼠标 / 右摇杆转向，空格 / A 跳，F / Y 手电，B / RB 切换肩后，F1 / 右摇杆按下切提示。Esc / Start 暂停，暂停中 F2 / Y 切画质、F3 / LB 切语言、R / A 重来、Q / 查看键回原菜单。通关后 R / A 重来、Q / B 返回。本关偏好不写盘。

## 为什么让线先绷紧

走廊里的线不会凭空多出一截，玩家先亲手证实了这件事。交灯后，灯仍是冷的，门照常升起。灯座上方的玻璃柜里，两枚铅封没有挪动，左边的旧弯也没动，右侧原本平直的一段却慢慢垂下 0.548 米。玩家已经能走了，这时多看一眼才有机会发现矛盾。

场内事实仅限于总务处的人防廊、巡检灯、交班手续和上述可见变化。交灯前和伸长完成后，都必须把两枚铅封和两弯所在的位置同时置于视野内、无遮挡，各连续至少 0.26 秒，结尾才记述异常。背过身或直接离开只记交灯。没有为 047 指认身份，也没有说明这段线来自哪里。它不是现实设备说明。

[EA《Unravel》商店介绍](https://store.steampowered.com/app/1225560/Unravel/)给出的启发是让一根看得见的线参与环境互动。这里改成了送灯时的限长和封存后的异常，不搬角色、场景或素材。[后室中文维基 Level 0](https://backrooms-wiki-cn.wikidot.com/level-0)用于参考重复空间与持续底噪；[SCP 中文站介绍](https://scp-wiki-cn.wikidot.com/about-the-scp-foundation)用于参考将异常作为独立观察对象。岭川市、路线、规则、演出均按本作创作。

## 实现与成本

- [线路](../servicelead/tendon.gd)计算腰间导向点至固定卷盘的平面折线。两根实体圆柱半径 1.92 米，按 36 边外切近似，保留实际接触次序和整圈缠绕，反走逐步消去。线长 22.52 米。短路 22.154 米；只错甲或乙均为 23.189 米；两柱全绕远为 26.049 米。试探路径复制接触点，不能靠反复尝试偷放余线。交灯按实际灯座而非脚下、镜头或手的距离结算。跳跃和切视角不加线。手中灯的短尾是表现用的预留软段，不是额外的可用长度。
- [控制](../servicelead/attendant.gd)与[状态](../servicelead/level.gd)只管理一盏灯：线盘、取下、手持、沿线收回或交灯、入座。护栏和闸门有真碰撞。静止时不更新线段实例；封样只在变化期更新。使用有限个线段，不做逐帧软体仿真。
- [离线烘焙](../servicelead/freeze.gd)输出 [vault.scn](../servicelead/vault.scn) 41,060 字节，SHA-256：`EF8AC44747E6A1A201F9EA2E972CD8C4881D14F25D3D97D5F590C4CDAFF89D67`。1,733 块板件、1,257 件柱状件、1 片玻璃共 15 批，25 个碰撞形状、18 块双语标牌、12 个无阴影光源。小件用 10 切面，大柱保留 36 切面。入场上传每批一次，之后仍需正常绘制。整套 servicelead 目录 26 文件共 611,540 字节，含源码、测试和声库。
- [原创建模音效](../servicelead/soundbench.gd)离线代码合成，不是实物录音。9 段 22.05 kHz 单声道 PCM，原始负载 518,438 字节。收回时声音跟随灯；手柄测试为模拟按键和摇杆，声音为调度、PCM 和 Dummy 驱动核验，未经实体手柄或真人耳听。

## 复核

项目根目录，Godot 4.7.2。以下为本关入口，不是整游戏性能跑分。

~~~text
godot --headless --path . -s res://servicelead/test_tendon.gd
godot --headless --path . -s res://servicelead/test_asset.gd
godot --headless --fixed-fps 15 --path . -s res://servicelead/test_route.gd -- --sl-test --sl-low --sl-close --sl-voices --trial --retry --clean --exit --sound-probe
godot --headless --fixed-fps 15 --path . -s res://servicelead/test_route.gd -- --sl-test --sl-low --sl-close --sl-voices --trial --retry --sl-en --pad --far --exit --sound-probe
godot --headless --fixed-fps 30 --path . -s res://servicelead/test_route.gd -- --sl-test --sl-low --sl-close --sl-voices --far --away --sound-probe
godot --headless --fixed-fps 60 --path . -s res://servicelead/test_route.gd -- --sl-test --sl-low --sl-close --sl-voices --close-now --sound-probe
~~~

- 限长与回绕 40,970 项，库存、几何和碰撞 86,323 项，全过。无头键鼠 62/62；模拟英文手柄 59/59；转头错过异常 24/24；收线中模拟关闭 5/5。覆盖两种单错、双错、反走、按住不重复、收回时暂停、重开、失焦与断开手柄。灯座正面外，向左偏 0.826 米并比正面多走 1.12 米、向右偏 0.944 米也可正常交灯。两种单错走到手可及的位置仍各差 0.669 米；双错实停 22.5199 米。
- 首次显卡回放发现 F1 关闭提示时两帧旧字，保留失败记录。修为开关当下刷新，未放宽断言。同时延长左袖、改浅色缠带、提高黄线掠视亮度。Windows RTX 4060 Laptop、Vulkan Forward+、820×540 低档，内部比例约 0.778，固定 15 更新 / 60 物理，Dummy 音频。重跑 62/62，4,798 物理步，17 张图中整帧 18–55 次绘制、108,634–114,768 个图元。封样交前、入座、下垂、结束四图同角。交班牌后移至右转口、面向来路，再验 62/62，4,778 步，4,526 步无提示，含折返重试共行走 219.11 米。两次游戏输入回放都未直接写角色坐标或强行设置演出进度。不能据此推断真人游玩时间、硬件帧率或 3050 / 3060 实机表现。
- 退出限制：已验证重开及退出释放本关灯与声源、Esc/Q 回 `office.tscn` 恢复原缩放、抗锯齿和关窗策略；旧标题停留 3.561 实秒后 Esc/Enter 正常退出，进程码 0。**不是零告警**：图形版 verbose 仍列 3 个原菜单 WAV（`sound/air.wav`、`sound/ballast.wav`、`sound/pulse.wav`）和它们的 3 个播放实例。另有 Vulkan 层清单查找警告。仅加载原菜单的独立无头对照，原状不播三轨时无该告警，单独重现三轨播放时出现相同 6 实例、3 资源。未列本关资源。没有改动原菜单，没有验证标题加载后的快速退出，也不宣称解决旧告警。
