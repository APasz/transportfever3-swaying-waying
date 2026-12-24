# Swaying Waying — Spielanleitung

[🌐 Sprachen](../../readme.md) · [Anleitung für Fahrzeugbauer](vehicles.md) · [Anleitung für Gleisbauer](tracks.md)

Die Mod ergänzt Züge, Wagen und Straßenbahnen um Schwankbewegungen, Kurvenneigung nach außen und optionale Kameras. Die Fahrleistung bleibt gleich. Aktiviere die Mod beim Spielstart oder beim Laden. **Lade den Spielstand nach Änderungen an den Einstellungen neu.**

## Einstellungen

| Einstellung | Standard | Wirkung |
| --- | --- | --- |
| Schwankmodus | An | **Aus** deaktiviert Schwanken und Kurvenneigung. |
| Bordkameras | Deaktiviert | Wähle eine Ansicht pro kompatiblem Fahrzeug. |
| Schwankintensität | 1× | Stärke aller drei Achsen (0,25× bis 2×). |
| Wankanteil | 1× | Seitliches Wanken (aus bis 2×). |
| Nickanteil | 1× | Gegenläufiges Heben und Senken der Enden (aus bis 2×). |
| Hubanteil | 1× | Vertikalbewegung des ganzen Aufbaus (aus bis 2×). |
| Stärke der Kurvenneigung | 1× | Neigung nach außen unabhängig vom Schwanken (aus bis 2×). |
| Schwanken gerade / Kurve | 100 / 100 | Stärke in Prozent auf Geraden und in Kurven. |
| Kurven-Abtastintervall | 1 m | Abstand zwischen Krümmungsmessungen. |
| Gleiseinfluss | 100 % | Einfluss der Gleisqualität auf Stärke und Rhythmus (aus bis 150%). |
| Gleis-Abtastintervall | 5 m | Abstand zwischen Prüfungen der Gleisqualität. |
| Fahrzeugvariation | Normal | Einfluss von Komfort und Wartung. |
| Detaillierte Modellprotokollierung | Aus | Bewegte Teile je Detailstufe (LOD) protokollieren. |
| Speichernutzung | Standard | Anzahl der Fahrzeuge mit gespeichertem Bewegungsverlauf. |

Unter 5 km/h klingen beide Effekte in beiden Fahrtrichtungen ab. **An** beginnt bei 5 km/h mit 5%. Das Standardprofil erreicht bei 120 km/h die volle Stärke. **Geschwindigkeitsunabhängiges Schwanken** nutzt ab 5 km/h die volle Stärke. Der Rhythmus folgt der Strecke, die Neigung der Geschwindigkeit.

Jeder Achsenfaktor multipliziert die **Schwankintensität**. Für reine Kurvenneigung lass den **Schwankmodus** eingeschaltet. Schalte alle drei Achsen aus.

**100 / 0** erhält das Schwanken auf Geraden und unterdrückt es in Kurven bis 1.000 m Radius. **0 / 100** kehrt die Wirkung um. In weiten Kurven gelten Zwischenwerte. Die Mittelung umfasst je 40 m vor und hinter dem Fahrzeug. Gegenkurven können sich ausgleichen. Ohne Krümmungsdaten bleibt normales Schwanken ohne Neigung.

Kurze Intervalle folgen Änderungen genauer. Lange sparen Rechenzeit, können aber sichtbare Sprünge verursachen. Beide Regler bieten Jedes Bild / 1 m / 3 m / 5 m / 10 m / 15 m.

Standardmäßig ist ein Gleis für 160 km/h neutral. Bei 100 km/h steigt die Stärke um 25%, bei 350 km/h sinkt sie um 30%. Ohne **Fahrzeugvariation** entfallen Komfort und Wartung. Fahrzeugtags bleiben wirksam.

## Bordkameras

| Modus | Ansichten |
| --- | --- |
| Deaktiviert | Nur vorhandene Kameras. |
| Stabil | Ohne zusätzliches Schwanken. Steigungen und fahrzeugeigene Neigung können die Sicht beeinflussen. |
| Schwankend | Folgt dem Aufbau. Erfordert aktives Schwanken. |
| Beide | Beide Ansichten haben dieselbe Ruhelage. Ohne Schwanken bleibt nur die stabile Ansicht. |

Die Mod erhält vorhandene Kameras und verwendet passende Ansichten erneut. Sie wählt einen Personalplatz, ersatzweise eine vorhandene Kamera.

Modi wie **Beide + Extras** prüfen nacheinander Personalplätze, Fahrgastsitze, vorhandene Kameras und eine Außenansicht. Diese blickt vom hinteren Ende nach vorn, 0,5 m über Fahrzeug und Ladung. Unsichere Ansichten entfallen.

## Kompatibilität

- **Cayde's Track Cant** ist inkompatibel. Deaktiviere eine der Mods.
- Schalte in **James' Reusable US Assets** die Option **Enable Railcar Swaying** aus, um doppelte Bewegungen zu vermeiden.
- Real Track Cant, Realistic Environment Pro und Auto Passenger Cameras sind optional. Beide Ladereihenfolgen funktionieren. Andere Mods können die Kameraliste ersetzen.

## Fehlersuche

- In entfernten LODs kann das Schwanken enden. Die Grafikoptionen beeinflussen den Abstand. Autoren können Bewegung oder Kameras deaktivieren.
- Probiere bei Wagen ohne Führerstand **Beide + Extras**.
- Meldet das Protokoll eine Speichergrenze für Verläufe, erhöhe nach Möglichkeit die **Speichernutzung**.

Aktiviere **Detaillierte Modellprotokollierung**. Lade den Spielstand neu. Suche in `stdout.txt` nach dem Pfad der `.mdl`. Kopiere das Protokoll vor dem Neustart aus `crash_dump` im Benutzerdatenordner. Nutze nach einem Absturz die Kopie mit Zeitstempel. Melde Fahrzeug, Einstellungen und Schritte zusammen mit dem Protokoll.

<!-- en: 53f9a3327f4f27d9f0ef6c25cab1f748eeb7c712b222b92a7ed69305053756ec -->
