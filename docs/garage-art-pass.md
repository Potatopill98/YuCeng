# 《余层》第二关 · B1 停车库第一轮
2026-12-15。只更新 backroom，不含 letgo、旧地铁关或新发行包。

## 更新
- 入口与排水泵共用「03」编号，泵柜加 03 / P1–P3 工业设备铭牌。保留原有灯光、湿轮印、车灯和危险预警。
- 排水沟的 442 个黑色齿槽从完整方盒改为两排共享的静态顶面网格；这一部件 5,304 → 884 三角形，不再投影。保持轮廓、材质和物理规则。水位稳定后停止重复传着色器参数，过渡照常。
- 新文件 garage/art.gd 集中管理设备标牌与齿槽，用 garage/level.gd 接入。

## 验收
Godot 4.7.2、RTX 4060 Laptop、Vulkan Forward+、1280×720。隔离副本同机位对照，7 个机位分别预热后取 36 帧中位数。泵房可见三角形 67,882 → 63,532，闸口 64,712 → 59,850。画面增加标牌后绘制次数略增，GPU 帧时有涨有跌，没有验证整体 FPS 提升。
- 第二关撞车、重试、排水、收费放行、出口、检查点和联机包往返均通过；第一关办公室回归通过。未做真人多机试玩。
- Godot 打开本项目并 F5，主菜单按右方向键切到 B1，再回车。

## 参考
- [《8号出口》](https://store.steampowered.com/app/2653790/The_Exit_8/)：用正常的公共导视衬托异常。
- [《The Complex: Found Footage》](https://store.steampowered.com/app/1942120/The_Complex_Found_Footage/)：保留暗部、纵深和局部光源，不照搬布局或资产。
- [Godot GitHub 程序化静态网格](https://github.com/godotengine/godot-docs/blob/master/tutorials/3d/procedural_geometry/index.rst)：生成可复用的静态部件。

原脚本：docs/backups/2026-12-15-garage-art/level.gd.before.txt。后续优先测开灯时的最慢机位，不先削掉安全提示和气氛。

## 本轮写回基线

- garage\level.gd SHA256：084BC766077CBE958CB55DC8777F8FD29E2A025BFB1A4417C2B90A604F69C0C7
- garage\art.gd SHA256：D0B1686E9C0B97806730CFF0920C97461E2DF0E6A935B1CEB1D617A7F95715BD
- garage\traffic.gd SHA256：A915926D3AFB6D9D45B24B83957EF3174AD5A048F5334BA72C12276ADA75DB9A
- garage\effects.gd SHA256：F7AD9B16961908193359DAAA941A9FCE85B39E6D745BC24953A36007A1BCA8B4

## 后续验收

当前基线见 [第二轮暗部与车灯性能](garage-dark-pass.md)，覆盖本页旧的基线哈希。
