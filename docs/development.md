# 运行、开发与验证

## 工程布局

| 位置 | 用途 |
| --- | --- |
| [home.gd](../src/home.gd) 和 [home.tscn](../src/home.tscn) | 第一人称移动、交互、房间、暂停、天气和存档调度 |
| [residents.gd](../src/residents.gd)、[routine.gd](../src/routine.gd)、[needs.gd](../src/needs.gd) | 寻路、避让、个性、状态和日常活动 |
| [household.gd](../src/household.gd) 和 [record_writer.gd](../src/record_writer.gd) | 存档校验、轮换和恢复 |
| [plush.gd](../src/plush.gd)、[plush.gdshader](../src/plush.gdshader)、[cuddle.gd](../src/cuddle.gd) | 四款角色、头身分区、动作、抱起和放下 |
| [lakeshore.gd](../src/lakeshore.gd) 和 [mesh_stream.gd](../src/mesh_stream.gd) | 湖岸可见性和分段网格读取 |
| [sound.gd](../src/sound.gd) 和 [speech.gd](../src/speech.gd) | 环境声、脚步、叫声和对话气泡 |
| [atelier.gd](../src/atelier.gd)、[daydream.gd](../src/daydream.gd)、[atelier_store.gd](../src/atelier_store.gd) | 联想、画室预约、作品队列和画册 |

普通运行只需要 Godot 4.7.2 标准版和仓库里的文件。在仓库根目录执行下列命令，或在 Godot 项目管理器中导入 `src/project.godot`。

```sh
godot --path src
```

### 存档隔离

本工程将自定义用户目录设置为 `FatFishRainHouseOpen`。在 Godot 编辑器里可以通过项目菜单打开用户数据目录。

- `user://rain11/five/` 和 `user://rain11/twenty/` 存放独立的生活进度和画册。每档轮换写入两份生活记录，读取时检查完整性。
- `user://rain11/` 也保存小屋选择、画质、天气和音量等设置。气泡偏好、台词缓存和用量记录在同一用户目录下的 `rain8/` 中。
- 场景记录按编号和体型恢复住客。旧版记录按原有顺序读取，画册署名使用当前的显示名。
- 测试脚本使用独立目录。手工备份或迁移时先退出游戏，再复制用户数据目录。不要把它放入源码目录。

## 两项可选功能

### 在线气泡

默认从本地角色台词中选句。联网功能需要同时满足以下条件。

1. 在运行游戏的进程环境中设置 `RAINHOUSE_ALLOW_ONLINE=1`，并通过受信任的本机环境提供 `DEEPSEEK_API_KEY`。游戏不会解析项目中的 `.env`。
2. 启动游戏并用 **F6** 开启实时台词。此选择会在本机记住。按 **B** 关闭气泡会停止发起新请求，按 **F6** 可切回仅本地。想彻底停用时，移除联网开关后重启游戏。

调用目标为 `api.deepseek.com` 的对话接口，代码中的模型名为 `deepseek-flash`。请求只包含预设的性格描述、场景、粗略情绪和简短输出要求。角色名、存档、聊天记录、截图和画册都不进入提示词。密钥只用于向固定的 HTTPS 地址发送认证请求，客户端禁止跟随重定向。请勿在代码、截图或问题描述中填写密钥。

**实时台词可能产生费用。** 游戏内的每日 2 元提示是本地估计，达到提醒值后仍会继续生成。实际费用以服务商账单为准。回归测试不请求线上服务。

### 本机画室

未开启推理进程时，肥鱼可以构思和作画。待上色的队列最多保留三幅，画册另有五幅示例可看。想生成新的成图，需要一套已经能运行 MiniMax H3 的 Windows 环境。本工程没有自动下载器，也没有附带模型。

进程环境中设置 `RAINHOUSE_ENABLE_H3=1` 和指向可信安装根目录的绝对路径 `RAINHOUSE_H3_HOME`。当前适配的是以下目录结构，并依赖该环境实现相应的 H3 节点。

```text
RAINHOUSE_H3_HOME/
  runtime/ComfyUI-source-0.45/
    .venv/Scripts/pythonw.exe
    .venv/Scripts/python.exe
    ComfyUI/
  models/
    text_encoders/qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors
    diffusion_models/MiniMax_H3_FL2VA_pruned_nvfp4-clean.safetensors
    vae/minimax_h3_video_vae_int8_convrot.safetensors
```

请只使用可信的本地运行环境。游戏会启动该目录中的 Python 和 [bridge](../bridge) 内的脚本，使用本机内存、显存和磁盘。一次只处理一项任务，排队和本机推理时间可能超出肥鱼的作画时间。移除开关并重启即可停用。公开版的离线验证没有实际启动 H3。

## 复核公开版本

以下命令均在仓库根目录运行。把 `godot` 换成自己的引擎命令，Windows 可使用控制台版。资源检查只使用 Python 3.9 及以上的标准库。

```sh
python tools/check_release.py
godot --headless --path src -- --verify --qa-day
godot --headless --path src -- --verify --qa-night
godot --headless --path src -- --verify --crowd --extended --active-art --qa-day
godot --headless --path src -- --verify --crowd --extended --active-art --qa-night
godot --headless --path src -- --stress --qa-night
godot --headless --path src --script res://seed_art.gd
```

每条命令结束后再执行下一条，避免两次模拟同时写入同一份报告。结果保存在 `build/`。在 Git 工作副本内还可运行 `python tools/check_release.py --tracked` 检查当前索引、资源范围和常见敏感信息模式，仍需人工复核实际改动。

需要验证跨进程存档时，为每组测试使用一个未用过的标识符。下面两条命令的标识符必须一致。

```sh
godot --headless --path src -- --persist session_a --crowd --active-art --artist --hug
godot --headless --path src -- --persist session_a --crowd --active-art --read
```

有图形设备时运行 `godot --path src -- --smoke`。它会在 `user://rain_checks/` 下创建测试存档和截图。再执行 `godot --path src -- --smoke --resume-check PLAYTEST_ID`，将最后一个参数替换为日志中 `PLAYTEST_OUTPUT` 给出的末级目录名，形如 `playtest_1234_1700000000`。测试无需联网。

## 打包和烘焙

```sh
godot --headless --path src --script res://pack.gd -- RainHouse_Open
```

该命令使用 [runtime.files](../tools/runtime.files) 的明确清单，在 `RainHouse_Open/` 生成 `RainHouse.pck` 和引擎声明。请保留源码仓库的目录结构。Godot 编辑器的默认导出设置可能漏掉自定义数据文件。在 Windows 上，可把匹配版本的 Godot 可执行文件复制至成品目录并命名为 `RainHouse.exe` 进行本机测试。若使用 H3，需将 `bridge/` 同时复制到可执行文件旁边。分享任何包含资源的版本前请阅读[资源说明](../ASSETS.md)。

运行不需要重新烘焙。房屋、道具和湖岸的部分制作工具保存在 [tools](../tools) 中。它们依赖 Python、NumPy、Windows x64、MSVC 和外部 Embree 4。用 x64 Native Tools 命令提示符执行 `tools\build_lighting.cmd` 可在 `build/` 生成三个本地光照 DLL。用环境变量 `FY_BLENDER_LIB` 指向包含 `embree4.dll` 及其依赖的可信目录，默认位置是 `build/embree/`。仓库不包含角色原始制作工程，也不包含从零重建全部资源的流水线。

重新烘焙可能覆盖运行资源，请在独立副本里操作。`walls0`、`walls1` 和 `shoreline_tiles` 随仓库按 20 MiB 分段。若本地存在同名单文件，开发运行会优先读取该文件，而打包仍按清单读取分段。因此完整性检查会报告这种冲突。更新正式资源时，请同步更新分段、运行清单和 [资产校验表](../tools/assets.json)。
