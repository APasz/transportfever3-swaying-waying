# Swaying Waying — Anleitung für Gleisbauer

[🌐 Sprachen](../../README.md) · [Spielanleitung](README.md) · [Anleitung für Fahrzeugbauer](vehicles.md)

Die Gleisqualität verändert Stärke und Rhythmus. Das Gleis funktioniert ohne Swaying Waying. Import und Abhängigkeit sind unnötig.

## Gleiskategorien

Ergänze die Liste `categories` auf oberster Ebene der `.street.lua`. Behalte vorhandene Einträge bei.

```lua
categories = { "tracks", "swaying_waying_rougher" },
```

| Kategorie | Wirkung |
| --- | --- |
| `swaying_waying_rough` | Faktor auf 1,25 setzen. |
| `swaying_waying_smooth` | Faktor auf 0,7 setzen. |
| `swaying_waying_rougher` | Automatischen Faktor mit 1,25 multiplizieren. |
| `swaying_waying_smoother` | Automatischen Faktor mit 0,7 multiplizieren. |

Festwerte haben Vorrang. Zwei Festwerte erzeugen eine Warnung und stellen die Automatik wieder her. Widersprüchliche Multiplikatoren wirken ebenso, falls kein Festwert gilt.

## Automatische Reaktion

Bei 100% Gleiseinfluss gelten ohne Tags diese Werte. Die Mod interpoliert zwischen den Geschwindigkeitsgrenzen.

| Grenze (km/h) | Faktor | Kurze Welle | Lange Welle | Dritte Welle |
| --- | --- | --- | --- | --- |
| ≤ 100 | 1,25× | 64% | 16% | 20% |
| 160 | 1× | 52% | 28% | 20% |
| ≥ 350 | 0,7× | 36% | 44% | 20% |

**Gleiseinfluss** skaliert Abweichungen vom Verhalten bei 160 km/h einschließlich Kategorien. **Aus** verwendet dieses Verhalten überall. Über 100% wachsen die Unterschiede. Der gemeinsame Gleis- und Fahrzeugfaktor bleibt zwischen 0,35 und 2.

Die Mod glättet Übergänge über die Strecke ohne Phasensprung. Kurvenneigung hängt getrennt von Geschwindigkeit und Krümmung ab.

## Brücken und Tunnel

Das Fahrzeug merkt sich das letzte normale Gleis. Bauwerkstags ersetzen Streckentags und nutzen den ursprünglichen Geschwindigkeitsfaktor. Ohne Verlauf prüft die Mod beide Richtungen und bevorzugt die höhere Grenze. Nach einem Fehlschlag sucht sie nach 100 m erneut. Das aktuelle Gleis prüft sie weiterhin.

## Gleis prüfen

1. Vergleiche Abschnitte mit und ohne Tag bei gleicher Geschwindigkeit und Begrenzung.
2. Setze **Gleiseinfluss** auf 100%. Lade den Spielstand neu.
3. Überfahre die Grenze in beiden Richtungen. Prüfe die Einfahrt in einen Tunnel oder auf eine Brücke.
4. Wiederhole den Test ohne Gleiseinfluss. Der Unterschied sollte verschwinden.

<!-- en: 58ad4b4ef462efea06a1476b0ac24d2c059b42f75765317bcd409ae74a5b8766 -->
