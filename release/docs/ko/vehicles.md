# Swaying Waying — 차량 제작 가이드

[🌐 언어 선택](../../README.md) · [플레이어 가이드](README.md) · [선로 제작 가이드](tracks.md)

대부분의 차량은 자동으로 작동합니다. 기존 메타데이터와 원래 변환기를 유지하세요. Swaying Waying을 필수 모드로 지정할 필요가 없습니다. 예시의 필드를 기존 테이블에 추가하세요.

## 기능 태그

`metadata.transportVehicle.filterTags`에 태그를 추가하세요. 이 항목은 `.mdl` 파일에 있습니다. 기존 태그를 유지하세요.

```lua
filterTags = { "default", "swaying_waying_none" },
```

| 태그 | 효과 |
| --- | --- |
| `swaying_waying_none` | 모델 전체를 그대로 둡니다. 이 태그를 최우선으로 적용합니다. |
| `swaying_waying_only_camera` | 원래 움직임을 유지합니다. 흔들림 옵션을 무시하고 안정 카메라만 허용합니다. |
| `swaying_waying_no_camera` | 흔들림은 허용하되 카메라나 카메라 이름표를 추가하지 않습니다. |

마지막 두 태그를 함께 쓰면 두 기능이 모두 꺼집니다. 플레이어 설정도 적용됩니다. 카메라만 허용하면 **안정**과 **둘 다** 및 각각의 추가 모드에서 안정 시점을 사용할 수 있습니다. 기존 카메라는 유지됩니다.

## 차량 반응

강도 태그와 프로필 태그를 하나씩 조합하세요. 같은 종류의 태그가 충돌하면 경고를 남기고 해당 쌍을 무시합니다.

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| 강도 태그 | 배율 |
| --- | --- |
| `swaying_waying_rougher` | 1.25× |
| `swaying_waying_smoother` | 0.7× |

| 프로필 태그 | 증가 시작 (km/h) | 최대 (km/h) | 단파 (m) | 세 번째 파동 (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| 기본값 | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

**켜기**에서는 5 km/h부터 증가 시작 속도까지 강도가 5%입니다. 이후 최대 강도까지 증가합니다. **속도와 무관한 흔들림**은 증가 단계를 건너뜁니다. 모든 프로필에서 장파의 파장은 65 m입니다.

차량별 차이가 보통이면 `metadata.transportVehicle.comfortFactor` 값 0, 0.5, 1에 각각 계수 1.1, 1, 0.9를 적용합니다. `PASSENGERS`를 명시한 화물 항목만 해당합니다. 값이 없거나 자동(−1)이거나 잘못된 경우 계수는 1입니다. 사용 가능 기간은 영향을 주지 않습니다.

정비 계수는 최상의 상태에서 0.95, 최악의 상태에서 1.1입니다. 각 자동 계수와 1의 차이에 아래 비율을 적용한 다음 계수끼리 곱합니다. 강도 태그의 효과는 항상 전부 적용합니다.

| 차량별 차이 | 비율 |
| --- | --- |
| 끄기 | 0% |
| 감소 | 50% |
| 보통 | 100% |
| 증가 | 150% |
| 강함 | 200% |

## 차체 하나 선택

`swayingWaying`을 `metadata`에 추가하세요. `group`에 노드 이름을 지정하세요. 이 이름은 활성화된 각 세부 수준(LOD)에 정확히 한 번 있어야 합니다.

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

목록에 있는 그룹과 움직일 수 있는 하위 노드만 움직입니다. 활성 LOD 중 하나라도 필수 구간을 적용할 수 없으면 모델 전체를 그대로 둡니다.

## 관절 차량과 탄수차

독립적으로 움직이는 차체마다 구간을 지정하세요.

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

- 1부터 시작하는 연속 번호로 1–32개 항목을 지정하세요. 구간을 중첩하거나 이름 또는 별칭을 공유할 수 없습니다.
- 필수 항목 `lag`에는 0 m 이상의 유한한 거리를 입력하세요. 맨 앞은 0입니다. 8 m를 입력하면 8 m 뒤의 움직임을 사용합니다. 장파는 차체 방향을 고려합니다. 모든 구간에 같은 곡선 기울기를 적용합니다.
- 선택 항목 `wheelbase`에 지지점 사이의 거리(2–30 m)를 지정하세요. 이 값은 앞뒤 기울기와 수직 움직임에 영향을 줍니다. 구간 값이 모델 값보다 우선합니다. 값이 없으면 가상 대차 위치, 허용 범위로 조정한 차량 길이의 65%, 10 m 순으로 사용합니다.

자동 구간 설정에는 모든 활성 LOD에서 일관된 차체 그룹이 필요합니다. 각 그룹에는 지지점이 두 개 이상 필요합니다. 양 끝 지지점의 간격은 2–30 m여야 합니다. 이 구간의 중점은 이웃 그룹의 중점과 2 m 이상 떨어져야 합니다. 그렇지 않으면 적합한 그룹이 같은 흔들림을 사용할 수 있습니다.

## LOD별 이름

이름이 다르면 비어 있지 않은 `groupsByLod` 매핑을 사용하세요. 기존 LOD만 지정할 수 있으며 첫 번호는 0입니다.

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

생략한 LOD는 `group`을 사용합니다. 모든 LOD를 지정하면 이 값은 논리 이름이어도 됩니다. 부착물에 움직이지 않는 기준점이 필요하면 비활성 LOD도 포함하세요.

## 회전 중심과 축

기본 회전 중심은 모델 좌표계에서 그룹의 X, Y를 사용합니다. Z는 모델 경계로 결정합니다. 변경하려면 모델 원점 기준의 유한한 좌표 세 개를 미터 단위로 지정하세요. 모든 LOD에서 같은 회전 중심을 사용합니다.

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

`axes = "model"`을 사용하면 X는 길이 방향, Y는 폭 방향, Z는 위쪽입니다. 모드가 회전, 반사, 크기 조절을 보정합니다. 로컬 방향을 쓰려면 축을 직교하게 하고 `axes = "group"`을 지정하세요. 회전 중심은 모델 좌표를 유지합니다. 역변환 가능한 아핀 변환을 사용하세요.

## 고정 부품

`body`를 선택하고 고정할 장치를 그 밖에 두세요. `metadata.railVehicle.config.axles`에 있는 차축을 포함한 가지는 고정됩니다.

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

나머지 자식 노드는 움직임을 상속합니다. 부모에 차축도 있으면 차체를 직접 선택하세요. 이름이 있는 빈 로케이터도 자식과 애니메이션이 없으면 움직일 수 있습니다.

자동 감지를 위해 기울어지는 차체를 대차와 같은 계층에 두세요. 강체 형상과 부속품 스킨은 차체 바로 아래에 연결하세요. 각 스킨에는 움직이는 본이 필요합니다. 메시와 개별 배치가 없는 말단 본만 사용하세요. 연결 통로는 밖에 두세요. 인접한 연결기는 독립적으로 움직입니다.

## 흔들림 범위

`skipFromLod`는 흔들림을 멈추는 첫 LOD입니다. 구간 유무와 관계없이 1부터 LOD 총수까지 지정합니다. 2이면 LOD 0과 1이 흔들립니다. 기존 콜백 범위가 더 길면 유지합니다. 사용자 정의 변환기의 범위를 늘리기 전에 추가할 LOD를 모두 확인하세요.

자동 선택은 350 m 이상인 `visibleTo` 경계 중 500 m에 가장 가까운 값을 사용합니다. 차이가 같으면 짧은 쪽을 선택합니다. 모두 350 m 미만이면 모든 LOD를 사용합니다. 거리가 없거나 잘못되면 LOD 수를 사용합니다. 사용자 지정 제한도 적용합니다.

스킨이 있는 연결 통로에서는 차축이 없는 마지막 LOD들을 제외할 수 있습니다. 나머지 LOD는 차체와 대차 수, 차축 수가 일치해야 합니다. 명시한 제한을 엄격히 적용합니다. 표시 거리는 바뀌지 않습니다.

## 사용자 정의 변환기와 부착물

이름으로 참조하세요. 회전 중심을 추가하면 캐시한 인덱스가 무효가 될 수 있습니다. 모드는 업데이트, 입자 및 모델 생성 콜백에 매개변수를 전달합니다. 콜백을 찾지 못하면 모델을 변경하지 않습니다.

활성 LOD 모두에서 지원하는 현가장치를 감지하면 원래 동작을 유지합니다. USRA의 `sway` 및 `tender_sway`는 `::/vehicle/shared/ani/tilt.ani`를 사용합니다. AM415의 `am_lift`, `am_pitch`, `am_roll`은 각각 대응하는 `ani/am_*.ani` 파일을 사용합니다. 카메라를 허용하려면 카메라 전용 태그를 쓰세요.

`seatProvider.seats[].group`, `particleSystem.emitters[].child`, `cameraConfig.positions[].group`의 숫자는 원본 LOD 0의 루트를 0으로 하여 전위 순회로 센 노드 번호입니다. 대상마다 고유한 이름이 필요합니다. `cargoEntry.seats`의 숫자는 0부터 시작하는 좌석 목록 인덱스입니다. 번호를 건너뛰지 마세요.

모든 LOD에서 카메라 기준점 이름을 통일하세요. 여러 차체 메시가 기준점을 공유하면 강체 좌표계가 같아야 합니다. 별도 배치, 애니메이션 또는 이름 충돌이 없어야 합니다.

동적으로 생성하는 차체는 `metadata.transformatorConfig.params.randomGroups`의 각 항목에서 `models`에 리소스 이름을, `locators`에 부모 이름을 연속 배열로 지정하세요. 비어 있지 않은 모델 목록은 차체의 일부입니다. 이 로케이터 참조만 움직이는 부착물을 자동으로 따라갑니다.

## 설정 오류

`stdout.txt`에서 모델과 필드를 확인하세요. 알 수 없는 필드나 잘못된 값이 있으면 모델을 변경하지 않습니다. `metadata.transformatorConfig.params.swayingWaying`은 모드 전용입니다.

| 로그 내용 | 조치 |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | 두 번째 구간의 지연 거리를 설정하세요. |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | 두 번째 LOD에서 철자와 대소문자를 확인하세요. |
| `has no movable body content` | 고정된 차축 가지를 확인하세요. |

## 모델 검사

[소스 저장소](https://github.com/APasz/transportfever3-swaying-waying)에서 Python 3.10 이상과 Lua 5.2 이상으로 다음 명령을 실행하세요. 형식이 지정된 리소스에는 `tl`이 필요합니다. 배포용 모드에는 검사 도구가 없습니다.

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- 대상을 생략하면 기본 게임 모델을 검사합니다. 모드 폴더에는 `mod.json`이 필요합니다.
- 개별 파일은 필요에 따라 `--namespace`를 사용하세요. 다른 리소스 제공자마다 `--dependency`를 반복하세요.
- `--game-dir` 또는 `TPF3_GAME_DIR`로 게임 위치를 지정하세요. `--verbose`로 LOD 세부 정보를 확인하세요.

불러오기 오류가 있거나 정지 상태의 형상이나 재질이 변하거나 철도 차량 모델이 없으면 검사에 실패합니다. `--strict`는 경고와 건너뛴 철도 차량도 실패로 처리합니다. 명시적 제외, 카메라 전용, 알려진 현가장치는 허용합니다. 검사 도구는 카메라를 만들지 않습니다.

게임에서 양방향 주행과 LOD 전환을 시험하세요. 함께 사용할 모드를 켜고 바퀴, 관절, 문, 좌석, 이름표, 입자와 카메라를 확인하세요.

<!-- en: d807df74f15dfb9e46923de89d2d02f7156328a0db9abff9b8e3a2fe0d27028a -->
