# Swaying Waying — Création de véhicules

[🌐 Langues](../../README.md) · [Guide du joueur](README.md) · [Création de voies](tracks.md)

La plupart des véhicules fonctionnent sans modification. Conservez vos métadonnées et votre transformateur. Le modèle ne dépend pas de Swaying Waying. Ajoutez les champs des exemples aux tables existantes.

## Choix des fonctions

Ajoutez les balises à `metadata.transportVehicle.filterTags` dans le fichier `.mdl`. Conservez les balises existantes.

```lua
filterTags = { "default", "swaying_waying_none" },
```

| Balise | Effet |
| --- | --- |
| `swaying_waying_none` | Laisse le modèle intact. Prioritaire. |
| `swaying_waying_only_camera` | Conserve le mouvement d’origine. Ignore les options de balancement et autorise uniquement des caméras stables. |
| `swaying_waying_no_camera` | Autorise le balancement sans ajouter de caméras ni de libellés. |

Les deux dernières balises ensemble désactivent les deux fonctions. Les réglages du joueur restent prioritaires. En mode caméra seule, **Stable** et **Les deux** autorisent les vues stables, y compris les variantes supplémentaires. Les caméras existantes restent disponibles.

## Réponse du véhicule

Associez une balise d’intensité à un profil. En cas de conflit, le mod signale la paire concernée et l’ignore.

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| Balise d’intensité | Coefficient |
| --- | --- |
| `swaying_waying_rougher` | 1,25× |
| `swaying_waying_smoother` | 0,7× |

| Profil | Début (km/h) | Maximum (km/h) | Onde courte (m) | Troisième onde (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| Par défaut | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

Avec **Activé**, l’intensité reste à 5 % entre 5 km/h et le début de la progression. Elle augmente ensuite jusqu’au maximum. **Oscillation indépendante de la vitesse** saute cette progression. L’onde longue mesure toujours 65 m.

En variation normale, les valeurs 0, 0,5 et 1 de `metadata.transportVehicle.comfortFactor` donnent les coefficients 1,1, 1 et 0,9. Seuls les chargements qui incluent explicitement `PASSENGERS` comptent. Une valeur absente, automatique (−1) ou incorrecte donne 1. Les dates de disponibilité sont sans effet.

Le coefficient d’entretien va de 0,95 en parfait état à 1,1 dans le pire état. Le mod ajuste l’écart de chaque coefficient automatique par rapport à 1 avant la multiplication. Les balises d’intensité gardent leur plein effet.

| Variation des véhicules | Échelle |
| --- | --- |
| Désactivé | 0% |
| Réduite | 50% |
| Normale | 100% |
| Amplifiée | 150% |
| Forte | 200% |

## Caisse unique

Ajoutez `swayingWaying` à `metadata`. Spécifiez un nom de nœud dans `group`. Il doit apparaître exactement une fois par niveau de détail (LOD) actif.

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

Seuls les groupes indiqués et leurs descendants admissibles bougent. Si une section requise échoue dans un seul LOD actif, le modèle reste intact.

## Véhicules articulés et tenders

Définissez une section par caisse indépendante.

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

- Utilisez 1 à 32 entrées consécutives à partir de 1. Les sections ne peuvent ni s’imbriquer ni partager de noms ou d’alias.
- `lag` est une distance finie obligatoire de 0 m ou plus. Utilisez 0 à l’avant. Un décalage de 8 m prélève le mouvement 8 m en arrière. L’onde longue tient compte de l’orientation. L’inclinaison est commune aux sections.
- Indiquez la distance entre appuis dans `wheelbase` (2–30 m). Ce champ facultatif agit sur le tangage et le déplacement vertical. La section prime sur le modèle. À défaut, le mod utilise les positions des bogies virtuels, puis 65 % de la longueur dans les limites, puis 10 m.

La détection automatique exige des groupes de caisse cohérents entre les LOD actifs. Chaque groupe doit avoir au moins deux appuis. Les appuis extrêmes doivent être distants de 2 à 30 m. Les milieux de deux portées voisines doivent être espacés d’au moins 2 m. Sinon, les groupes admissibles peuvent partager le balancement.

## Noms par LOD

Utilisez une table `groupsByLod` non vide pour les noms différents. Indiquez uniquement des LOD existants, à partir de 0.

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

Les LOD omis utilisent `group`. Si la table est complète, un nom logique suffit. Incluez les LOD inactifs si des accessoires nécessitent des ancrages sans animation.

## Pivot et axes

Le pivot reprend les coordonnées X et Y du groupe dans le modèle. Les limites du modèle déterminent Z. Pour modifier le pivot, indiquez trois coordonnées finies en mètres depuis l’origine du modèle. Le pivot est commun à tous les LOD.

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

Avec `axes = "model"`, X est longitudinal, Y transversal et Z pointe vers le haut. Le mod compense rotation, réflexion et échelle. Pour l’orientation locale, utilisez `axes = "group"` avec des axes orthogonaux. Le pivot reste en coordonnées du modèle. Les transformations doivent être affines et inversibles.

## Pièces fixes

Sélectionnez `body`. Placez les mécanismes fixes à l’extérieur. Les branches contenant les essieux de `metadata.railVehicle.config.axles` restent fixes.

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

Les autres enfants héritent du mouvement. Sélectionnez directement la caisse si le parent contient aussi les essieux. Un repère vide nommé peut bouger sans enfants ni animations.

Pour la détection automatique, placez la caisse pendulaire au même niveau que les bogies. Attachez directement la géométrie rigide et les maillages déformables des accessoires à la caisse. Chaque maillage déformable exige un os animé. Utilisez uniquement des os terminaux sans maillage ni placement indépendant. Gardez les soufflets à l’extérieur. Les attelages voisins bougent indépendamment.

## Portée du balancement

`skipFromLod` indique le premier LOD sans balancement. Utilisez une valeur de 1 au nombre de LOD, avec ou sans sections. La valeur 2 inclut les LOD 0 et 1. Les rappels de plus longue portée restent actifs. Avant d’étendre un transformateur personnalisé, vérifiez chaque LOD supplémentaire.

Le mod choisit la limite `visibleTo` la plus proche de 500 m parmi celles d’au moins 350 m. À égalité, il préfère la plus courte. Sous 350 m pour toutes les limites, tous les LOD sont admissibles. Sans distances valides, il utilise le nombre de LOD. Il respecte les limites personnalisées.

Avec des soufflets déformables, le mod peut omettre les derniers LOD sans essieux. Les autres doivent avoir la même caisse et les mêmes nombres de bogies et d’essieux. Les limites explicites restent strictes. Les distances de visibilité ne changent pas.

## Transformateurs personnalisés et ancrages

Utilisez des références nommées. Les nouveaux pivots peuvent invalider les indices mémorisés. Le mod transmet les rappels de mise à jour, de particules et d’émission de modèles avec leurs paramètres. Un rappel introuvable empêche l’adaptation.

Le mod conserve les suspensions reconnues dans tous les LOD actifs. USRA utilise `sway` et `tender_sway` avec `::/vehicle/shared/ani/tilt.ani`. AM415 utilise `am_lift`, `am_pitch` et `am_roll` avec les fichiers `ani/am_*.ani` correspondants. La balise de caméra seule autorise les caméras.

Les indices numériques de `seatProvider.seats[].group`, `particleSystem.emitters[].child` et `cameraConfig.positions[].group` suivent un parcours préfixe depuis la racine du LOD 0 à l’indice 0. Chaque cible exige un nom unique. Les nombres de `cargoEntry.seats` indexent les sièges à partir de 0. Évitez les lacunes.

Utilisez le même nom d’ancrage de caméra dans chaque LOD. Un ancrage commun aux variantes de maillage exige des repères rigides identiques sans placement indépendant, animation ou conflit de noms.

Dans chaque entrée de `metadata.transformatorConfig.params.randomGroups`, donnez des listes continues de noms de ressources dans `models` et de noms de parents dans `locators`. Une liste de modèles non vide compte comme contenu de caisse. Seuls ces repères suivent automatiquement les ancrages mobiles.

## Erreurs de configuration

Cherchez le modèle et le champ dans `stdout.txt`. Les champs inconnus et les valeurs incorrectes empêchent l’adaptation. Réservez `metadata.transformatorConfig.params.swayingWaying` au mod.

| Journal | Action |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | Indiquez le décalage de la deuxième section. |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | Vérifiez l’orthographe et la casse dans le deuxième LOD. |
| `has no movable body content` | Vérifiez les branches fixes des essieux. |

## Vérifier un modèle

Exécutez ces commandes dans le [dépôt source](https://github.com/APasz/transportfever3-swaying-waying) avec Python 3.10+ et Lua 5.2+. Les ressources typées nécessitent `tl`. Le paquet du jeu ne contient pas le vérificateur.

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- Omettez la cible pour le jeu de base. Un dossier de mod nécessite `mod.json`.
- Pour un fichier autonome, indiquez `--namespace` si nécessaire. Répétez `--dependency` par fournisseur supplémentaire.
- Choisissez le jeu avec `--game-dir` ou `TPF3_GAME_DIR`. Utilisez `--verbose` pour les détails par LOD.

Le contrôle échoue en cas d’erreur de chargement, de modification des matériaux ou de la géométrie au repos ou d’absence de modèle ferroviaire. `--strict` refuse aussi les avertissements et les modèles ferroviaires ignorés. Les exclusions explicites, les modèles à caméras seules et les suspensions reconnues sont acceptés. Le contrôle ne génère aucune caméra.

Testez les deux sens et les changements de LOD en jeu. Vérifiez roues, articulations, portes, sièges, inscriptions, particules et caméras avec les mods prévus.

<!-- en: d807df74f15dfb9e46923de89d2d02f7156328a0db9abff9b8e3a2fe0d27028a -->
