# Roadmap

| Phase | Contenu | État |
|---|---|---|
| 1 | Projet et Physics Lab | Fait, sauf la zone de vol plané (simple grand saut) |
| 2 | Conduite normale | Première version, à calibrer |
| 3 | Dérapages et mini-turbos | Première version, à calibrer |
| 4 | Caméra dynamique | Première version, à calibrer |
| 5 | Calibration comparative | **Prochaine étape** |
| 6 | Antigravité | Mur, plafond, boucle et torsions roulables ; boost de collision à faire |
| 7 | Vol et conduite aquatique | À faire |
| 8 | Système de course et IA | À faire |
| 9 | Objets et gameplay avancé | À faire |
| 10 | Assets définitifs | À faire |
| 11 | Menus et interface | À faire |
| 12 | Multijoueur et optimisation | À faire |

Les phases 8 et suivantes attendent la validation des sensations de conduite.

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

Saut, freinage et caméra : aucune mesure publiée n'a été trouvée ; on compare donc des variantes en roulant
(`tools/calibration_panel.gd`). Réglages actuels relevés par `tests/test_calibration.gd` :
saut de 14 images à 60 Hz et 0,27 m, arrêt freiné en 0,89 s et 13 m, roue libre 3,5 s,
kart sur 22 % de la hauteur d'écran, horizon à 61 %, FOV de 67° (79° en boost).

En cours : vitesse (F2), boosts (F3) et accélération (F7). Repères documentés pour les mini-turbos : × 1,08 à × 1,15.

| Réglage actuel | Vitesse de pointe | Distance gagnée |
|---|---|---|
| Bleu | 31,9 m/s | 3,1 m |
| Orange | 31,9 m/s | 6,0 m |
| Violet | 31,9 m/s | 8,8 m |
| Figure aérienne | 39,2 m/s | 10,1 m |
| Plaque | 39,2 m/s | 14,9 m |

Limite à respecter : avec un mini-turbo bleu à × 1,22, enchaîner les zigzags atteint 0,99 fois la ligne droite.
Au-delà, l'exploit réapparaît.

## Limites connues

- Pas de demi-tour sur place, de départ accéléré, d'aspiration ni d'assistance à la direction.
- Pas d'interface pour reconfigurer les touches : passer par l'InputMap de l'éditeur.
- Le pilote automatique valide la piste ; ce n'est pas une IA de course.
- Pas de son.
