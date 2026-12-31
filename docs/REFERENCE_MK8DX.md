# Référence et provenance des valeurs

**Aucune valeur de ce projet n'est une valeur officielle publiée par Nintendo**, sauf les trois durées indiquées plus bas.

- **Mesurée [M]** : relevée image par image sur des vidéos de jeu publiques, à 60 images/s. Précision : 1 à 3 images, souvent sur un seul exemple.
- **Documentée [D]** : tables internes publiées par la communauté sur le Super Mario Wiki, puis converties.
- **Estimée [E]** : choisie pour ce projet, à calibrer.

Sources, consultées le 2026-12-28 :
[In-game statistics](https://www.mariowiki.com/Mario_Kart_8_Deluxe_in-game_statistics),
[Mini-Turbo](https://www.mariowiki.com/Mini-Turbo).

## Valeurs mesurées sur vidéo

Relevées le 2026-12-28 sur des extraits YouTube en 720p, 60 images/s. Seuls des durées et des cadrages en sont tirés, aucun asset.
Kart et statistiques n'étaient pas toujours identifiables, d'où des valeurs à prendre à quelques images près.

| Grandeur | Relevé | Dans le projet |
|---|---|---|
| Touché par une carapace | arrêt net, environ 90 images immobile | 1,5 s, vitesse 0 |
| Culbute | environ 32 images | 0,55 s |
| Carapace bleue | environ 117 images immobile | non repris : tous les chocs durent 1,5 s |
| Contact entre karts | écart de plus d'un kart en 10 images, sans perte de vitesse ni de dérapage | au moins 7 m/s, rebond 0,7 |
| Départ parfait | flammes pendant environ 107 images | 1,75 s |
| Ouverture de l'aile | 33 à 34 images après le bord de la rampe (deux circuits) | 0,55 s |
| Figure à l'envol | le boost part à l'ouverture de l'aile | identique |
| Inclinaison en vol | jusqu'à environ 80° en 0,9 s, caméra droite | 65° visés, réponse 2,5 /s |
| Horizon | à 35 % du haut de l'image | 35 % |
| Bas du kart | à 86 à 90 % du haut | relevé visuel, hauteur de caméra 2,45 m |
| Champ de vision | aucun élargissement avec la vitesse | 62° constants |
| Gros boost, mini-turbo | kart réduit de 18 % et 9 % à l'écran | 17 % pour un gros boost, moitié pour un mini-turbo |
| Repli des roues en antigravité | 16 à 20 images après le panneau | repliées à 90 % en 15 images (calcul), réglage inchangé |
| Entrée dans l'eau | ambiance changée d'un coup, sans perte de vitesse | quand la caméra passe la surface |

Vidéos : [Mario Kart Stadium](https://www.youtube.com/watch?v=XjlXjQrroxQ), [Mario Circuit](https://www.youtube.com/watch?v=p1hXr2UWpfE),
[Paris](https://www.youtube.com/watch?v=0xUn9wpPzxE), [Water Park](https://www.youtube.com/watch?v=_l2MECh5OMo),
[Dolphin Shoals](https://www.youtube.com/watch?v=6-8F5Cduoco), [Mute City](https://www.youtube.com/watch?v=oEcIgRgI8gg).

**Chocs contre les murs : non mesurés.** Aucun extrait exploitable n'a été trouvé ; ils restent estimés.

## Son et musique mesurés

Relevés le 2026-12-28 sur la bande-son de cinq vidéos de contre-la-montre (compressée par YouTube, bruitages compris). Seuls des tempos,
niveaux et répartitions de fréquences en sont tirés : aucun son, aucune mélodie. Le tempo du dernier tour est net sur quatre circuits ;
sur Mute City, il n'a pas pu être lu sûrement.

| Grandeur | Relevé | Dans le projet |
|---|---|---|
| Tempo du dernier tour | 148 → 176, 138 → 166, 136 → 164, 124 → 148 : × 1,19 à 1,21 | × 1,20 |
| Tonalité du dernier tour | un demi-ton plus haut (net à Mario Kart Stadium et Cheep Cheep Beach) | un demi-ton |
| Entrée de la musique de course | au signal de départ ; moteurs et bips seuls avant | identique |
| Énergie 20-60, 60-150, 150-400, 400-1000 Hz | -14, -7, -6, -7 dB | musique : égalisée vers ces valeurs |
| Énergie 1-2,5, 2,5-6, 6-14 kHz | -7, -11, -19 dB | -7, -11, -18 dB |
| Largeur stéréo (côtés / centre) | -11 à -15 dB | -14 dB en course (-20 sans musique) |
| Boosts | arcs sifflants entre 1 et 3 kHz, au-dessus de la musique | sifflement 0,9 à 1,5 kHz et deux harmoniques |

Moteur et dérapages, relevés sur [deux minutes de course sans musique](https://www.youtube.com/watch?v=oS96_AzXA54) (Mute City, un seul kart, autres
karts et objets compris). Platitude spectrale : 0 pour une note pure, 1 pour un souffle.

| Grandeur | Relevé | Avant | Dans le projet |
|---|---|---|---|
| Platitude du moteur, 60-400 Hz | 0,45 à 0,93 | 0,01 à 0,05 | 0,55 à 0,7 |
| Énergie du moteur, 1-6 kHz | -5 à -10 dB par bande | -11 à -23 dB | -5 à -8 dB |
| Étincelles du mini-turbo | crépitement de 7 à 13 coups par seconde | absent | 11 par seconde, plus vite et plus fort à chaque palier |

Le circuit de cet extrait est presque tout en antigravité : le crissement sur bitume n'y est pas mesurable, le nôtre est estimé.

Documenté par [Splice](https://splice.com/blog/mario-kart-8-game-audio-fantastic/) et par l'équipe du son dans
[Kotaku](https://kotaku.com/the-music-of-mario-kart-8-1592469987) : tirage d'objet accordé à la musique, percussions ajoutées en tête de course,
carapace rouge annoncée par des bips, musique étouffée sous l'eau. Tous sont repris avec des sons originaux. Non repris : réverbération des
tunnels, moteur du joueur baissé dans le peloton, instruments enregistrés.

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
| Inertie sous l'eau | non mesurée | choix du projet : rotation prise et perdue en 1/6 s, adhérence × 0,36 (× 0,78 en dérapage), gravité × 0,4 |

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

La répartition des niveaux entre les treize karts est propre au projet.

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
- **Départ accéléré** : bornes d'appui (1,55 à 2,0 s) et force. Seul le repère « quand le 2 s'affiche » est documenté.
- **Aspiration** : distance, durée de charge (0,9 s) et boost (1,0 s, × 1,12). Les guides décrivent « quelques secondes » derrière un kart et un
  boost léger, sans chiffres.
- **Animations du pilote** : gestes et amplitudes, imaginés pour ce projet.
- **Boost de collision antigravité** ; part de la masse dans les chocs entre karts.
- **Objets** : tirages, vitesses, durées, rayons et répit après un choc. Ce sont des créations originales, sans valeur de référence.
- **Raccourcis** : tracés et freinage de la terre, réglés par mesure dans le projet.
- **Caméra** : amortissements, anticipation et inclinaison. Seul le cadrage est mesuré.
- **Aspect** : couleurs, matières et panneaux lumineux, dessinés pour ce projet et comparés à l'œil avec les vidéos.
