# Swaying Waying — Gids voor voertuigbouwers

[🌐 Talen](../../readme.md) · [Spelersgids](readme.md) · [Gids voor spoorbouwers](tracks.md)

De meeste voertuigen werken automatisch. Behoud de metadata en de oorspronkelijke transformator. Je model heeft Swaying Waying niet nodig als afhankelijkheid. Voeg de velden uit de voorbeelden toe aan de bestaande tabellen.

## Functietags

Voeg tags toe aan `metadata.transportVehicle.filterTags` in het `.mdl`‑bestand. Behoud bestaande tags.

```lua
filterTags = { "default", "swaying_waying_none" },
```

| Tag | Effect |
| --- | --- |
| `swaying_waying_none` | Laat het hele model ongewijzigd. Deze tag heeft voorrang. |
| `swaying_waying_only_camera` | Behoud de oorspronkelijke beweging. Negeer de schommelopties en sta alleen stabiele camera’s toe. |
| `swaying_waying_no_camera` | Sta schommelen toe zonder extra camera’s of cameralabels. |

Samen schakelen de laatste twee tags beide functies uit. De instellingen van de speler blijven gelden. Als alleen camera’s zijn toegestaan, geven **Stabiel** en **Beide** en hun extra varianten stabiele beelden. Bestaande camera’s blijven behouden.

## Reactie van het voertuig

Combineer één sterktetag met één profieltag. Bij tegenstrijdige tags van hetzelfde type geeft de mod een waarschuwing en negeert dat paar.

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| Sterktetag | Factor |
| --- | --- |
| `swaying_waying_rougher` | 1,25× |
| `swaying_waying_smoother` | 0,7× |

| Profieltag | Begin toename (km/h) | Volle sterkte (km/h) | Korte golf (m) | Derde golf (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| Standaard | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

Bij **Aan** blijft de sterkte vanaf 5 km/h tot de beginsnelheid op 5%. Daarna neemt de sterkte toe tot het maximum. **Snelheidsonafhankelijk schommelen** slaat de toename over. De lange golf is bij elk profiel 65 m lang.

Bij normale variatie geven de waarden 0, 0,5 en 1 van `metadata.transportVehicle.comfortFactor` respectievelijk de factoren 1,1, 1 en 0,9. Alleen vrachtgegevens die expliciet `PASSENGERS` bevatten tellen mee. Ontbrekende, automatische (−1) of ongeldige waarden geven factor 1. Beschikbaarheidsdata hebben geen invloed.

De onderhoudsfactor loopt van 0,95 in de beste staat tot 1,1 in de slechtste. De mod schaalt eerst de afwijking van elke automatische factor ten opzichte van 1 en vermenigvuldigt dan de factoren. Sterktetags gelden altijd volledig.

| Voertuigvariatie | Schaal |
| --- | --- |
| Uit | 0% |
| Verminderd | 50% |
| Normaal | 100% |
| Versterkt | 150% |
| Sterk | 200% |

## Eén bak selecteren

Voeg `swayingWaying` toe aan `metadata`. Geef bij `group` de naam van een knooppunt op. Die moet precies één keer voorkomen per actief detailniveau (LOD).

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

Alleen de vermelde groepen en geschikte onderliggende knooppunten bewegen. Als één vereiste sectie op een actief LOD niet voldoet, blijft het hele model ongewijzigd.

## Gelede voertuigen en tenders

Geef elke onafhankelijk bewegende bak een eigen sectie.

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

- Gebruik 1 tot 32 opeenvolgende vermeldingen vanaf 1. Nest secties niet en gebruik elke naam of alias maar één keer.
- De verplichte `lag` is een eindige afstand van minstens 0 m. Gebruik vooraan 0. Bij 8 m volgt de sectie de beweging 8 m verder naar achteren. De lange golf houdt rekening met de oriëntatie. De secties hellen samen over in bochten.
- Gebruik `wheelbase` voor de afstand tussen de steunpunten (2–30 m). Deze optionele waarde beïnvloedt het stampen en de verticale beweging. De sectiewaarde gaat voor de modelwaarde. Anders gebruikt de mod achtereenvolgens de posities van virtuele draaistellen, 65% van de modellengte binnen de grenzen of 10 m.

Voor automatische secties moeten de bakgroepen op alle actieve LOD’s overeenkomen. Elke groep vereist minstens twee steunpunten. De buitenste steunpunten moeten 2–30 m uit elkaar liggen. De middelpunten van aangrenzende overspanningen moeten minstens 2 m uit elkaar liggen. Anders kunnen geschikte groepen dezelfde beweging krijgen.

## Namen per LOD

Gebruik bij verschillende namen een niet-lege tabel `groupsByLod`. Alleen bestaande LOD’s zijn geldig. De eerste heeft nummer 0.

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

Voor ontbrekende LOD’s geldt `group`. Bij een volledige tabel mag dit een logische naam zijn. Vermeld ook inactieve LOD’s als onderdelen vaste ankerpunten nodig hebben.

## Draaipunt en assen

Standaard gebruikt het draaipunt de X- en Y-coördinaten van de groep in het model. De modelgrenzen bepalen Z. Geef voor een ander draaipunt drie eindige coördinaten in meters vanaf de modeloorsprong. Alle LOD’s delen één draaipunt.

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

Met `axes = "model"` loopt X in de lengterichting, Y overdwars en Z omhoog. De mod compenseert rotatie, spiegeling en schaal. Gebruik voor de lokale oriëntatie `axes = "group"` met loodrechte assen. Het draaipunt blijft in modelcoördinaten. Transformaties moeten affien en omkeerbaar zijn.

## Vaste onderdelen

Selecteer `body`. Plaats vaste mechanismen erbuiten. Takken met wielassen uit `metadata.railVehicle.config.axles` blijven vast.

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

Andere onderliggende knooppunten nemen de beweging over. Kies de bak rechtstreeks als de bovenliggende groep ook de wielassen bevat. Een lege locator met een naam kan bewegen als deze geen kinderen of animaties heeft.

Plaats voor automatische detectie de kantelende bak naast de draaistellen. Bevestig starre geometrie en skins van accessoires direct aan de bak. Elke skin vereist een geanimeerd bot. Gebruik alleen eindbotten zonder mesh of afzonderlijke plaatsing. Houd de rijtuigovergangen erbuiten. Aangrenzende koppelingen bewegen onafhankelijk.

## Bereik van de schommeling

`skipFromLod` is het eerste LOD zonder schommeling. Kies met of zonder secties een waarde van 1 tot het aantal LOD’s. Bij 2 bewegen LOD 0 en 1. Een groter bereik voor callbacks blijft behouden. Controleer elk extra LOD voordat je het bereik van een eigen transformator vergroot.

De automatische keuze gebruikt de grens `visibleTo` die het dichtst bij 500 m ligt en minstens 350 m bedraagt. Bij gelijke afwijking wint de kortste afstand. Liggen alle grenzen onder 350 m, dan komen alle LOD’s in aanmerking. Bij ontbrekende of ongeldige afstanden telt het aantal LOD’s. Eigen grenzen blijven gelden.

Bij rijtuigovergangen met skins kan de mod de laatste LOD’s zonder wielassen weglaten. De overige LOD’s moeten overeenkomen in bak, aantal draaistellen en aantal wielassen. Expliciete grenzen blijven strikt gelden. De zichtbaarheidsafstanden veranderen nooit.

## Eigen transformators en bevestigingen

Verwijs met namen. Nieuwe draaipunten kunnen opgeslagen indices ongeldig maken. De mod geeft callbacks voor updates, deeltjes en modelgeneratie met hun parameters door. Is een callback niet te vinden, dan blijft het model ongewijzigd.

De mod behoudt bekende vering die in elk actief LOD aanwezig is. USRA gebruikt `sway` en `tender_sway` met `::/vehicle/shared/ani/tilt.ani`. AM415 gebruikt `am_lift`, `am_pitch` en `am_roll` met bijbehorende bestanden van het type `ani/am_*.ani`. Gebruik de tag voor alleen camera’s om camera’s toe te staan.

Numerieke waarden in `seatProvider.seats[].group`, `particleSystem.emitters[].child` en `cameraConfig.positions[].group` tellen knooppunten in pre-ordervolgorde vanaf de oorspronkelijke wortel van LOD 0 met nummer 0. Elk doel vereist een unieke naam. Nummers in `cargoEntry.seats` verwijzen naar de stoelenlijst vanaf 0. Laat geen gaten.

Gebruik dezelfde naam voor het camera-anker op elk LOD. Een gedeeld anker voor verschillende bakmeshes vereist gelijke starre assenstelsels zonder afzonderlijke plaatsing, animatie of naamconflicten.

Geef voor gegenereerde bakken per vermelding in `metadata.transformatorConfig.params.randomGroups` aaneengesloten lijsten met resourcenamen in `models` en namen van bovenliggende knooppunten in `locators`. Een niet-lege modellenlijst telt als bakinhoud. Alleen deze locatorverwijzingen volgen bewegende onderdelen automatisch.

## Configuratiefouten

Zoek het model en veld in `stdout.txt`. Onbekende velden en ongeldige waarden verhinderen aanpassing. Reserveer `metadata.transformatorConfig.params.swayingWaying` voor de mod.

| Logtekst | Actie |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | Stel de afstandsvertraging van de tweede sectie in. |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | Controleer spelling en hoofdletters in het tweede LOD. |
| `has no movable body content` | Controleer de takken met vaste wielassen. |

## Een model controleren

Voer deze opdrachten uit in de [bronrepository](https://github.com/APasz/transportfever3-swaying-waying) met Python 3.10 of hoger en Lua 5.2 of hoger. Voor getypeerde resources is `tl` nodig. De spelversie bevat geen controleprogramma.

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- Laat het doel weg voor modellen uit het basisspel. Een modmap vereist `mod.json`.
- Gebruik zo nodig `--namespace` voor een los bestand. Herhaal `--dependency` voor elke andere bron van resources.
- Kies de spelmap met `--game-dir` of `TPF3_GAME_DIR`. Gebruik `--verbose` voor details per LOD.

De controle mislukt bij laadfouten, gewijzigde geometrie of materialen in rust of als er geen spoormodellen zijn. Met `--strict` tellen waarschuwingen en overgeslagen spoorvoertuigen ook als fouten. Expliciet uitgesloten modellen, modellen met alleen camera’s en bekende vering zijn toegestaan. De controle genereert geen camera’s.

Test beide rijrichtingen en LOD-wisselingen in het spel. Controleer wielen, scharnieren, deuren, stoelen, labels, deeltjes en camera’s met de bedoelde mods.

<!-- en: de9f410c0c09975adea24a59dfad381b742c3d4ac0f4c182f8cbf5323f791d0b -->
