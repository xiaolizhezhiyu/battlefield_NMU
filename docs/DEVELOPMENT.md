# 开发与复测

[首页](../README.md) · [玩家指南](../NMU_Reborn/README.md) · [原型与建模工具](../JiangningCampus/README.md)

## 导入工程

使用 Godot 4.7.2 标准版。主工程采用 GDScript、Forward+ 和 Vulkan。运行游戏所需的模型、贴图、音效和烘焙结果均已提交。只有联机自动化测试和部分离线工具需要 Python。

在 Godot 项目管理器中导入 `NMU_Reborn/project.godot`，等待首次资源导入完成，按 **F5**。如果使用命令行，以下示例假定 Godot 可执行文件在 PATH 中，命令名为 `godot`。

```sh
git clone https://github.com/xiaolizhezhiyu/battlefield_NMU.git
cd battlefield_NMU/NMU_Reborn
godot --headless --path . --import
godot --path .
```

要研究原始校区模型，单独打开 [JiangningCampus/Godot/project.godot](../JiangningCampus/Godot/project.godot)。两个工程各有一份导入缓存和资源路径，修改其中一份不会自动更新另一份。

## 代码导览

| 想改什么 | 从这里开始 |
| --- | --- |
| 菜单、部署、对局与镜头 | [main.tscn](../NMU_Reborn/main.tscn) → [game.gd](../NMU_Reborn/src/game.gd) · [hud.gd](../NMU_Reborn/src/hud.gd) |
| 争夺地图与室内 | [lakeside.gd](../NMU_Reborn/src/lakeside.gd) · [park.gd](../NMU_Reborn/src/park.gd) · [hall.gd](../NMU_Reborn/src/hall.gd) |
| 小队救援、能量枪与网络同步 | [squad.gd](../NMU_Reborn/src/squad.gd) · [relay.gd](../NMU_Reborn/src/relay.gd) · [link.gd](../NMU_Reborn/src/link.gd) · [snapshot.gd](../NMU_Reborn/src/snapshot.gd) |
| 江宁校区、取景与彩门赛 | [campus.gd](../NMU_Reborn/src/campus.gd) · [photo.gd](../NMU_Reborn/src/photo.gd) · [race.gd](../NMU_Reborn/src/race.gd) |
| 水面、植被与天气 | [swim_fx.gd](../NMU_Reborn/src/swim_fx.gd) · [landscape.gd](../NMU_Reborn/scripts/landscape.gd) · [weather.gd](../NMU_Reborn/src/weather.gd) |
| 本地设置和成绩 | [profile.gd](../NMU_Reborn/src/profile.gd) · Godot 用户目录中的 `nmu_profile.cfg` |

## 验证改动

下面的命令都在 `NMU_Reborn` 下执行。先完成一次资源导入。检查退出码和日志末尾的汇总，如果出现 `SCRIPT ERROR`，先处理错误再判断结果。

```sh
godot --headless --path . --script res://previews/playthrough.gd
godot --headless --path . --script res://previews/hall_check.gd
python previews/lan_test.py
python previews/versus_test.py --players 4
```

| 检查 | 范围 | 成功标志 |
| --- | --- | --- |
| [playthrough.gd](../NMU_Reborn/previews/playthrough.gd) | 两张地图整局流程、重开、六处地标 | `CHECKS 101 FAILED 0` |
| [hall_check.gd](../NMU_Reborn/previews/hall_check.gd) | 图书馆和咖啡馆的通行、镜头、接应 | `HALL_CHECK 320/320 failures=0` |
| [lan_test.py](../NMU_Reborn/previews/lan_test.py) | 双进程合作、移动同步与互救 | `LAN_GAME_PASS` |
| [versus_test.py](../NMU_Reborn/previews/versus_test.py) | 四进程分队、计分、协同占领、再来一局 | `VERSUS_GAME_PASS 4 players lake` |

Python 联机脚本可通过环境变量 `GODOT_EXE` 指定引擎路径。合作测试需要本机 UDP 26991 空闲，对抗测试自行选用临时端口。加 `--park` 测试暮澜争夺，加 `--render` 生成对抗截图。以上联机检查在本机回环地址运行，跨设备连接还取决于局域网配置。

<details>
<summary>专项脚本</summary>

在 [previews](../NMU_Reborn/previews/) 目录选择脚本，例如 `godot --path . --script res://previews/ride_check.gd`。需要画面或截图的脚本请保留图形窗口。

| 脚本 | 覆盖内容 |
| --- | --- |
| `ride_check.gd` · `race_test.gd` | 骑行、刹车、入水切换，六条赛道与超时结算 |
| `profile_test.gd` · `prism_match.gd` | 设置、记录、能量枪、护盾、救援与重新部署 |
| `squad_check.gd` · `squad_deploy.gd` | 绕障、改派、接应点选择与失效回退 |
| `swim_test.gd` · `swim_sound_check.gd` | 水面、潜水、上岸和声音切换 |

</details>

## 导出 Windows x64

在 Godot 中安装与编辑器版本匹配的导出模板。使用已提交的 [Windows 预设](../NMU_Reborn/export_presets.cfg)，资源包会嵌入可执行文件。

```powershell
godot --headless --path . --export-release Windows build/NMU.exe
.\build\NMU.exe -- --verify-release
```

**成品验证需要图形渲染。** 等待窗口自动退出，检查 Godot 日志中的 `NMU QA CHECKS 48 / 48` 和 `NMU RELEASE PASS`。无界面模式会略过水下植被与气泡的创建，无法完成这项画面检查。若要观看自动演示，运行 `.\build\NMU.exe -- --showcase`。

发布包内的 `NMU/` 目录包含 `NMU.exe`、`快速枪战.cmd`、`玩法说明.txt` 和整个 [legal](../NMU_Reborn/legal/) 目录。将压缩包和对应的 SHA-256 校验值放入 [Releases](https://github.com/xiaolizhezhiyu/battlefield_NMU/releases)。下载后可以用 `Get-FileHash .\NMU-Windows-x64.zip -Algorithm SHA256` 与同一版本的 `SHA256SUMS.txt` 比对。

## 管理资源

保留源素材、Godot 的 `.import` 导入设置与 `.uid` 标识文件。编辑器缓存、导出程序、测试日志和批量截图由 [.gitignore](../.gitignore) 排除。精选截图单独放在 [docs/screenshots](screenshots/)，重新运行测试不会覆盖首页图片。
