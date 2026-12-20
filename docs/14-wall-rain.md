# 第十四关独立原型 · 墙里下雨

入口：[wallrain/street.tscn](../wallrain/street.tscn)。Godot 4.7.2，原项目 0.18.5。单人原型，不占原有选关、主线进度或联机编号。**没有写进发行包。** 试玩时直接运行这个场景即可。

## 在岭川过一场雨

家属院的值班窗借雨鞋。铁丝玻璃外有一排住家，窗上的雨水在淌，声音却从廊内来。先从信箱和旧自行车旁走过，两块浅地砖都能踩：右边是水花和淡色砂印，左边有橘白条纹棚，鞋印是深色的。附近的把手和路面也用这一套对应关系。

1. **移棚。** 初始遮住左边，值班窗真能走进去。借用牌写这一班领了一双雨鞋。要往内街去，回到右把手后的地框按 E。旧路收栏、放板，条纹棚横移，新路抬平后才放行。可以回来拉左把手，原路没有消失。雨下着也能站住，不掉血、不倒计时、不会被弹回入口。
2. **翻棚。** 后巷的屋顶没漏。右手边破开的砖缝向内喷水，水冲过栏杆，积在低处。把手后立着「翻棚」铭牌，到右侧的把手处按 E，屋顶下的棚板翻到墙边。三道水线截在挡板上，原来落水的地方不再溅水。踏板升到地面后可一直走，也能原路返回收棚。
3. **看脚下。** 踩近干道后停一下。自己鞋底的印子不再增加，稍远的另一串却没有停。顺着它走，脚印爬到了原本应该能通行、现在贴满瓷砖的墙上。还鞋口就在旁边。左边收水垫的浅绿色包边接进交班口，左转走过通道末端的双线才算离开。正常速度不停步也不必等动画。
4. **能核实的只是顺序和花纹。** 玩家鞋底和另一串印迹共用同一块磨损鞋底，后跟缺了一角。值班窗的发放数是牌上写的，不等于人数。现场没有额外队员，没有给任何既有人物定身份，亦没有证明墙后是什么。

## 操作

- 键鼠：WASD 行走，鼠标转头，空格跳，E 拉把手，B 切换工装视角，F 手电，F2 低档，F3 中英文，Esc 暂停。暂停或结束后 R 重试、Q 回原工程主菜单。
- 手柄：左摇杆或十字键行走、右摇杆转头、A 跳、X 操作、Y 手电、RB 切换视角、Start 暂停。暂停后 B 继续、A 重试、查看键返回、Y 画质、LB 语言。结束后 A 重试、B 返回。
- 不要求精确瞄准、颜色辨认、定时按键或听声判断。实体栏杆、棚板、干湿形态、现场标牌和短提示都可单独辨别。失焦自动暂停，重开清空本轮鞋印和机构状态。

## 实现与边界

- [runoff.gd](../wallrain/runoff.gd) 管理三处踏板和护栏的互锁、玩家接触面及印迹节奏；[arcade.gd](../wallrain/arcade.gd) 让两端栅栏和踏板的碰撞盒随可见结构移动。操作位离通道有足够退距，机械过程不冻结操纵。开口与板面均用物理查询复核，另有行进、起跳撞栏、回撤和重开回放。
- [gutter.gd](../wallrain/gutter.gd) 只在翻板角度变化时计算三条短抛物线与有限宽度棚板的首个交点。雨丝、水线和溅滴是有限实例和着色器，并非流体模拟。[weather.gd](../wallrain/weather.gd) 最多留 26 枚自己的鞋印，另一串固定上限 22 枚。水淹掉的踏板不会留一排浮空脚印。
- [shell.gd](../wallrain/shell.gd) 和 [residents.gd](../wallrain/residents.gd) 将建筑、居民用品、横移部件分别按固定组件合批。每次入场建立一次，不逐帧建模。窗外楼灯为视差材质，地面灯光反射用局部解析近似，无第二摄像机、反射视口或投影阴影灯。低档保留出水线、溅落点和鞋底，只隐藏次层雨丝，用原项目的预览缩放。
- [bake_tread.gd](../wallrain/bake_tread.gd) 离线固化一张 120×224 鞋底灰度图。[bake_audio.gd](../wallrain/bake_audio.gd) 固化 8 个原创单声道采样，合计 405,503 字节。雨声来自廊内三处声源，干步、浅水、扣件、滑轨、铰链和停板由机构或真实走动触发，另一串脚步复用同一鞋底响声。没有导入外部场景或声音。
- **多人仅是未来提案。** 需由主持端锁定操作位、确认所有队员都离开活动板，再广播板面、开口、棚角及已经出现的印迹，不给目击现象创建“玩家”。本关未接入联机、救援、存档或主线跳转。

## 构思参考

- [后室中文维基 · Level C-1317](https://backrooms-wiki-cn.wikidot.com/level-c-1317/noredirect/true)：参考潮湿白砖、灰雨和熟悉住所带来的压迫感。这里的雨从家属院墙缝横着进廊，玩家主动移棚过水，而非沿用原页的居室、人物或事件。
- [SCP 中文站 · 事故记录、目击采访与个人记录](https://scp-wiki-cn.wikidot.com/incident-reports-eye-witness-interviews-and-personal-logs)：只参考记录与目击分开核对的组织方式，留出“领了几双”和“谁走过”之间的空白。
- [Elissa Dukes / Bandai Namco 在 PlayStation Blog 介绍《小小梦魇 II》医院](https://blog.playstation.com/2020/10/23/a-first-look-at-little-nightmares-iis-hospital/)：从熟悉设施与日常用具的异常联系得到启发。本关以信箱、自行车、借伞处和还鞋口维持生活尺度，不采用其角色、追捕或手电定身玩法。未复制参考作品中的具体场景、对白或素材。

## 可复核命令

在工程根目录使用对应版本的引擎；脚本输入回放不直接改玩家坐标、机关或关卡进度。

```
godot --headless --path . --quit-after 60 res://wallrain/street.tscn
godot --headless --path . --script res://wallrain/test_rules.gd
godot --headless --path . --fixed-fps 60 --script res://wallrain/test_route.gd -- --wallrain-test
godot --headless --path . --fixed-fps 60 --script res://wallrain/test_route.gd -- --wallrain-test --stride
godot --headless --path . --fixed-fps 60 --script res://wallrain/test_route.gd -- --wallrain-test --reverse
godot --headless --path . --fixed-fps 60 --script res://wallrain/test_route.gd -- --wallrain-test --reverse --pad --wallrain-en
godot --headless --path . --fixed-fps 15 --script res://wallrain/test_route.gd -- --wallrain-test --reverse --wallrain-low
```

- 机制 30,916 次检查通过，覆盖 15、30、60、120 步/秒、横雨逐角度截流、开口时机、足迹、循环音频与着地条件。
- 无头正线 46/46，连续行走 43/43，多次收放棚、绕去值班窗、试跳湿道的回访 81/81，同路线英文模拟手柄和低档每秒 15 个渲染帧各 81/81。常规路线 63.28 米；回访路线 188.94 米。连续行走用 25.72 秒，常规 31.30 秒，含反复开合及回访的路线 87.95 秒。以上是脚本模拟时长，不是玩家首通记录或真实硬件帧率。每种关键状态检查 63 处实际栏杆及地面碰撞。
- 统计包括 1,725 个盒件和 525 个柱件，35 个实例批次，69 个场景碰撞盒。文字、角色、独立水线等另算；这些数字不能当总绘制次数或实际性能收益。

### 最低档实拍记录

- 在 RTX 4060 Laptop 的 Vulkan Forward+ 上，通过场景入口和普通输入走完全程。预览窗口 820×540，3D 缩放 0.778。第一人称连贯画面中，右墙三道斜水遇翻板改变落点；人物停住后另一串仍向封墙延伸。脚步事件共 89 次，另一串 22 次，其中 9 次发生在角色站定时。
- 有界面时拍摄完整顺序 A–K，再将「翻棚」牌从底座移到横杆后方、在交班口铺上收水垫。末次复拍只关闭测试场景的文字层，仍用同一条正常输入路线、同样的站位和镜头，不隐藏手部或手电。E、F 是翻板前后；I 是还鞋口与封墙，K 是左转后的真正出口。
- 复现最后一组需把 APPDATA 指到 E 盘临时目录并在项目根目录运行：

```
godot --path . --resolution 820x540 --rendering-method forward_plus --rendering-driver vulkan --audio-driver Dummy --fixed-fps 60 --script res://wallrain/test_route.gd -- --wallrain-test --wallrain-low --shots --no-hud-proof
```

- 这次无界面回放 46 项检查通过。E/F/I/K 各自截帧的总绘制调用为 38/40/23/20。切换质量档时引擎有一项警告：场景关闭 2D 内容后不需要 2D MSAA，正常界面的整轮回放无此提示。这些固定步长、静帧与渲染统计不能换算成实机帧率。未实测 3050、3060 或其他显卡；低档实拍使用 Dummy 声音驱动，验证的是音频资源与播放触发，不代表真人试听。
