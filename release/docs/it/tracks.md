# Swaying Waying — Guida per gli autori di binari

[🌐 Lingue](../../README.md) · [Guida per i giocatori](README.md) · [Guida per gli autori di veicoli](vehicles.md)

La qualità del binario cambia intensità e ritmo dell’oscillazione. Il binario funziona senza Swaying Waying. Non servono importazioni o dipendenze.

## Categorie di binari

Aggiungi una categoria all’elenco `categories` al primo livello del file `.street.lua`. Conserva le voci esistenti.

```lua
categories = { "tracks", "swaying_waying_rougher" },
```

| Categoria | Effetto |
| --- | --- |
| `swaying_waying_rough` | Imposta il fattore a 1,25. |
| `swaying_waying_smooth` | Imposta il fattore a 0,7. |
| `swaying_waying_rougher` | Moltiplica il fattore automatico per 1,25. |
| `swaying_waying_smoother` | Moltiplica il fattore automatico per 0,7. |

I valori fissi hanno la precedenza. Due valori fissi producono un avviso e ripristinano il fattore automatico. Moltiplicatori contrastanti hanno lo stesso effetto in assenza di valori fissi.

## Risposta automatica

Con influenza al 100%, per i binari senza tag valgono questi valori. La mod interpola tra i limiti di velocità.

| Limite (km/h) | Fattore | Onda corta | Onda lunga | Terza onda |
| --- | --- | --- | --- | --- |
| ≤ 100 | 1,25× | 64% | 16% | 20% |
| 160 | 1× | 52% | 28% | 20% |
| ≥ 350 | 0,7× | 36% | 44% | 20% |

**Influenza del binario** regola gli scarti rispetto a 160 km/h, categorie comprese. **Disattivato** usa quella risposta ovunque. Oltre il 100% gli scarti aumentano. Il fattore combinato di binario e veicolo resta tra 0,35 e 2.

Il passaggio è graduale con la distanza e conserva la fase delle onde. L’inclinazione dipende separatamente da velocità e curvatura.

## Ponti e gallerie

Il veicolo ricorda l’ultimo binario normale. I tag della struttura sostituiscono quelli della linea e usano il fattore di velocità originale. Senza cronologia la mod controlla entrambe le direzioni e preferisce il limite maggiore. Se la ricerca fallisce, riprova dopo 100 m continuando a controllare il binario attuale.

## Prova del binario

1. Confronta tratti con e senza tag a parità di velocità e limite.
2. Imposta **Influenza del binario** al 100%. Ricarica il salvataggio.
3. Supera il confine in entrambi i sensi. Controlla l’ingresso in galleria o su un ponte.
4. Ripeti senza influenza del binario. La differenza dovrebbe sparire.

<!-- en: 58ad4b4ef462efea06a1476b0ac24d2c059b42f75765317bcd409ae74a5b8766 -->
