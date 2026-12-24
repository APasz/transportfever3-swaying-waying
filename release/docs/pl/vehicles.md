# Swaying Waying — Poradnik twórcy pojazdów

[🌐 Języki](../../readme.md) · [Poradnik gracza](readme.md) · [Poradnik twórcy torów](tracks.md)

Większość pojazdów działa automatycznie. Zachowaj metadane i oryginalny transformator. Model nie wymaga zależności od Swaying Waying. Dodaj pola z przykładów do istniejących tabel.

## Znaczniki funkcji

Dodaj znaczniki do `metadata.transportVehicle.filterTags` w pliku `.mdl`. Zachowaj dotychczasowe znaczniki.

```lua
filterTags = { "default", "swaying_waying_none" },
```

| Znacznik | Działanie |
| --- | --- |
| `swaying_waying_none` | Pozostawia cały model bez zmian. Ma pierwszeństwo. |
| `swaying_waying_only_camera` | Zachowuje oryginalny ruch. Pomija opcje kołysania i zezwala tylko na stabilne kamery. |
| `swaying_waying_no_camera` | Zezwala na kołysanie bez dodawania kamer i ich etykiet. |

Połączenie dwóch ostatnich znaczników wyłącza obie funkcje. Ustawienia gracza nadal obowiązują. Jeśli dozwolone są tylko kamery, tryby **Stabilna** i **Obie** oraz ich rozszerzone warianty dają stabilny widok. Istniejące kamery pozostają.

## Reakcja pojazdu

Połącz jeden znacznik intensywności z jednym profilem. W razie konfliktu w obrębie pary mod zgłasza ostrzeżenie i pomija tę parę.

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| Znacznik intensywności | Mnożnik |
| --- | --- |
| `swaying_waying_rougher` | 1,25× |
| `swaying_waying_smoother` | 0,7× |

| Znacznik profilu | Początek wzrostu (km/h) | Pełna intensywność (km/h) | Fala krótka (m) | Trzecia fala (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| Domyślny | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

W trybie **Włączone** od 5 km/h do początku wzrostu intensywność wynosi 5%. Następnie rośnie do pełnej wartości. Tryb **Kołysanie niezależne od prędkości** pomija ten wzrost. Długa fala ma 65 m w każdym profilu.

Przy normalnym zróżnicowaniu wartości 0, 0,5 i 1 pola `metadata.transportVehicle.comfortFactor` dają odpowiednio współczynniki 1,1, 1 i 0,9. Dotyczy to tylko wpisów ładunku zawierających jawnie `PASSENGERS`. Brak wartości, tryb automatyczny (−1) lub błędna wartość dają 1. Daty dostępności nie mają wpływu.

Współczynnik stanu technicznego wynosi od 0,95 w najlepszym stanie do 1,1 w najgorszym. Mod skaluje odchylenie każdego automatycznego współczynnika od 1, a następnie mnoży współczynniki. Znaczniki intensywności zawsze działają w pełni.

| Zróżnicowanie pojazdów | Skala |
| --- | --- |
| Wyłączone | 0% |
| Zmniejszone | 50% |
| Normalne | 100% |
| Zwiększone | 150% |
| Silne | 200% |

## Wybór jednego nadwozia

Dodaj `swayingWaying` do `metadata`. W polu `group` podaj nazwę węzła. Musi występować dokładnie raz na każdym aktywnym poziomie szczegółowości (LOD).

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

Poruszają się tylko wymienione grupy i ich odpowiednie węzły podrzędne. Jeśli wymagana sekcja nie spełnia warunków na dowolnym aktywnym LOD, cały model pozostaje bez zmian.

## Pojazdy przegubowe i tendry

Przypisz sekcję każdemu niezależnemu nadwoziu.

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

- Użyj od 1 do 32 kolejnych wpisów, zaczynając od 1. Nie zagnieżdżaj sekcji ani nie powtarzaj nazw i aliasów.
- Wymagane pole `lag` określa skończoną odległość co najmniej 0 m. Z przodu wpisz 0. Wartość 8 m pobiera ruch z punktu 8 m z tyłu. Długa fala uwzględnia orientację. Sekcje mają wspólny przechył na łukach.
- W opcjonalnym polu `wheelbase` podaj rozstaw podpór (2–30 m). Wpływa on na kołysanie wzdłużne i ruch pionowy. Wartość sekcji ma pierwszeństwo przed wartością modelu. Następnie mod sprawdza pozycje wirtualnych wózków, 65% długości modelu w dozwolonym zakresie i wreszcie 10 m.

Automatyczny podział wymaga zgodnych grup nadwozia na wszystkich aktywnych LOD. Każda grupa wymaga co najmniej dwóch podpór. Rozstaw skrajnych podpór musi wynosić 2–30 m. Środki sąsiednich rozstawów muszą być oddalone o co najmniej 2 m. W przeciwnym razie odpowiednie grupy mogą kołysać się razem.

## Nazwy według LOD

Przy różnych nazwach użyj niepustej mapy `groupsByLod`. Podawaj tylko istniejące poziomy LOD. Pierwszy ma numer 0.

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

Pominięte poziomy używają `group`. Przy pełnej mapie może to być nazwa logiczna. Uwzględnij nieaktywne LOD, jeśli elementy wymagają nieruchomych punktów mocowania.

## Środek obrotu i osie

Domyślny środek obrotu przyjmuje X i Y grupy w układzie modelu. Granice modelu wyznaczają Z. Aby go zmienić, podaj trzy skończone współrzędne w metrach względem początku układu modelu. Wszystkie LOD mają wspólny środek obrotu.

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

Przy `axes = "model"` oś X biegnie wzdłuż pojazdu, Y w poprzek, a Z w górę. Mod kompensuje obrót, odbicie i skalę. Dla orientacji lokalnej użyj `axes = "group"` z osiami prostopadłymi. Środek obrotu pozostaje w układzie modelu. Przekształcenia muszą być afiniczne i odwracalne.

## Części nieruchome

Wybierz `body`. Umieść stałe mechanizmy poza tą grupą. Gałęzie z osiami wymienionymi w `metadata.railVehicle.config.axles` pozostają nieruchome.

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

Inne węzły podrzędne dziedziczą ruch. Jeśli grupa nadrzędna zawiera też osie, wybierz bezpośrednio nadwozie. Pusty nazwany lokalizator może się poruszać, jeśli nie ma węzłów podrzędnych ani animacji.

Aby włączyć automatyczne wykrywanie, umieść wychylne nadwozie obok wózków. Dołącz sztywną geometrię i skórki akcesoriów bezpośrednio do nadwozia. Każda skórka wymaga animowanej kości. Używaj tylko kości końcowych bez siatek i osobnego pozycjonowania. Pozostaw przejścia międzywagonowe na zewnątrz. Sąsiednie sprzęgi poruszają się niezależnie.

## Zakres kołysania

`skipFromLod` to pierwszy LOD bez kołysania. Z sekcjami lub bez nich podaj liczbę od 1 do liczby LOD. Wartość 2 obejmuje LOD 0 i 1. Większy zakres wywołań zwrotnych pozostaje bez zmian. Przed rozszerzeniem zakresu własnego transformatora sprawdź każdy dodatkowy LOD.

Automat wybiera granicę `visibleTo` najbliższą 500 m spośród wartości co najmniej 350 m. Przy remisie wybiera mniejszą odległość. Jeśli wszystkie granice są poniżej 350 m, dopuszcza wszystkie LOD. Przy błędnych lub brakujących odległościach używa liczby LOD. Uwzględnia własne ograniczenia transformatora.

Przy przejściach ze skórkami mod może pominąć końcowe LOD bez osi. Pozostałe muszą mieć zgodne nadwozie, liczbę wózków i liczbę osi. Jawne ograniczenia są wiążące. Odległości widoczności nie zmieniają się.

## Własne transformatory i mocowania

Odwołuj się do nazw. Nowe środki obrotu mogą unieważnić zapisane indeksy. Mod przekazuje wywołania aktualizacji oraz emisji cząstek i modeli wraz z parametrami. Brak wymaganej funkcji uniemożliwia dostosowanie.

Mod zachowuje znane zawieszenie obecne w każdym aktywnym LOD. USRA używa `sway` i `tender_sway` z `::/vehicle/shared/ani/tilt.ani`. AM415 używa `am_lift`, `am_pitch` i `am_roll` z odpowiednimi plikami `ani/am_*.ani`. Aby zezwolić na kamery, użyj znacznika samych kamer.

Wartości liczbowe `seatProvider.seats[].group`, `particleSystem.emitters[].child` i `cameraConfig.positions[].group` numerują węzły w porządku prefiksowym od pierwotnego korzenia LOD 0 o numerze 0. Każdy cel wymaga unikalnej nazwy. Liczby w `cargoEntry.seats` to indeksy listy miejsc od 0. Nie zostawiaj przerw.

Używaj tej samej nazwy mocowania kamery na każdym LOD. Wspólne mocowanie różnych siatek nadwozia wymaga identycznych sztywnych układów odniesienia bez osobnego pozycjonowania, animacji lub konfliktu nazw.

Dla generowanych nadwozi w każdym wpisie `metadata.transformatorConfig.params.randomGroups` podaj ciągłe tablice nazw zasobów w `models` i nazw węzłów nadrzędnych w `locators`. Niepusta lista modeli liczy się jako zawartość nadwozia. Tylko te odwołania do lokalizatorów automatycznie podążają za ruchomymi mocowaniami.

## Błędy konfiguracji

Znajdź model i pole w `stdout.txt`. Nieznane pola i błędne wartości uniemożliwiają dostosowanie. Zarezerwuj `metadata.transformatorConfig.params.swayingWaying` dla modu.

| Wpis w dzienniku | Działanie |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | Ustaw opóźnienie drugiej sekcji. |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | Sprawdź pisownię i wielkość liter na drugim LOD. |
| `has no movable body content` | Sprawdź gałęzie z nieruchomymi osiami. |

## Sprawdzanie modelu

Wykonaj polecenia w [repozytorium źródłowym](https://github.com/APasz/transportfever3-swaying-waying) z Pythonem 3.10 lub nowszym i Lua 5.2 lub nowszą. Zasoby z deklaracjami typów wymagają `tl`. Pakiet do gry nie zawiera narzędzia.

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- Pomiń cel, aby sprawdzić modele gry podstawowej. Folder modu wymaga `mod.json`.
- Dla osobnego pliku w razie potrzeby użyj `--namespace`. Powtórz `--dependency` dla kolejnych źródeł zasobów.
- Wskaż grę przez `--game-dir` lub `TPF3_GAME_DIR`. Użyj `--verbose`, aby uzyskać szczegóły LOD.

Kontrola kończy się błędem przy problemach z ładowaniem, zmianie geometrii lub materiałów na postoju albo braku modeli szynowych. Opcja `--strict` odrzuca także ostrzeżenia i pominięte pojazdy szynowe. Jawne wykluczenia, modele z samymi kamerami i znane zawieszenia przechodzą kontrolę. Narzędzie nie generuje kamer.

W grze sprawdź oba kierunki jazdy i zmiany LOD. Z docelowymi modami sprawdź koła, przeguby, drzwi, miejsca, etykiety, cząstki i kamery.

<!-- en: de9f410c0c09975adea24a59dfad381b742c3d4ac0f4c182f8cbf5323f791d0b -->
