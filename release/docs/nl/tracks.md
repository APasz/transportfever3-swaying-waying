# Swaying Waying — Gids voor spoorbouwers

[🌐 Talen](../../readme.md) · [Spelersgids](readme.md) · [Gids voor voertuigbouwers](vehicles.md)

De spoorkwaliteit verandert de sterkte en het ritme van de schommeling. Het spoor werkt zonder Swaying Waying. Je hoeft niets te importeren of als afhankelijkheid op te geven.

## Spoorcategorieën

Voeg een categorie toe aan de lijst `categories` op het hoogste niveau in het `.street.lua`‑bestand. Behoud de bestaande vermeldingen.

```lua
categories = { "tracks", "swaying_waying_rougher" },
```

| Categorie | Effect |
| --- | --- |
| `swaying_waying_rough` | Zet de factor op 1,25. |
| `swaying_waying_smooth` | Zet de factor op 0,7. |
| `swaying_waying_rougher` | Vermenigvuldig de automatische factor met 1,25. |
| `swaying_waying_smoother` | Vermenigvuldig de automatische factor met 0,7. |

Vaste waarden hebben voorrang. Twee vaste waarden geven een waarschuwing en herstellen de automatische factor. Zonder vaste waarde hebben tegenstrijdige vermenigvuldigingsfactoren hetzelfde effect.

## Automatische reactie

Bij 100% spoorinvloed gelden voor spoor zonder tags de onderstaande waarden. De mod interpoleert tussen de snelheidslimieten.

| Limiet (km/h) | Factor | Korte golf | Lange golf | Derde golf |
| --- | --- | --- | --- | --- |
| ≤ 100 | 1,25× | 64% | 16% | 20% |
| 160 | 1× | 52% | 28% | 20% |
| ≥ 350 | 0,7× | 36% | 44% | 20% |

**Spoorinvloed** schaalt de afwijking van de reactie bij 160 km/h, inclusief categorie-effecten. Bij **Uit** geldt die basisreactie overal. Boven 100% nemen de verschillen toe. De gecombineerde factor van spoor en voertuig blijft tussen 0,35 en 2.

De mod maakt de overgang geleidelijk over de afgelegde afstand zonder de golffasen te onderbreken. De helling in bochten hangt afzonderlijk af van snelheid en kromming.

## Bruggen en tunnels

Het voertuig onthoudt het laatste gewone spoor. Tags van kunstwerken gaan voor lijntags en gebruiken de oorspronkelijke snelheidsfactor. Zonder eerdere gegevens controleert de mod beide richtingen en kiest bij voorkeur de hogere limiet. Na een mislukte zoekactie probeert hij het na 100 m opnieuw en blijft hij het huidige spoor controleren.

## Het spoor testen

1. Vergelijk stukken met en zonder tags bij dezelfde snelheid en snelheidslimiet.
2. Stel **Spoorinvloed** in op 100%. Laad het spel opnieuw.
3. Rijd in beide richtingen over een grens. Controleer de overgang naar een tunnel of brug.
4. Herhaal de test met de spoorinvloed uit. Het verschil moet verdwijnen.

<!-- en: 84c3481089a16a636d2bbbf385612147bb8840583355f3b34b2b87eb18b85e9f -->
