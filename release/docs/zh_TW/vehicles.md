# Swaying Waying — 車輛作者指南

[🌐 選擇語言](../../README.md) · [玩家指南](README.md) · [軌道作者指南](tracks.md)

大多數車輛可自動適配。請保留現有中繼資料和原始變換器。模型無需依賴 Swaying Waying。將範例中的欄位新增到現有表中。

## 功能標籤

將標籤新增到 `metadata.transportVehicle.filterTags`（位於 `.mdl` 檔案中）。保留原有標籤。

```lua
filterTags = { "default", "swaying_waying_none" },
```

| 標籤 | 作用 |
| --- | --- |
| `swaying_waying_none` | 保持整個模型不變。優先順序最高。 |
| `swaying_waying_only_camera` | 保留原始運動。忽略搖擺選項，只允許穩定攝影機。 |
| `swaying_waying_no_camera` | 允許搖擺，不新增攝影機或視角標籤。 |

同時使用後兩個標籤會停用兩項功能。玩家設定仍然有效。僅允許攝影機時，**穩定**和**兩者**及其額外模式可提供穩定視角。原有攝影機不受影響。

## 車輛反應

可以組合一個強度標籤和一個配置標籤。同一組內的兩個標籤衝突時，模組會發出警告並忽略這一組。

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| 強度標籤 | 倍率 |
| --- | --- |
| `swaying_waying_rougher` | 1.25× |
| `swaying_waying_smoother` | 0.7× |

| 配置標籤 | 開始增強 (km/h) | 全強度 (km/h) | 短波 (m) | 第三波 (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| 預設 | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

選擇**開啟**時，從 5 km/h 到開始增強的速度，強度保持在 5%。之後逐漸升至全強度。**與速度無關的搖擺**會略過增強過程。所有配置的長波波長均為 65 m。

車輛差異為正常時，`metadata.transportVehicle.comfortFactor` 為 0、0.5、1 分別對應系數 1.1、1、0.9。僅對明確包含 `PASSENGERS` 的貨物項目生效。缺失、自動（−1）或無效值對應系數 1。可用年份沒有影響。

維護系數從最佳狀態的 0.95 到最差狀態的 1.1。模組先按比例調整各自動系數與 1 的差值，再將系數相乘。強度標籤始終全額生效。

| 車輛差異 | 比例 |
| --- | --- |
| 關閉 | 0% |
| 減弱 | 50% |
| 正常 | 100% |
| 增強 | 150% |
| 強烈 | 200% |

## 選擇單個車身

將 `swayingWaying` 新增到 `metadata`。將 `group` 設為節點名。該名稱必須在每個啟用的細節層級（LOD）中恰好出現一次。

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

只有列出的組及可移動的下級節點會搖擺。任何啟用的 LOD 中的必要分段無法適配時，整個模型保持原樣。

## 鉸接車輛和煤水車

為每個獨立運動的車身定義一個分段。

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

- 使用 1 至 32 個項目，從索引 1 開始連續排列。分段不能巢狀排列，也不能共用名稱或別名。
- `lag` 為必填項，必須是大於或等於 0 m 的有限距離。前段使用 0。偏移 8 m 表示從後方 8 m 處取樣。長波會考慮車身朝向。各段共用彎道外傾。
- 用選填欄位 `wheelbase` 指定支點間距（2–30 m）。此值影響俯仰和升沉。分段值優先於模型值。未指定時依次使用虛擬轉向架位置、限制在有效範圍內的車長的 65%、10 m。

自動分段要求車身組在各啟用的 LOD 中一致。每組至少需要兩個支點。最前和最後的支點相距 2–30 m。相鄰組的支點跨度中點間距不得小於 2 m。否則合適的組可共用搖擺。

## 不同 LOD 的名稱

名稱不同時，使用非空的 `groupsByLod` 對照表。只可引用已有的 LOD，從 0 開始。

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

未列出的 LOD 使用 `group`。如果對照完整，此欄位可以是邏輯名稱。若附件需要無動畫的錨點，也應列出未啟用的 LOD。

## 支點和座標軸

預設旋轉中心使用該組在模型中的 X 和 Y 座標。模型邊界決定 Z。要覆蓋預設值，請提供相對於模型原點的三個有限座標，單位為公尺。所有 LOD 共用同一旋轉中心。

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

使用 `axes = "model"` 時，X 軸沿車長，Y 軸橫向，Z 軸向上。模組會補償旋轉、鏡像和縮放。要使用局部方向，請選用 `axes = "group"`，各軸必須正交。旋轉中心仍用模型座標。變換必須是可逆的仿射變換。

## 固定零件

選擇 `body`。將固定機構放在該組之外。含有 `metadata.railVehicle.config.axles` 中所列車軸的分支保持固定。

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

其他子節點繼承運動。如果父節點還包含車軸，請直接選擇車身。沒有子節點和動畫的空命名定位點也可移動。

要自動辨識傾擺車身，請將它與轉向架放在同一級。將剛性幾何體和附件蒙皮直接掛在車身下。每個蒙皮至少需要一根帶動畫的骨骼。骨骼必須是沒有網格和獨立定位的葉節點。將貫通道留在組外。相鄰車鉤獨立運動。

## 搖擺範圍

`skipFromLod` 指定首個無搖擺的 LOD。取值從 1 到 LOD 總數，有無分段均可使用。值為 2 時包含 LOD 0 和 1。原有較長的回呼範圍保持不變。擴充自訂變換器的範圍前，請檢查每個新增的 LOD。

自動選擇不小於 350 m 且最接近 500 m 的 `visibleTo` 邊界。距離相同時取較短者。若都小於 350 m，則所有 LOD 都可用。距離缺失或無效時按 LOD 數量選擇。自動選擇遵守自訂限制。

有蒙皮貫通道時，模組可以排除末尾沒有車軸的 LOD。其餘 LOD 的車身、轉向架數量和車軸數量必須一致。明確指定的限制嚴格生效。可見距離不變。

## 自訂變換器和附件

使用名稱引用。新旋轉中心可能使快取的索引失效。模組會轉發更新、粒子和模型生成回呼及其參數。無法解析回呼時不進行適配。

若每個啟用的 LOD 都有已知懸吊動畫，模組會保留原懸吊。USRA 的 `sway` 和 `tender_sway` 使用 `::/vehicle/shared/ani/tilt.ani`。AM415 的 `am_lift`、`am_pitch` 和 `am_roll` 使用對應的 `ani/am_*.ani` 檔案。可使用僅攝影機標籤允許新增攝影機。

`seatProvider.seats[].group`、`particleSystem.emitters[].child` 和 `cameraConfig.positions[].group` 的數字索引從 LOD 0 的根節點開始，按先序走訪從 0 計數。每個目標必須有唯一名稱。`cargoEntry.seats` 中的數字是從 0 開始的座位索引。清單不可有空缺。

所有 LOD 使用相同的攝影機錨點名稱。不同車身網格共用錨點時，剛性座標系必須一致，且不能有獨立定位、動畫或名稱衝突。

對於動態生成的車身，在 `metadata.transformatorConfig.params.randomGroups` 的每個項目中，用 `models` 連續列出資源名稱，用 `locators` 連續列出父節點名稱。非空模型清單視為車身內容。只有這些定位點引用會自動跟隨移動的附件。

## 配置錯誤

在 `stdout.txt` 中尋找模型和欄位。未知欄位或無效值會阻止適配。請為模組保留 `metadata.transformatorConfig.params.swayingWaying`。

| 日誌 | 處理方法 |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | 設定第二段的偏移量。 |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | 檢查第二個 LOD 中名稱的拼寫和大小寫。 |
| `has no movable body content` | 檢查固定車軸分支。 |

## 檢查模型

在[原始碼儲存庫](https://github.com/APasz/transportfever3-swaying-waying)中使用 Python 3.10+ 和 Lua 5.2+ 執行以下指令。帶類型的資源需要 `tl`。遊戲安裝套件不含檢查工具。

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- 省略目標可檢查基礎遊戲模型。模組目錄需要 `mod.json`。
- 獨立檔案可視需要使用 `--namespace`。多個資源提供方可重複使用 `--dependency`。
- 用 `--game-dir` 或 `TPF3_GAME_DIR` 選擇遊戲目錄。用 `--verbose` 查看各 LOD 的詳細資訊。

載入錯誤、靜止時的幾何體或材質變化、沒有軌道車輛模型都會導致檢查失敗。`--strict` 還會將警告和略過的軌道車輛視為失敗。明確排除、僅攝影機和已知懸吊模型可以通過。檢查工具不生成攝影機。

在遊戲內測試兩個方向和 LOD 切換。啟用預期的模組，檢查車輪、鉸接處、車門、座位、標識、粒子和攝影機。

<!-- en: d807df74f15dfb9e46923de89d2d02f7156328a0db9abff9b8e3a2fe0d27028a -->
