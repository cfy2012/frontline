# 素材来源

项目里所有外部素材都是 CC0（公共领域），可以商用、可以改、不需要署名。这里记录来源只为方便以后替换或追溯。

## 贴图（ambientCG，CC0）

| 目录 | 原始文件名 | 用途 |
|---|---|---|
| `assets/pbr/Concrete034` | Concrete034_1K-JPG | 建筑外墙 |
| `assets/pbr/Concrete016` | Concrete016_1K-JPG | 建筑外墙（另一种） |
| `assets/pbr/Metal032` | Metal032_1K-JPG | 金属外墙板 |
| `assets/pbr/Gravel043` | Gravel043_1K-JPG | 地面砾石 |
| `assets/pbr/Asphalt033` | Asphalt033_1K-JPG | 街道沥青 |
| `assets/pbr/Ground037` | Ground037_1K-JPG | 备用地面 |

每套都用了 Color / NormalGL / Roughness 三张，已缩到 512×512 节省体积。许可文本见 https://ambientcg.com/license

## 模型（Poly Haven，CC0）

| 目录 | 资产名 | 用途 |
|---|---|---|
| `assets/props/concrete_road_barrier` | concrete_road_barrier | 路障 |
| `assets/props/wooden_military_crate` | wooden_military_crate | 军用木箱 |
| `assets/props/plastic_crate_01` | plastic_crate_01 | 塑料周转箱 |
| `assets/props/Barrel_01` | Barrel_01 | 油桶 |
| `assets/props/bolt_action_rifle_7_62` | bolt_action_rifle_7_62 | 备用（第一人称步枪已改为程序拼装，不再使用） |
| `assets/props/service_pistol` | service_pistol | 第一人称手枪 |

1K 贴图，许可见 https://polyhaven.com/license

## 音效

`assets/audio/*.wav` 全部由 `tools/make_audio.py` 用正弦波和噪声合成，没有引用任何现成音频。包括枪声、换弹、命中、脚步、空仓、占点提示，以及两段循环氛围音（风声 `wind.wav`、远处交火 `battle.wav`）。

士兵的迷彩布料用 Godot 内置 `FastNoiseLite` 生成噪声贴图，没有外部素材。

## 实拍贴图

`assets/textures/facade_teach.jpg`、`tower_face.jpg` 用用户提供的校园实拍照片（`IMG_0102.JPG`、`IMG_0101.JPG`）裁切透视矫正拼成，只用于校园建筑立面。

## 校徽

`assets/textures/songnan_badge.webp` 是用户提供的松南学校校徽，只用于校园门口牌楼上的展示。

## 生成脚本

- `tools/make_audio.py`：重新生成音效
- `tools/capture.gd`：跑起来自动截几张图放到 `docs/`
- `tools/bench.gd`：测平均帧率
- `tools/gameplay_test.gd`：不渲染，直接步进验证占点与比分逻辑
