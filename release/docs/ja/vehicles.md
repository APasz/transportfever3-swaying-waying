# Swaying Waying — 車両制作者ガイド

[🌐 言語一覧](../../README.md) · [プレイヤーガイド](README.md) · [線路制作者ガイド](tracks.md)

ほとんどの車両は自動で動作します。既存のメタデータと変換処理を残してください。Swaying Waying への依存関係は不要です。例にある項目を既存のテーブルに追加します。

## 機能タグ

`metadata.transportVehicle.filterTags` にタグを追加します。この項目は `.mdl` ファイル内にあります。既存のタグは残してください。

```lua
filterTags = { "default", "swaying_waying_none" },
```

| タグ | 効果 |
| --- | --- |
| `swaying_waying_none` | モデル全体を変更しません。このタグを最優先します。 |
| `swaying_waying_only_camera` | 元の動きを維持します。揺れの設定を無視し、安定したカメラだけを許可します。 |
| `swaying_waying_no_camera` | 揺れを許可します。カメラやカメラのラベルは追加しません。 |

後の 2 つを併用すると両機能が無効になります。プレイヤーの設定も適用されます。カメラのみの場合は **安定** と **両方** および各追加モードで安定した視点を使えます。既存のカメラは残ります。

## 車両の反応

強さとプロファイルのタグを 1 つずつ組み合わせます。同じ種類でタグが競合すると、警告を出してその組を無視します。

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| 強さのタグ | 倍率 |
| --- | --- |
| `swaying_waying_rougher` | 1.25× |
| `swaying_waying_smoother` | 0.7× |

| プロファイルのタグ | 増加開始 (km/h) | 最大 (km/h) | 短波 (m) | 第 3 波 (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| 標準 | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

**オン** では 5 km/h から増加開始速度まで強さは 5% です。その後、最大まで増えます。**速度に依存しない揺れ** ではこの増加過程を省きます。長波の波長はすべて 65 m です。

車両ごとの差が標準の場合、`metadata.transportVehicle.comfortFactor` の値が 0、0.5、1 なら係数はそれぞれ 1.1、1、0.9 です。`PASSENGERS` を明示した貨物項目だけが対象です。未指定、自動（−1）、無効な値では係数は 1 です。登場年や引退年は影響しません。

整備係数は最良で 0.95、最悪で 1.1 です。各自動係数と 1 との差に下表の倍率を適用してから、係数同士を掛けます。強さのタグには常に指定どおりの倍率を使います。

| 車両ごとの差 | 倍率 |
| --- | --- |
| オフ | 0% |
| 小さい | 50% |
| 標準 | 100% |
| 大きい | 150% |
| 強い | 200% |

## 車体を 1 つ指定する

`swayingWaying` を `metadata` に追加します。`group` にノード名を指定します。対象の詳細度（LOD）ごとに同名のノードがちょうど 1 つ必要です。

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

指定したグループとその配下の移動可能なノードだけが動きます。対象の LOD で必要な区画が 1 つでも無効ならモデル全体を変更しません。

## 連接車両と炭水車

独立して動く車体ごとに区画を指定します。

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

- 1 から始まる連番で 1～32 件を指定します。区画の入れ子や名前と別名の重複はできません。
- `lag` は必須です。0 m 以上の有限の距離を指定します。先頭は 0 です。8 m なら 8 m 後方の動きを使います。長波には車体の向きを反映します。カーブでの傾きは全区画共通です。
- 任意の `wheelbase` に支点間の距離（2～30 m）を指定します。前後の傾きと上下動に影響します。区画の値をモデルの値より優先します。未指定の場合は仮想台車の位置、車体長の 65% を範囲内に収めた値、10 m の順に使います。

自動区分には対象の全 LOD で共通の車体グループが必要です。各グループに支点を 2 つ以上置きます。両端の支点の間隔は 2～30 m です。隣接グループの支点間の中点は互いに 2 m 以上離してください。条件を満たさない場合、対応するグループが同じ揺れを使うことがあります。

## LOD ごとの名前

名前が異なる場合は空でない `groupsByLod` に対応を指定します。既存の LOD だけを 0 から指定します。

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

省略した LOD は `group` を使います。全 LOD を指定すれば、この値は論理名でも構いません。付属品に動かない固定点が必要なら、対象外の LOD も指定します。

## 回転中心と軸

標準の回転中心はグループのモデル座標 X、Y を使います。Z はモデルの境界から決まります。変更するにはモデル原点からの有限な座標値を 3 つ、メートル単位で指定します。全 LOD で同じ回転中心を使います。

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

`axes = "model"` では X が前後、Y が左右、Z が上です。回転、反転、拡縮は自動補正します。グループの向きを使うには、軸を直交させて `axes = "group"` を指定します。回転中心はモデル座標のままです。変換は逆変換可能なアフィン変換にしてください。

## 固定部品

`body` を選択します。固定する機構はその外に置きます。`metadata.railVehicle.config.axles` にある車軸を含む枝は動きません。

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

他の子ノードは動きを継承します。親に車軸もある場合は車体を直接選択します。名前付きの空のロケーターも子やアニメーションがなければ動きます。

自動検出には傾く車体を台車と同じ階層に置きます。剛体メッシュと付属品のスキンを車体の直下に置きます。各スキンに動くボーンが必要です。ボーンにはメッシュや個別配置のない末端ノードだけを使います。連結幌は外に置きます。隣接する連結器は独立して動きます。

## 揺れの範囲

`skipFromLod` は揺れを止める最初の LOD です。区画の有無にかかわらず 1 から LOD 総数まで指定できます。2 なら LOD 0 と 1 が揺れます。既存の長いコールバック範囲は維持します。独自の変換処理の範囲を広げる前に追加の各 LOD を確認してください。

自動選択では 350 m 以上で 500 m に最も近い `visibleTo` の境界を使います。同差なら短い方を優先します。すべて 350 m 未満なら全 LOD が対象です。距離が不明または無効なら LOD 数を使います。独自の制限も適用します。

スキン付きの連結幌がある場合、末尾の車軸がない LOD を除くことがあります。残りの LOD では車体と台車数、車軸数が一致する必要があります。明示した制限は厳守します。表示距離は変わりません。

## 独自の変換処理と付属品

名前による参照を使います。回転中心を追加すると保存済みのインデックスが無効になることがあります。更新、粒子、モデル生成の各コールバックには引数も引き渡します。コールバックを解決できなければモデルを変更しません。

全対象 LOD に既知のサスペンションがあれば維持します。USRA は `sway` と `tender_sway` に `::/vehicle/shared/ani/tilt.ani` を使います。AM415 は `am_lift`、`am_pitch`、`am_roll` に対応する `ani/am_*.ani` を使います。カメラを許可するにはカメラ専用タグを使います。

`seatProvider.seats[].group`、`particleSystem.emitters[].child`、`cameraConfig.positions[].group` の数値は、元の LOD 0 のルートを 0 として先行順で数えたノード番号です。対象には一意の名前が必要です。`cargoEntry.seats` の数値は座席リストの 0 始まりの番号です。欠番を作らないでください。

全 LOD でカメラの固定点に同じ名前を使います。複数の車体メッシュで固定点を共有する場合は剛体の座標系を揃え、個別の配置やアニメーション、名前の競合を避けます。

生成する車体では `metadata.transformatorConfig.params.randomGroups` の各項目で、`models` にリソース名、`locators` に親の名前を連続した配列で指定します。空でないモデル一覧は車体の一部とみなします。このロケーター参照だけが動く付属品に自動で追従します。

## 設定エラー

`stdout.txt` でモデルと項目を確認します。不明な項目や無効な値があるとモデルを変更できません。`metadata.transformatorConfig.params.swayingWaying` は MOD 専用です。

| ログの内容 | 対処方法 |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | 2 番目の区画に遅れの距離を設定します。 |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | 2 番目の LOD で名前のつづりと大文字小文字を確認します。 |
| `has no movable body content` | 固定された車軸の枝を確認します。 |

## モデルを検査する

[ソースリポジトリ](https://github.com/APasz/transportfever3-swaying-waying)で Python 3.10 以上と Lua 5.2 以上を使い、次のコマンドを実行します。型付きリソースには `tl` が必要です。配布版に検査ツールは含まれません。

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- 対象を省略すると基本ゲームのモデルを検査します。MOD のフォルダーには `mod.json` が必要です。
- 単体ファイルでは必要に応じて `--namespace` を使います。他のリソース提供元ごとに `--dependency` を指定します。
- `--game-dir` または `TPF3_GAME_DIR` でゲームの場所を指定します。`--verbose` で各 LOD の詳細を表示します。

読み込みエラー、静止時の形状や材質の変化、鉄道車両モデルがない場合は検査に失敗します。`--strict` では警告や鉄道車両のスキップも失敗です。明示的な除外、カメラ専用、既知のサスペンションは許容します。カメラは生成しません。

ゲーム内で両方向に走らせ、LOD の切り替えを確認します。併用する MOD を有効にし、車輪、連接部、ドア、座席、ラベル、粒子、カメラを確認します。

<!-- en: d807df74f15dfb9e46923de89d2d02f7156328a0db9abff9b8e3a2fe0d27028a -->
