<p align="center">
  <img src="assets/cover.png" width="100%" alt="NMU · Operation Mulan — illustrated campus at sunset">
</p>

# NMU · Operation Mulan

[简体中文](../README.md) · [Windows x64 download](https://github.com/xiaolizhezhiyu/battlefield_NMU/releases/latest/download/NMU-Windows-x64.zip) · [Releases and checksums](https://github.com/xiaolizhezhiyu/battlefield_NMU/releases/latest)

Play a 12v12 capture match on two fictional maps, or explore a recreation of Nanjing Medical University’s Jiangning campus. Ride through a rain shower, swim under a bridge, and meet your squad inside the library. The campus tour has six starting points, a timed photography challenge and a 3v3 gate race.

![In-game footage of deployment, a squad encounter and a dive](assets/gameplay.webp)

## Play on Windows

Extract the entire ZIP and launch `NMU/NMU.exe` on a Windows x64 computer with Vulkan support. The game interface is in Chinese. Press **Space** for a quick match or select **江宁实景** for the campus tour. Use **WASD** to move and the mouse to look around. Press **B** to ride on either competition map, **V** to switch cameras, and **Esc** for the menu.

Up to four people can play together on a LAN. Choose the same game version and competition map. The host opens **局域网** and selects **合作建房** for co-op or **对抗建房** for opposing teams. Guests enter the host’s local IPv4 address and select **加入房间**. The game uses UDP 26991. AI fills the remaining spots.

## Run from source

Import [NMU_Reborn/project.godot](../NMU_Reborn/project.godot) in **Godot 4.7.2**, wait for the assets to import, and press **F5**. The [earlier campus prototype](../JiangningCampus/README.md) is a separate project on UDP 9999. See the [developer guide](DEVELOPMENT.md) for export commands and tests.

The campus model uses data from © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). Building façades, heights and landscaping are approximate. This independent project is unaffiliated with Nanjing Medical University, Electronic Arts and DICE. See the [credits](../NMU_Reborn/legal/Credits.txt) and [prototype licenses](../JiangningCampus/Godot/licenses/). No open-source license has been selected for the original work.
