# Swaying Waying — Anleitung für Fahrzeugbauer

[🌐 Sprachen](../../readme.md) · [Spielanleitung](readme.md) · [Anleitung für Gleisbauer](tracks.md)

Die meisten Fahrzeuge funktionieren automatisch. Behalte Metadaten und Transformator bei. Dein Modell braucht keine Abhängigkeit von Swaying Waying. Ergänze die vorhandenen Tabellen wie in den Beispielen.

## Funktionsauswahl

Ergänze `metadata.transportVehicle.filterTags` in der `.mdl`. Behalte vorhandene Tags bei.

```lua
filterTags = { "default", "swaying_waying_none" },
```

| Tag | Wirkung |
| --- | --- |
| `swaying_waying_none` | Modell unverändert lassen. Hat Vorrang. |
| `swaying_waying_only_camera` | Originalbewegung erhalten. Schwankoptionen ignorieren und nur stabile Kameras zulassen. |
| `swaying_waying_no_camera` | Schwanken ohne zusätzliche Kameras oder Kamerabeschriftungen zulassen. |

Die letzten beiden Tags zusammen deaktivieren beide Funktionen. Die Spieleinstellungen gelten weiterhin. Bei reinem Kamerabetrieb erlauben **Stabil** und **Beide** auch mit Extras stabile Ansichten. Vorhandene Kameras bleiben erhalten.

## Fahrzeugverhalten

Kombiniere einen Stärketag mit einem Profil. Bei einem Widerspruch meldet die Mod eine Warnung und ignoriert das betroffene Paar.

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| Stärketag | Faktor |
| --- | --- |
| `swaying_waying_rougher` | 1,25× |
| `swaying_waying_smoother` | 0,7× |

| Profiltag | Beginn (km/h) | Volle Stärke (km/h) | Kurze Welle (m) | Dritte Welle (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| Standard | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

Bei **An** bleibt die Stärke von 5 km/h bis zum Beginn des Anstiegs bei 5%. Dann steigt sie bis zur vollen Stärke. **Geschwindigkeitsunabhängiges Schwanken** überspringt den Anstieg. Die lange Welle misst immer 65 m.

Bei normaler Variation ergeben die Werte 0, 0,5 und 1 für `metadata.transportVehicle.comfortFactor` die Faktoren 1,1, 1 und 0,9. Nur Frachteinträge mit ausdrücklich angegebenem `PASSENGERS` zählen. Fehlende, automatische (−1) oder ungültige Werte ergeben 1. Verfügbarkeitsdaten spielen keine Rolle.

Der Wartungsfaktor reicht von 0,95 im besten bis 1,1 im schlechtesten Zustand. Die Mod skaliert vor der Multiplikation jede Abweichung von 1. Stärketags wirken immer vollständig.

| Fahrzeugvariation | Skalierung |
| --- | --- |
| Aus | 0% |
| Verringert | 50% |
| Normal | 100% |
| Verstärkt | 150% |
| Stark | 200% |

## Einzelner Aufbau

Ergänze `swayingWaying` in `metadata`. Gib in `group` einen Knotennamen an. Er muss in jeder aktiven Detailstufe (LOD) genau einmal vorkommen.

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

Nur aufgeführte Gruppen und geeignete Unterknoten bewegen sich. Scheitert ein erforderlicher Abschnitt in einer aktiven LOD, bleibt das Modell unverändert.

## Gelenkfahrzeuge und Tender

Lege für jeden unabhängig beweglichen Aufbau einen Abschnitt an.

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

- Verwende 1–32 lückenlose Einträge ab Index 1. Verschachtle keine Abschnitte. Namen und Aliase dürfen nur einem Abschnitt gehören.
- `lag` ist eine endliche Strecke ab 0 m. Verwende vorne 0. Ein Versatz von 8 m tastet die Bewegung 8 m weiter hinten ab. Die lange Welle berücksichtigt die Ausrichtung. Alle Abschnitte teilen die Kurvenneigung.
- Der optionale Abstand zwischen den Stützpunkten `wheelbase` (2–30 m) beeinflusst Nicken und Hub. Der Abschnittswert hat Vorrang vor dem Modellwert. Ersatzweise dienen die Positionen der virtuellen Drehgestelle, dann 65% der Modelllänge innerhalb der Grenzen, zuletzt 10 m.

Die Automatik benötigt einheitliche Aufbaugruppen in allen aktiven LODs. Jede Gruppe braucht mindestens zwei Stützpunkte. Die äußeren Stützpunkte müssen 2–30 m auseinanderliegen. Die Mittelpunkte benachbarter Spannweiten müssen mindestens 2 m voneinander entfernt sein. Sonst können passende Gruppen gemeinsam schwanken.

## Namen je LOD

Ordne unterschiedliche Namen mit einer nicht leeren Tabelle `groupsByLod` zu. Verwende nur vorhandene LODs ab 0.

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

Fehlende Einträge verwenden `group`. Bei vollständiger Zuordnung genügt dafür ein logischer Name. Berücksichtige inaktive LODs, wenn Anbauteile unbewegte Anker benötigen.

## Drehpunkt und Achsen

Der Drehpunkt übernimmt X und Y der Gruppe in Modellkoordinaten. Die Modellgrenzen bestimmen Z. Gib alternativ drei endliche Koordinaten in Metern ab Modellursprung an. Der Drehpunkt gilt für alle LODs.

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

Bei `axes = "model"` verläuft X längs, Y quer und Z nach oben. Die Mod gleicht Drehung, Spiegelung und Skalierung aus. Verwende für lokale Ausrichtung `axes = "group"` mit orthogonalen Achsen. Der Drehpunkt bleibt in Modellkoordinaten. Transformationen müssen affin und invertierbar sein.

## Feste Teile

Wähle `body`. Ordne feste Mechanismen außerhalb an. Zweige mit Achsen aus `metadata.railVehicle.config.axles` bleiben fest.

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

Andere Unterknoten erben die Bewegung. Wähle den Aufbau direkt, wenn sein Elternknoten auch die Achsen enthält. Ein leerer benannter Platzhalter ohne Kinder oder Animationen kann sich bewegen.

Platziere für die Automatik den Neigeaufbau neben den Drehgestellen. Hänge starre Geometrie und Zubehör-Skins direkt darunter. Jeder Skin braucht einen animierten Knochen. Verwende nur Blattknoten ohne Mesh oder eigene Platzierung. Halte Übergänge außerhalb. Benachbarte Kupplungen bewegen sich unabhängig.

## Reichweite

`skipFromLod` bezeichnet die erste LOD ohne Schwanken. Zulässig sind 1 bis zur LOD-Anzahl, auch ohne Abschnitte. 2 umfasst LOD 0 und 1. Längere Callback-Bereiche bleiben erhalten. Prüfe vor einer Erweiterung eigener Transformatoren jede zusätzliche LOD.

Die Automatik wählt die `visibleTo`-Grenze ab 350 m mit dem geringsten Abstand zu 500 m. Bei Gleichstand gewinnt die kürzere Strecke. Liegen alle Grenzen unter 350 m, kommen alle LODs infrage. Bei fehlenden oder ungültigen Werten zählt die LOD-Anzahl. Eigene Transformatorgrenzen bleiben gültig.

Bei Übergängen mit Skins können abschließende LODs ohne Achsen entfallen. Aufbau, Drehgestellzahl und Achszahl müssen sonst übereinstimmen. Explizite Grenzen bleiben verbindlich. Sichtweiten ändern sich nie.

## Eigene Transformatoren und Anbauteile

Verwende benannte Verweise. Neue Drehpunkte können gespeicherte Indizes ungültig machen. Die Mod leitet Callbacks für Aktualisierung, Partikel und Modellausgabe mit Parametern weiter. Fehlende Callbacks verhindern die Anpassung.

Erkannte Federungen bleiben bei vollständiger Belegung jeder aktiven LOD erhalten. USRA nutzt `sway` und `tender_sway` mit `::/vehicle/shared/ani/tilt.ani`. AM415 nutzt `am_lift`, `am_pitch` und `am_roll` mit passenden Dateien `ani/am_*.ani`. Erlaube Kameras mit dem reinen Kameratag.

Numerische Werte für `seatProvider.seats[].group`, `particleSystem.emitters[].child` und `cameraConfig.positions[].group` zählen Knoten in Präorder ab der Wurzel von LOD 0 mit Index 0. Jedes Ziel braucht einen eindeutigen Namen. Zahlen in `cargoEntry.seats` zählen Sitzplätze ab 0. Vermeide Lücken.

Verwende denselben Kamerankernamen in jeder LOD. Ein gemeinsamer Anker für verschiedene Aufbaumeshes braucht identische starre Bezugssysteme ohne eigene Platzierung, Animation oder Namenskonflikte.

Gib in jedem Eintrag von `metadata.transformatorConfig.params.randomGroups` lückenlose Listen mit Ressourcennamen in `models` und Elternnamen in `locators` an. Eine nicht leere Modellliste zählt zum Aufbau. Nur diese Platzhalterverweise folgen automatisch den beweglichen Anbauteilen.

## Konfigurationsfehler

Suche in `stdout.txt` nach Modell und Feld. Unbekannte Felder und ungültige Werte verhindern die Anpassung. Reserviere `metadata.transformatorConfig.params.swayingWaying` für die Mod.

| Protokoll | Maßnahme |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | Versatz des zweiten Abschnitts setzen. |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | Schreibweise und Großschreibung in der zweiten LOD prüfen. |
| `has no movable body content` | Nach festen Achszweigen suchen. |

## Modellprüfung

Führe diese Befehle im [Quellverzeichnis](https://github.com/APasz/transportfever3-swaying-waying) mit Python 3.10+ und Lua 5.2+ aus. Typisierte Ressourcen brauchen `tl`. Das Prüfprogramm gehört nicht zum Spielpaket.

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- Ohne Ziel prüfst du das Grundspiel. Ein Modordner braucht `mod.json`.
- Verwende bei einzelnen Dateien bei Bedarf `--namespace`. Wiederhole `--dependency` für weitere Anbieter.
- Wähle das Spiel mit `--game-dir` oder `TPF3_GAME_DIR`. `--verbose` zeigt LOD-Details.

Ladefehler, geänderte Ruhegeometrie oder Materialien und eine Auswahl ohne Schienenfahrzeuge führen zum Fehler. `--strict` beanstandet auch Warnungen und übersprungene Schienenmodelle. Gewollte Ausschlüsse, reine Kameramodelle und erkannte Federungen bestehen die Prüfung. Das Programm erzeugt keine Kameras.

Teste beide Richtungen und LOD-Wechsel im Spiel. Prüfe Räder, Gelenke, Türen, Sitze, Beschriftungen, Partikel und Kameras mit den vorgesehenen Mods.

<!-- en: de9f410c0c09975adea24a59dfad381b742c3d4ac0f4c182f8cbf5323f791d0b -->
