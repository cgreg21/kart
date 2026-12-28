# Architecture

## Un pas physique (120 Hz)

`KartController._physics_process` enchaîne :

1. **Commandes** : une `CommandSource` (joueur, relecture, pilote auto) remplit un `KartCommand`.
2. **Sol** : `KartGroundProbe` lance cinq rayons et donne hauteur, normale moyenne et surface.
3. **Gravité** : `GravityController` fait tourner progressivement la verticale locale.
4. **Dérapage** : `DriftController` avance sa machine à états.
5. **Orientation**, puis **vitesse**, puis **déplacement** et réponse aux murs.

## Choix structurants

- **Trajectoire et châssis séparés.** Le corps physique est orienté selon la trajectoire voulue. Le nez du kart s'en
  écarte de `drift.slip_angle`, appliqué par `KartVisuals`. La vitesse réelle rejoint la trajectoire selon l'adhérence :
  c'est ce retard qui fait glisser vers l'extérieur.
- **La sphère de collision ne touche jamais la piste.** Elle flotte à 25 cm : les rayons gèrent le sol, la sphère les murs.
  Les jonctions de triangles ne peuvent donc pas accrocher le kart.
- **L'antigravité est une propriété de `TrackSurface`**, pas une zone `Area3D`. Sur un ruban torsadé, un volume serait
  difficile à ajuster. En l'air, la dernière verticale est conservée.
- **Vol plané et eau** : `GlidePad` arme le planeur, `GlideController` calcule la descente ; `WaterZone` compte les volumes
  d'eau autour du kart et `KartStats` fournit les facteurs. L'aile ne s'ouvre que `OPEN_DELAY` après
  l'envol : le kart plane déjà, et la figure faite au bord est payée à l'ouverture. La caméra change d'environnement quand son œil
  entre dans une `WaterZone`, pas quand le kart y entre.
- **Course** : `RaceManager` gère grille, départ, tours, classement et réapparitions ; `KartContacts` traite chocs et
  aspiration par paires, sans collision physique entre karts. `KartController.draft` (0 à 1) est la charge de l'aspiration ;
  elle se vide en 0,6 s au lieu de retomber d'un coup. `RouteTracker` donne la progression de chacun.
- **IA** : `AIController` est une `CommandSource` comme les autres ; elle conduit avec la même physique que le joueur.
  `Difficulty` ne règle que ses décisions. Dix fois par seconde, elle choisit sa voie : éviter un piège, sinon viser une boîte.
- **Objets** : `ItemCatalog` décrit les tirages, `ItemController` porte et utilise les objets d'un kart. Tout choc passe par
  `KartController.take_hit(by)`, qui tient compte de la bulle et du répit et prévient le lanceur (`item_hit`). L'IA les utilise par `KartCommand`, comme le joueur.
- **Circuits et Grand Prix** : `TrackCatalog` liste les circuits ; en ajouter un suffit pour qu'il entre dans le Grand Prix.
  `GrandPrix.current` garde points et grille quand la scène de course se recharge.
- **Karts** : `KartCatalog` déduit un `KartStats` par kart à partir du réglage de base et de niveaux de 1 à 20 ; `KartBody`
  dessine carrosserie, roues, planeur et pilote. L'encombrement physique est le même pour tous.
- **Pilote animé** : `KartBody.crew` contient pilote, volant et queue dans un mesh à part ; `KartDriver`, un `Skeleton3D`, l'anime sans
  fichier d'animation. Un ressort incline le buste selon l'accélération latérale et longitudinale ; chaque bras est orienté et étiré
  de l'épaule vers la main voulue, qui suit la jante. `PartMesh.bones` donne l'os de chaque anneau, une valeur fractionnaire mélangeant
  deux os : la queue plie sans cassure. Pose figée au-delà de 70 m.
  `KartFace` anime le visage de Niko avec sept os : mâchoire, coins de la bouche, sourcils, yeux et paupières. Chaque humeur est une liste de
  cinq valeurs ; `KartDriver._mood()` choisit laquelle. Les autres pilotes portent une visière. Toutes les amplitudes sont estimées à l'œil.
- **Formes et matières** : `PartMesh` assemble primitives et surfaces lisses (`loft`, `tube`, `lathe`, `arch`) en un seul mesh. La matière
  de chaque pièce (`finish` : mat, peinture, métal, phare, feu) passe par l'UV : un kart garde un seul matériau et six appels de rendu.
- **Raccourcis** : `RibbonBuilder.add_shortcut` relie deux points du tracé et ouvre les murs. `RouteTracker` convertit la position
  sur le chemin en position sur la piste : classement, tours et réapparitions n'ont pas à les connaître.
- **Décor** : `Scenery` place les modèles de `SceneryModels` sans collision et toujours aux mêmes endroits, un `MultiMesh` par modèle et
  par carré de 130 m. `scenery.gdshader` anime tout sans script : vent, bateaux et public selon l'UV. Le test `test_scenery`
  refuse tout élément sur la route ou un raccourci. `RivieraModels` contient ceux du circuit 1 (villas, aqueducs, citronniers, falaises).
- **Fondus entre surfaces** : `turf.gdshaderinc` calcule la couleur du terrain en un point du monde et un bord irrégulier (`ragged`). Les raccourcis
  (`dirt.gdshader`, transparent sur ses bords ouverts et à ses bouts), le quai (`fringe` de `stone.gdshader`) et les rivages
  (`RibbonBuilder.blend_shore`) s'en servent : ils peignent la même herbe que ce qu'ils recouvrent, donc la limite ne se voit pas.
- **Herbe des bas-côtés** : `VergeGrass` plante les touffes par tronçons de 24 m : frange au bord du vibreur, brins au milieu, herbe haute au
  pied des barrières, fleurs. `verge_grass.gdshader` reprend la teinte de `ground.gdshader` (à garder identiques), ajoute le vent
  et rentre chaque touffe dans le sol avant 62 m. Aucune sur le sable (`RibbonBuilder.grassy`) ni en antigravité.
- **Objets de piste** : `ItemModels` partage un mesh par objet entre tous ses exemplaires ; `arrows.gdshader` anime plaques et tremplins.
  Les zones de contact n'ont pas changé.
- **Sons** : `KartAudio` (nœud `Audio` de chaque kart) traduit signaux et état en sons, sans rien modifier. Le kart suivi (`close_up`) ne
  dépend pas de la distance ; les autres se taisent au-delà de 45 m et le fantôme toujours. `RaceAudio` joue le compte à rebours, les tours
  et l'arrivée. `SoundBank` donne les fichiers et leurs niveaux. Le bus `World` porte le filtre sous-marin, `Master` un limiteur.
  Tous les niveaux sont estimés.
- **Menus** (`ui/menu`) : boutons natifs habillés par `MenuTheme`, donc clavier, manette et souris passent par le focus. `MainMenu` écrit
  `Race.chosen_kart` et `chosen_track`, puis ouvre la scène ; `PauseMenu` sert en course et dans le Physics Lab. `GameSettings` garde les
  réglages et ramène toute valeur aberrante dans ses bornes ; les tests n'y lisent jamais ceux du joueur.
- **Graphismes** : `Graphics` contient les choix, les préréglages et leur application immédiate. `Daylight` (soleil, ciel) et
  `RacingCameraRig` s'y abonnent par un groupe, donc un réglage changé en pause se voit tout de suite. `SpeedBlur` déduit le flou du
  déplacement de la caméra, sous le HUD, en épargnant le kart suivi. Le rendu Mobile ne sait faire ni occlusion ambiante ni reflets
  à l'écran (vérifié par comparaison d'images) : ils ne sont pas proposés.
- **Style visuel** : vise l'aspect d'un kart racer Nintendo récent, comparé à l'œil avec des vidéos : aucune couleur n'est mesurée ni officielle,
  et tout est procédural. Soleil chaud contre ombres bleutées (`daylight.tscn`) ; `grain.tres`, une seule texture de relief, sert au
  bitume, à l'herbe et aux feuillages ; `road.gdshader` ajoute gomme, poussière et vibreurs bombés ; les karts ont un vernis
  (`PartMesh.VARNISH`) et une ombre de contact. Dans les reflets seulement, le ciel a un sol, sinon le dessous des karts brillerait.
- **Eau, panneaux et antigravité** : `caustics.gdshaderinc` éclaire route, sol et pierre sous `WATER_LEVEL`, qui doit rester égal à
  `Landmarks.WATER` ; la surface de l'eau change d'aspect vue d'en dessous. `TrackProps.add_panel()` et `add_antigravity_panels()` posent
  les panneaux de diodes (`panel.gdshader`), visuels seulement. Une route au bord lumineux (`glow`) reçoit dalles et balises au lieu du bitume.
- **Effets** (`gameplay/effects`) : purement visuels, ils lisent le kart sans agir sur lui. `KartEffects` gère fumée, poussière, étincelles,
  flammes et traces d'un kart ; `SkidMarks` dessine les traces de tous les karts en un appel, 3 072 tronçons recyclés, effacés en 14 s ;
  `Explosion` est lancée par les objets et se supprime seule ; `Puffs` fournit textures et matières communes. `TrackSurface.dust` décide
  entre gomme et poussière. `KartGroundProbe.wheels` donne la surface sous
  chaque roue : seules celles qui sont dans l'herbe ou le sable en projettent. `WaterTrail` est le sillage, dessiné quand le pilote est sous
  l'eau (`WaterZone.contains`). Halos des roues en antigravité, hélice et ailerons sont dans `KartVisuals`. L'écume est peinte sur les
  berges elles-mêmes, au niveau de l'eau (`foam()` dans `caustics.gdshaderinc`) : la calculer dans l'eau à partir de la profondeur coûtait 8 images/s. Fumée coupée au-delà de 80 m de la caméra. Toutes ces valeurs sont estimées à l'œil.
- **Ouvrages** : le terrain est un plan percé. Un circuit déclare `dig(section)` (tranchée) et `lakes` ; `RibbonBuilder.carve()` découpe
  collisions et prairie en rectangles autour. Une tranchée doit donc suivre un axe du monde. Des lacs qui se recouvrent n'en font qu'un. `Landmarks` ajoute eau, parois, coraux, ponts
  et tunnels, sans collision ; `TrackProps.flood()` pose la zone de conduite sous-marine. Quand une route perd ses bas-côtés,
  une barrière oblique ferme l'écart. Un pont ou une plongée est une ligne droite avec une seule bosse, positive ou négative.
- **Figures de piste** : `leap()` fait un tremplin de toute la largeur suivi d'un vide (`Style.trick` autorise la figure) ; `straight(…, roll)` fait
  parois (80°) et vrilles (360°, 110 m au moins, à une hauteur supérieure à la demi-largeur) ; `vertical_loop()` décale la sortie de `shift` mètres,
  plus que la largeur de la route. Un dévers négatif ne marche pas dans `straight` : l'angle est ramené entre 0 et 360°. Le dessous de la route
  est dessiné par `road.gdshader`. Le tour doit se refermer : toute longueur ajoutée dans un sens se compense dans l'autre.
- **Terrain et ciel** : `ground.gdshader` est calé sur le monde, donc bas-côtés, sol et horizon se raccordent. `Scenery.island()` dessine
  le rivage ; la collision du sol reste un simple pavé. Le ciel est fixe : l'animer ferait recalculer ses reflets à chaque image.
- **Contre-la-montre** : `TimeTrial` s'ajoute à `Race`. `GhostRecording` stocke des poses (20 par seconde), pas des commandes :
  un fantôme reste juste quand les réglages changent. Le fantôme est un kart sans physique ni collision.
- **HUD** : `ui/race_hud.gd` assemble des `HudWidget` (`ui/hud`), un par information. Chacun lit la course et se redessine à chaque
  image, sans jamais la modifier. Tout est vectoriel, donc net à toute définition ; la palette et la police sont dans `HudWidget`.
- **Boosts : le plus rapide gagne.** Rien ne s'additionne, ni vitesse ni durée.
- **Caméra en lecture seule.** `RacingCameraRig` lit le kart interpolé à chaque image et amortit séparément cap,
  verticale, hauteur, décalage, inclinaison et FOV. Son `step(delta, …)` est appelable depuis les tests.
- **Amortissements exponentiels partout** (`KartMath.damp`), donc indépendants du framerate.

## Régler la conduite

- `resources/kart_stats/default.tres` : physique. Chaque champ indique `[D]` documenté ou `[E]` estimé.
- `resources/boosts/*.tres` : durée, vitesse et montée de chaque boost.
- `resources/camera/default.tres` : caméra.
- Nœud `PlayerInput` : zone morte, courbe du stick, lissage du clavier, accélération automatique.

Pour comparer deux réglages : F5, rouler, F5, modifier la ressource, relancer, F6. Le même jeu de commandes est rejoué
et un second CSV (`…_replay.csv`) est écrit à côté du premier, dans `user://runs`.

## Modèles sculptés (Blender)

Le K-01, sa roue et Niko sont sculptés par des scripts Python lancés dans Blender 5.3, d'après les planches du projet :

- `tools/blender/volumes.py` décrit les formes par leur distance signée et les fond entre elles ; `studio.py` en tire un maillage allégé,
  le déplie, peint les textures (couleur, ombre/rugosité/métal, relief, lueur), pose les poids du squelette et exporte.
- `niko.py`, `k01.py` et `roue.py` contiennent les modèles. `tools/blender/build.sh niko k01 roue` les reconstruit sans fenêtre, en deux minutes
  environ par modèle ; `blender --python tools/blender/live.py` montre la construction à l'écran.
- Résultat versionné : `assets/karts/*.glb` et leurs PNG, plus un `.blend` par modèle. Le `.blend` se retouche à la main, mais le script l'écrase.
- Dans le jeu, `KartSculpt` charge un modèle et `kart_sculpt.gdshader` l'affiche. Les pièces dont la couleur de sommet a le rouge à 0 prennent la
  couleur d'équipe. La roue, de rayon 1, est mise à l'échelle de chaque essieu. Le fantôme garde son matériau uni.
- Pour sculpter un autre kart : mêmes scripts, puis `sculpted_chassis`, `sculpted_wheel` et `sculpted_driver` dans `KartBody`.
  Avant vers -Z, origine au sol, os nommés comme `KartDriver.Bone`. Le gameplay n'en dépend pas.

## Performances

Mesures du 2026-12-28 avec `tools/benchmark.sh <rendu> [actuel|details] [--fullscreen]`, GPU Intel ADL-N intégré,
sans synchro verticale. Le plein écran fait 3072×1920 à cause de la mise à l'échelle du bureau.

| Configuration | Fenêtre 1280×720 | Plein écran |
|---|---|---|
| Départ, Forward+ | 67 images/s | non mesuré |
| Départ, Compatibility | 87 | non mesuré |
| Allégé, Mobile, sans plafond 3D | 152 | 37 |
| **Allégé, Mobile, 3D plafonnée à 900 lignes** | **152** | **87** |

- Course à 12 karts avec décor, plein écran : 63 à 70 images/s sur les deux circuits, contre 85 à 90 avant le HUD dessiné. Écran : 50 Hz.
  Les karts détaillés (8 000 à 12 000 triangles) coûtent 5 à 7 images/s ; des niveaux de détail automatiques n'ont rien fait gagner.
  Le décor coûte environ 2 ms de GPU. Sans effet mesurable : ciel en demi-définition, niveaux de détail du décor.
  Réserve connue : la qualité « Équilibrée » (810 lignes) rend 4 à 10 images/s, contre une image un peu moins nette.
  L'image remplit désormais un écran 16:10 (1440×900 en 3D au lieu de 1440×810) : 6 à 10 images/s. Le HUD : 2 à 3 images/s.
- Coût des options graphiques, `tools/benchmark.sh mobile graphismes --fullscreen` : circuit 1, image figée, une option changée à la fois.
  Référence (valeurs par défaut) : 62 à 64 images/s.

  | Option | Images/s | Option | Images/s |
  |---|---|---|---|
  | Résolution « Écran » (3072×1920) | 49 à 51 | Halo léger | 61 |
  | Netteté Fluide | 71 | Flou de mouvement léger | 61 |
  | Netteté Équilibrée | 67 | Flou de mouvement fort | 60 |
  | Netteté Très nette | 59 | Flou du lointain, léger ou fort | 53 |
  | Sans anticrénelage | 65 | Ombres élevées | 59 |
  | MSAA 4x | 59 | Couleurs vives | 62 |

  Relevé avant le nouveau style visuel, qui coûte environ 0,9 ms de GPU de plus : course à 12 karts, 55 à 56 images/s contre 60 à 70
  juste avant. Halo 0,4 ms, vernis et liseré 0,2 ms, le reste sous 0,15 ms par effet. Le défaut est désormais le préréglage Élevé.
  Traces, fumée et flammes : 81 images/s contre 84 dans le virage le plus chargé (GPU 6,95 ms contre 6,63).
  Circuits avec ouvrages et figures, course à 12 karts : 82 et 83 images/s au premier virage, 87 dans la double boucle, 94 entre pont et mur.
  Après le travail sur l'eau, le bitume, l'herbe et les panneaux : 74 à 80 images/s sur quatre passages, GPU 7,2 à 7,9 ms,
  1 % d'images au-delà de 17 à 21 ms.
  Avec la côte refaite, l'herbe en relief et les modèles sculptés : 65 et 67 images/s sur le circuit 1 (GPU 9,5 à 10 ms), 75 et 82 sur le circuit 2 ;
  1 % d'images au-delà de 17 à 26 ms. L'herbe coûte environ 1 ms ; les modèles sculptés (42 000 triangles par K-01), rien de mesurable.
  À éviter : lire la profondeur ou l'image de l'écran dans un shader de décor, 8 images/s de perdues.

  Préréglages : Bas 67, Moyen 66, Élevé 61, Ultra 26 (trop lourd pour ce GPU).
- Le GPU est la limite ; la physique coûte 1 à 3 ms.
- Allègements : MSAA 4x → 2x, halo d'abord supprimé puis remis en « Léger », une seule cascade d'ombres (2048, 60 m), pas d'ombre pour la piste au sol.
- `core/render_scale.gd` applique les réglages au lancement et plafonne la 3D (`Graphics.HEIGHTS`) ; l'interface suit la résolution choisie.
