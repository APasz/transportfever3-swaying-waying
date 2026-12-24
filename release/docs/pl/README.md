# Swaying Waying — Poradnik gracza

[🌐 Języki](../../README.md) · [Poradnik twórcy pojazdów](vehicles.md) · [Poradnik twórcy torów](tracks.md)

Mod dodaje kołysanie i przechył na zewnątrz łuku w pociągach, wagonach osobowych i towarowych oraz tramwajach. Możesz też włączyć kamery pokładowe. Efekty nie zmieniają osiągów pojazdów. Włącz mod przy rozpoczęciu gry lub wczytywaniu zapisu. **Po zmianie ustawień ponownie wczytaj zapis.**

## Ustawienia

| Ustawienie | Domyślnie | Działanie |
| --- | --- | --- |
| Tryb kołysania | Włączone | Opcja **Wyłączone** wyłącza kołysanie i przechył na łukach. |
| Kamery pokładowe | Wyłączone | Wybierz widok dla każdego obsługiwanego pojazdu. |
| Intensywność kołysania | 1× | Zmień intensywność we wszystkich trzech osiach (od 0,25× do 2×). |
| Udział kołysania poprzecznego | 1× | Kołysanie na boki (od wyłączenia do 2×). |
| Udział kołysania wzdłużnego | 1× | Przód i tył poruszają się w pionie w przeciwnych kierunkach (od wyłączenia do 2×). |
| Udział ruchu pionowego | 1× | Ruch całego nadwozia w pionie (od wyłączenia do 2×). |
| Intensywność przechyłu na łukach | 1× | Przechył na zewnątrz łuku, niezależny od kołysania (od wyłączenia do 2×). |
| Kołysanie na prostej / łuku | 100 / 100 | Procent kołysania na prostej i na łuku. |
| Odstęp próbkowania łuków | 1 m | Odległość między pomiarami krzywizny. |
| Wpływ toru | 100% | Wpływ jakości toru na intensywność i rytm (od wyłączenia do 150%). |
| Odstęp próbkowania toru | 5 m | Odległość między pomiarami jakości toru. |
| Zróżnicowanie pojazdów | Normalne | Wpływ komfortu i stanu technicznego. |
| Szczegółowe logowanie modeli | Wyłączone | Zapis ruchomych części na każdym poziomie szczegółowości (LOD). |
| Użycie pamięci | Standardowe | Liczba pojazdów, dla których mod zachowuje historię ruchu. |

Poniżej 5 km/h kołysanie i przechył stopniowo zanikają w obu kierunkach jazdy. Opcja **Włączone** daje 5% intensywności przy 5 km/h. Profil domyślny osiąga pełną intensywność przy 120 km/h. W trybie **Kołysanie niezależne od prędkości** docelowa intensywność jest pełna już od 5 km/h. Kołysanie nadal zależy od przebytej drogi, a przechył od prędkości.

Udział każdej osi mnoży wartość ustawienia **Intensywność kołysania**. Aby zachować tylko przechył na łukach, pozostaw aktywny **Tryb kołysania** i wyłącz wszystkie trzy osie.

**100 / 0** utrzymuje pełną intensywność na prostej i wyłącza kołysanie na łukach o promieniu do 1000 m. **0 / 100** działa odwrotnie. Na łagodnych łukach obowiązują wartości pośrednie. Mod uśrednia krzywiznę na odcinku 40 m przed pojazdem i 40 m za nim. Przeciwne łuki mogą się znosić. Przy braku danych o krzywiźnie pojazd kołysze się normalnie bez przechyłu.

Krótkie odstępy pozwalają szybko reagować na zmiany. Długie zmniejszają obciążenie procesora, ale mogą powodować widoczne skoki. Oba ustawienia pozwalają wybrać Co klatkę / 1 m / 3 m / 5 m / 10 m / 15 m.

Domyślnie punktem odniesienia jest tor z ograniczeniem do 160 km/h. Przy limicie 100 km/h intensywność rośnie o 25%, a przy 350 km/h spada o 30%. Wyłącz **Zróżnicowanie pojazdów**, aby pominąć wpływ komfortu pasażerów i stanu technicznego. Znaczniki pojazdów nadal działają.

## Kamery pokładowe

| Tryb | Dostępne widoki |
| --- | --- |
| Wyłączone | Tylko dotychczasowe kamery. |
| Stabilna | Kamera podąża za pojazdem bez dodatkowego kołysania. Nachylenie toru i własny mechanizm przechyłu pojazdu mogą wpływać na widok. |
| Kołysząca | Kamera podąża za ruchomym nadwoziem. Wymaga kołysania. |
| Obie | Porównaj dwa widoki z tej samej pozycji na postoju. Po wyłączeniu kołysania pozostaje tylko widok stabilny. |

Mod zachowuje istniejące kamery i wykorzystuje pasujące widoki. Wybiera miejsce załogi lub w razie potrzeby istniejącą kamerę.

Tryby dodatkowe, np. **Obie + Dodatkowe**, sprawdzają kolejno miejsce załogi, miejsce pasażera, istniejącą kamerę i widok zewnętrzny. Kamera zewnętrzna patrzy do przodu z okolicy tyłu pojazdu, 0,5 m nad pojazdem i ładunkiem. Mod pomija niebezpieczne pozycje.

## Zgodność

- **Cayde's Track Cant** jest niezgodny z tym modem. Wyłącz jeden z nich.
- W **James' Reusable US Assets** wyłącz **Enable Railcar Swaying**, aby uniknąć podwójnego kołysania.
- Real Track Cant, Realistic Environment Pro i Auto Passenger Cameras są opcjonalne. Kolejność ładowania jest dowolna. Inne mody mogą zastąpić listę kamer.

## Rozwiązywanie problemów

- Przy dużej odległości kołysanie może zanikać na dalszych poziomach LOD. Ustawienia grafiki wpływają na odległość przełączania. Twórcy mogą wyłączyć ruch lub kamery.
- W wagonach bez kabiny wypróbuj **Obie + Dodatkowe**.
- Jeśli dziennik zgłasza limit historii, w miarę możliwości zwiększ **Użycie pamięci**.

Włącz **Szczegółowe logowanie modeli**. Ponownie wczytaj zapis. W `stdout.txt` znajdź ścieżkę pliku `.mdl`. Przed ponownym uruchomieniem gry skopiuj dziennik z `crash_dump` w folderze danych użytkownika gry. Po awarii użyj kopii z datą i godziną. W zgłoszeniu podaj pojazd, ustawienia i kroki odtworzenia problemu. Dołącz dziennik.

<!-- en: b38e3d46a06e0c99e352de8f242aafe079db8e4f9bd8d06ff708b85263288fe1 -->
