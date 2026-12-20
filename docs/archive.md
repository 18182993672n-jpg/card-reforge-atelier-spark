# 归档地图

开发主线在 [Spark 0.15](../Codex/outputs/Spark/)，沿用星火 0.14 的工程路径和存档。旧版构建与[战斗记录](../Codex/work/v141/README.md)单独留存。另保留 [Lantern 0.13](../Codex/outputs/Lantern/)，公开试玩快照在 [Opal 0.12](../Codex/outputs/Opal/)，运行环境为 Godot 4.3。版本标签为这次按文件夹内容建立的历史快照，提交时间表示归档时间。历史代码与说明可能保留当时的旧项目名和开发环境假设。

## 九个已发布的试玩版本

| 版本 | 工程与说明 | 本轮重点 | 试玩包 |
| --- | --- | --- | --- |
| 0.4 | [Ember](../Codex/outputs/Ember/README.md) | 星灯制卡屋横屏试玩 | [下载](https://github.com/kunkun-11/card-reforge-atelier/releases/tag/v0.4.0) |
| 0.5 | [Dusk](../Codex/outputs/Dusk/README.md) | 篝火营地、店铺和新版制卡器 | [下载](https://github.com/kunkun-11/card-reforge-atelier/releases/tag/v0.5.0) |
| 0.6 | [Glimmer](../Codex/outputs/Glimmer/README.md) | 即时重铸、九房连廊、独立存档 | [下载](https://github.com/kunkun-11/card-reforge-atelier/releases/tag/v0.6.0) |
| 0.7 | [Aurora](../Codex/outputs/Aurora/README.md) | 角色与怪物网格、场景融合 | [下载](https://github.com/kunkun-11/card-reforge-atelier/releases/tag/v0.7.0) |
| 0.8 | [Beacon](../Codex/outputs/Beacon/README.md) | 工坊、试打与经营调整 | [下载](https://github.com/kunkun-11/card-reforge-atelier/releases/tag/v0.8.0) |
| 0.9 | [Eclipse](../Codex/outputs/Eclipse/README.md) | 三幕远征、首领和继续深入 | [下载](https://github.com/kunkun-11/card-reforge-atelier/releases/tag/v0.9.0) |
| 0.10 | [Prism](../Codex/outputs/Prism/README.md) | 委托概率、成交盈亏、出征方向 | [下载](https://github.com/kunkun-11/card-reforge-atelier/releases/tag/v0.10.0) |
| 0.11 | [Stride](../Codex/outputs/Stride/README.md) | 按位移迈步、背视、出手和受击 | [下载](https://github.com/kunkun-11/card-reforge-atelier/releases/tag/v0.11.0) |
| 0.12 | [Opal](../Codex/outputs/Opal/README.md) | 星纹刻印、引导重铸和配方追踪 | [下载](https://github.com/kunkun-11/card-reforge-atelier/releases/tag/v0.12.0) |

每个 Release 提供 Windows EXE、Android APK、单独工程 Source.zip 和 SHA256SUMS.txt。GitHub 自动生成的 Source code 是该标签的仓库快照。查阅完整项目资料和对话请以 main 分支为准。0.4 安装包前缀为 Starlit，工程目录名为 Ember。0.5 另存一份 Windows 压缩包。

## 设计、工程与美术

| 文件夹 | 内容 |
| --- | --- |
| [Codex/references](../Codex/references/) | 最初的 V0.2 策划 Word、封面、店铺和制卡器参考。公开 Word 去除了文档作者、缩略图和自定义元数据。主体 XML 保持一致 |
| [game](../game/) | 独立早期工程、架构文档、数据表和测试。其词条接入数量与 Opal 不同 |
| [tools](../tools/) | 早期资源、数据校验、导出工具，含 pixelfx 源码 |
| [角色设计资产](../角色设计资产/) · [怪物设计资产](../怪物设计资产/) · [UI设计资产](../UI设计资产/) | 人物、怪物、首领和界面设计稿 |
| [walk-reference](../walk-reference/) · [auto_rig_walk](../auto_rig_walk/) | 七帧分镜、骨架、脚步动画、预览与制作代码 |
| [output](../output/) | 店铺和制卡器 HTML 原型、角色六动作素材、动图与视频 |
| [tmp](../tmp/) | 选出的早期 UI 与动作规范、网格图、资产编号和图像 |
| [Codex/history](../Codex/history/) · [Codex/work](../Codex/work/) | 项目移交、版本脚本、任务片段、画面与测试输出。历史脚本可能会写入旧版工程，请先查阅后在副本使用 |
| [AGENTS.md](../AGENTS.md) | 各阶段开发约定和交接记录。较早章节描述旧工程 |
| [对话选录](conversations.md) · [产品目标](vision.md) | 项目诉求、历次取舍、待验证方向与发行边界 |

## 单独下载的大型制作资料

下列三个压缩包放在 0.12 发布页。解压路径相对于项目根目录。开游戏无需下载。

- [AnimationPrototypes.zip](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.12.0/AnimationPrototypes.zip) 收录九个动画原型压缩包，包括走路、分镜与六动作包。
- [AnimationWorkshop.zip](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.12.0/AnimationWorkshop.zip) 收录角色动作生成、对齐、骨架、预览与网页原型过程文件。
- [StrideFrames.zip](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.12.0/StrideFrames.zip) 收录逐风实录的 300 帧画面。也可直接查看 [MP4](../Codex/outputs/Stride.mp4)。

## 公开范围与许可

本次保留本地工作目录，另行整理公开副本。与游戏有关的历史文档缓存提取为[早期美术笔记](early-notes.md)。不发布签名材料、玩家存档、私有账号路径、原始聊天数据库、平台令牌、含个人信息的页面与桌面缓存、后台运行日志、依赖缓存、第三方软件下载副本或未完成的下载。部分原型和开发脚本中的本机输入路径已替换。历史迁移清单记录当时的本地文件，核对本次公开版请使用 [归档文件清单](files.tsv) 和发布页校验文件。

项目未为全部源码或美术新增统一授权。第三方资源保留原许可。字体子集见 [OFL](../Codex/outputs/Opal/type/OFL.txt)，像素特效工具来自 [pixelfx 固定版本](https://github.com/patch-gg/pixelfx/tree/5294518ce7c72e48b6100a744596e0acf57f2826)，参见 [MIT 许可](../tools/external/pixelfx/LICENSE)。正式发行前仍需核对所有素材来源及商业使用范围。
