# Référence et provenance des valeurs

**Aucune valeur de ce projet n'est une valeur officielle publiée par Nintendo**, sauf les trois durées indiquées plus bas.

- **Mesurée** : relevée image par image sur une vidéo. *Aucune à ce jour* : ce travail est l'objet de la phase 5.
- **Documentée [D]** : tables internes publiées par la communauté sur le Super Mario Wiki, puis converties.
- **Estimée [E]** : choisie pour ce projet, à calibrer.

Sources, consultées le 2026-12-28 :
[In-game statistics](https://www.mariowiki.com/Mario_Kart_8_Deluxe_in-game_statistics),
[Mini-Turbo](https://www.mariowiki.com/Mini-Turbo).

## Valeurs documentées et conversion

Le niveau 10 des tables sert de base, sauf mention contraire. Un taux `k` par image à 60 Hz devient `-ln(1 - k) × 60` par seconde.

| Grandeur | Table | Dans le projet |
|---|---|---|
| Accélération relative | 0,0125 par image (niveau 15) | 0,75 /s |
| Plafond d'accélération | 0,08 à 0,105 unité par image², pour 7,75 de vitesse | 21 m/s² (≈ 0,094) |
| Seuils bleu, orange, violet | 256, 542, 828 | identiques |
| Charge | 2 ou 5 unités par image | 120 ou 300 par seconde |
| Durées des mini-turbos | 30, 90, 150 images | 0,5, 1,5, 2,5 s |
| Vitesse des mini-turbos | × 1,10 | × 1,10 |
| Montée des mini-turbos | 0,135 puis 0,125 | 8,7 puis 8,0 /s |
| Figure aérienne | 25 images, × 1,35, 0,21 | 0,42 s, × 1,35, 14,1 /s |
| Vitesse d'amorce et de maintien du dérapage | 55 % et 50 % | identiques |
| Hors-piste (léger, moyen, lourd) | 0,7, 0,5, 0,3 | 0,5 |
| Glisse sur bitume | 0,75 | 17 /s |
| Glisse sur glace | 0,906 à 0,926 | adhérence × 0,3 (5,1 /s) |
| Vitesse en vol | 8,05 contre 7,75 au sol | × 1,04 |
| Vitesse sous l'eau | identique au sol | × 1,0 |
| Direction sous l'eau | 0,013 contre 0,011 | × 1,18 |
| Dérapage sous l'eau | 0,017 contre 0,019 | × 0,89 |

Durées données par un tutoriel de Nintendo, selon le wiki : 0,621, 1,674 et 2,633 s. Elles varient avec les statistiques du kart.

Écarts entre karts, niveaux 1, 10 et 20 de la même page. Le projet n'en reprend que les rapports au niveau 10, interpolés
entre ces trois points et appliqués à ses propres réglages :

| Statistique | Niveau 1 | Niveau 10 | Niveau 20 |
|---|---|---|---|
| Vitesse au sol (150cc, sans pièce) | 7,525 | 7,75 | 8,00 |
| Accélération relative | 0,0055 | 0,01 | 0,016 |
| Plafond d'accélération | 0,035 | 0,08 | 0,13 |
| Masse à pleine vitesse | 10 | 29 | 80 |
| Braquage | 0,0065 | 0,011 | 0,014 |
| Braquage en dérapage | 0,0145 | 0,019 | 0,022 |
| Durée des mini-turbos (images) | 21, 72, 123 | 30, 90, 150 | 40, 110, 180 |
| Vitesse des mini-turbos | × 1,055 | × 1,10 | × 1,15 |
| Seuils de charge | 280, 590, 900 | 256, 542, 828 | 200, 430, 660 |

La répartition des niveaux entre les six karts est propre au projet.

Grand Prix (douze participants) :

- barème 15, 12, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, selon le [Mario Kart Racing Wiki](https://mariokart.fandom.com/wiki/Mario_Kart_8_Deluxe) ;
- départ dernier à la première course, puis à la place de l'arrivée précédente, selon le [guide Prima Games](https://primagames.com/eguides/mario-kart-8-deluxe-eguide/the-drivethrough/grand-prix-and-time-trials).

La référence enchaîne quatre courses ; le projet n'a encore que deux circuits.

Deux interprétations sont des hypothèses :

- la « glisse » est lue comme la part de vitesse latérale conservée à chaque image ;
- la limite de charge rapide du stick est dite « légèrement supérieure » à 0,5 ; 0,55 est un choix.

## Valeurs estimées

- **Échelle** : 29 m/s pour un kart de 2 m. Aucune source ne relie les unités internes aux mètres.
- **Virages** : rayons, vitesses de lacet et angles de glisse. Les tables donnent des intensités sans unité exploitable.
- **Saut** : impulsion et gravité (environ 0,26 s en l'air).
- **Freinage, marche arrière, retour après boost, chocs contre les murs.**
- **Plaque accélératrice** : 0,9 s, × 1,35.
- **Vol plané** : vitesses de descente, effet de l'assiette et virage.
- **Sous l'eau** : inertie, adhérence et gravité.
- **Départ accéléré** : bornes d'appui (1,55 à 2,0 s), force et durée. Seul le repère « quand le 2 s'affiche » est documenté.
- **Chocs entre karts, boost de collision antigravité et aspiration.**
- **Objets** : tirages, vitesses, durées, rayons et effet des chocs. Ce sont des créations originales, sans valeur de référence.
- **Raccourcis** : tracés et freinage de la terre, réglés par mesure dans le projet.
- **Toute la caméra.**
