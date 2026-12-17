[![坠速 · FALLTRACE — 第一人称山地速降](docs/media/banner.jpg)](https://github.com/yanverse-studio/falltrace/releases/latest)

# 坠速 · FALLTRACE

**第一人称山地自行车速降 · 4 大赛区 · 32 条赛道 · 6 辆车 · 离线六人竞速**

从最后一排出发，跟住前车减小风阻，攒够动能，再变线超车。

| 不用装引擎，选对应系统直接下载 | 包内启动文件 |
| :--- | :--- |
| [Windows · x64](https://github.com/yanverse-studio/falltrace/releases/download/v0.3.2/Falltrace-0.3.2-Windows-x64.zip) | 解压整个目录，打开 `Falltrace.exe` |
| [macOS · Apple 芯片](https://github.com/yanverse-studio/falltrace/releases/download/v0.3.2/Falltrace-0.3.2-macOS-arm64.zip) | 解压，打开 `Falltrace.app`，注意下方签名说明 |
| [Linux · x86_64](https://github.com/yanverse-studio/falltrace/releases/download/v0.3.2/Falltrace-0.3.2-Linux-x64.zip) | 在解压目录运行 `chmod +x Falltrace.x86_64 && ./Falltrace.x86_64` |

[发行说明与 SHA-256](https://github.com/yanverse-studio/falltrace/releases/latest) · [Godot 完整工程](https://github.com/yanverse-studio/falltrace/archive/refs/tags/v0.3.2.zip) · [MIT 许可](LICENSE)

**0.3.2 是桌面试玩版。** 不需要账号或联网，不是手机安装包。Windows 和 Linux 请保留同目录的 `Falltrace.pck`。Mac 版为本地临时签名，未做 Apple 公证；Windows 版未做商业签名。若系统拦截，请不要关闭安全防护，改用下面的源码方式运行。开发和图形验证平台为 Apple Silicon；Windows、Linux 跨平台导出，已检查文件、载入关卡资源，未在目标系统实机测试。

**想先看新风景？** 按 **T** 选「迷雾森林 → 雾脊林道」。出发后越过第一个分段门，约 530 米处骑上木桥，能看见两侧的湖湾和远山。再试「云海绝壁 → 断云天路」，第一个跳台落地时留意右侧的红白灯塔。**C** 可在起点切到晴天，**F** 全屏，**H** 开关仪表。

## 先玩一局

- **回车出发**，W 踩踏，A / D 转向，S 刹车。第一次推荐游隼，保留辅助转向。帧率不稳时把 O 设置里的画质调到「流畅」。Tab 打开完整指南。
- **P 切换模式**：默认六人竞速，另有六人入门、六人精英和单人计时。六人赛为本机玩家与 5 名实时模拟的电脑骑手，**没有联网多人**。手柄在起点按 R3 切换模式，按 View 选赛道。
- **T 选赛道**：左右方向键换赛区，上下或数字键 1–8 选赛道，回车确认后回到起点。也可点击赛区和赛道名，再点「选择这条赛道」。每条主线长 2.40 km，5 段计时，31 个荧光门、11 个跳台、2 条断桥捷径。各条有独立的路线、坡度、过弯和障碍布局；分段点与部分桥梁、事件里程共用。
- **G 选车**：V 在整车与第一人称间切换，1–6 换车，鼠标拖动旋转，回车确认。C 换天气。F 全屏。
- **H 开关仪表**：默认开启。左上是计时和相邻名次，前 / 后表示对手领先 / 落后你的赛道米数。顶部是赛道进度，右侧是积分、路线和附近对手。左下看速度、路面和坡度，右下看踏频、模拟功率、挡位和动能。要精简教学提示，可在设置里关闭「骑行提示」，保留仪表和险情预警。

| 赛区 | 建议第一条 | 骑行特点 |
|:---|:---|:---|
| 01 迷雾森林 | 雾脊林道 · 423 m 落差 | 松林与湖岸交替，出弯能看见山脚的木屋。湿木桥宜提前刹车。 |
| 02 云海绝壁 | 断云天路 · 515 m 落差 | 沿瀑布和海蚀崖下切，远处有灯塔与帆船。橙桩外没有护栏，坠落会损失时间和动能，随后自动上车。 |
| 03 极昼雪岭 | 冰川隘口 · 429 m 落差 | 穿过雪松林和蓝冰拱，俯瞰冰湖。雪地转向更滑，霜线的宽胎更稳。 |
| 04 赤砂峡谷 | 落日石门 · 446 m 落差 | 远处的台地映着夕阳。穿过砂岩石门时注意外弯，浮砂会带走速度和抓地力。 |

### 赛区实录

点击图片查看每个赛区的游戏片段（无声，约 10 秒，含引擎内外拍镜头）。

| 迷雾森林 · MISTWOOD | 云海绝壁 · SKYSHORE |
| --- | --- |
| [![迷雾森林的林道追逐](docs/media/mistwood.webp)](docs/media/mistwood.mp4) | [![绝壁外侧的超车](docs/media/skyshore.webp)](docs/media/skyshore.mp4) |
| **极昼雪岭 · FROSTLINE** | **赤砂峡谷 · RED MESA** |
| [![穿过冰川](docs/media/frostline.webp)](docs/media/frostline.mp4) | [![日落下的岩拱](docs/media/mesa.webp)](docs/media/mesa.mp4) |

## 跟车、超车与飞跃

**传动与仪表**：六辆车的曲柄、脚踏和鞋底使用同一组转轴，前踩时从最高点向车头运动，在前侧下压，左右脚相差半圈。前后轮分别按各自轮速转动。松开 W 后车轮仍能滑行，踏频会逐渐降到零。青色短条显示有效踩踏力度，RPM 是曲柄每分钟转数，W 是游戏按模拟扭矩与角速度估算并平滑的踩踏功率，不包括下坡重力、电机助力和破风加速。它不是现实功率计的读数。

五名对手使用与你相同的 120 Hz 车辆动力学。会根据车速、路面和邻车选择走线、刹车、压坡、超车和分岔，不会靠传送追上玩家。骑手之间会避让和软接触；不是自由碰撞或多刚体模拟。左上角显示名次与距头名的距离。终点榜单按你冲线的一刻结算：已到终点的人显示用时，尚未冲线的人显示剩余米数。S / A / B / C 是独立的计时评定。

- 在同一路线上，贴着前车的尾流跟骑能减小风阻、积攒动能。留约 2–12 米，看到「跟车蓄能」时准备变线。**Shift** 消耗 50 动能，破风约 2.4 秒。穿门、躲落石、极限擦身和超车也有奖励。
- 按住 C 低趴减风阻、抗横风；松开不会跳。Q / E 单独后刹，入弯轻点，出弯松开。按住空格压车，松开起跳；跳台自动起飞，下落末段按住空格能压坡着陆。
- 第一处岔口约 696 米靠左，第二处约 1604 米靠右。窄桥居中，建议保持 50 km/h 以上；旁边的主桥更宽。落石分别在 244 / 1925 米，融水或薄冰在 354 / 966 / 1378 米，桥面横风在 533–571 / 2019–2056 米。动态天气在第三段前后转差，后段转晴。
- 本机个人最佳按「赛道、赛制和对手难度、天气、辅助」分开保存。单人计时可追逐最佳幽灵。首次读取旧版设置，写入 `user://rider-v3.ini`。0.2 的雾脊林道单人纪录继续有效，六人赛不会覆盖它。

| 车 | 结构和车头辨识 | 骑行差异 |
| --- | --- | --- |
| 01 游隼 / Kestrel | 四连杆、双肩前叉、29 英寸轮组 | 转向、制动和吸震均衡 |
| 02 霜线 / Frost | 宽胎、前后挡泥板、护手、随朝向转动的罗盘 | 湿地抓地损失小，涉水阻力和飞溅较低，干路滚阻大 |
| 03 焰尾 / Cinder | 低伏一体把、五辐轮、实时车速表 | 低风阻长轴距，直线保速，湿地急弯需提早减速 |
| 04 云雀 / Lark | 26 英寸单速硬尾、高抬把和横垫 | 轻、短、变向快、易跳起，无后胆，重落地惩罚更明显 |
| 05 紫电 / Volt | 中置电机、集成电池、圆形动能表 | 踩踏时有低速助力，滑行时断开；圆表冲刺时显示余量百分比 |
| 06 岩甲 / Basalt | 桁架车身、倒置双肩叉、长行程弹簧、号码板 | 高落差缓冲能力强，较重，转向慢 |

## 操作

| 操作 | 键盘 / 鼠标 | 标准手柄 |
| --- | --- | --- |
| 踩踏，空中压低车头 | W / ↑ | RT |
| 前后轮制动，空中抬起车头 | S / ↓ | LT |
| 控制走线 | A、D 或 ←、→ | 左摇杆、十字键 |
| 单独后刹 / 控滑 | Q 或 E | LB |
| 低趴，减风阻和横风影响 | 按住 C | 按住 RB |
| 压车 / 松开起跳 / 落地前压坡 | 空格 | A |
| 破风，消耗 50 动能 | Shift | X |
| 回到主线 / 暂停 | 退格 / Esc | Y / Start |
| 车库选车 / 旋转 | G、1–6、左右键 / 拖动 | X、LB / RB、右摇杆 |
| 车库试握 / 确认 | V / 回车 | Y / A |

起点按 P 切模式、T 换赛道、C 换天气，Tab 看指南，O 设置，F 切换全屏，M 静音。骑行中 H 隐藏或恢复仪表，R 重来。手柄按 Godot 的标准映射读取；未做实体手柄兼容性或震动强度验收。「舒适镜头」减小视角变化、震动和飞溅，关闭速度模糊和手柄震动。帧数不稳先把画质切到「流畅」。

## 从源码运行

使用 Godot 4.8 标准版，导入仓库中的 `game/project.godot`，等导入完成后按 F5。没有插件、Git LFS、后端服务或编辑时联网要求。美术网格、地景、声音和界面字体已随工程提供。命令行从仓库根目录执行：

```sh
godot --headless --path game --import
godot --path game
```

复现测试和导出（下例使用 POSIX shell；导出需安装对应版本的官方模板）：

```sh
godot --headless --path game --script "$PWD/verification/pedals.gd"
godot --headless --path game --script "$PWD/verification/ride.gd" -- full
godot --headless --path game --script "$PWD/verification/race.gd"
mkdir -p build
godot --headless --path game --export-release Windows "$PWD/build/Falltrace.exe"
godot --headless --path game --export-release Linux "$PWD/build/Falltrace.x86_64"
godot --headless --path game --export-release macOS "$PWD/build/Falltrace.app"
```

[回归结果](verification/summary.txt) · `ride.gd` 支持 `-- district 0 full` 到 `-- district 3 full`；`race.gd` 可按赛区运行。测试通过脚本输入，完赛可能包含失误和恢复，不代表每条跑法都能无伤通关。

### 维护入口

- `game/game/game.gd` 负责场景、输入、镜头；`interface.gd` 负责菜单、仪表和排名。
- `run.gd`、`trail.gd`、`chassis.gd` 负责轨迹约束、惯性、气动阻力、轮速、悬挂、路面和恢复。`pack.gd` 负责电脑骑手、同场避让、尾流与名次；`competition.gd` 负责近远景骑手和踩踏动画。
- `bikes.json`、`bicycle.gd`、`rider.gd` 负责六辆车和双手。`hazards.gd` 和 `trail_fx.gd` 使用同一个骑行时钟。`forest.gd`、`archive.gd` 按赛道加载资源，按 48 米区块裁切。`records.gd` / `mixer.gd` 负责本机成绩和声音。
- `game/meshes/*.ride` 为场景编译结果，`FTR2` 是 JSON 索引与 Godot 数组，`FTZ3` 是其 Zstandard 外层。`game/game/trails.json` 为选关索引。导出时保留预设的 `.ride` 和 `.json` 规则。

### 可选：重建资源

`tools/` 仅用于修改资产，常规运行无需 Python。建议 Python 3.13 + `tools/requirements.txt`。脚本会覆盖对应成品文件，请在副本中运行。

```sh
python3 tools/scripts/build_tour.py          # 编译全部 32 条；可附 0–31 的编号仅重做指定路线
python3 tools/scripts/rootshade.py           # 原雾脊林道的植被接触阴影
python3 verification/scenery.py              # 检查远景、树量和原版比赛数据指纹
python3 tools/scripts/bike.py                # 六辆车、手套、仪表、贴花
python3 tools/scripts/peloton.py             # 头盔、骑行服、近景关节及低精度远景骑手
python3 tools/scripts/weatherkit.py          # 事件、路牌、飞鸟和碎屑
python3 tools/scripts/score.py               # 原创音乐及基础声音
python3 tools/scripts/motion.py              # 机械声、落石、风和涉水声
```

`tools/scripts/tour.py` 中的分区表、固定种子和路线参数决定各条赛道。`ridge.py` 计算曲线、倾角、宽度与越界区间。它的 `vista()` 让路外地形、`biome.py` 的树群和 `geography.py` 的岩柱在同一侧让出视野。`backcountry.py` 在更远处生成独立的三维湖岸、山脊和地标，`horizon.py` 烘焙最远处的全景。修改路线后请检查 `hazards.gd` 中相应的里程与计时数据。`verification/scenery.py` 用原版线路和赛事数据校验仅涉及美术的改动；若有意改变赛道设计，需重新评估测试基准。

`tools/assets/polyhaven.json` 记录原始 CC0 图片的 URL 与 SHA-256。仅在需要重烘焙时运行 `python3 tools/fetch_originals.py --fetch`，之后运行 `tools/scripts/textures.py` 和 `horizon.py`。`branding.py` 重绘字标需本机拥有 Hiragino Sans GB；工程内已有成品，不分发系统字体。`glyphs.py` 可从 Noto Sans SC 原文件重做改名的中文子集。重建后重新导入，`importsettings.py` 可恢复纹理 mipmap 和循环标记。

## 许可

本仓库中的原创程序、车辆、关卡设计、原声和其他原创游戏素材按 [MIT](LICENSE) 许可开放。第三方素材保留其各自的许可：Godot 及依赖见 [引擎许可](game/licenses/Godot-MIT.txt) 与 [第三方通知](game/licenses/Godot-third-party.txt)，Barlow 与 Trail SC 字体为 SIL OFL 1.1，Poly Haven 摄影底图为 CC0。详见 [游戏美术与声音署名](game/licenses/Assets.txt)。

**English** — Offline first-person downhill MTB racing in Godot 4.8. 32 courses, four regions, six bikes, five CPU rivals or solo time trial. UI in Simplified Chinese. Pick your desktop build above. Enter starts; T selects a track, G opens the garage, P switches mode. WASD to ride, C to tuck, Q/E for the rear brake, Space for a jump, Shift to boost. Extract the entire folder. If macOS blocks the ad-hoc build, run the project in Godot instead.
