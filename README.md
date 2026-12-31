# 沉星潮 · The Drowned Star

> 港口的钟响了十三下。第十四下，要等它醒来。

我们在用 Godot 4.8 制作横版像素游戏。首个版本包含五个区域的 10 位首领、15 种小怪和可运行的异种图鉴。每只敌人目前有一张静态精灵，动作、战斗逻辑和关卡还在设计阶段。

![五个区域的全部异种](docs/全员总览.png)

[战斗设定与掉落](docs/战斗设定.md) · [美术提示词](docs/图集提示词.md) · [角色数据](data/roster.json)

## 第一次打开

1. 用受邀的 GitHub 账号接受仓库邀请。用 GitHub Desktop 克隆 `wuyinhh/the-drowned-star`，或在终端执行下面的命令。
2. 在 Godot 4.8 标准版中导入根目录里的 `project.godot`，等待首次导入完成后按 F5。
3. 数字键 1–5 选择区域，方向键切换敌人，空格切换原始像素与放大视图，B 切换底色。只看美术也可以在本地双击 `docs/异种图鉴.html`，它是首版的离线快照。

```sh
git clone https://github.com/wuyinhh/the-drowned-star.git
cd the-drowned-star
```

## 在哪里改

| 目录 | 内容 |
| --- | --- |
| `assets/bosses/`、`assets/enemies/` | 透明 PNG 精灵和 Godot 导入设置 |
| `assets/atlas/` | 5 张原始图集和裁切信息。坐标依次为左上角的 x、y、宽、高 |
| `assets/player/`、`assets/tiles/`、`assets/ui/`、`audio/` | 预留给角色、地形、界面和声音 |
| `scenes/`、`scripts/` | 图鉴场景与 GDScript 脚本 |
| `data/roster.json` | 图鉴运行时读取的中文设定和精灵路径 |
| `docs/`、`tests/` | 美术与策划资料、图鉴检查脚本 |

## 两个人怎么协作

- 开工前同步 `main`，从它新建自己的分支，例如 `art/player` 或 `game/player-move`。先约好谁改哪张图、哪个场景。
- 每次只提交一项功能。保留 Godot 生成的 `.uid` 和 `.import` 文件。编辑器缓存 `.godot/` 已忽略。
- 在 Godot 里运行确认后推送分支，在 GitHub 发起 Pull Request。另一人检查变更，合并后两边都同步 `main`。
- 更换敌人贴图时，同步检查 `data/roster.json` 和 `assets/atlas/regions.json` 中的编号、路径与尺寸。原始图集和离线 HTML 不会随运行时数据自动刷新。

## 检查图鉴

在项目根目录运行下列命令。若 Godot 未加入 PATH，请将 `godot` 替换为本机的 Godot 可执行文件路径。

```sh
godot --headless --import
godot --headless --script res://tests/bestiary_test.gd
```

出现 `PASS: 25 creatures` 表示图鉴已逐项核对角色、图集引用、透明边和切换操作。
