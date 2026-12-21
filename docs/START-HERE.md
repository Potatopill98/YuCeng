# 《余层》接手手册

先读 [项目入口](../AGENTS.md)和[全局系统与玩法规则](gameplay-rules.md)。本页维护现场范围和操作方法。任务顺序按用户当前指定，旧阶段排期仅供追溯。

当前维护的是 Windows 原工程 `E:\GodotProjects\backroom\project.godot`，Godot 4.7.2，源工程目前 0.19.0，实际入口 `res://office.tscn`。不要打开 Let's Go、旧《余层》发行包、早期 QA 目录或云端灰盒代替原工程。目录名不等于项目身份；每次核 `project.godot` 的名字、版本、入口和本轮待改文件的哈希。若有人指定另一个云工程，先核它确实是这份维护中的工程，不向相似名字的灰盒同步。工程版本之后可能变，不硬覆盖不同哈希的同名文件。

## 接手步骤

先区分原型和正式接入。用户提出加入关卡即执行[正式关卡交付](gameplay-rules.md#正式关卡交付)，将单人、局域网和公网联机列进同一任务。下方索引只记录现状。

1. 核 [章节目录](../office/chapter_catalog.gd)、[逐关证据](campaign-audit-30.tsv)和相关关卡设计。使用菜单编号和名称，旧资料中的楼层 00 对应第 1 关。旧包、原型、测试报告保留当时范围。
2. 按[代码职责与变更流程](code-ownership.md)确认路径、并行修改和哈希。涉及剧情、美术、玩法、声音或文字时同时读[世界观](worldbuilding.md)和[线索](clue-map.md)。
3. 运行游戏前完成下方隔离预检。从实际主菜单按 L 选择目标关卡和支持的模式。记录首次动作、下一目标、误操作与恢复，避开用户正在使用的编辑器、窗口和显卡。
4. 按[统一验收清单](campaign-quality-30.md)记录相关正反例与未测项。合入、复验及清理按[职责地图](code-ownership.md#临时分包与合并后的清理)执行。游戏有变更时更新相应证据。

## 现有范围与关卡索引

第 1 关是共享体验基准。第 1–3 关保留原有玩法，承担回归，可按任务修复或接入共享能力。第 4–10、12–30 关按需求逐关优化，不自行新增章节。以下保留各关验收重点，不指定开工顺序。

| 显示关卡 | 关卡重点 | 交给谁也不能丢的验收点 |
| --- | --- | --- |
| 4《末班回执》 | 首个任务明确接到南闸与后续真实地点；撤除地下候车室无用的剪影/重影，增加来自场景的压迫 | 首次玩家不用读攻略也知道下一动作；不因去视觉噪声删掉票据因果、预警或复核员 |
| 5《借影场》 | [露天电影](chapter05-playthrough.md)先用身影对齐两张底片，取工装返院后躲快门、追移动轮廓 | 房主按玩家身份计时，个人过帘，队友可原地施救。R6 更新了 1–8 关房间标识，不能与 R5 混用 |
| 6《早班已到》 | 改造总台/接通信号的教学顺序，让玩家先在低风险处看懂一条，再进机房做变体 | 玩家能说清目标、送端/收端与失败原因；保留后段压力，不靠把谜底直接贴屏幕过关 |
| 7《铃停以后》 | 按原木头人规则重审预兆、停步判定与失败节奏 | 玩家知道听到/看到什么要停；正例、失误、同伴状态三种都验；别无依据改成另一套玩法 |
| 8《样本离位》 | 保留实验室与逃亡辨路。[路段](../runout/route.gd)、[机关](../runout/machinery.gd) 和 [权威规则](../runout/service.gd) 目前已包含跳杆、滑管、隔离闸、横风、传送带、单向帘和终门。先确认旧机关原样通过，再补能改变决策的变化，不重做已有过闸或冲板 | 新机关有实物、声光预告和能记住的规则；不叠倒计时，不靠随机必死；单人和既有多人分开核 |
| 9《换气层》 | 08 回执继续或按 L 直选，01 换向、02 停机，沿三塔风桥前往 03 | 单人可恢复进度，联机验证落水救援、房主转场和共同撤离，见[交互与验收](chapter09-handoff.md) |
| 10《镜中加演》 | 第九关回执继续或按 L 直选，全程无地图。空座席躲巡逻伪人、Tab 查票背，回廊辨场次、停电逃离、照更衣镜 | [关卡说明](../mirror_show/README.md) · 组队由房主从第九关带队续入。星镜、座号和停电同步，倒地可救，全员倒地重试本幕。联机在本关结算。 |
| 12–30 | 逐关读现有设计，重写拖沓或只像演示的部分；每关有一个真实不同的求生动作，并用统一 UI、文字和置景承托 | 要有目标→低风险看懂→压力下再用→失败可恢复→过程演出和实物退场。按关记录证据和缺项 |

当前共 29 个选项。1–10 可选单人及 2–4 人房间。各模式的实测范围见[逐关证据](campaign-audit-30.tsv)。12–30 保留原编号，供单人开发试玩。选关索引由 `office/chapter_catalog.gd` 查询，不能用关号减一。新第十关使用镜宫场景，原下架关卡没有恢复。

## R12 联机入口与排查

以主菜单右下角 **0.19.0 R12** 区分同版本号的旧包。只有房主选关，创建成功后直接进场。客机从任何选关位置输入 8 位房间号或局域网 IPv4。[统一接入规则](gameplay-rules.md#正式关卡交付)适用于所有正式关卡。第 6 关的电话版在默认单人和兼容局域网使用，公网仍走旧版。不要用单人路线代替公网验收。

| 情况 | 首先核对 | 下一步 |
| --- | --- | --- |
| 同网入房失败 | 全队按 Tab 切到局域网，检查房主 Esc 菜单中与队友同网段的 IPv4 | 入房先试 UDP 28448，约 1.5 秒后可尝试 TCP 28448。客机按 F8 看实际线路。设备互访被隔离时换公网建房 |
| 公网邀请显示「仅同网」 | 房间号服务可用，但公网 UDP 注册尚未完成 | 同网队员可尝试加入。跨网等注册恢复或更换房主。公网模式不会自动切换到局域网 TCP |
| 已进房但操作滞后 | 记录房主和客机网络、F8 线路、输入回执、快照抖动和位置误差 | 同一房主重复对照各条线路，分开记录入房耗时、移动响应和交互确认。可选[小队专属中继](guangzhou-relay.md)，未部署公共专属节点 |
| 过关后掉队 | 第 8 → 9 关更新公网房间号，第 9 → 10 关沿用房间 | 由房主确认继续。先核对当前邀请和构建，再按房主 Esc 显示的号码重新加入 |

回归从 [房间状态测试](../tests/room_join.gd) 和[办公室测试](../tests/office.gd)开始。随后验证异关入房、满员拒绝、退出补位、转场与返菜单。第 9、10 关同时覆盖程序入口和导出包。历史 R5 记录见[公网与退出验收](room-r5.md)，R11、R12 的线路和验证条件见[远程联机实测与限制](wan-latency-0190.md)。四台独立设备、跨运营商长测和完整十关联机仍需另验。

专项记录可查[第 5 关全线审查](chapter05-playthrough.md)、[第 6 关重置](chapter06-reset.md)、[第 8 关追逐](chapter08-chase-reset.md)、[第 9 关扩建](chapter09-floodworks.md)及[实测范围](chapter09-acceptance.md)。从第八关转场时由房主确认。同机双进程已验证局域网和公网房间号转场，异地双网待验。

## 本地操作与记录例

先开一个只给测试用的 PowerShell，再运行下面的预检。它只确认工程和 `user://`，不会启动关卡。若输出没有 `PROFILE_OK` 或退出码不是 0，不许进游戏；先修隔离。后续回归沿用同一个 PowerShell 的隔离环境，或者在新进程里照样重设；测完关闭这个 PowerShell。

```powershell
$root = 'E:\GodotProjects\backroom'
$engine = 'E:\GodotTools\Godot_v4.7.2-stable_win64_console.exe'
$qa = Join-Path 'E:\GodotProjects\Backroom_Chapter09_QA' ('handoff-' + [Guid]::NewGuid().ToString('N'))
$qa = [IO.Path]::GetFullPath($qa)
Set-Location -LiteralPath $root
Select-String -LiteralPath .\project.godot -Pattern 'config/name|config/version|run/main_scene'
foreach ($name in 'app','local','profile','tmp') {
    New-Item -ItemType Directory -Path (Join-Path $qa $name) -ErrorAction Stop | Out-Null
}
$env:APPDATA = Join-Path $qa 'app'
$env:LOCALAPPDATA = Join-Path $qa 'local'
$env:USERPROFILE = Join-Path $qa 'profile'
$env:HOME = $env:USERPROFILE
$env:TEMP = Join-Path $qa 'tmp'
$env:TMP = $env:TEMP
$env:YUCENG_QA_ROOT = $qa
@'
extends SceneTree
func _initialize() -> void:
	var expected := OS.get_environment("YUCENG_QA_ROOT").replace("\\","/").to_lower().trim_suffix("/")
	var user := ProjectSettings.globalize_path("user://").replace("\\","/").to_lower()
	var src := ProjectSettings.globalize_path("res://").replace("\\","/").to_lower().trim_suffix("/")
	if src != "e:/godotprojects/backroom" or not expected.begins_with("e:/godotprojects/backroom_chapter09_qa/handoff-") or not user.begins_with(expected + "/app/"):
		printerr("PROFILE_REFUSED ",src," ",user)
		quit(3)
		return
	print("PROFILE_OK ",user)
	quit()
'@ | Set-Content -Encoding utf8 -LiteralPath (Join-Path $qa 'profile-check.gd')
$log = Join-Path $qa 'profile.log'
& $engine --headless --audio-driver Dummy --path $root --script (Join-Path $qa 'profile-check.gd') --quit-after 90 --log-file $log
if ($LASTEXITCODE -ne 0 -or -not (Select-String -LiteralPath $log -Pattern '^PROFILE_OK ' -Quiet)) { throw '隔离配置没有通过，停止测试' }
```

预检通过后，才在这个隔离进程环境启动该关自己的回归脚本；图形验收在空闲时由相同隔离环境启动游戏窗口，从真实主菜单用键鼠玩。不要从已经打开的日常编辑器随手 F5 做可能读写档的测试。若需 F5，在通过同样隔离验证的专用编辑器里操作。共享源码范围这样核对（先捕获、后合并、最后原入口回归）：

```powershell
.\tools\check_change_scope.ps1 -Capture -Manifest (Join-Path $qa 'before.json')
# 原工程合并后、运行引擎前；替换示例白名单为这次实际文件
.\tools\check_change_scope.ps1 -Manifest (Join-Path $qa 'before.json') -AllowPath 'airwell/shift.gd','office/airwell_transfer.gd'
```

更新同一条交接记录，按以下字段填；没有证据写未验，别把临时路径当交付：

`关号和名称｜问题、下一步｜已拥有的相对路径｜版本和 SHA256｜原入口操作顺序｜正例/反例和结果｜所用硬件、模式、已知未测项｜已否决的尝试｜是否已合、是否已清理`

## 参考如何用

- 历史资料可查[前三关的玩法与叙事基线](night-shift.md)、[早期生产验收记录](09-30-production-acceptance.md)；`E:\GodotProjects\Godot 知识库` 中只读《Godot 回归手册》《余层 B1 停车库导视与性能》《余层 B1 暗部灯光与水花性能》。B1 的 03 与 P1–P3 是有效环境导视；可见几何下降不等于 FPS 提升。这正是后续关低档验收要区分的两件事。
- [《逃离后室》官方页](https://store.steampowered.com/app/1943950/Escape_the_Backrooms/) 用于对照每关独立逃生方式与克制界面；[《失忆症：地堡》官方页](https://store.steampowered.com/app/1944430/Amnesia_The_Bunker/) 用于对照可听可见的动作反馈及会反应的威胁。吸收结构，不搬地图、资产、音乐或台词。
- [Godot 官方遮挡与 LOD 示例（GitHub）](https://github.com/godotengine/godot-demo-projects/tree/master/3d/occlusion_culling_mesh_lod)、[Godot 3D 稳定版性能文档](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html) 只用来提出可测方案。采用外部代码前核版本与许可，不盲装插件、大依赖或未经检查的脚本。


- 本地知识库 `Godot 知识库/04 方法/商业恐怖游戏设计参考库（50款）.md` 未随仓库分发，包含第 5、6、8、11 关的参考条目。世界观创作继续按[制作参考](worldbuilding.md)对照 The Backrooms 中文维基与 SCP 基金会中文站，区分岭川已呈现事实、角色推测和待验证提案。
