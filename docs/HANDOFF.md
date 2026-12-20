# 星火 0.15 开发交接

**接手后先用 Godot 4.3 打开 [Codex/outputs/Spark/project.godot](../Codex/outputs/Spark/project.godot)。** 运行主场景 atelier.tscn。根目录 game/ 是早期独立工程。Lantern 0.13 和 Opal 0.12 可作历史对照。新改动从 main 切开发分支，避免修改归档工程。

| 接手时要找的内容 | 入口 |
| --- | --- |
| 如何游玩、键位和存档位置 | [星火玩法与开发说明](../Codex/outputs/Spark/README.md) |
| 本轮做了什么、验证结果和截图 | [0.15 验收](../Codex/work/v15/README.md) · [0.14.1 性能](../Codex/work/v141/README.md) · [0.14 首局](../Codex/work/v14/README.md) |
| 试玩包、单独工程、实录和离线盲测 | [本仓库 Releases](https://github.com/18182993672n-jpg/card-reforge-atelier-spark/releases) · [七个交付文件的 SHA-256](../Codex/work/v15/SHA256SUMS.txt) |
| 需求、设计意图和发布条件 | [产品方向](vision.md) · [导演方案](director-013.md) · [历史需求](conversations.md) |
| 早期开发资料、原始资产与许可 | [归档地图](archive.md) · [全库文件清单](files.tsv) |

## 第一次启动

从仓库根目录执行。命令假定 Godot 4.3 在 PATH 中，Python 3 可用。Windows 上可将 python3 换成 py -3，将 godot 换成引擎控制台程序路径。

```sh
cd Codex/outputs/Spark
godot --headless --import
godot
```

进入店铺，点制卡台购买一张三槽卡，选槽后试打，再封卡、装备、出征。战斗后回店打开「账簿 → 远征手记」，选择刚才的战斗重练，再返回核对金币与星砂。新存档需要打过一场才有记录。首局研究需要独立空档，按[主持流程](../Codex/work/v14/README.md)执行。

## 本轮进度

- 0.13 加入守灯人萤的三封委托、逐槽刻印概率与同卡试打对比。0.14 接入前两张卡的指引、精准闪避、寻灯试炼与旅人来信。0.14.1 优化战斗预警、弹道辨识和制卡界面渲染。
- 0.15 保留最近六次有战斗的远征。重练以入场快照和当前规则建立内存副本。退出和结算不得写入正式档、重复计奖或改变制卡随机序列。补充失血来源、战败写盘重试与首信回看。
- Mac 上含图形窗口的自动检查通过 33/33，六趟连续远征共 71 场重练结果一致。180 局配对脚本中使用飞牌和冲刺通关 87/90，只移动和普攻通关 72/90。保留原有经济数值。真人首局、留存和实机性能尚无结论。

## 下一位开发者先解决什么

1. **Android 切回黑屏。** 0.15 在 Android 14 ARM64、四核、2 GB、SwiftShader、1200 × 540 的模拟器中，打开手记后切到桌面约 5 秒再返回，一次截到黑屏，后两次正常。三次均有 EGL_BAD_SURFACE。见[图形日志](../Codex/work/v15/mobile-surface.txt)和[切换记录](../Codex/work/v15/mobile.txt)。检查 main.gd 的恢复通知与 ink.gd 的场景缓存重建。真机复现时分别记录冷启动、快速切换、锁屏、重练失焦后的画面、输入、存档和错误日志。旧版 0.14.1 另有一次模拟器触摸无响应。
2. **做真机和 Windows 验收。** 安卓中低两档各三轮和连续战斗 30 分钟，记录 P95/P99 帧耗、内存峰值和安全区。Windows x86-64 只查过打包资源，需在目标系统首次启动、存档、退出、重启和完整出征。Mac 本机临时签名，未公证。安卓使用调试签名，覆盖安装要求签名相同。新开发机请用独立测试设备或模拟器，勿卸载有玩家存档的包。
3. **完成六人试玩。** 先自由玩，再用 BlindTest.zip 里的 Blind/index.html 看六段静音画面。五分钟内独立封卡至少 5/6，解释保留理由和十分钟内主动做第二张各至少 4/6，新版三幕威胁辨认全对至少 5/6。观察三槽卡玩家是否理解精准闪避的收益，以及失血后是否会重练。达标再考虑 30 人封测。真人记录不要提交至仓库。
4. **发行前单独核对。** 沿用素材的商业授权、正式签名、升级和回退、隐私说明、渠道接入与审核均未完成。当前包供开发测试。

## 代码地图与复测

以下路径相对 Codex/outputs/Spark。修改交易时核对写盘失败回滚和重复输入，修改房间时保留种子与双档恢复测试。

| 负责内容 | 文件 |
| --- | --- |
| 输入、页面切换、失焦、战斗结算 | main.gd、atelier.tscn |
| 卡牌、交易、概率、委托、存档 | studio.gd、data/rules.json、data/book.json |
| 远征、战斗、房间与路径 | trail.gd、atlas.gd |
| 界面、战场、手记与来信 | menus.gd、ink.gd、art/history.gd、art/journal.gd、art/dial.gd |
| 测试、图片与音效生成、导出 | tests/、tools/、export_presets.cfg |

```sh
python3 tools/verify.py --godot godot
python3 tools/verify.py --godot godot --window
```

第一条可在无图形环境运行，第二条包含第一条和窗口测试。生成程序需安装对应的 4.3 导出模板并配置各平台依赖。Android 还需要 SDK、JDK 及本机调试签名。三个预设分别为 Android、Windows Desktop、macOS。存档为 spark-v1.0 和 spark-v1.1，保留有效旧档作回退。仓库不含个人存档、密钥、SDK 或引擎缓存。

原项目基线为 [kunkun-11/card-reforge-atelier 的 b39744a](https://github.com/kunkun-11/card-reforge-atelier/commit/b39744a1d5d9bbbfbe4b18aa6866c5ddd5fd1f5c)。旧版本下载和大型历史制作资料链接仍指向原仓库。GitHub 自带的源码下载包含全部版本与资料，SparkAtelier-Source.zip 只包含可独立导入的最新工程。
