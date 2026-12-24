# Swaying Waying — Guida per i giocatori

[🌐 Lingue](../../readme.md) · [Guida per gli autori di veicoli](vehicles.md) · [Guida per gli autori di binari](tracks.md)

La mod aggiunge oscillazioni visive, inclinazione verso l’esterno delle curve e telecamere facoltative a treni, carrozze, carri e tram. Le prestazioni restano invariate. Attiva la mod all’avvio o al caricamento di una partita. **Ricarica il salvataggio dopo ogni modifica alle impostazioni.**

## Impostazioni

| Impostazione | Valore iniziale | Effetto |
| --- | --- | --- |
| Modalità di oscillazione | Attivato | **Disattivato** disattiva oscillazione e inclinazione in curva. |
| Telecamere a bordo | Disattivate | Scegli una vista per ogni veicolo compatibile. |
| Intensità dell’oscillazione | 1× | Intensità dei tre assi (da 0,25× a 2×). |
| Bilanciamento del rollio | 1× | Oscillazione laterale (da zero a 2×). |
| Bilanciamento del beccheggio | 1× | Le estremità si alzano e si abbassano in senso opposto (da zero a 2×). |
| Bilanciamento verticale | 1× | Movimento verticale dell’intera cassa (da zero a 2×). |
| Intensità dell’inclinazione in curva | 1× | Inclinazione verso l’esterno indipendente dall’oscillazione (da zero a 2×). |
| Oscillazione in rettilineo / curva | 100 / 100 | Percentuale di oscillazione in rettilineo e in curva. |
| Intervallo di campionamento delle curve | 1 m | Distanza tra le misure della curvatura. |
| Influenza del binario | 100% | Effetto della qualità del binario su intensità e ritmo (da zero al 150%). |
| Intervallo di campionamento del binario | 5 m | Distanza tra i controlli del binario. |
| Variazione dei veicoli | Normale | Effetto di comfort e manutenzione. |
| Registrazione dettagliata dei modelli | Disattivato | Registra le parti mobili di ogni livello di dettaglio (LOD). |
| Uso della memoria | Standard | Numero di veicoli di cui conservare la cronologia. |

Sotto i 5 km/h entrambi gli effetti si attenuano fino a cessare in entrambi i sensi di marcia. **Attivato** parte dal 5% a 5 km/h. Il profilo normale raggiunge il massimo a 120 km/h. **Oscillazione indipendente dalla velocità** punta al massimo da 5 km/h. Il ritmo segue la distanza e l’inclinazione dipende dalla velocità.

Il fattore di ogni asse moltiplica il valore di **Intensità dell’oscillazione**. Per la sola inclinazione, lascia attiva la **Modalità di oscillazione**. Disattiva i tre assi.

**100 / 0** mantiene l’oscillazione in rettilineo e la elimina nelle curve con raggio fino a 1000 m. **0 / 100** inverte l’effetto. Le curve ampie usano valori intermedi. La media copre 40 m davanti e dietro. Curve opposte possono compensarsi. Senza dati di curvatura resta l’oscillazione normale senza inclinazione.

Intervalli brevi seguono meglio i cambiamenti. Intervalli lunghi riducono il carico della CPU ma possono produrre scatti. Entrambi i controlli offrono Ogni fotogramma / 1 m / 3 m / 5 m / 10 m / 15 m.

Con i valori iniziali, un binario da 160 km/h dà un’oscillazione normale. A 100 km/h aumenta del 25%, a 350 km/h diminuisce del 30%. Disattivando **Variazione dei veicoli** escludi comfort dei passeggeri e manutenzione. I tag del veicolo restano attivi.

## Telecamere a bordo

| Modalità | Viste disponibili |
| --- | --- |
| Disattivate | Solo telecamere esistenti. |
| Stabile | Segue il veicolo senza oscillazioni aggiunte. Pendenze e inclinazione originale possono influire sulla vista. |
| Oscillante | Segue la cassa in movimento. Richiede l’oscillazione. |
| Entrambe | Confronta le due viste dalla stessa posizione a riposo. Senza oscillazione resta solo la vista stabile. |

La mod conserva le telecamere esistenti e riutilizza le viste equivalenti. Sceglie un posto del personale o, in alternativa, una telecamera esistente.

Le modalità come **Entrambe + Extra** provano nell’ordine un posto del personale, un sedile passeggeri, una telecamera esistente e una vista esterna. Quest’ultima guarda in avanti dal retro, 0,5 m sopra il veicolo e il carico. La mod scarta le viste senza ancoraggio sicuro.

## Compatibilità

- **Cayde's Track Cant** è incompatibile. Disattiva una delle due mod.
- In **James' Reusable US Assets** disattiva **Enable Railcar Swaying** per evitare oscillazioni doppie.
- Real Track Cant, Realistic Environment Pro e Auto Passenger Cameras sono facoltative. Funzionano con entrambi gli ordini di caricamento. Altre mod possono sostituire l’elenco delle telecamere.

## Risoluzione dei problemi

- L’oscillazione può cessare nei LOD lontani. La distanza di passaggio dipende dalle impostazioni grafiche. Gli autori possono disattivare movimento o telecamere.
- Per i carri senza cabina prova **Entrambe + Extra**.
- Se il registro segnala un limite delle cronologie, aumenta **Uso della memoria** se possibile.

Attiva **Registrazione dettagliata dei modelli**. Ricarica il salvataggio. Cerca in `stdout.txt` il percorso del file `.mdl`. Prima di riavviare, copia il registro da `crash_dump` nella cartella dei dati utente. Dopo un arresto anomalo usa la copia con data e ora. Includi veicolo, impostazioni, procedura e registro nella segnalazione.

<!-- en: 53f9a3327f4f27d9f0ef6c25cab1f748eeb7c712b222b92a7ed69305053756ec -->
