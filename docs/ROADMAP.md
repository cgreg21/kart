# Roadmap

| Phase | Contenu | État |
|---|---|---|
| 1 | Projet et Physics Lab | Fait |
| 2 | Conduite normale | Première version, à calibrer |
| 3 | Dérapages et mini-turbos | Première version, à calibrer |
| 4 | Caméra dynamique | Première version, à calibrer |
| 5 | Calibration | Chocs, vol, départ et cadrage calés sur vidéo ; le reste réglé au ressenti. Murs et virages à mesurer |
| 6 | Antigravité | Mur, plafond, boucle et torsions roulables ; boost de collision entre karts |
| 7 | Vol et conduite aquatique | Première version, à calibrer |
| 8 | Système de course et IA | Première version : départ, 3 tours, classement, 12 karts, contacts, aspiration |
| 9 | Objets et gameplay avancé | Première version : vingt-six objets, doubles caisses, contre-la-montre avec fantôme, quatorze circuits décorés aux ambiances distinctes, plongées, ponts, tunnels, sauts, boucles et vrilles, Grand Prix en quatre coupes, treize karts et pilotes animés, premier circuit refait (côte méditerranéenne), Oasis refaite d'après sa fiche (AG02), herbe en relief, décors détaillés et animés, matières et lumière retravaillées, traces de pneus, fumée, flammes et explosions, sons synthétisés. Reste : personnalisation par pièces |
| 10 | Assets définitifs | Commencé : les treize karts et leurs pilotes, Pico le secouriste et son treuil, la caisse, le Frelon et la Turbine (modèles déposés, retopologisés). Reste : Palet et Gelée, visages animés des nouveaux pilotes |
| 11 | Menus et interface | HUD de course, menus en tuiles illustrées, choix de l'épreuve, de la cylindrée (50 à 200cc), du pilote, du circuit et de la coupe, options, graphismes avancés, pause. Reste : touches configurables |
| 12 | Multijoueur et optimisation | Multijoueur local de 2 à 4 joueurs et première passe d'optimisation faits. Reste : essai avec plusieurs vraies manettes ; pas de jeu en ligne |


## Phase 5 : reste à mesurer sur vidéo

Déjà relevé : [REFERENCE_MK8DX.md](REFERENCE_MK8DX.md), « Valeurs mesurées ».

Séquences à 60 images/s, kart et statistiques connus :

1. Temps de 0 à la vitesse maximale, et de la vitesse maximale à l'arrêt (freiné, puis en roue libre).
2. Durée et hauteur du saut d'initiation, en images et en longueurs de kart.
3. Demi-tour en dérapage serré, neutre et large : durée et rayon en longueurs de kart.
4. Angle entre le nez et la trajectoire dans ces trois cas.
5. Retour à la vitesse normale après un boost.
6. Choc de face et en biais contre un mur : vitesse gardée, angle de sortie, durée. Aucun extrait public trouvé ;
   de courts enregistrements faits sur console conviendraient.

## Journal de calibration

| Date | Retour de jeu | Réglage |
|---|---|---|
| 2026-12-28 | Coincé nez au mur | `wall_escape_speed` ajouté (5 m/s) |
| 2026-12-28 | « Dérape trop » | Glisse en virage serré 46° → 33°, lacet neutre 48 → 40 °/s, adhérence en dérapage 5,5 → 8 /s |
| 2026-12-28 | Dérapage validé (« ok ») | Inchangé |
| 2026-12-28 | Essai des variantes : caméra « réactive », saut et freinage actuels | Cap 7,5 → 12 /s, verticale 7 → 10 /s, anticipation 4 → 7 /s |
| 2026-12-28 | Défaut trouvé en course : après un boost, relâcher les gaz ne ralentissait pas le kart | `next_speed` vise la vitesse demandée |
| 2026-12-28 | Comparaison avec des vidéos | Choc : arrêt net de 1,5 s (1,0 s et 35 % de vitesse avant) ; aile ouverte après 0,55 s ; départ parfait 1,2 → 1,75 s ; contacts plus vifs ; caméra plus haute, sans zoom de vitesse |
| 2026-12-28 | « Petit boost d'aspiration » | Portée 3-13 → 2-14 m, charge 1,4 → 0,9 s, qui se vide en 0,6 s ; boost de 1,0 s à × 1,12. Valeurs estimées |

Saut et freinage : aucune mesure publiée n'a été trouvée ; on compare donc des variantes en roulant
(`tools/calibration_panel.gd`). Réglages actuels relevés par `tests/test_calibration.gd` :
saut de 14 images à 60 Hz et 0,27 m, arrêt freiné en 0,89 s et 13 m, roue libre 3,5 s,
kart sur 22 % de la hauteur d'écran, horizon à 65 % du bas, FOV de 62° (69° en gros boost).

Variantes disponibles : vitesse (F2), boosts (F3) et accélération (F7). Repères documentés pour les mini-turbos : × 1,08 à × 1,15.

| Réglage actuel | Vitesse de pointe | Distance gagnée |
|---|---|---|
| Bleu | 31,9 m/s | 3,1 m |
| Orange | 31,9 m/s | 6,0 m |
| Violet | 31,9 m/s | 8,8 m |
| Figure aérienne | 39,2 m/s | 10,1 m |
| Plaque | 39,2 m/s | 14,9 m |

Limite à respecter : avec un mini-turbo bleu à × 1,22, enchaîner les zigzags atteint 0,99 fois la ligne droite.
Au-delà, l'exploit réapparaît.

## Équilibre des objets

Mesures prises quand un choc durait 1,0 s et gardait 35 % de la vitesse ; il coûte maintenant plus de temps.

Quatre courses simulées de 3 tours (graines 1 à 4), joueur remplacé par l'IA et sans départ accéléré :

| Mesure | Résultat |
|---|---|
| Objets utilisés par course | 59 à 71 |
| Chocs reçus par kart et par course | 1,8 à 3,4 en moyenne, 7 au plus |
| Écart entre le premier et le dernier | 4 à 7 s |
| Place du joueur simulé | 10e, 10e, 2e, 8e, à 0,4 à 5,6 s du premier |
| Réapparitions | 0 |

Avec douze objets et une double caisse par rangée (2026-12-30, Riviera, 2 tours entre IA, graines 1 et 2) : 84 et 104 objets utilisés, 3,5 et 2,5 chocs par kart
(8 et 6 au plus), 11 et 18 s entre le premier et le dernier, 0 et 1 réapparition. Avec seize objets : 90 et 90 objets, 2,8 et 3,4 chocs par kart
(7 et 8 au plus), 15 et 18 s d'écart, 0 et 1 réapparition. Avec vingt objets, graines 2 et 3 : 89 et 81 objets, 3,5 et 2,2 chocs par kart (5 au plus), 10 et 11 s d'écart, aucune réapparition.
Avec vingt-trois objets, graines 2 et 3 : 76 et 98 objets, 3,4 et 3,7 chocs par kart (7 et 6 au plus), 10 et 15 s d'écart, 0 et 1 réapparition.
Avec vingt-six objets, graines 2 et 3 : 65 et 98 objets, 4,0 et 3,1 chocs par kart (7 au plus), 11 et 21 s d'écart, aucune réapparition.

Les boîtes reviennent en 1,5 s : à 4 s, le peloton les vidait avant le passage du dernier.

## Niveaux de difficulté

24 courses simulées de 2 tours (deux circuits, deux graines). Le « pilote » remplace le joueur : parti dernier, sans départ
accéléré, il roule à 100 % ou 93 % de la vitesse possible. Valeurs estimées, faute de courses humaines en nombre suffisant.

| Niveau | Places à 100 % | Places à 93 % | Meilleur adversaire |
|---|---|---|---|
| Facile | 1, 1, 1, 7 | 6, 9, 9, 10 | 111 à 114 s |
| Normal | 1, 3, 3, 7 | 9, 11, 11, 12 | 107 à 109 s |
| Difficile | 8, 11, 11, 12 | 12, 12, 12, 12 | 104 s |

Aucune réapparition. Avant l'ajout des niveaux, les adversaires roulaient à 100 %, comme en Difficile.

Mesures prises avant l'allongement des circuits (sauts, boucles, vrilles). Contrôle sur les nouveaux tracés, une course par circuit et par niveau,
pilote à 100 % : 4e et 1er en Normal, 8e et 10e en Difficile, aucune réapparition. L'ordre de grandeur tient ; un tour dure 72 à 75 s.
Nouveau contrôle après l'allongement des chocs à 1,5 s, mêmes quatre courses : 9e et 1er en Normal, 8e et 10e en Difficile, 17 à 25 chocs par course
pour 12 karts, aucune réapparition. Quatre courses ne suffisent pas à mesurer l'effet exact sur la difficulté.

## Équilibre des karts

- Seul en piste, sans objet (`tests/test_circuits.gd`) : 3,5 % au plus entre le plus rapide (Flèche) et le plus lent (K-03 Volt, ex-Puce, mêmes réglages).
- En course avec objets, quatre courses simulées de 2 tours, deux karts de chaque : rang moyen de 4,8 (Flèche) à 8,3 (Mastoc)
  sur 12. L'échantillon est petit : l'incertitude est d'environ ± 1,2 place.

## Raccourcis

Mesures de `tests/test_shortcuts.gd`, pilotage automatique, même tronçon par la route et par le chemin :

| Raccourci | Route | Chemin | Route + Turbine | Chemin + Turbine |
|---|---|---|---|---|
| Riviera, Sainte-Fleur | 10,07 s | 10,18 s | 9,49 s | 8,95 s |
| Riviera, virage de la Rascasse | 10,29 s | 10,36 s | 9,69 s | 9,40 s |
| Lagune, grande courbe | 10,10 s | 10,19 s | 9,52 s | 8,74 s |
| Lagune, dernier virage | 9,43 s | 9,45 s | 8,85 s | 8,57 s |

Autre route de l'Oasis du soleil, « Mirage des palmes » (`tests/test_forks.gd`) : 8,52 s par la paroi contre 8,81 s par la route.

## Équilibre des karts

Mesuré le 2026-12-30 sur Riviera, un tour, pilotage automatique, moyenne de quatre voies, seul en piste :

- écart entre le plus lent et le plus rapide des treize karts : 1,8 s avant révision des niveaux, 0,8 s après (tour de 91 s) ;
- un niveau de vitesse vaut environ 0,3 s, un d'accélération 0,13 s, un de maniabilité ou de mini-turbo 0,08 s ;
- huit courses à treize avec chocs et objets, avant une dernière retouche de Mastoc et Blizzard (+1 en accélération) : places moyennes de 4,9 à 8,9,
  ce que le hasard suffit à expliquer sur si peu de courses.

L'IA dérape moins bien qu'un joueur : maniabilité et mini-turbo valent sans doute plus entre ses mains. Autres circuits non mesurés.

## Limites connues

- Écran partagé : à trois ou quatre, pas de flou de mouvement et FXAA au lieu du MSAA. Essayé avec des manettes simulées seulement ; mélange sonore jamais écouté.
- Pas de demi-tour sur place ni d'assistance à la direction.
- Pas d'interface pour reconfigurer les touches : passer par l'InputMap de l'éditeur.
- L'IA n'esquive pas les autres karts.
- Un record de contre-la-montre reste valable après un changement de réglages, même si la conduite est devenue plus rapide.
- Le fantôme ne montre ni étincelles, ni flammes, ni fumée, ni traces.
- Le Grand Prix n'est pas sauvegardé.
- Les douze circuits à thème n'ont été parcourus que par l'IA ; un seul a un raccourci. Difficulté et équilibre n'y sont pas mesurés.
- Défaut de Godot 4.8 : à des milliers d'images/s, changer le volume d'un son 3D peut faire planter le fil audio. Vu une fois dans les tests
  accélérés, reproduit hors du jeu. Les tests ne gardent donc le son que dans `test_audio`. Jamais vu à cadence normale, mais pas exclu.
- Le préréglage Ultra tombe à 26 images/s sur le GPU intégré de développement.
- Musique et niveaux sonores vérifiés par la mesure, pas encore à l'oreille. Instruments synthétisés, pas de réverbération dans les tunnels.
