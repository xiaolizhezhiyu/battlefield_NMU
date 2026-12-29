# 南京医科大学江宁校区多人漫游

项目基于 Godot 4.3 模板，已在 Godot 4.7.2 完成本机双实例联机验证。在 Godot 项目管理器中导入 `Godot/project.godot`，按 F6 可运行当前打开的场景，按 F5 可从校园主菜单启动。选择「创建漫游房间」即可进入校园。第二位玩家在同一局域网运行项目，输入房主的局域网 IP 后选择「加入房间」。同机双开时地址使用 `127.0.0.1`。联机使用 UDP 9999。

WASD 移动，鼠标环视，空格跳跃，左键开枪，F 复活，Esc 打开或关闭漫游菜单。手枪、命中和两枪复活来自同一套 FPS 模板。

## 项目文件

- `Godot/map` 中的第二版 GLB 是主场景直接引用的地图。建筑使用中文分组。
- `Model` 包含第二版 Sculta 源文件、楼宇索引、全景和局部预览。
- `Archive/v1` 保存第一版模型、预览和源文件。

Godot 场景采用 1 单位等于 1 米。以原始 OSM 边界投影到 UTM 50N 后复核，校园沿投影坐标轴的跨度为 1146.32 × 1243.25 米。Godot 导入后的地面跨度为 1146.31 × 1243.25 单位。地图和公开照片推算的楼高、窗格及墙面细节为近似值。

在 Godot 中，河岸沿地图水域轮廓下挖，河床地形最大下挖约 2.8 米，属于玩法设定。沿岸走入即可游泳，WASD 移动，视线俯仰控制前游方向，空格上浮，Ctrl 下潜。游到岸边时按住空格可上岸。水面倒影、建筑材质和游泳地形在 Godot 主场景中生效。

## 来源

角色移动、输入映射、节点权限、角色同步设置及 ENet 房间逻辑改编自 Dahoom 的 FPS Multiplayer Template 1.2.4，版本提交为 `9f800eb7db3f164295409bee0adcfff0ddc1d953`。许可位于 `Godot/licenses`。本项目采用第一人称多人漫游玩法。[Godot 资产库](https://godotengine.org/asset-library/asset/3658)

地图基于 © OpenStreetMap contributors 和南京医科大学公开校园图，建筑高度和立面采用近似重建。[OpenStreetMap 版权说明](https://www.openstreetmap.org/copyright) · [校方校园图](https://www.njmu.edu.cn/_t583/2026/0609/c607a302903/pagem.htm)

## 园区景观与光照

在 Godot 4.7.2 中运行主场景查看完整效果。道路、草地、湖岸、成片植被和水面反射在运行时加载。地图坐标及尺度保持不变。植被按道路、建筑和水体轮廓推算，2,466 棵树、2,379 株灌木及湖岸水草均为美术布置，没有逐棵测绘。树木和灌木仅用于显示。窗帘与窗框细节由材质模拟。

进入漫游、鼠标被捕获时按 F3，可在原外观和原创科幻饰品「极光」之间切换。该预览仅在本机生效，切换时带有短时蓝光，原模型和操作逻辑保留。预览图片位于 Model 目录。

- [主菜单](Model/godot-menu.png) · [湖岸](Model/godot-lakeside.png) · [道路](Model/godot-road.png) · [水下](Model/godot-underwater.png) · [极光](Model/godot-aurora.png)
- 项目采用 Vulkan Forward+、HDR 天空、实时方向光阴影、屏幕空间环境光遮蔽和间接光，水面通过独立相机绘制倒影。
- 地面的静态天空可见度已用 RTX 5070 Ti Laptop GPU 烘焙，每个采样点使用 64 条半球射线，覆盖建筑外壳、屋顶和近似树冠。结果为 2048 × 2048 的 `Godot/landscape/sky_visibility.png`。运行游戏时无需重新烘焙，也没有逐帧追踪全场景光线。
- 植被、地表和外观资源已打包在项目目录中，游戏启动时无需联网。修改场地边界后，可使用 Python、Shapely、NumPy 和 OpenCV 运行 `Tools/planting.py` 更新位置与地表遮罩。重新导入 Godot 后，在 Godot 目录下用支持 Vulkan 硬件光追的 Godot 4.7.2 执行 `godot --rendering-driver vulkan --script ../Tools/bake_sky.gd`，再导入新的遮蔽图。

### 本轮素材与许可

- [Poly Haven · CC0](https://polyhaven.com/license) 提供 [Grass Ground](https://polyhaven.com/a/grass_ground)、[Leafy Grass](https://polyhaven.com/a/leafy_grass)、[Asphalt 02](https://polyhaven.com/a/asphalt_02)、[Concrete Pavers 02](https://polyhaven.com/a/concrete_pavers_02)、[Rocky Terrain 02](https://polyhaven.com/a/rocky_terrain_02) 和 [Kloofendal 48d Partly Cloudy Puresky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky)。
- 树木与灌木基于 Daniel Greenheck 的 [EZ Tree](https://github.com/dgreenheck/ez-tree) 预设生成，使用其树叶和树皮素材，调整了密度、尺寸和远景显示。[MIT 许可](Godot/licenses/EZ-Tree.txt)
- 离线烘焙工具的 Vulkan 光追管线初始化参考了 [Godot Ray Tracing](https://github.com/starstudio445-max/Godot-Ray-Tracing/tree/df7b386120eccd2547a0be16506e7cf5ee9a846a)。[MIT 许可](Godot/licenses/Godot-Ray-Tracing.txt)
