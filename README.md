# 卡牌词条重铸大师

**接手开发请先读 [星火 0.15 交接说明](docs/HANDOFF.md)**　[最新工程](Codex/outputs/Spark/) · [试玩包与实录](https://github.com/18182993672n-jpg/card-reforge-atelier-spark/releases) · [当前风险与复测](Codex/work/v15/README.md)

一家卡牌店，一座地牢。你刚做出一张能多打两发飞牌的好卡，顾客愿意加价收购。把它摆上货架，还是带它去挑战鹿王？出征结束，这张卡也就用完了。

**开发版 · 星火 0.15**　[Godot 工程](Codex/outputs/Spark/project.godot) · [玩法](Codex/outputs/Spark/README.md) · [远征手记与 180 局对照](Codex/work/v15/README.md) · [战斗复测](Codex/work/v141/README.md) · [首局与发行条件](Codex/work/v14/README.md)

进店做第一张卡，先看制卡台上的金字。走进首领房时，留意脚下的红色预警和右上方倒计时。想多赚一份星砂，可以在神龛选择寻灯试炼，在首领倒下前走过每一盏金灯。回到店里，打开账簿读信或翻看远征手记。原卡已经消耗，仍能带着那一战的入场状态重练。

![选一场远征重练](Codex/work/v15/3-1708-history.png)

| 三向动作 | 寻灯试炼 |
| --- | --- |
| ![主角动作](Codex/work/v14/actions.png) | ![金灯](Codex/work/v14/lamp.png) |
| 战斗预警 | 旅人来信 |
| ![月蚀](Codex/work/v141/act3-tell.png) | ![游侠青禾](Codex/work/v14/mail.png) |

**上一开发版 · 归灯 0.13**　[独立工程](Codex/outputs/Lantern/project.godot) · [玩法说明](Codex/outputs/Lantern/README.md) · [总监方案](docs/director-013.md) · [实测与验收](Codex/work/v13/README.md)

点货架旁的萤或按 L，读守灯人的第一封信。她要一张流星雨卡照亮回家的路。制卡台现在能同时比较各槽换完后保住组合的概率。试打两次，看看飞牌、回响与护盾分别做了什么。交给萤或留着出征，都由你决定。

| 归灯委托 | 同卡试打 |
| --- | --- |
| ![林间的信号](Codex/work/v13/letter1.png) | ![铁壁与流星雨的实战对照](Codex/work/v13/trial.png) |

**已发布试玩 · 星纹 0.12**　Godot 4.3 · 横屏像素风 · 简体中文 · Android / Windows

[下载 Windows 版](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.12.0/OpalAtelier.exe)　[下载 Android 版](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.12.0/OpalAtelier.apk)　[下载 0.12 工程](https://github.com/kunkun-11/card-reforge-atelier/releases/download/v0.12.0/OpalAtelier-Source.zip)　[所有版本](https://github.com/kunkun-11/card-reforge-atelier/releases)

![篝火营地，冒险队出发前的傍晚](Codex/work/v12/cover.png)

## 第一张卡怎么做

1. 进店点制卡台，购买 3、5 或 8 槽卡胚。基础槽自动抽取。
2. 点紫色栏查看星纹刻印。试试追踪「流星雨」，逐槽比较凑齐效果和机制词条的概率。
3. 选择保留、普通重铸或引导重铸。每张卡有一次付费引导机会，抽取后立刻覆盖，不能撤销。
4. 凑齐组合后手动启用刻印。封卡前可免费切换和试打，成卡后可出售、装备或制成母版。
5. 走进三幕地牢，击败首领后决定回店还是带着战利品继续深入。回店再用金币和星砂做下一张卡。

![制卡器与逐槽追踪](Codex/work/v13/risk.png)

| 选择刻印 | 引导重铸 |
| --- | --- |
| ![四种刻印](Codex/work/v12/marks.png) | ![五类引导概率](Codex/work/v13/guide.png) |
| 店内经营 | 首领战 |
| ![店铺](Codex/work/v13/shop.png) | ![首领战](Codex/work/v12/boss.png) |

**电脑操作**　WASD 或方向键移动，F 制卡，T 试打，B 仓库，Q 飞牌，空格闪避，Esc 返回或暂停。手机使用横屏触控。详见[星火玩法与存档](Codex/outputs/Spark/README.md)及[星纹原版](Codex/outputs/Opal/README.md)。

本项目的目标是把制卡、店铺经营与地牢冒险做成能在 TapTap 发行的独立游戏。当前仍在试玩，尚未接入 TapTap 服务，也未完成安卓真机兼容性验证。已发布的星纹 APK 使用调试签名，可能覆盖旧版程序。星火开发版使用独立包名。

## 从这里继续开发

在 Godot 4.3 中导入 [Codex/outputs/Spark/project.godot](Codex/outputs/Spark/project.godot)。根目录的 [game](game/) 为早期独立工程。第一次启动先让编辑器导入资源。

```sh
cd Codex/outputs/Spark
godot --headless --import
godot --headless --script res://tests/run.gd --quit
godot --headless --script res://tests/marks.gd --quit
godot --headless --script res://tests/temper.gd --quit
# 含图形窗口的完整回归
python3 tools/verify.py --godot godot --window
```

| 想了解什么 | 入口 |
| --- | --- |
| 游戏最终想做成什么 | [产品目标、发行准备与优先级](docs/vision.md) |
| 为什么反复改制卡与战斗 | [需求原话与开发决策](docs/conversations.md) |
| 最初的策划与界面参考 | [V0.2 Word 与参考图](Codex/references/) · [纯文本](Codex/work/v9/original.txt) · [早期美术记录](docs/early-notes.md) |
| 当前机制和数值 | [119 个启用词条及完整目录](Codex/outputs/Spark/data/book.json) · [费用、引导、刻印与地牢规则](Codex/outputs/Spark/data/rules.json) |
| 如何复测 | [测试计划](docs/director-013.md) · [自动检查](Codex/outputs/Spark/tests/) · [实测输出](Codex/work/v141/) |
| 如何找回历史版本与制作资料 | [归档地图、下载与授权说明](docs/archive.md) · [0.11 动作实录](Codex/outputs/Stride.mp4) |

本仓库公开供查看和试玩。项目未指定统一开源许可证。字体和第三方工具请遵循各自的许可条款。
