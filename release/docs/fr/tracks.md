# Swaying Waying — Création de voies

[🌐 Langues](../../readme.md) · [Guide du joueur](readme.md) · [Création de véhicules](vehicles.md)

La qualité de la voie modifie l’intensité et le rythme du balancement. La voie fonctionne sans Swaying Waying. Aucun import ni dépendance ne sont nécessaires.

## Catégories de voies

Ajoutez une catégorie à la liste `categories` au premier niveau du fichier `.street.lua`. Conservez les entrées existantes.

```lua
categories = { "tracks", "swaying_waying_rougher" },
```

| Catégorie | Effet |
| --- | --- |
| `swaying_waying_rough` | Fixe le coefficient à 1,25. |
| `swaying_waying_smooth` | Fixe le coefficient à 0,7. |
| `swaying_waying_rougher` | Multiplie le coefficient automatique par 1,25. |
| `swaying_waying_smoother` | Multiplie le coefficient automatique par 0,7. |

Les valeurs fixes sont prioritaires. Deux valeurs fixes déclenchent un avertissement et rétablissent le coefficient automatique. Des multiplicateurs contradictoires ont le même effet sans valeur fixe.

## Réponse automatique

À 100 % d’influence, une voie sans balise utilise ces valeurs. Le mod interpole entre les limites de vitesse.

| Limite (km/h) | Coefficient | Onde courte | Onde longue | Troisième onde |
| --- | --- | --- | --- | --- |
| ≤ 100 | 1,25× | 64% | 16% | 20% |
| 160 | 1× | 52% | 28% | 20% |
| ≥ 350 | 0,7× | 36% | 44% | 20% |

**Influence de la voie** règle les écarts par rapport à 160 km/h, catégories comprises. **Désactivé** utilise cette réponse partout. Au-delà de 100 %, les écarts augmentent. Le coefficient combiné reste entre 0,35 et 2.

Le mod lisse les transitions sur la distance sans réinitialiser les phases. L’inclinaison dépend séparément de la vitesse et de la courbure.

## Ponts et tunnels

Le véhicule mémorise la dernière voie normale. Les balises d’ouvrage remplacent celles de la ligne et utilisent le coefficient de vitesse initial. Sans historique, le mod examine les deux directions et préfère la limite supérieure. En cas d’échec, il réessaie après 100 m tout en contrôlant la voie actuelle.

## Tester la voie

1. Comparez des sections avec et sans balise à vitesse et limite égales.
2. Réglez **Influence de la voie** sur 100 %. Rechargez la sauvegarde.
3. Franchissez la limite dans les deux sens. Vérifiez l’entrée dans un tunnel ou sur un pont.
4. Répétez sans influence de la voie. La différence doit disparaître.

<!-- en: 84c3481089a16a636d2bbbf385612147bb8840583355f3b34b2b87eb18b85e9f -->
