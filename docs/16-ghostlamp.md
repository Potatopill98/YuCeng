# 第十六关独立原型 · 空场灯

Godot 4.7.2，原工程 0.18.5，直接运行 [ghostlamp/theatre.tscn](../ghostlamp/theatre.tscn)。**单人预览，未接主菜单、正式选关、存档、联机和发行包。** 共享原工程的工装、手电、画质和手柄读数；不改其他章节。

## 岭川市工人剧场

检修员站在台唇。背后七排红椅，没有观众，几件外套还搭在椅背上。台边立牌写着“散场后　请勿入座”。

台口的移灯台还通着电。左边一条铜标亮，右边的两条不亮。横移吊灯，亮起来的换了边；再把整面带窗的木布景推远。两处脚标同时接到光，配重下沉，换景桥升平，栏杆收下。

走进侧幕，面前一把空椅。地灯把椅背和扶手照在白幕上。停下来看看，椅背上方慢慢多出一顶帽子。地灯熄灭，椅影随之消失，人影却还坐着。过了一会儿，它撑着扶手站起来。椅垫上始终没坐人。

**能确认的只有这组变化。** 没给幕上的人起名，没有把工号和影子对应，也不能拿它证明有几人到岗。交班口一直开着，路过的人可以错过这件事。没有看到站立的影子，结算就只提示到了交班口。

## 操作与退路

- 键鼠：WASD 走，鼠标看，空格跳。到台前铜角内按 E 握柄。A/D 左右移灯，W/S 前后推景，E 或空格松手。F 手电，B 切换工装视角，F2 切画质，F3 切中英文，Esc 暂停。暂停或结束后 R 重来，Q 返回。
- 手柄：左摇杆或十字键移动与调灯，右摇杆转头，X 握柄或松手，A 跳，Y 手电，RB 视角。Start 暂停；暂停时 B 继续，A 重来，查看键返回，Y 画质，LB 语言。结算后 A 重来，B 返回。
- 解法仅供调试：从初始状态握柄，D 推一格，等手柄落槽后 W 推一格；初始站位只有左边亮，并非自动解开。只要还没锁住，走错方向、松开手、重新操作都能退回。按着前进接近后抓握不会顺手推错一格。进入操作区压低手持灯，不挡住控制台上的实物标记。
- 两格光稳住 0.64 秒，机构自锁。桥面从坑底升到台面用 2.27 秒，随后栏杆降下约 1.04 秒。回到控台、倒走、关手电都不会把人卡在桥上。一条与两条标识在布景、脚标、控台上成组出现；不靠红绿、提示音或闪光。
- 到脚印附近面对椅子，停约 0.47 秒才有后续。灯罩慢慢合拢，1.63 秒时低灯确实关闭，2.14 秒才开始起身，3.72 秒站定。不锁镜头，不改玩家坐标，不把演出当作开门条件。从椅前向左走，过衣架，进入写有“交班口”的亮廊，跨过地上两道铜线结算。

## 实现

- [truck.gd](../ghostlamp/truck.gd) 的实心布景有两个真开口。吊灯横移五档，布景纵移三档。每个脚标三条射线，三条都能穿过才算亮，不按档位编号给答案。角色和个人手电不参加布景遮挡。装置运动时更新、落槽后补查一次，静止复用结果。[sizing.gdshader](../ghostlamp/sizing.gdshader) 用同一厚度、开口和灯位作局部投光近似。
- [venue.gd](../ghostlamp/venue.gd) 只用于离线布置。[house.scn](../ghostlamp/house.scn) 87,484 字节，固化 4,048 个盒件、797 个圆柱件、54 个场景碰撞件及 15 组双语牌。七批固定实例共 77,520 个浮点值，实际入场才把数据送进实例缓冲；没有每帧重造剧场。加上可动部件和幕布，布景侧共 4,184 个盒件、897 个圆柱件、27 个渲染批、62 个碰撞件；不含工装和字体，不是整帧绘制调用。
- [chair.gd](../ghostlamp/chair.gd) 的椅子用于建模、遮挡检验和投影。[print_shadow.gd](../ghostlamp/print_shadow.gd) 离线生成 768×672 三通道遮罩，红存椅影、绿存上衣、蓝存下肢。[chaircloth.gdshader](../ghostlamp/chaircloth.gdshader) 保持脚下锚点，向膝部内收、身体前倾、手臂借力，腰与衣摆共用抬升量。只有椅影跟随低灯熄灭。主角自己的手电仍能照路，但不会重新点亮低灯。无二次视口、实时全场镜面或新增全场动态阴影。
- [print_sound.gd](../ghostlamp/print_sound.gd) 离线合成 11 个原创单声道音效，随轮轨、脚标、绞盘、落闸、衣料等实体位置播放。测试核对触发次数和暂停恢复，不把 Dummy 输出当作真人试听。
- 后续若接多人，需要同步抓握归属、光路判定、升桥时序及各人是否看见幕后变化。当前没有这些同步或跨网测试。

## 参考

- [后室中文维基 · Level 156](https://backrooms-wiki-cn.wikidot.com/level-156)：只借鉴剧场与幕后空间的日常熟悉感。岭川工人剧场、双脚标控台、换景桥、空椅演出为本关原创。
- [SCP 中文站 · 事故记录、目击采访与个人记录](https://scp-wiki-cn.wikidot.com/incident-reports-eye-witness-interviews-and-personal-logs)：将目击现象与身份推断分开。
- [Playdead · The Lighting of INSIDE](https://blog.playdead.com/articles/the_lighting_of_inside/lighting_of_inside.html)：参考光与影分层、把计算放在关键区域的思路，不使用其资产、原场景或故事。

## 复核

从工程根目录运行，APPDATA、LOCALAPPDATA、TEMP 与 TMP 指到独立的 E 盘测试目录。图形回放另设 GHOSTLAMP_QA 为 E 盘截图目录；无 HUD 只隐藏画布层，第一人称和物理响应保持原样。

~~~
godot --headless --path . --quit-after 45 res://ghostlamp/theatre.tscn -- --ghostlamp-low
godot --headless --path . -s res://ghostlamp/test_archive.gd
godot --headless --path . -s res://ghostlamp/test_rules.gd
godot --headless --path . --fixed-fps 60 -s res://ghostlamp/test_optics.gd
godot --headless --path . --fixed-fps 60 -s res://ghostlamp/test_route.gd -- --ghostlamp-test --ghostlamp-low
godot --path . --rendering-method forward_plus --rendering-driver vulkan --audio-driver Dummy --windowed --resolution 820x540 --fixed-fps 60 -s res://ghostlamp/test_route.gd -- --ghostlamp-test --ghostlamp-low --shots --no-hud-proof
~~~

- [规则](../ghostlamp/test_rules.gd)：按 15/24/30/60/90/120/240 不同步长做 15,696 项检查，全部通过。检查掉头错过演出、熄灯前不站起、先平桥后收栏，以及长按不误过正确槽位。不同时间步长不是硬件帧率测试。
- [光路](../ghostlamp/test_optics.gd)：15 个档位组合与 167 个中间位置和独立的射线穿板计算相符。加上初始位置共 1,098 条实测光线，静态重复 400 次没有再发射；双脚标稳定点只有一个。[固化检查](../ghostlamp/test_archive.gd)：7 批、77,520/77,520 个数值可完整读回。椅影遮罩与实际椅件的物理射线比对 7,051/7,052 个采样一致，1 个点不同。
- [场景回放](../ghostlamp/test_route.gd)：移动、跳跃、握柄、调位、转头通过引擎键鼠或模拟手柄事件完成，不写玩家坐标、朝向、碰撞或关卡状态。额外验证失焦时由测试直接调用失焦回调。五条无头回放 183/183，包含隔空握柄失败、跳不过栏、走错方向重调、桥上反向输入、实穿门槛、结算及重启。以下是脚本模拟时间，不是初次试玩时长。

| 无头回放 | 附加参数 | 路程 / 模拟秒 | 检查 |
|:--|:--|:--|--:|
| 键鼠看演出 | `--ghostlamp-low` | 38.42 米 / 22.10 | 29 |
| 键鼠误操作和折返 | `--reverse --ghostlamp-low` | 73.04 米 / 40.83 | 49 |
| 英文模拟手柄 | `--pad --ghostlamp-en`，不带低档参数 | 38.42 米 / 23.98 | 29 |
| 中文模拟手柄折返 | `--pad --reverse --ghostlamp-low` | 73.04 米 / 45.13 | 49 |
| 没有停步的直穿 | `--stride --ghostlamp-low` | 38.42 米 / 17.60 | 27 |

- 最终低档无 HUD 复核：RTX 4060 Laptop，Vulkan Forward+，820×540，3D 缩放约 0.778。图形输入回放 34/34，1,238 个采样，38.42 米 / 模拟 20.98 秒。A–E 是站位与点亮，F–G 是护栏与桥，H–K 是空椅、坐影、灯灭与起身，L–M 是侧廊和交班口。M 停在门外，真正跨过铜线、结算、再按 R 重来见日志后续检查。13 张截图整帧绘制调用 13–70 次；没有另测 3050/3060、真实手柄或跨网。
- 第一轮发现起身时衣摆和腿之间露白。已改为膝部伸展与腰线连续位移，另在九个真实渲染姿态从右小腿至胸口各测 43 个点，最高亮度 0.0841，低于漏光检测阈值 0.209。另给推景手柄换上独立的倾斜铭板，避免低档看不清 S。

只在编辑固定层后，用 `godot --headless --path . -s res://ghostlamp/print_venue.gd` 重烘；如果改了椅子几何或灯位，另重跑 `print_shadow.gd`，再跑光路与回放。声音源修改后单独运行 `print_sound.gd`。正常游玩不执行以上烘焙脚本。

