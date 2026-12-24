# Swaying Waying — Spelersgids

[🌐 Talen](../../readme.md) · [Gids voor voertuigbouwers](vehicles.md) · [Gids voor spoorbouwers](tracks.md)

Deze mod laat treinen, rijtuigen, wagons en trams schommelen en in bochten naar buiten hellen. Je kunt ook boordcamera’s toevoegen. De prestaties van het voertuig blijven gelijk. Schakel de mod in bij een nieuw spel of bij het laden van een opgeslagen spel. **Laad het spel opnieuw na een wijziging van de instellingen.**

## Instellingen

| Instelling | Standaard | Effect |
| --- | --- | --- |
| Schommelmodus | Aan | **Uit** stopt het schommelen en het overhellen in bochten. |
| Boordcamera’s | Uitgeschakeld | Kies een gezichtspunt voor elk geschikt voertuig. |
| Bewegingssterkte | 1× | Pas alle drie de assen tegelijk aan (0,25× tot 2×). |
| Rolbalans | 1× | Zijwaarts kantelen (uit tot 2×). |
| Stampbalans | 1× | De voor- en achterkant bewegen in tegengestelde richting op en neer (uit tot 2×). |
| Verticale balans | 1× | De hele bak beweegt op en neer (uit tot 2×). |
| Sterkte van bochtneiging | 1× | Naar buiten hellen, onafhankelijk van het schommelen (uit tot 2×). |
| Schommeling recht / bocht | 100 / 100 | Percentage schommeling op recht spoor en in bochten. |
| Meetinterval voor bochten | 1 m | Afstand tussen metingen van de kromming. |
| Spoorinvloed | 100% | Invloed van de spoorkwaliteit op sterkte en ritme (uit tot 150%). |
| Spoormeetinterval | 5 m | Afstand tussen metingen van de spoorkwaliteit. |
| Voertuigvariatie | Normaal | Invloed van comfort en onderhoud. |
| Gedetailleerde modellogboeken | Uit | Leg de bewegende onderdelen per detailniveau (LOD) vast. |
| Geheugengebruik | Standaard | Aantal voertuigen waarvoor de mod de bewegingsgeschiedenis bewaart. |

Onder 5 km/h nemen het schommelen en overhellen in beide richtingen geleidelijk af tot nul. Bij **Aan** begint de beweging met 5% bij 5 km/h. Het standaardprofiel bereikt de volle sterkte bij 120 km/h. Bij **Snelheidsonafhankelijk schommelen** is de doelsterkte vanaf 5 km/h maximaal. De schommeling volgt nog steeds de afgelegde afstand. De helling hangt nog steeds af van de snelheid.

De balans per as vermenigvuldigt de waarde van **Bewegingssterkte**. Wil je alleen overhellen in bochten, laat dan **Schommelmodus** aan en schakel de drie assen uit.

**100 / 0** behoudt de volle schommeling op recht spoor en stopt die in bochten met een straal tot 1.000 m. **0 / 100** doet het omgekeerde. Ruime bochten gebruiken een tussenwaarde. De mod middelt de kromming over 40 m voor en achter het voertuig. Tegengestelde bochten kunnen elkaar opheffen. Bij onbekende kromming schommelt het voertuig normaal zonder over te hellen.

Korte intervallen volgen veranderingen nauwkeurig. Lange intervallen sparen processortijd maar kunnen zichtbare sprongen veroorzaken. Voor beide intervallen kun je kiezen uit Elk frame / 1 m / 3 m / 5 m / 10 m / 15 m.

Standaard geeft spoor voor 160 km/h een normale schommeling. Een limiet van 100 km/h versterkt die met 25% en 350 km/h verzwakt die met 30%. Schakel **Voertuigvariatie** uit om de invloed van reizigerscomfort en onderhoud weg te nemen. Voertuigtags blijven gelden.

## Boordcamera’s

| Modus | Beschikbare beelden |
| --- | --- |
| Uitgeschakeld | Behoud alleen de bestaande camera’s. |
| Stabiel | Volg het voertuig zonder extra schommeling. Hellingen en ingebouwde kantelbewegingen kunnen het beeld beïnvloeden. |
| Meebewegend | Volg de bewegende bak. Hiervoor moet schommelen aanstaan. |
| Beide | Vergelijk beide beelden vanuit dezelfde rustpositie. Zonder schommeling is alleen het stabiele beeld beschikbaar. |

De mod behoudt bestaande camera’s en hergebruikt overeenkomende beelden. Hij kiest een personeelsplaats of zo nodig een bestaande camera.

Extra modi zoals **Beide + Extra** proberen achtereenvolgens een personeelsplaats, een reizigersplaats, een bestaande camera en een buitenaanzicht. De buitencamera kijkt van achter op het voertuig naar voren, 0,5 m boven voertuig en lading. De mod slaat onveilige posities over.

## Compatibiliteit

- **Cayde's Track Cant** is niet compatibel. Schakel een van beide mods uit.
- Schakel **Enable Railcar Swaying** uit in **James' Reusable US Assets** om dubbele beweging te voorkomen.
- Real Track Cant, Realistic Environment Pro en Auto Passenger Cameras zijn optioneel. De laadvolgorde maakt niet uit. Andere mods kunnen de cameralijst vervangen.

## Problemen oplossen

- Op verre LOD’s kan het schommelen stoppen. Grafische instellingen bepalen mede de omschakelafstand. Bouwers kunnen de beweging of camera’s uitschakelen.
- Probeer **Beide + Extra** voor wagons zonder cabine.
- Verhoog indien mogelijk **Geheugengebruik** als het logboek een limiet voor de geschiedenis meldt.

Schakel **Gedetailleerde modellogboeken** in. Laad het spel opnieuw. Zoek in `stdout.txt` naar het pad van het `.mdl`‑bestand. Kopieer het logboek vóór het herstarten uit `crash_dump` in de gebruikersmap van het spel. Gebruik na een crash de kopie met tijdstempel. Vermeld het voertuig, de instellingen en de stappen in je melding en voeg het logboek toe.

<!-- en: 53f9a3327f4f27d9f0ef6c25cab1f748eeb7c712b222b92a7ed69305053756ec -->
