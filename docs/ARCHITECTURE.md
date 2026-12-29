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
- **Circuits et Grand Prix** : `TrackCatalog` liste les circuits et les coupes (`CUPS`) ; `GrandPrix.chosen_cup` est choisie au menu.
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
  par carré de 130 m. `scenery.gdshader` anime tout sans script : vent, bateaux et public selon l'UV. Le test `test_circuits`
  refuse tout élément sur la route ou un raccourci, portiques et poteaux compris. `RivieraModels` contient ceux de Riviera (villas, aqueducs, citronniers, falaises).
- **Ambiances** : chaque circuit à thème a son dossier (`tracks/<id>`) : `<id>.gd` donne l'ambiance (`look`), le tracé (`lay_out`) et le décor
  (`_decorate`), `<id>_models.gd` ses modèles. `TrackLook` réunit ciel, astre, brume, lumière, météo, dessin des barrières et revêtement ; `RibbonBuilder`,
  `Daylight` et `Scenery` la lisent. `ThemedCircuit` fournit les styles de route et pose boîtes et plaques ; `ThemeModels`, les pièces communes.
  Sans sol (Pontons, Postes du ciel), une chute fait réapparaître. Pour ajouter un circuit : ces deux fichiers, une ligne à la fin des trois listes de
  `TrackCatalog`, une place dans `CUPS`, un morceau dans `tools/songs.py`, sa tonalité dans `RaceMusic.KEYS` et ses figures dans `test_circuits`.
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
  Moteur : deux boucles par kart (`engine_N` grave, `engine_N_high` brillante) lues en phase par un `AudioStreamSynchronized` ; le régime
  et l'accélérateur en règlent le mélange. Dérapage : morsure (`screech`), crissement selon le virage, étincelles selon la charge.
  Le Frelon prévient sa cible par `KartAudio.warn()`. Niveaux réglés par la mesure du mixage, pas encore à l'oreille.
- **Musique** : `RaceMusic` (nœud `Music` de la course) suit la course sans la modifier : attente, thème, annonce, dernier tour, arrivée,
  résultats. Le thème et sa couche de tête sont deux fichiers de même longueur lus par un `AudioStreamSynchronized`. Il tient aussi
  `SoundBank.tuning` : les bruitages mélodiques (`TUNED`), écrits en ré majeur, sont transposés dans la tonalité en cours (`KEYS`).
  Les morceaux des circuits à thème sont des données (`tools/songs.py`) ; `tools/make_music.py` contient les instruments et la synthèse. Bus `Music`, avec son propre filtre sous-marin.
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
- **Houle et plongées** : `waves.gdshaderinc` décrit la houle une seule fois, pour la mer, les lacs (`WaterSheet`, mailles de 3 m) et les
  bateaux qui flottent dessus. Les caustiques viennent de `assets/eau/caustiques.png`, calculée par `tools/make_caustics.py`. La surface
  s'éclaircit à moins de 17 m de la caméra, sinon le kart qui plonge avant elle disparaît. Sous l'eau (`RacingCameraRig.submerged`),
  `SpeedBlur` ondule et bleuit l'image dans la même passe que le flou, donc sans seconde copie d'écran, même flou coupé. Le balancement du
  kart (`KartVisuals._float`) est purement visuel : `FLOAT_LIFT` doit dépasser ce que le balancement fait descendre. La conduite flottante
  est dans `KartStats`, groupe « Sous l'eau » : `water_steer_response` donne l'inertie de la direction, et l'IA anticipe ce retard
  (`AIController.SWIM_*`, réglées sur le nombre de murs touchés).
- **Rendu arcade** (réglage « Rendu ») : couleurs, contours et éblouissement du soleil sont dans `speed_blur.gdshader`, la seule passe plein
  écran. Moitié moins sous l'eau. À trois ou quatre joueurs, cette passe n'existe pas : les réglages d'`Environment` s'en approchent.
- **Vie sous-marine** : `Landmarks.seabed` sème algues, coquillages, bénitiers, crabes, poissons et tortues (`tools/blender/fonds_marins.py`) ;
  leurs mouvements sont les numéros 13 à 17 de `sculpt_motion.gdshaderinc`. Les bulles du décor (`bubbles.gdshader`) se déduisent de l'heure,
  sans particules à calculer. Le budget de 900 000 triangles par circuit est juste sur Riviera : compter avant d'ajouter.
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
- **HUD** : `ui/race_hud.gd` assemble des `HudWidget` (`ui/hud`), un par information. Chacun lit la course sans jamais la
  modifier. Il compare son état 30 fois par seconde (`rate`) et ne se redessine que s'il a changé : `_state()` doit donc contenir tout ce que
  `_draw()` affiche. `rate = 0` pour ce qui bouge à chaque image. Tout est vectoriel, donc net à toute définition ; la palette et la police sont dans `HudWidget`.
- **Multijoueur local** : `Race.party` est la liste des `Seat` (appareil et kart) remplie par `Lobby` ; vide, on joue seul. Chaque joueur a son
  `PlayerInput`, qui ne lit que son `device`. `RaceManager.humans` décide de la fin de course. `SplitScreen` crée une `SubViewport` par joueur
  sur le même monde et coupe la 3D de la fenêtre ; il la rétablit en sortant. `RaceHud` pose un panneau par joueur, chaque `HudWidget`
  lisant le kart de son `seat`. Tout ce qui dépend de la distance (sons, effets, pilotes) prend la caméra la plus proche, par
  `RacingCameraRig.nearest_squared()` : ne jamais supposer une caméra unique.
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

Le K-01, Niko, le K-03 Volt, Zap et leurs roues sont construits par des scripts Python lancés dans Blender 5.3, d'après les planches du projet :

- `tools/blender/volumes.py` décrit les formes par leur distance signée et les fond entre elles ; `studio.py` en tire un maillage allégé,
  le déplie, peint les textures (couleur, ombre/rugosité/métal, relief, lueur), pose les poids du squelette et exporte.
- `niko.py`, `k01.py` et `roue.py` contiennent les modèles. `tools/blender/build.sh niko k01 roue` les reconstruit sans fenêtre, en deux minutes
  environ par modèle ; `blender --python tools/blender/live.py` montre la construction à l'écran.
- `volt.py`, `zap.py`, `zap_ecran.py` et `roue_volt.py` construisent, eux, leur maillage boucle par boucle (`cages.py`) avant de le poser sur ces volumes : boucles d'arêtes suivant la forme
  et les articulations, détails dans la texture. Volt 2 444 triangles, Zap 2 580, roue 516, contre 14 020, 21 191 et 1 800 pour
  le K-01, Niko et leur roue. C'est la méthode à suivre pour les prochains modèles.
- Résultat versionné : `assets/karts/*.glb` et leurs PNG, plus un `.blend` par modèle. Le `.blend` se retouche à la main, mais le script l'écrase.
- Dans le jeu, `KartSculpt` charge un modèle et `kart_sculpt.gdshader` l'affiche. Les pièces dont la couleur de sommet a le rouge à 0 prennent la
  couleur d'équipe. La roue, de rayon 1, est mise à l'échelle de chaque essieu. Le fantôme garde son matériau uni.
- Pour sculpter un autre kart : mêmes scripts, puis `sculpted_chassis`, `sculpted_wheel` et `sculpted_driver` dans `KartBody`.
  Avant vers -Z, origine au sol, os nommés comme `KartDriver.Bone`. Le gameplay n'en dépend pas.

## Décors sculptés (Blender)

Même atelier que les karts, pour le décor des circuits (`assets/decor`). Riviera n'utilise plus que ces modèles, des collines aux cageots.

- `tools/blender/maconnerie.py` : volumes en mètres (tours, voûtes, niches), cages de quads à arêtes franches, matières de pierre et d'enduit.
  Chaque modèle décrit un volume détaillé et une cage propre ; la cuisson reporte le détail de l'un sur l'autre.
- Couches cuites : couleur, relief (normal map), matière (ombre de contact, rugosité, métal), lueur.
- Trois versions selon la distance : `<nom>.glb`, puis `<nom>_loin1.glb` et `<nom>_loin2.glb`, allégées mais dépliées comme l'original. `DecorSculpt`
  passe de l'une à l'autre (`visibility_range`) ; la dernière n'affiche que couleur et ombre. Les textures ont leurs mipmaps (`importer.py`).
- `tools/blender/atelier.sh arche phare…` construit à l'écran, le modèle toujours entier dans le cadre ; `build.sh` fait la même chose sans fenêtre.
  Les modèles dont la recette n'a pas changé sont sautés (`empreintes.json`, `--tout` pour forcer). `build.sh --essai` vérifie cages et matières en une
  seconde par modèle ; `planche.py` réunit les aperçus sur une image.
- Compter 7 à 25 s par modèle. `rangement.py` range les morceaux dépliés, `studio.py` relève positions et normales sans Cycles et peint par petits
  paquets de points voisins. Les pièces très longues se coupent en tronçons, sinon elles gâchent la texture.
- Construits au vingtième (`SCALE`), car les pas de l'atelier sont réglés pour un kart ; `DecorSculpt` les agrandit.
- `matieres.py` : matières (bois, fer, toile, tuiles, enduit, feuilles) et pièces (feuillage, toile, cordage, caisse) communes à tous les décors.
- Une pièce maîtresse a son fichier. Les petits modèles sont des fonctions de `riviera.py`, `riviera_port.py` et `riviera_halle.py`, construites par leur nom.
- `DecorSculpt.model(nom, teinte, taille)` rend un maillage léger que `Scenery` accepte comme les autres (`along`, `line`, `border`, `hover`…) et remplace
  par le modèle sculpté. La teinte ne colore que les zones prévues : murs d'une maison, voile, store.
- Vie du décor : `DecorSculpt.LIFE` donne à un modèle son mouvement (bateau à flot ou sous voile, oiseau, public, passant, linge, dauphin…), calculé dans
  `sculpt_motion.gdshaderinc` par la carte graphique, sans coût pour le processeur. `« nom#précision »` : le même modèle avec un autre mouvement.
  `Flock` : pigeons qui s'envolent au passage d'un kart. Modèles dans `tools/blender/riviera_vie.py`.
- Contre la répétition : `Variety` (rotation, taille, proportions, décalage, inclinaison) se passe à `Scenery.line` et `along` ; `Scenery.mixed` alterne
  plusieurs modèles et des vides dans un alignement. Si l'écart fait toucher la route, l'exemplaire revient à une pose sage.
- `pierre.py` cuit deux carreaux sans couture, pierre et tuiles, pour ce que le jeu construit lui-même : ponts, quais, tunnel (`Landmarks.carved`)
  et salles (`Room.skin`, `carved_shell.gdshader`).
- Une matière rend, pour N points, une couleur N x 3 et des nombres ou des listes de N : `made()` le vérifie, car un tableau N x N remplit la mémoire.
  Blender est de toute façon plafonné à 4 ou 5 Go par `build.sh` et `atelier.sh`.
- Implantation de Riviera : `tracks/circuit_one/circuit_one.gd` et `riviera_heights.gd`.

## Performances

### Optimisation et écran partagé

Course à 12 karts, GPU Intel intégré, fenêtre 1280×720, réglages par défaut. « Avant », en écran partagé, est sa première version.
« Après » compte la résolution adaptative.

| Cas | Avant | Après |
|---|---|---|
| Seul, Riviera | 63 à 68 images/s | 80 |
| Seul, circuit 2 | 76 à 78 | 87 à 96 |
| 2 joueurs, Riviera | 41 à 46 | 68 à 76 |
| 4 joueurs, Riviera | 21 à 28 | 48 |
| 4 joueurs, circuit 2 | non mesuré | 55 à 60 |

Triangles par image, Riviera : 601 000 → 315 000 seul, 2 363 000 → 884 000 à quatre. Processeur par image : 10,1 → 8,5 ms seul, 22,3 → 14,1 ms à quatre.

- **Niveaux de détail** : `PartMesh.with_lods()` les calcule au chargement pour décor, objets et karts ; `VergeGrass` a deux touffes simplifiées.
  En écran partagé, `Graphics.SPLIT_LOD` les fait venir plus tôt.
- **Ombres** : aucun kart n'en projette au-delà de 32 m ; portée de 40 m en écran partagé.
- **`RouteTracker`** cherche autour de la dernière position, et largement une fois sur huit ou au bord de cette fenêtre.
- **Résolution adaptative** (`core/render_scale.gd`) : la 3D descend jusqu'à 65 % de sa taille quand le GPU est en retard, puis remonte.
  L'objectif est 60 images/s, ou la fréquence de l'écran si elle est plus basse. Elle ne baisse que si le GPU remplit 80 % de l'image : avant le
  2026-12-29, une image en retard suffisait, et Riviera tournait à la définition minimale avec un GPU occupé à 53 %.
- **Charge** (Riviera, 12 karts, 4 cœurs) : scripts 2,8 ms et physique 3,4 ms par image de 16,7 ms, sur un fil. Le processeur ne limite rien ;
  un fil de rendu séparé ou une image d'avance n'apportent aucun gain mesurable.

### Mesures précédentes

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
- Coût des options graphiques, `tools/benchmark.sh mobile graphismes --fullscreen` : Riviera, image figée, une option changée à la fois.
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
  Avec la côte refaite, l'herbe en relief et les modèles sculptés : 65 et 67 images/s sur Riviera (GPU 9,5 à 10 ms), 75 et 82 sur le circuit 2 ;
  1 % d'images au-delà de 17 à 26 ms. L'herbe coûte environ 1 ms ; les modèles sculptés (42 000 triangles par K-01), rien de mesurable.
  À éviter : lire la profondeur ou l'image de l'écran dans un shader de décor, 8 images/s de perdues.

  Préréglages : Bas 67, Moyen 66, Élevé 61, Ultra 26 (trop lourd pour ce GPU).
- Le GPU est la limite ; la physique coûte 1 à 3 ms.
- Allègements : MSAA 4x → 2x, halo d'abord supprimé puis remis en « Léger », une seule cascade d'ombres (2048, 60 m), pas d'ombre pour la piste au sol.
- `core/render_scale.gd` applique les réglages au lancement et plafonne la 3D (`Graphics.HEIGHTS`) ; l'interface suit la résolution choisie.
