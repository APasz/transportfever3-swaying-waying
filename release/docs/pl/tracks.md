# Swaying Waying — Poradnik twórcy torów

[🌐 Języki](../../readme.md) · [Poradnik gracza](readme.md) · [Poradnik twórcy pojazdów](vehicles.md)

Jakość toru zmienia intensywność i rytm kołysania. Tor działa bez Swaying Waying. Nie wymaga importu ani dodawania zależności.

## Kategorie torów

Dodaj kategorię do tablicy `categories` na najwyższym poziomie pliku `.street.lua`. Zachowaj istniejące wpisy.

```lua
categories = { "tracks", "swaying_waying_rougher" },
```

| Kategoria | Działanie |
| --- | --- |
| `swaying_waying_rough` | Ustaw współczynnik na 1,25. |
| `swaying_waying_smooth` | Ustaw współczynnik na 0,7. |
| `swaying_waying_rougher` | Pomnóż automatyczny współczynnik przez 1,25. |
| `swaying_waying_smoother` | Pomnóż automatyczny współczynnik przez 0,7. |

Stałe wartości mają pierwszeństwo. Dwie stałe wartości powodują ostrzeżenie i przywrócenie automatycznego współczynnika. Sprzeczne mnożniki działają tak samo, gdy brak stałej wartości.

## Reakcja automatyczna

Przy wpływie toru równym 100% tory bez znaczników używają poniższych wartości. Mod interpoluje między ograniczeniami prędkości.

| Limit (km/h) | Współczynnik | Fala krótka | Fala długa | Trzecia fala |
| --- | --- | --- | --- | --- |
| ≤ 100 | 1,25× | 64% | 16% | 20% |
| 160 | 1× | 52% | 28% | 20% |
| ≥ 350 | 0,7× | 36% | 44% | 20% |

**Wpływ toru** skaluje różnice względem reakcji przy 160 km/h wraz z efektami kategorii. Opcja **Wyłączone** stosuje wszędzie tę reakcję bazową. Powyżej 100% różnice rosną. Łączny współczynnik toru i pojazdu mieści się między 0,35 a 2.

Mod wygładza zmiany w miarę jazdy bez zerowania faz fal. Przechył na łuku zależy osobno od prędkości i krzywizny.

## Mosty i tunele

Pojazd pamięta ostatni zwykły tor. Znaczniki obiektu mają pierwszeństwo przed znacznikami linii i korzystają z pierwotnego współczynnika prędkości. Bez historii mod sprawdza oba kierunki i preferuje wyższy limit. Po nieudanym wyszukiwaniu ponawia próbę po 100 m, nadal sprawdzając bieżący tor.

## Test toru

1. Porównaj odcinki ze znacznikami i bez nich przy tej samej prędkości i tym samym limicie.
2. Ustaw **Wpływ toru** na 100%. Ponownie wczytaj zapis.
3. Przejedź przez granicę w obu kierunkach. Sprawdź wjazd do tunelu lub na most.
4. Powtórz test po wyłączeniu wpływu toru. Różnica powinna zniknąć.

<!-- en: 84c3481089a16a636d2bbbf385612147bb8840583355f3b34b2b87eb18b85e9f -->
