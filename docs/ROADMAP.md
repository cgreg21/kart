# Roadmap

| Phase | Contenu | État |
|---|---|---|
| 1 | Projet et Physics Lab | Fait |
| 2 | Conduite normale | Première version, à calibrer |
| 3 | Dérapages et mini-turbos | Première version, à calibrer |
| 4 | Caméra dynamique | Première version, à calibrer |
| 5 | Calibration | Réglée au ressenti ; comparaison vidéo à faire. Vitesse et boosts gardés par défaut, sans choix explicite |
| 6 | Antigravité | Mur, plafond, boucle et torsions roulables ; boost de collision entre karts |
| 7 | Vol et conduite aquatique | Première version, à calibrer |
| 8 | Système de course et IA | Première version : départ, 3 tours, classement, 12 karts, contacts, aspiration |
| 9 | Objets et gameplay avancé | Première version : six objets, contre-la-montre avec fantôme, deux circuits décorés avec raccourcis, plongées, ponts et tunnels, Grand Prix, six karts. Karts aux carrosseries galbées, décors détaillés et animés, matières et lumière retravaillées, traces de pneus, fumée, flammes et explosions, sons synthétisés. Reste : personnalisation par pièces |
| 10 | Assets définitifs | À faire |
| 11 | Menus et interface | HUD de course, menu principal, choix du kart, de la difficulté et du circuit, options, graphismes avancés, pause. Reste : touches configurables |
| 12 | Multijoueur et optimisation | À faire |


## Phase 5 : à mesurer sur vidéo

Séquences à 60 images/s, kart et statistiques connus :

1. Temps de 0 à la vitesse maximale, et de la vitesse maximale à l'arrêt (freiné, puis en roue libre).
2. Durée et hauteur du saut d'initiation, en images et en longueurs de kart.
3. Demi-tour en dérapage serré, neutre et large : durée et rayon en longueurs de kart.
4. Angle entre le nez et la trajectoire dans ces trois cas.
5. Retour à la vitesse normale après un boost.
6. Cadrage : hauteur du kart à l'écran, position de l'horizon, élargissement pendant un boost.

## Journal de calibration

| Date | Retour de jeu | Réglage |
|---|---|---|
| 2026-12-28 | Coincé nez au mur | `wall_escape_speed` ajouté (5 m/s) |
| 2026-12-28 | « Dérape trop » | Glisse en virage serré 46° → 33°, lacet neutre 48 → 40 °/s, adhérence en dérapage 5,5 → 8 /s |
| 2026-12-28 | Dérapage validé (« ok ») | Inchangé |
| 2026-12-28 | Essai des variantes : caméra « réactive », saut et freinage actuels | Cap 7,5 → 12 /s, verticale 7 → 10 /s, anticipation 4 → 7 /s |
| 2026-12-28 | Défaut trouvé en course : après un boost, relâcher les gaz ne ralentissait pas le kart | `next_speed` vise la vitesse demandée |

Saut, freinage et caméra : aucune mesure publiée n'a été trouvée ; on compare donc des variantes en roulant
(`tools/calibration_panel.gd`). Réglages actuels relevés par `tests/test_calibration.gd` :
saut de 14 images à 60 Hz et 0,27 m, arrêt freiné en 0,89 s et 13 m, roue libre 3,5 s,
kart sur 22 % de la hauteur d'écran, horizon à 61 %, FOV de 67° (79° en boost).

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

Quatre courses simulées de 3 tours (graines 1 à 4), joueur remplacé par l'IA et sans départ accéléré :

| Mesure | Résultat |
|---|---|
| Objets utilisés par course | 59 à 71 |
| Chocs reçus par kart et par course | 1,8 à 3,4 en moyenne, 7 au plus |
| Écart entre le premier et le dernier | 4 à 7 s |
| Place du joueur simulé | 10e, 10e, 2e, 8e, à 0,4 à 5,6 s du premier |
| Réapparitions | 0 |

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

## Équilibre des karts

- Seul en piste, sans objet (`tests/test_karts.gd`) : 3,5 % au plus entre le plus rapide (Flèche) et le plus lent (Puce).
- En course avec objets, quatre courses simulées de 2 tours, deux karts de chaque : rang moyen de 4,8 (Flèche) à 8,3 (Mastoc)
  sur 12. L'échantillon est petit : l'incertitude est d'environ ± 1,2 place.

## Raccourcis

Mesures de `tests/test_shortcuts.gd`, pilotage automatique, même tronçon par la route et par le chemin :

| Raccourci | Route | Chemin | Route + Turbine | Chemin + Turbine |
|---|---|---|---|---|
| Circuit 1, premier virage | 10,50 s | 10,62 s | 9,92 s | 9,63 s |
| Circuit 1, dernier virage | 10,75 s | 10,81 s | 10,18 s | 9,86 s |
| Lagune, grande courbe | 10,18 s | 10,33 s | 9,59 s | 8,84 s |
| Lagune, dernier virage | 9,18 s | 9,25 s | 8,61 s | 8,38 s |

## Limites connues

- Pas de demi-tour sur place ni d'assistance à la direction.
- Pas d'interface pour reconfigurer les touches : passer par l'InputMap de l'éditeur.
- L'IA n'esquive pas les autres karts.
- Un record de contre-la-montre reste valable après un changement de réglages, même si la conduite est devenue plus rapide.
- Le fantôme ne montre ni étincelles, ni flammes, ni fumée, ni traces.
- Le Grand Prix n'a que deux manches et n'est pas sauvegardé.
- Défaut de Godot 4.8 : à des milliers d'images/s, changer le volume d'un son 3D peut faire planter le fil audio. Vu une fois dans les tests
  accélérés, reproduit hors du jeu. Les tests ne gardent donc le son que dans `test_audio`. Jamais vu à cadence normale, mais pas exclu.
- Le préréglage Ultra tombe à 26 images/s sur le GPU intégré de développement.
- Pas de musique ; niveaux sonores vérifiés par la mesure, pas encore à l'oreille.
