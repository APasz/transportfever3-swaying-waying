# Swaying Waying — 车辆作者指南

[🌐 选择语言](../../readme.md) · [玩家指南](readme.md) · [轨道作者指南](tracks.md)

大多数车辆可自动适配。请保留现有元数据和原始变换器。模型无需依赖 Swaying Waying。将示例中的字段添加到现有表中。

## 功能标签

将标签添加到 `metadata.transportVehicle.filterTags`（位于 `.mdl` 文件中）。保留原有标签。

```lua
filterTags = { "default", "swaying_waying_none" },
```

| 标签 | 作用 |
| --- | --- |
| `swaying_waying_none` | 保持整个模型不变。优先级最高。 |
| `swaying_waying_only_camera` | 保留原始运动。忽略摇摆选项，只允许稳定摄像机。 |
| `swaying_waying_no_camera` | 允许摇摆，不添加摄像机或视角标签。 |

同时使用后两个标签会禁用两项功能。玩家设置仍然有效。仅允许摄像机时，**稳定**和**两者**及其额外模式可提供稳定视角。原有摄像机不受影响。

## 车辆响应

可以组合一个强度标签和一个配置标签。同一组内的两个标签冲突时，模组会发出警告并忽略这一组。

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| 强度标签 | 倍率 |
| --- | --- |
| `swaying_waying_rougher` | 1.25× |
| `swaying_waying_smoother` | 0.7× |

| 配置标签 | 开始增强 (km/h) | 全强度 (km/h) | 短波 (m) | 第三波 (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| 默认 | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

选择**开启**时，从 5 km/h 到开始增强的速度，强度保持在 5%。之后逐渐升至全强度。**与速度无关的摇摆**会跳过增强过程。所有配置的长波波长均为 65 m。

车辆差异为正常时，`metadata.transportVehicle.comfortFactor` 为 0、0.5、1 分别对应系数 1.1、1、0.9。仅对明确包含 `PASSENGERS` 的货物条目生效。缺失、自动（−1）或无效值对应系数 1。可用年份没有影响。

维护系数从最佳状态的 0.95 到最差状态的 1.1。模组先按比例调整各自动系数与 1 的差值，再将系数相乘。强度标签始终全额生效。

| 车辆差异 | 比例 |
| --- | --- |
| 关闭 | 0% |
| 减弱 | 50% |
| 正常 | 100% |
| 增强 | 150% |
| 强烈 | 200% |

## 选择单个车身

将 `swayingWaying` 添加到 `metadata`。将 `group` 设为节点名。该名称必须在每个启用的细节层级（LOD）中恰好出现一次。

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

只有列出的组及可移动的下级节点会摇摆。任何活动 LOD 中的必要分段无法适配时，整个模型保持原样。

## 铰接车辆和煤水车

为每个独立运动的车身定义一个分段。

```lua
swayingWaying = {
    skipFromLod = 2,
    wheelbase = 12.0,
    sections = {
        { group = "engine_body", lag = 0.0 },
        { group = "tender_body", lag = 8.0, wheelbase = 8.0 },
    },
},
```

- 使用 1 至 32 个条目，从索引 1 开始连续排列。分段不能嵌套，也不能共用名称或别名。
- `lag` 为必填项，必须是大于或等于 0 m 的有限距离。前段使用 0。偏移 8 m 表示从后方 8 m 处采样。长波会考虑车身朝向。各段共用弯道外倾。
- 用可选字段 `wheelbase` 指定支点间距（2–30 m）。此值影响俯仰和升沉。分段值优先于模型值。未指定时依次使用虚拟转向架位置、限制在有效范围内的车长的 65%、10 m。

自动分段要求车身组在各启用的 LOD 中一致。每组至少需要两个支点。最前和最后的支点相距 2–30 m。相邻组的支点跨度中点间距不得小于 2 m。否则合适的组可共用摇摆。

## 不同 LOD 的名称

名称不同时，使用非空的 `groupsByLod` 映射表。只可引用已有的 LOD，从 0 开始。

```lua
swayingWaying = {
    skipFromLod = 2,
    sections = {
        {
            group = "body",
            lag = 0.0,
            groupsByLod = {
                [0] = "body_high",
                [1] = "body_medium",
                [2] = "body_low",
            },
        },
    },
},
```

未列出的 LOD 使用 `group`。如果映射完整，此字段可以是逻辑名称。若附件需要无动画的锚点，也应列出非活动 LOD。

## 支点和坐标轴

默认旋转中心使用该组在模型中的 X 和 Y 坐标。模型边界决定 Z。要覆盖默认值，请提供相对于模型原点的三个有限坐标，单位为米。所有 LOD 共用同一旋转中心。

```lua
swayingWaying = {
    sections = {
        {
            group = "offset_body",
            lag = 0.0,
            pivot = { x = 4.0, y = 0.0, z = 0.8 },
        },
    },
},
```

使用 `axes = "model"` 时，X 轴沿车长，Y 轴横向，Z 轴向上。模组会补偿旋转、镜像和缩放。要使用局部方向，请选用 `axes = "group"`，各轴必须正交。旋转中心仍用模型坐标。变换必须是可逆的仿射变换。

## 固定部件

选择 `body`。将固定机构放在该组之外。含有 `metadata.railVehicle.config.axles` 中所列车轴的分支保持固定。

```text
RootNode
  body
    body_mesh
    windows
    doors
  bogie_front
  bogie_rear
  fixed_mechanism
```

其他子节点继承运动。如果父节点还包含车轴，请直接选择车身。没有子节点和动画的空命名定位点也可移动。

要自动识别倾摆车身，请将它与转向架放在同一级。将刚性几何体和附件蒙皮直接挂在车身下。每个蒙皮至少需要一根带动画的骨骼。骨骼必须是没有网格和独立定位的叶节点。将贯通道留在组外。相邻车钩独立运动。

## 摇摆范围

`skipFromLod` 指定首个无摇摆的 LOD。取值从 1 到 LOD 总数，有无分段均可使用。值为 2 时包含 LOD 0 和 1。原有较长的回调范围保持不变。扩展自定义变换器的范围前，请检查每个新增的 LOD。

自动选择不小于 350 m 且最接近 500 m 的 `visibleTo` 边界。距离相同时取较短者。若都小于 350 m，则所有 LOD 都可用。距离缺失或无效时按 LOD 数量选择。自动选择遵守自定义限制。

有蒙皮贯通道时，模组可以排除末尾没有车轴的 LOD。其余 LOD 的车身、转向架数量和车轴数量必须一致。显式限制严格生效。可见距离不变。

## 自定义变换器和附件

使用名称引用。新旋转中心可能使缓存的索引失效。模组会转发更新、粒子和模型生成回调及其参数。无法解析回调时不进行适配。

若每个活动 LOD 都有已知悬挂动画，模组会保留原悬挂。USRA 的 `sway` 和 `tender_sway` 使用 `::/vehicle/shared/ani/tilt.ani`。AM415 的 `am_lift`、`am_pitch` 和 `am_roll` 使用对应的 `ani/am_*.ani` 文件。可使用仅摄像机标签允许添加摄像机。

`seatProvider.seats[].group`、`particleSystem.emitters[].child` 和 `cameraConfig.positions[].group` 的数字索引从 LOD 0 的根节点开始，按先序遍历从 0 计数。每个目标必须有唯一名称。`cargoEntry.seats` 中的数字是从 0 开始的座位索引。列表不可有空缺。

所有 LOD 使用相同的摄像机锚点名称。不同车身网格共用锚点时，刚性坐标系必须一致，且不能有独立定位、动画或名称冲突。

对于动态生成的车身，在 `metadata.transformatorConfig.params.randomGroups` 的每个条目中，用 `models` 连续列出资源名称，用 `locators` 连续列出父节点名称。非空模型列表视为车身内容。只有这些定位点引用会自动跟随移动的附件。

## 配置错误

在 `stdout.txt` 中查找模型和字段。未知字段或无效值会阻止适配。请为模组保留 `metadata.transformatorConfig.params.swayingWaying`。

| 日志 | 处理方法 |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | 设置第二段的偏移量。 |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | 检查第二个 LOD 中名称的拼写和大小写。 |
| `has no movable body content` | 检查固定车轴分支。 |

## 检查模型

在[源代码仓库](https://github.com/APasz/transportfever3-swaying-waying)中使用 Python 3.10+ 和 Lua 5.2+ 运行以下命令。带类型的资源需要 `tl`。游戏安装包不含检查工具。

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- 省略目标可检查基础游戏模型。模组目录需要 `mod.json`。
- 独立文件可按需使用 `--namespace`。多个资源提供方可重复使用 `--dependency`。
- 用 `--game-dir` 或 `TPF3_GAME_DIR` 选择游戏目录。用 `--verbose` 查看各 LOD 的详细信息。

加载错误、静止时的几何体或材质变化、没有轨道车辆模型都会导致检查失败。`--strict` 还会将警告和跳过的轨道车辆视为失败。明确排除、仅摄像机和已知悬挂模型可以通过。检查工具不生成摄像机。

在游戏内测试两个方向和 LOD 切换。启用预期的模组，检查车轮、铰接处、车门、座位、标识、粒子和摄像机。

<!-- en: de9f410c0c09975adea24a59dfad381b742c3d4ac0f4c182f8cbf5323f791d0b -->
