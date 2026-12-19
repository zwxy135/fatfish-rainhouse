# 资源与署名

[MIT 许可](LICENSE)适用于本项目自行编写的代码和文档文字，包括 GDScript、着色器、Python 和 C++ 工具。下面单独列出游戏内容和外部依赖，便于使用代码时分辨授权范围。

## 随项目提供的游戏内容

| 文件 | 内容 |
| --- | --- |
| `src/joint0.dat` 至 `joint3.dat`、`fish0.texdata` 至 `fish3.texdata` | 四款毛绒角色的运行网格和纹理，含头身分区及姿态数据。模型制作使用了 Tripo。 |
| `src/fish_calls.dat`、`call_index.json` | 肥鱼的 57 条叫声和互动索引，包含桌宠「蓝色大肥鱼」的叫声。 |
| `src/soundbank.dat` | 8 层合成环境声和 36 条动作音效。没有收录背景音乐。 |
| `src/sample0.dat` 至 `sample4.dat`、`gallery_demo.json` | 用于展示画册的 5 幅 MiniMax H3 示例图及其虚构情境。 |
| 其他场景数据、贴图、角色设定、台词和 `docs/images/` | 房屋、湖岸、道具和角色内容，以及在公开工程中截取的游戏画面。 |

这些内容随项目公开供运行和查看。除下文有独立许可的材质外，代码的 MIT 许可不覆盖这些游戏资源。需要提取、重新发布、改编或商用相关资源时，请先取得所需授权。对资源有疑问可以在仓库提出 Issue。

## 外部材质

以下四张 PNG 来自「是栗子老师呀」的 [lizi-pbr-skill](https://github.com/Dalizi2026/lizi-pbr-skill/tree/ffe593bf3cd32ac20569e8ffe23ffcb7dd80b94c) 纹理库。本工程以 `.texdata` 后缀读取它们。

- `fabric_weave_height.texdata`
- `fabric_weave_normal.texdata`
- `fabric_pilling_fuzz.texdata`
- `wood_grain_pores.texdata`

这些纹理按上游[许可第 2 节](https://github.com/Dalizi2026/lizi-pbr-skill/blob/ffe593bf3cd32ac20569e8ffe23ffcb7dd80b94c/LICENSE)使用 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)，可查看[上游资源清单](https://github.com/Dalizi2026/lizi-pbr-skill/blob/ffe593bf3cd32ac20569e8ffe23ffcb7dd80b94c/assets/manifest.json)。仓库没有附带该工具本体。

## 外部工具

运行使用 [Godot Engine](https://godotengine.org/license/)。源码仓库不附引擎二进制。用本项目的打包脚本生成资源包时，还会生成 `Godot-LICENSES.txt`，便于分发引擎时保留相关声明。

可选绘画进程需要用户自备兼容的 ComfyUI 环境、MiniMax H3 权重和依赖。离线烘焙使用外部的 Embree 4。它们均未随仓库提供，各自的许可与服务条款独立适用。
