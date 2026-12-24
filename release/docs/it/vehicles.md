# Swaying Waying — Guida per gli autori di veicoli

[🌐 Lingue](../../README.md) · [Guida per i giocatori](README.md) · [Guida per gli autori di binari](tracks.md)

La maggior parte dei veicoli funziona automaticamente. Conserva i metadati e il trasformatore originale. Il modello non richiede Swaying Waying. Aggiungi alle tabelle esistenti i campi degli esempi.

## Tag delle funzioni

Aggiungi i tag a `metadata.transportVehicle.filterTags` nel file `.mdl`. Conserva i tag esistenti.

```lua
filterTags = { "default", "swaying_waying_none" },
```

| Tag | Effetto |
| --- | --- |
| `swaying_waying_none` | Lascia invariato tutto il modello. Ha la precedenza. |
| `swaying_waying_only_camera` | Conserva il movimento originale. Ignora le opzioni di oscillazione e ammette solo telecamere stabili. |
| `swaying_waying_no_camera` | Consente l’oscillazione senza aggiungere telecamere o etichette. |

Gli ultimi due tag insieme disattivano entrambe le funzioni. Restano validi i comandi del giocatore. Con le sole telecamere, **Stabile** e **Entrambe** consentono viste stabili anche nelle varianti extra. Le telecamere esistenti restano disponibili.

## Risposta del veicolo

Combina un tag di intensità con un profilo. In caso di conflitto la mod segnala e ignora la coppia interessata.

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| Tag di intensità | Fattore |
| --- | --- |
| `swaying_waying_rougher` | 1,25× |
| `swaying_waying_smoother` | 0,7× |

| Profilo | Inizio (km/h) | Massimo (km/h) | Onda corta (m) | Terza onda (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| Predefinito | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

Con **Attivato** l’intensità resta al 5% da 5 km/h fino alla velocità iniziale. Poi aumenta fino al massimo. **Oscillazione indipendente dalla velocità** salta la progressione. L’onda lunga misura sempre 65 m.

Con variazione normale, i valori 0, 0,5 e 1 di `metadata.transportVehicle.comfortFactor` danno fattori di 1,1, 1 e 0,9. Contano solo i carichi che includono esplicitamente `PASSENGERS`. Valori assenti, automatici (−1) o non validi danno 1. Le date di disponibilità non influiscono.

La manutenzione varia da 0,95 nelle condizioni migliori a 1,1 nelle peggiori. Prima di moltiplicare i fattori automatici, la mod scala lo scarto di ciascuno da 1. I tag di intensità mantengono il pieno effetto.

| Variazione dei veicoli | Scala |
| --- | --- |
| Disattivato | 0% |
| Ridotta | 50% |
| Normale | 100% |
| Aumentata | 150% |
| Forte | 200% |

## Una sola cassa

Aggiungi `swayingWaying` a `metadata`. Indica in `group` il nome di un nodo. Deve comparire esattamente una volta in ogni livello di dettaglio (LOD) attivo.

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

Si muovono solo i gruppi elencati e i discendenti idonei. Se una sezione obbligatoria non è valida in un LOD attivo, il modello resta invariato.

## Veicoli articolati e tender

Crea una sezione per ogni cassa indipendente.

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

- Usa da 1 a 32 voci consecutive a partire da 1. Non annidare sezioni né condividere nomi o alias.
- `lag` è una distanza finita obbligatoria di almeno 0 m. Usa 0 davanti. Con uno scarto di 8 m il campionamento avviene 8 m più indietro. L’onda lunga considera l’orientamento. Le sezioni condividono l’inclinazione.
- Usa `wheelbase` per la distanza tra gli appoggi (2–30 m). Questo valore facoltativo incide su beccheggio e movimento verticale. Il valore della sezione prevale su quello del modello. In alternativa si usano le posizioni dei carrelli virtuali, poi il 65% della lunghezza entro i limiti, infine 10 m.

Il rilevamento automatico richiede gruppi di cassa coerenti tra i LOD attivi. Ogni gruppo richiede almeno due appoggi. Gli appoggi estremi devono distare 2–30 m. I punti medi delle campate adiacenti devono distare almeno 2 m. Altrimenti i gruppi idonei possono oscillare insieme.

## Nomi per LOD

Usa una mappa `groupsByLod` non vuota per nomi diversi. Sono validi solo i LOD esistenti a partire da 0.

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

Per i LOD omessi vale `group`. Con una mappa completa basta un nome logico. Includi i LOD inattivi se gli accessori richiedono ancoraggi senza animazione.

## Perno e assi

Il perno usa X e Y del gruppo nelle coordinate del modello. I limiti del modello determinano Z. Per modificarlo, indica tre coordinate finite in metri dall’origine del modello. Il perno vale per tutti i LOD.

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

Con `axes = "model"`, X è longitudinale, Y trasversale e Z punta in alto. La mod compensa rotazione, riflessione e scala. Per l’orientamento locale usa `axes = "group"` con assi ortogonali. Il perno resta nelle coordinate del modello. Le trasformazioni devono essere affini e invertibili.

## Parti fisse

Seleziona `body`. Colloca all’esterno i meccanismi fissi. I rami con assi elencati in `metadata.railVehicle.config.axles` restano fermi.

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

Gli altri figli ereditano il movimento. Se il nodo padre contiene anche gli assi, seleziona direttamente la cassa. Un localizzatore vuoto con nome può muoversi in assenza di figli e animazioni.

Per il rilevamento automatico, colloca la cassa inclinabile allo stesso livello dei carrelli. Collega direttamente geometria rigida e skin degli accessori. Ogni skin richiede un osso animato. Usa solo ossa terminali senza mesh o posizionamento proprio. Lascia fuori i mantici. I ganci adiacenti si muovono indipendentemente.

## Portata dell’oscillazione

`skipFromLod` indica il primo LOD senza oscillazione. Usa da 1 al numero di LOD, con o senza sezioni. Il valore 2 include i LOD 0 e 1. Gli intervalli più estesi delle callback restano validi. Prima di estendere un trasformatore personalizzato, verifica ogni LOD aggiuntivo.

La selezione automatica sceglie il limite `visibleTo` più vicino a 500 m fra quelli di almeno 350 m. A parità prevale il minore. Se tutti sono sotto 350 m, sono ammessi tutti i LOD. Senza distanze valide conta il numero di LOD. I limiti personalizzati restano validi.

Con mantici deformabili la mod può escludere i LOD finali senza assi. Gli altri devono avere la stessa cassa e lo stesso numero di carrelli e assi. I limiti espliciti sono vincolanti. Le distanze di visibilità non cambiano.

## Trasformatori personalizzati e ancoraggi

Usa riferimenti per nome. Nuovi perni possono invalidare gli indici memorizzati. La mod inoltra le callback di aggiornamento, particelle ed emissione di modelli con i parametri. Una callback mancante impedisce l’adattamento.

La mod conserva le sospensioni riconosciute in tutti i LOD attivi. USRA usa `sway` e `tender_sway` con `::/vehicle/shared/ani/tilt.ani`. AM415 usa `am_lift`, `am_pitch` e `am_roll` con i file `ani/am_*.ani` corrispondenti. Per ammettere telecamere usa il tag per sole telecamere.

I valori numerici di `seatProvider.seats[].group`, `particleSystem.emitters[].child` e `cameraConfig.positions[].group` contano i nodi in preordine dalla radice del LOD 0 con indice 0. Ogni destinazione richiede un nome univoco. I numeri in `cargoEntry.seats` indicano i sedili a partire da 0. Evita lacune.

Usa lo stesso nome di ancoraggio della telecamera in ogni LOD. Un ancoraggio comune a più mesh richiede sistemi rigidi identici senza posizionamento autonomo, animazioni o conflitti di nomi.

Per ogni voce di `metadata.transformatorConfig.params.randomGroups` crea elenchi consecutivi di nomi di risorse in `models` e di nodi padre in `locators`. Un elenco di modelli non vuoto conta come contenuto della cassa. Solo questi riferimenti seguono automaticamente gli ancoraggi mobili.

## Errori di configurazione

Cerca modello e campo in `stdout.txt`. Campi sconosciuti o valori non validi impediscono l’adattamento. Riserva `metadata.transformatorConfig.params.swayingWaying` alla mod.

| Registro | Azione |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | Imposta lo scarto della seconda sezione. |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | Controlla nome e maiuscole nel secondo LOD. |
| `has no movable body content` | Verifica i rami fissi degli assi. |

## Verifica del modello

Esegui questi comandi nel [repository](https://github.com/APasz/transportfever3-swaying-waying) con Python 3.10+ e Lua 5.2+. Le risorse tipizzate richiedono `tl`. Il pacchetto di gioco non contiene il verificatore.

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- Ometti la destinazione per il gioco base. Una cartella mod richiede `mod.json`.
- Per un file autonomo usa `--namespace` se necessario. Ripeti `--dependency` per ogni altro fornitore.
- Seleziona il gioco con `--game-dir` o `TPF3_GAME_DIR`. Usa `--verbose` per i dettagli dei LOD.

La verifica fallisce in caso di errori di caricamento, modifiche a geometria o materiali a riposo o assenza di modelli ferroviari. `--strict` rifiuta anche avvisi e modelli ferroviari saltati. Accetta esclusioni esplicite, modelli con sole telecamere e sospensioni note. Non genera telecamere.

Prova entrambi i sensi e i cambi di LOD nel gioco. Controlla ruote, articolazioni, porte, sedili, scritte, particelle e telecamere con le mod previste.

<!-- en: d807df74f15dfb9e46923de89d2d02f7156328a0db9abff9b8e3a2fe0d27028a -->
