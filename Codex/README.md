# 卡牌词条重铸大师 · Codex 工程与试玩包

开发版为[星火 0.15](outputs/Spark/README.md)，在旅人来信与寻灯试炼之外，账簿可以逐房重练最近六次远征的战斗。见[连续远征、存档和平台复测](work/v15/README.md)。上一补丁优化制卡渲染、地面预警和敌弹可见性。[补丁实测](work/v141/README.md)。[复测及平台限制](work/v14/README.md)。

上一开发版为[归灯 0.13](outputs/Lantern/README.md)，支持守灯人委托、逐槽刻印概率对照与同卡试打战报。见[试玩验收](work/v13/README.md)。

当前公开下载为星纹 0.12。[Windows](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.12.0/OpalAtelier.exe) · [安卓](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.12.0/OpalAtelier.apk) · [玩法](outputs/Opal/README.md) · [测试安排](outputs/Opal/PLAYTEST.md)。

上一版为逐风 0.11。[Windows](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.11.0/StrideAtelier.exe) · [安卓](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.11.0/StrideAtelier.apk) · [动作实录](outputs/Stride.mp4) · [源码](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.11.0/StrideAtelier-Source.zip)。

上一版为棱镜工坊 0.10。[Windows](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.10.0/PrismAtelier.exe) · [安卓试玩](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.10.0/PrismAtelier.apk) · [两周推进方案与模拟结果](outputs/Prism/DIRECTOR.md)。制卡台新增委托风险、售出盈亏和出征流派对照。安卓覆盖安装，首次继承旧档。

上一版为蚀月远征 0.9。[Windows](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.9.0/EclipseAtelier.exe) · [Godot 工程](outputs/Eclipse/project.godot)。前两幕首领战后可继续深入或胜利回店，首次启动继承旧档，后续独立保存。

| 内容 | 位置 |
| --- | --- |
| 蚀月远征 0.9 | [操作说明](outputs/Eclipse/README.md) · [安卓试玩包](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.9.0/EclipseAtelier.apk) · [源码快照](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.9.0/EclipseAtelier-Source.zip) · [场景预览](outputs/Preview09/) |
| 星灯遗迹 0.8 | [操作说明](outputs/Beacon/README.md) · [安卓试玩包](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.8.0/BeaconAtelier.apk) · [源码快照](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.8.0/BeaconAtelier-Source.zip) · [运行截图](outputs/Preview08/) |
| 星灯遗迹 0.7 | [操作说明](outputs/Aurora/README.md) · [安卓试玩包](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.7.0/AuroraAtelier.apk) · [源码快照](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.7.0/AuroraAtelier-Source.zip) · [运行截图](outputs/Preview07/) |
| 星灯遗迹 0.6 | [操作说明](outputs/Glimmer/README.md) · [安卓试玩包](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.6.0/GlimmerAtelier.apk) · [源码快照](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.6.0/GlimmerAtelier-Source.zip) · [运行截图](outputs/Preview06/) |
| 暮色营地 0.5 | [工程说明](outputs/Dusk/README.md) · [安卓试玩包](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.5.0/DuskAtelier.apk) · [源码快照](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.5.0/DuskAtelier-Source.zip) · [实机截图](outputs/Preview05/) |
| 星灯制卡屋 0.4 | [工程](outputs/Ember/project.godot) · [电脑试玩包](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.4.0/StarlitAtelier.exe) · [安卓试玩包](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.4.0/StarlitAtelier.apk) · [源码快照](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.4.0/StarlitAtelier-Source.zip) · [截图](outputs/Preview/) |
| 策划与美术参考 | [策划原稿和三张参考图](references/) · [策划提取文本](work/plan.txt) · [资产总览](work/ref.jpg) |
| 词条与经济参数 | [0.6 词条](outputs/Glimmer/data/book.json) · [0.6 规则](outputs/Glimmer/data/rules.json) |
| 开发辅助 | `work/`、`work/v5/` 下的字体与源码打包脚本、设计任务（需自行安装 Godot 4.3 导出模板）。脚本工作目录为本说明所在目录 |
| 版本资料 | `history/` 中保存当时的执行脚本、代码草稿和部分测试记录。部分脚本会改写文件或依赖旧电脑路径，仅供查阅 |
| 迁移记录 | [219 个文件的大小及 SHA-256](migration-sha256.csv) · 本机验证日志在 `local/verification/results/` |

## 工程边界

原有 [Stage 3 工程](../game/project.godot) 和各试玩工程相互独立。Stage 3 使用五份 JSON 与 Autoload，0.4 到 0.6 使用 book.json 与 rules.json，各含 183 条词条，开放 119 条。0.6 的试玩包可用本机 work/v6/build.ps1 构建，预览截图依赖 outputs 与 work 的相对位置。

## 公开归档说明

签名密钥、编辑器缓存、私有存档和开发机本地配置已排除。安装 APK 可能覆盖同包名旧版本，建议先备份存档。自行导出时需要安装 Godot 4.3 导出模板并配置自己的密钥。历史脚本依赖开发环境，仅作为开发记录。根目录 [归档导航](../docs/archive.md) 说明了每个目录的用途。
