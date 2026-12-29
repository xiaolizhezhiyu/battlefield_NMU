<p align="center">
  <img src="docs/assets/cover.png" width="100%" alt="战地 NMU · 暮澜行动 — 湖畔校园概念插画">
</p>

<p align="center">
  <strong>在湖畔打完一场 12 对 12 的争夺战，再去天元湖拍张照。</strong>
</p>

<p align="center">
  <a href="https://github.com/xiaolizhezhiyu/battlefield_NMU/releases/latest/download/NMU-Windows-x64.zip"><picture><source media="(max-width: 600px)" srcset="docs/assets/download-small.svg"><img src="docs/assets/download.svg" width="31%" alt="下载 Windows x64 版"></picture></a>
  <a href="NMU_Reborn/README.md"><picture><source media="(max-width: 600px)" srcset="docs/assets/guide-small.svg"><img src="docs/assets/guide.svg" width="31%" alt="查看玩法与按键"></picture></a>
  <a href="docs/DEVELOPMENT.md"><picture><source media="(max-width: 600px)" srcset="docs/assets/develop-small.svg"><img src="docs/assets/develop.svg" width="31%" alt="从源码运行"></picture></a>
</p>

<p align="center">
  <a href="https://github.com/xiaolizhezhiyu/battlefield_NMU/releases/latest">发行记录</a>　·　<a href="JiangningCampus/README.md">校区模型</a>　·　<a href="NMU_Reborn/legal/Credits.txt">素材鸣谢</a>　·　<a href="docs/README.en.md">English</a>
</p>

## 从空中部署，到水下穿行

《战地 NMU · 暮澜行动》是一款用 Godot 4 制作的 3D 校园游戏。两张虚构地图供小队争夺据点，按米建模的江宁校区则留给漫游、取景和彩门赛。可以独自和 AI 玩，也可以在局域网里邀请最多三位朋友。

<p align="center">
  <a href="https://github.com/xiaolizhezhiyu/battlefield_NMU/releases/latest/download/NMU-Squad.mp4"><img src="docs/assets/gameplay.webp" width="100%" alt="实机片段：从湖畔广场上空降落，进入小队交锋，再潜入暮澜河谷"></a>
  <br>
  <sub>实机录制　／　完整视频　 <a href="https://github.com/xiaolizhezhiyu/battlefield_NMU/releases/latest/download/NMU-Squad.mp4">小队交锋 · 21 秒</a>　 ·　 <a href="https://github.com/xiaolizhezhiyu/battlefield_NMU/releases/latest/download/NMU-River.mp4">游泳与潜水 · 17 秒</a></sub>
</p>

## 选一个起点

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/screenshots/versus_contact_1.png"><img src="docs/screenshots/versus_contact_1.png" alt="湖畔争夺的第一人称联机画面"></a>
      <br><strong>湖畔争夺　/　小队协作</strong><br>
      选机动员、支援员或指挥员，标记五个据点中的一个。队友倒下时，准星对准绿色十字就能救援。
    </td>
    <td width="50%" valign="top">
      <a href="docs/screenshots/bike_lake_rain.png"><img src="docs/screenshots/bike_lake_rain.png" alt="雨中的湖畔林荫路与第三人称骑行"></a>
      <br><strong>雨中骑行　/　快速转场</strong><br>
      按 B 骑车穿过林荫路，绕到下一个旗区。也可以下车，从图书馆和水岸咖啡的一层穿过去。
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/screenshots/dive_lake_deep.png"><img src="docs/screenshots/dive_lake_deep.png" alt="水面下的气泡、水草与游泳角色"></a>
      <br><strong>河道穿行　/　水下视角</strong><br>
      沿岸走入深水，按住 Ctrl 下潜。用 V 切换视角，抬头能看见水面的折射和上升的气泡。
    </td>
    <td width="50%" valign="top">
      <a href="docs/screenshots/tour.png"><img src="docs/screenshots/tour.png" alt="江宁校区鸟瞰图与六个可选地标"></a>
      <br><strong>江宁实景　/　六站漫游</strong><br>
      从天元湖、图书馆等六处地标出发。按 P 参加限时取景，或按 G 和队友一起穿过十道彩门。
    </td>
  </tr>
</table>

## 第一次运行

1. 下载 [Windows x64 压缩包](https://github.com/xiaolizhezhiyu/battlefield_NMU/releases/latest/download/NMU-Windows-x64.zip)，完整解压后打开 `NMU/NMU.exe`。需要支持 Vulkan 的显卡和驱动，首次载入会编译着色器。
2. 按 **空格** 从湖畔入场，或在部署页选择「暮澜争夺」「江宁实景」。用 **WASD** 移动，鼠标环视，**Esc** 打开菜单。
3. 和朋友一起玩时，使用相同版本和地图。房主在「局域网」选择合作或对抗，其他人输入房主的局域网 IPv4 地址加入。主工程使用 UDP 26991。

<details>
<summary><strong>常用按键与联机排查</strong></summary>

| 动作 | 按键 |
| --- | --- |
| 射击或救援 · 聚焦 · 充能 | 鼠标左键 · 鼠标右键 · R |
| 标记小队目标 · 职业能力 · 重新部署 | Q · E · F |
| 骑行 · 切换视角 · 隐藏界面 | B · V · H |
| 下潜 · 上浮 · 加速 | Ctrl · 空格 · Shift |

同机测试可填 `127.0.0.1`。跨设备时检查两台机器是否在同一局域网，并确认防火墙允许游戏接收入站 UDP。房主先部署，队友随后按空格加入。[查看完整玩法和联机说明](NMU_Reborn/README.md)

</details>

## 从源码运行

用 **Godot 4.7.2** 导入以下任一工程，等资源导入完成后按 **F5**。两个工程各自独立。

- **[暮澜行动](NMU_Reborn/)** 包含当前游戏的全部模式与联机功能。导入 [`NMU_Reborn/project.godot`](NMU_Reborn/project.godot)。
- **[江宁校区原型](JiangningCampus/)** 保留了早期多人漫游、Sculta 模型与地形工具。导入 [`JiangningCampus/Godot/project.godot`](JiangningCampus/Godot/project.godot)，联机使用 UDP 9999。

[开发、导出与复测](docs/DEVELOPMENT.md) · [贡献指南](CONTRIBUTING.md) · [报告问题](https://github.com/xiaolizhezhiyu/battlefield_NMU/issues/new/choose)

## 地图与素材

江宁校区参考 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) 的地图数据与校方公开资料。建筑高度、立面、水深和植被为近似重建。页首为概念插画，其余画面来自游戏实录。

本项目与南京医科大学、Electronic Arts 及 DICE 无隶属、合作或授权关系。第三方素材的来源和许可见[主工程鸣谢](NMU_Reborn/legal/Credits.txt)及[原型许可目录](JiangningCampus/Godot/licenses/)。仓库尚未为原创部分指定开源许可证。
