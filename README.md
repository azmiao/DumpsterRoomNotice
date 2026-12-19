# DumpsterRoomNotice

《浣熊模拟器 / Dumpster Gang》Steam Windows 版的 UE4SS v4.0.0 联机插件。玩家进出房间时，使用游戏原版提示显示「阿明 加入了房间」或「阿明 退出了房间」。单机不显示。

## 谁能看到提示

| 场景 | 房主已安装 | 未安装插件的队友 |
| --- | --- | --- |
| 家中大厅（尚未选择任务） | 可见 | 不接收大厅提示 |
| 任务地图（含正式开局前） | 可见 | 可接收原版提示，已在联机中观察到 |

**任务中只需房主安装。** 想在家中大厅也看到提示的队友，可在自己的游戏中安装并启用本插件。提示的位置、动画和持续时间由游戏决定。

进入地图时，已有玩家不会被逐个播报。同一次检测到的多条消息合并显示，同名玩家按人数变化计算。

## 安装

1. 退出游戏，安装 UE4SS v4.0.0。从 [最新版本](https://github.com/azmiao/DumpsterRoomNotice/releases/latest) 下载 `DumpsterRoomNotice.zip`。
2. 将压缩包里的 `DumpsterRoomNotice` 文件夹复制到 `RaccoonGame/Binaries/Win64/ue4ss/Mods/`。从源码安装时复制 `Mods/DumpsterRoomNotice`。
3. 在现有 `Mods/mods.txt` 中增加一行 `DumpsterRoomNotice : 1`，保留其他插件设置，重启游戏。

无需快捷键或其他联机插件。停用时将该行改为 `DumpsterRoomNotice : 0` 并重启。

## 验证与排查

建议三人联机测试：进入任务地图后让一名队友退出，检查房主和另一名未安装插件的队友是否都看到提示。

在房主的 `UE4SS.log` 中搜索 `[DumpsterRoomNotice]`。`watching` 表示开始监听当前地图，`local=true` 表示已创建本地提示，`remote_calls` 是任务中成功调用远端提示接口的次数，不是客户端回执。

开发者可在仓库根目录使用 Lua 5.4 运行 `lua tests/notice.lua`。本地回归模拟玩家进退和换图，不能替代联机验证。
