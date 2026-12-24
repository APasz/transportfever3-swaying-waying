# Swaying Waying — Guide du joueur

[🌐 Langues](../../readme.md) · [Création de véhicules](vehicles.md) · [Création de voies](tracks.md)

Le mod ajoute un balancement visuel, une inclinaison vers l’extérieur des courbes et des caméras facultatives aux trains, voitures, wagons et tramways. Les performances des véhicules restent identiques. Activez le mod au début d’une partie ou au chargement. **Rechargez la sauvegarde après chaque modification des réglages.**

## Réglages

| Réglage | Valeur par défaut | Effet |
| --- | --- | --- |
| Mode de balancement | Activé | **Désactivé** supprime le balancement et l’inclinaison en courbe. |
| Caméras embarquées | Désactivées | Choix de la vue pour chaque véhicule compatible. |
| Intensité du balancement | 1× | Intensité des trois axes (0,25× à 2×). |
| Amplitude du roulis | 1× | Oscillation latérale (zéro à 2×). |
| Amplitude du tangage | 1× | Les extrémités montent et descendent en sens inverse (zéro à 2×). |
| Amplitude verticale | 1× | Déplacement vertical de toute la caisse (zéro à 2×). |
| Intensité de l’inclinaison en courbe | 1× | Inclinaison vers l’extérieur indépendante du balancement (zéro à 2×). |
| Oscillation en ligne droite / courbe | 100 / 100 | Pourcentage de balancement en ligne droite et en courbe. |
| Intervalle d’échantillonnage des courbes | 1 m | Distance entre les mesures de courbure. |
| Influence de la voie | 100 % | Effet de la qualité de la voie sur l’intensité et le rythme (zéro à 150 %). |
| Intervalle d’échantillonnage de voie | 5 m | Distance entre les contrôles de la voie. |
| Variation des véhicules | Normale | Effet du confort et de l’entretien. |
| Journalisation détaillée des modèles | Désactivé | Inscrit les éléments mobiles de chaque niveau de détail (LOD) dans le journal. |
| Utilisation de la mémoire | Standard | Nombre de véhicules dont le mod conserve l’historique. |

Sous 5 km/h, les deux effets s’atténuent dans les deux sens de marche. **Activé** commence à 5 % dès 5 km/h. Le profil par défaut atteint son maximum à 120 km/h. **Oscillation indépendante de la vitesse** vise le maximum dès 5 km/h. Le rythme dépend toujours de la distance et l’inclinaison de la vitesse.

Chaque coefficient d’axe multiplie le réglage **Intensité du balancement**. Pour conserver seulement l’inclinaison, laissez le **Mode de balancement** actif. Désactivez les trois axes.

**100 / 0** conserve le balancement en ligne droite et le supprime dans les courbes de rayon inférieur ou égal à 1 000 m. **0 / 100** inverse cet effet. Les courbes douces utilisent des valeurs intermédiaires. La moyenne couvre 40 m de chaque côté. Les courbes opposées peuvent se compenser. Sans données de courbure, le balancement reste normal, sans inclinaison.

Les intervalles courts suivent mieux les changements. Les longs réduisent la charge du processeur mais peuvent produire des à-coups. Les deux réglages proposent À chaque image / 1 m / 3 m / 5 m / 10 m / 15 m.

Par défaut, une voie à 160 km/h donne un balancement normal. À 100 km/h, il augmente de 25 %. À 350 km/h, il diminue de 30 %. Désactiver **Variation des véhicules** annule les effets du confort des passagers et de l’entretien. Les balises du véhicule restent actives.

## Caméras embarquées

| Mode | Vues disponibles |
| --- | --- |
| Désactivées | Caméras existantes uniquement. |
| Stable | Suit le véhicule sans balancement ajouté. Les pentes et l’inclinaison d’origine peuvent affecter la vue. |
| Oscillation | Suit la caisse en mouvement. Nécessite le balancement. |
| Les deux | Comparez les deux vues depuis la même position au repos. Sans balancement, seule la vue stable reste disponible. |

Le mod conserve les caméras existantes et réutilise les vues équivalentes. Il choisit un poste d’équipage ou, à défaut, une caméra existante.

Les modes comme **Les deux + Supplément** essaient successivement un poste d’équipage, un siège passager, une caméra existante et une vue extérieure. Cette dernière regarde vers l’avant depuis l’arrière, 0,5 m au-dessus du véhicule et de sa charge. Le mod ignore les vues sans ancrage fiable.

## Compatibilité

- **Cayde's Track Cant** est incompatible. Désactivez l’un des deux mods.
- Dans **James' Reusable US Assets**, désactivez **Enable Railcar Swaying** pour éviter un double mouvement.
- Real Track Cant, Realistic Environment Pro et Auto Passenger Cameras sont facultatifs. Les deux ordres de chargement fonctionnent. D’autres mods peuvent remplacer la liste des caméras.

## Dépannage

- Le balancement peut cesser dans les LOD distants. Les réglages graphiques déterminent la distance de transition. Les auteurs peuvent désactiver le mouvement ou les caméras.
- Pour les wagons sans cabine, essayez **Les deux + Supplément**.
- Si le journal signale une limite d’historiques, augmentez si possible **Utilisation de la mémoire**.

Activez **Journalisation détaillée des modèles**. Rechargez la sauvegarde. Cherchez dans `stdout.txt` le chemin du fichier `.mdl`. Avant de redémarrer, copiez le journal depuis `crash_dump` dans les données utilisateur. Après un plantage, utilisez la copie horodatée. Joignez le journal, le véhicule, les réglages et les étapes au signalement.

<!-- en: 53f9a3327f4f27d9f0ef6c25cab1f748eeb7c712b222b92a7ed69305053756ec -->
