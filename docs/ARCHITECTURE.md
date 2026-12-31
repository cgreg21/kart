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
- **Les roues ne traversent pas les bords.** La sphère (0,6 m) est plus étroite que le kart : roues repliées en antigravité, elles dépassaient du bord de 0,57 m en moyenne.
  `KartController._keep_wheels_inside()` cherche les murs par quatre rayons et écarte le kart selon ses essieux (`set_axles()`, donnés par `KartVisuals`), leur repli et l'angle de glisse.
- **Toucher un mur vide la charge du mini-turbo** (`DriftController.clear_charge()`) ; le dérapage continue si le choc est rasant (`wall_drift_cancel`). Un choc entre karts ne la touche pas.
- **L'antigravité est une propriété de `TrackSurface`**, pas une zone `Area3D`. Sur un ruban torsadé, un volume serait
  difficile à ajuster. En l'air, la dernière verticale est conservée.
  Une autre route en antigravité reste ordinaire là où elle recouvre le tracé (`RibbonBuilder._laps()`, corps `…_raccord`) : sinon les karts restés
  sur le tracé s'y repliaient 0,3 à 0,45 s.
- **Vol plané et eau** : `GlidePad` arme le planeur, `GlideController` calcule la descente ; `WaterZone` compte les volumes
  d'eau autour du kart et `KartStats` fournit les facteurs. L'aile ne s'ouvre que `OPEN_DELAY` après
  l'envol : le kart plane déjà, et la figure faite au bord est payée à l'ouverture. La caméra change d'environnement quand son œil
  entre dans une `WaterZone`, pas quand le kart y entre.
- **Course** : `RaceManager` gère grille, départ, tours, classement et réapparitions ; `KartContacts` traite chocs et
  aspiration par paires, sans collision physique entre karts. `KartController.draft` (0 à 1) est la charge de l'aspiration ;
  elle se vide en 0,6 s au lieu de retomber d'un coup. `RouteTracker` donne la progression de chacun.
- **Sauvetage** : `RaceManager.respawn()` ne téléporte plus le kart, il appelle `Pico` : prise au crochet, trajet porté, dépose au treuil,
  2 s en tout (`TOTAL_TIME`) : prise et vol rapides, descente ralentie. Pendant ce temps `KartController.carried` est vrai : ni conduite, ni chocs, ni objets reçus ; sa place vient de `carry_to()`.
  Un Pico par kart à secourir, réutilisé ensuite. Il vient dès que le kart tombe loin de la route sans sol dessous (`_is_lost`), s'il reste
  coincé, ou à la demande du joueur. `RouteTracker` retient le dernier point roulé (`mark_safe`) ; `step_back` recule de 12 m, ou de 60 m avant un
  vide pour reprendre de l'élan. Après une seconde chute au même vide, le kart est posé de l'autre côté. Dans une boucle, la verticale est celle de la route. `teleport()` reste pour la grille et les tests.
- **Contresens** : `RaceManager._watch_heading()` compare le nez du kart d'un joueur à la route (`WRONG_WAY`). Après `WRONG_WAY_TIME`, un Pico (`racer.guide`) vient
  avec son panneau (`Pico.warn`), vole devant le joueur sans le gêner et repart quand le cap est bon (`dismiss`). `Pico._follow` lui donne son propre élan (`FLY`, `FLY_SLACK`), `_dance` son balancement et ses bonds. Une marche arrière, nez dans le bon sens, ne compte pas ; les IA non plus.
  Si un sauvetage commence entre-temps, c'est ce même Pico qui le fait. Le panneau est `tools/blender/pico_panneau.py`.
- **IA** : `AIController` est une `CommandSource` comme les autres ; elle conduit avec la même physique que le joueur.
  `Difficulty` ne règle que ses décisions. Dix fois par seconde, elle choisit sa voie : éviter un piège, sinon viser une boîte.
- **Objets** : `ItemCatalog` décrit les tirages, `ItemController` porte et utilise les objets d'un kart. Tout choc passe par
  `KartController.take_hit(by)`, qui tient compte de la bulle et du répit et prévient le lanceur (`item_hit`). L'IA les utilise par `KartCommand`, comme le joueur.
  `ItemController` tient aussi les effets qui durent (`orbit`, `comet`, `ghost`, `magnet`, `cloud`, `struck`) ; `pace()` donne la part de vitesse qu'ils laissent (sans effet sur une
  rampe de saut : foudroyés juste avant celui de la marina, 32 karts sur 72 tombaient, aucun depuis), `next()` l'objet
  du prochain appui (les palets en orbite d'abord). `ItemAura`, enfant de `KartVisuals`, les dessine : elle surcharge la matière du kart (Comète) ou la remplace (Fantôme), et
  prépare ces matières au chargement, sinon leur première utilisation figeait l'image jusqu'à 165 ms. `ItemBox.double` : `TrackProps.add_item_row` en place une par rangée.
  `ItemBoomerang` garde son emplacement (`flying`) jusqu'à ce qu'il soit rattrapé ou perdu ; `throws` compte les lancers restants. `ItemMimic` est une caisse qui se réveille à
  l'approche d'un kart. Le Ressort passe par `KartController.leap()`, qui compte comme une figure ; l'IA ne s'en sert ni en virage, ni en antigravité, ni sous l'eau, ni avant une boucle ou un vide (`_flat_ahead()`). L'encre
  (`inked`) est dessinée sur l'écran par `InkWidget`, un par joueur, et sur le kart par `ink.gdshader` ; `take_hit()` dit si le coup a porté.
  `RouteGuide` est un point qui file le long de la route et choisit sa branche aux fourches d'après les karts proches ; il mène `ItemTornado`, le Requin et, à contresens (`way` à -1), `ItemSnowball` ; `ItemIce` appelle `slip()`, qui réduit `grip()`.
  `bulk()` est la taille du Géant, lue par `KartVisuals`, `KartContacts` et la caméra. L'Échange permute les karts (`KartController.trade_places()`) et leur progression
  (`RouteTracker.trade()`, tours compris) ; `can_swap()` le refuse en vol, au bout du treuil et une fois la course finie (`retired`).
  Avalé par le Requin (`shark`), le kart ne passe plus par sa physique : `KartController._ride()` le pose à côté du `RouteGuide`, et `leave()` le rend, seulement où la route est d'un
  seul tenant (`is_steady()`). `SharkRide`, enfant d'`ItemAura`, fait le spectacle : il jaillit, ouvre la gueule devant une proie, la referme sur `item_hit`, saute, puis replonge. `KartVisuals` y lit `swallowed` (kart caché) et `seat()`,
  qui pose les hanches de chaque pilote dans la bouée. Son corps ondule dans la matière des modèles sculptés, compilée avec `SWIM` : les autres modèles n'en paient pas le prix. La mâchoire est un modèle à part, dans le même repère. Tout déplacement forcé (`_halt()`) y met fin. `ItemAnvil` vise le mieux placé des autres (`leader()`), là où il sera au moment du choc. Le Vertige (`dizzy`)
  inverse la commande d'un `PlayerInput` et fait zigzaguer l'IA.
  `ItemFire` embrase la route tant que `spicy` dure. Feu et glace partagent `GroundTrail`, un ruban continu posé sur la route (une rangée tous les 1,1 m, coupé aux sauts), habillé par
  `scorch.gdshader` (croûte en relief, braises au fond des fissures) ou `ice_sheet.gdshader` (fêlures en profondeur, fonte, flaque) ; flammes (`fire.gdshader`) et cristaux (`ice_crystal.gdshader`) sont chacun
  un `MultiMesh` animé par sa matière d'après l'instant de naissance. Les contacts restent des disques le long du ruban ; une fois flammes ou glace éteintes, l'objet quitte le groupe `items` et sa trace
  s'efface seule. `singed` fait fumer un kart brûlé, sans effet sur la conduite. Les flammes sont des volumes, un coeur dans une enveloppe
  translucide, déformés par un bruit qui monte et plus clairs là où l'on voit plus d'épaisseur ; des plans tournés vers la caméra paraissaient plats. Un seul feu porte une lampe, le plus proche de la
  caméra, à moins de 30 m. Trois traînées en gros plan coûtent près de 4 ms par image sur la puce Intel (1280×800). `samples()` montre ces matières au chargement (`ItemAura._warm_up`). `ItemHourglass` appelle `bog_down()`, qui réduit `pace()`. Flammes et ralenti s'arrêtent dans
  l'élan d'un saut (`RouteTracker.nears_gap()`) : sans cette règle, le Sablier faisait tomber 8 karts sur 72 ; avec, aucun. Tout autre choc reçu à moins de 30 m d'un vide y fait souvent tomber.
  `ItemAura` prépare la matière du dôme au chargement : sa première utilisation figeait l'image 284 ms.
  Pour ajouter un objet : `ItemCatalog` (nom, couleur, deux poids), `ItemController._use`, `KartVisuals.KICKS`, `DriverStyle.attack`, `ItemIcons.paint`, `AIController._use_items`.
- **Circuits et Grand Prix** : `TrackCatalog` liste les circuits et les coupes (`CUPS`) ; `GrandPrix.chosen_cup` est choisie au menu.
  `GrandPrix.current` garde points et grille quand la scène de course se recharge.
- **Karts** : `KartCatalog` déduit un `KartStats` par kart à partir du réglage de base et de niveaux de 1 à 20 ; `KartBody`
  dessine carrosserie, roues, planeur et pilote. `KartCatalog.size()` donne l'échelle
  du kart et de son pilote selon le poids ; `KartVisuals` la porte, donc les modèles gardent leurs cotes. La distance de contact entre karts
  (`KartContacts`), le crochet de Pico et le recul de la caméra la suivent ; la sphère de collision avec les murs est la même pour tous, mais l'encombrement des roues s'y ajoute.
- **Pilote animé** : `KartBody.crew` contient pilote, volant et queue dans un mesh à part ; `KartDriver`, un `Skeleton3D`, l'anime sans
  fichier d'animation. Un ressort incline le buste selon l'accélération latérale et longitudinale ; chaque bras est orienté et étiré
  de l'épaule vers la main voulue, qui suit la jante. `PartMesh.bones` donne l'os de chaque anneau, une valeur fractionnaire mélangeant
  deux os : la queue plie sans cassure. Pose figée au-delà de 70 m.
  `KartFace` anime le visage de Niko avec sept os : mâchoire, coins de la bouche, sourcils, yeux et paupières. Chaque humeur est une liste de
  cinq valeurs ; `KartDriver._mood()` choisit laquelle. Niko et son K-01 d'origine (`KartBody._standard()`) ne sont plus au catalogue ; seul Zap garde un visage animé. Toutes les amplitudes sont estimées à l'œil.
- **Caractères** : `DriverStyles` contient une classe par pilote, dérivée de `DriverStyle` : raideur du buste, respiration, oreilles, queue, puis
  `habit` (port permanent) et les gestes `tic`, `joy`, `trick`, `sulk`, `anger`, `attack`, fonctions du temps qui remplissent une `DriverPose`. `KartDriver.play()`
  lance un geste ; la pose affichée le rejoint en douceur (`snap`), si bien qu'un geste peut en interrompre un autre. Une main libre est placée par un
  coude à deux segments (`_bend`) ; sur le volant, le coude garde sa pose de Blender et la main ne quitte pas la jante. Une manie attend une conduite calme.
  Pour un nouveau pilote : une classe dans `DriverStyles`, et `mouth`, la position de sa bouche vue du cou. Coût : environ 0,08 ms par pilote et par image.
- **Figures, attaques, culbutes** : `trick_performed` avance dans les trois `figures` du personnage ; `KartVisuals._figure_turn()` tourne le kart entier, roues
  comprises, et finit en 0,1 s si la route arrive trop tôt. `attack` appelle un geste par objet (`_throw`, `_point`, `_toss`, `_dome`, `_slam`, `_hold_tight`), qu'un
  personnage remplace au besoin ; `KartVisuals.KICKS` donne le contrecoup de la caisse. `_crash_turn()` fait tourner quatre culbutes.
  Rien de cela ne touche à la conduite, au départ de l'objet ni à la durée d'un choc. L'IA ne fait pas de figure ; ses pilotes se soulèvent seulement dans les sauts.
- **Appel d'air et Bulle** : `Slipstream` dessine l'aspiration avec un seul mesh commun ; le shader fait courir les filets, en montre plus selon `KartController.draft`
  et fait passer l'anneau du boost. `ShieldBubble` est une sphère irisée qui suit `shield_changed` : gonflement, usure dans `WORN_TIME`, éclatement.
  Sa lentille (`shield_lens.gdshader`) tord l'image derrière elle ; elle copie l'écran, donc 0,6 ms de GPU, seulement à moins de 20 m d'une caméra et jusqu'à
  deux joueurs. Elle est dessinée avant les autres objets transparents, qui restent visibles par-dessus mais ne sont pas tordus. Les deux
  sont invisibles, donc sans coût d'affichage, tant qu'ils ne servent pas.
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
- **Objets de piste** : `ItemModels` partage un mesh par objet entre tous ses exemplaires. Tous sauf Palet, Gelée, feu et verglas sont sculptés (`assets/karts/objet_*`) ; Pétard, Aimant, nuage et revenant viennent de `tools/blender/objets.py`, comme Boomerang, Ressort, poulpe et Caisse piégée (mâchoire et couvercle séparés, pour l'articuler), potion, tornade, flèches d'échange, requin et sa mâchoire, enclume, poussins, piment, boule de neige et sablier ; `KartVisuals` accroche la Turbine à l'arrière tant qu'elle pousse ; `arrows.gdshader` anime plaques et tremplins.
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
- **Cylindrées** : `EngineClass.tune()` déduit les réglages d'un kart de ceux du catalogue. La gravité suit le carré du rapport de vitesse et les
  vitesses verticales le rapport lui-même : un saut garde sa longueur, donc aucun vide n'est à revoir. 150cc rend les réglages de base, et reste
  la valeur sans menu (tests, outils). `RaceManager.air_limit` s'allonge d'autant : à 50cc, un saut normal passait pour une chute.
  Mesuré sur Riviera seulement, 12 IA, 3 tours, une graine : 1 ou 2 reprises par Pico de 100 à 200cc ; 5 à 50cc avant cette correction, aucune ensuite autour des vides.
- **Menus** (`ui/menu`) : `MainMenu` enchaîne les écrans (`Screen`) : épreuve, cylindrée, pilote, puis circuit ou coupe. `MenuPage` range des
  `MenuTile` sur une page de 1280 × 720 centrée et relie leurs voisins ; `MenuPaint` et `MenuIcons` les dessinent, `MenuCard` tient le bandeau, l'aide
  et les fiches, `MenuBackdrop` le fond. Tuiles et listes (`MenuList`, options et pause) sont des boutons natifs : clavier, manette et souris passent par le focus.
  Portraits et photos viennent du jeu (`tools/menu_pictures.gd`, rangés dans `assets/menu`) ; `MenuArt` les garde en mémoire, car un dessin ne retient pas sa texture.
  Le kart et le plan ne se chargent qu'après 0,12 s sur la même tuile. `MainMenu` écrit `Race.chosen_kart`, `chosen_track`, `chosen_engine` et
  `chosen_difficulty`, puis ouvre la scène ; `PauseMenu` sert en course et dans le Physics Lab. `GameSettings` garde les
  réglages et ramène toute valeur aberrante dans ses bornes ; les tests n'y lisent jamais ceux du joueur.
- **Style de l'interface** : les couleurs du logo sont des constantes de `HudWidget` (`NIGHT` pétrole, `RIM` et `PAPER` crème, `GOLD`, `ACCENT`, `RED`, `WINE`,
  `TEAL`, `ROAD`), reprises par `MenuArt` ; ne pas écrire de couleur ailleurs. `MenuArt.sticker` et `HudWidget.plate` donnent le liseré crème sur cerne pétrole,
  `MenuArt.title` les lettres ombrées, `MenuArt.headline` le premier mot en crème et la suite en or. La boucle du logo (route turquoise, tirets crème) sert au
  compteur, aux emplacements d'objets, au podium et au fond des menus ; le damier rouge et crème, aux bandeaux. Police : Grandstander, livrée dans
  `assets/polices` avec sa licence OFL, donc identique sur toutes les machines.
- **Logo et icône** : `assets/menu/logo.webp` (écran titre, accueil, chargement, par `MenuArt.logo`), `assets/demarrage.png` (image de démarrage) et
  `assets/icone.png` (fenêtre et exports). Le jeu s'appelle « Wild Rush », mais `custom_user_dir_name` garde le dossier `app_userdata/Kart` : le retirer
  ferait perdre réglages, fantômes et résultats.
- **Graphismes** : `Graphics` contient les choix, les préréglages et leur application immédiate. `Daylight` (soleil, ciel) et
  `RacingCameraRig` s'y abonnent par un groupe, donc un réglage changé en pause se voit tout de suite. `SpeedBlur` déduit le flou du
  déplacement de la caméra, sous le HUD, en épargnant le kart suivi. Le rendu Mobile ne sait faire ni occlusion ambiante ni reflets
  à l'écran (vérifié par comparaison d'images) : ils ne sont pas proposés.
- **Style visuel** : vise l'aspect d'un kart racer Nintendo récent, comparé à l'œil avec des vidéos : aucune couleur n'est mesurée ni officielle,
  et tout est procédural. Soleil chaud contre ombres bleutées (`daylight.tscn`) ; `grain.tres`, une seule texture de relief, sert au
  bitume, à l'herbe et aux feuillages ; `road.gdshader` ajoute gomme, poussière et vibreurs bombés ; les karts ont un vernis
  (`PartMesh.VARNISH`) et une ombre de contact. Dans les reflets seulement, le ciel a un sol, sinon le dessous des karts brillerait.
- **Ombres calculées** (Riviera seulement) : `tools/bake_shadows.sh circuit_one` photographie le circuit depuis le soleil et range la
  profondeur dans `assets/ombres` (texels de 14 cm). Les matières la lisent par `sun_shade.gdshaderinc` ; seuls les karts, Pico et ce qui
  bouge projettent encore une ombre en direct. Ce qui est animé doit passer par `SunShade.moves()`, ce qui arrive en course par
  `SunShade.dress_late()`. Si le décor ne correspond plus à la texture, la course garde les ombres en direct et prévient ;
  `test_sun_shade` le signale aussi. Les shaders sont doublés (`SUN_MAP`) pour que les autres circuits ne paient rien, et créés dans
  l'ordre des originaux, car le moteur dessine dans cet ordre. `AO_LIGHT_AFFECT` sert à n'éteindre que le soleil ; les lampes des deux
  salles, éteintes avec lui, sont rendues par `lamplight`. Gain visuel (ombres à toute distance, bords doux), pas de vitesse :
  environ 1,4 ms de plus par image en plein écran, course à 12 karts.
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
  jets d'échappement et traces d'un kart. `ExhaustJet` est un volume à deux coques par pot, teinté par le boost en cours et d'autant plus long que celui-ci est fort ou durable ; vu dans l'axe, son
  coeur reste plein, sinon des trous sombres s'y dessinent. `DriftSparks` ne fait que lancer les étincelles : `drift_sparks.gdshader` calcule vol, rebonds et étirement depuis leur naissance, dans un `MultiMesh`
  par kart, et `drift_glow.gdshader` pose la lueur des roues et l'anneau de chaque cran de charge. Les deux se montrent, minuscules, pendant trois images au chargement. Avec 12 karts à l'écran, ils ne coûtent pas plus que les particules rondes qu'ils remplacent ; `SkidMarks` dessine les traces de tous les karts en un appel, 3 072 tronçons recyclés, effacés en 14 s ;
  `Explosion.burst()` est lancée par les objets et se supprime seule. Un genre par objet (`Style`), chacun avec sa recette dans `_build()`, à partir de pièces communes : nuages en volume (`billow.gdshader`),
  débris qui rebondissent, s'étalent ou planent (`debris.gdshader`), traits (`drift_sparks.gdshader`), onde (`shock_wave.gdshader`), éclat (`flash.gdshader`), suie ou bitume fendu (`road_mark.gdshader`). Rien n'est simulé image par image :
  les matières calculent tout d'après le temps écoulé (`ballistics.gdshaderinc`). L'onde du Pétard s'arrête à `ItemBomb.BLAST_RADIUS`, celle de l'Onde à `WAVE_RADIUS`. `shatter()` choisit le genre d'un objet détruit ; `samples()` prépare les matières au
  chargement. Trois Pétards simultanés coûtent environ 0,5 ms par image (puce Intel, 1280×800) ; `Puffs` fournit textures et matières des particules restantes (eau, brume, braises).
  `SwarmTrail` sème des pièces en continu, place et instant de naissance seulement : `PuffTrail` pour fumée, poussière, neige et langues de feu (`smoke.gdshader`, mêmes nuages que les explosions mais fondus sur les bords ; nets, on aurait dit des
  cailloux), `StarTrail` pour la Comète. Les bouffées gardent 40 % de l'élan du kart, sinon la caméra les dépasse aussitôt. `SprayTrail` sème les gouttes du Requin. Le souffle du Piment et les fusées du Requin sont des `ExhaustJet` (`blow()`). `Whirlwind` est le corps de la Tornade : le modèle sculpté ne garde
  que son visage et son ombre, le reste devient un nuage en hélice (`whirlwind.gdshader`) sous un voile ouvert devant les yeux. `Swirl` fait tourner feuilles, planches et cailloux autour d'elle, et tomber le sable sous le dôme du
  Sablier. Ce dôme a deux couches : la paroi (`time_dome.gdshader`) et une lentille qui fait onduler l'image (`time_lens.gdshader`), montrée de l'extérieur et à moins de 38 m, car elle oblige à copier l'écran. L'encre à l'écran est fondue par
  `ink_widget.gdshader` : `InkWidget` tire les formes au sort à chaque jet et borne chaque tache au plus juste, car tout ce qu'elle couvre est calculé : 9 ms par image sans cela, environ 3 avec (puce Intel).
  `TrackSurface.dust` décide
  entre gomme et poussière. `KartGroundProbe.wheels` donne la surface sous
  chaque roue : seules celles qui sont dans l'herbe ou le sable en projettent. `WaterTrail` est le sillage, dessiné quand le pilote est sous
  l'eau (`WaterZone.contains`). Hélice et ailerons sont dans `KartVisuals`,
  comme le repli des roues en antigravité (`_fold_wheels()` : un ressort par roue, l'arrière 0,09 s après l'avant), leur inclinaison en virage et le flottement du kart. `HoverField`
  dessine sous les roues nappe, champ, rubans et onde de choc d'entrée : un mesh et une matière par kart, sans lampe ; `hover_rim.gdshader` éclaire les jantes. Le tout prend la couleur du boost.
  Repliées, les roues descendent (`_wheel_drops`) et restent à environ 33 cm de la route (`FOLDED_GAP` + `HOVER_LIFT`) ; `_follow_road()` donne au kart affiché la pente exacte
  de la route, que la verticale de conduite suit avec retard : sans lui, elles s'enfonçaient jusqu'à 31 cm dans les dévers.
  L'écume est peinte sur les
  berges elles-mêmes, au niveau de l'eau (`foam()` dans `caustics.gdshaderinc`) : la calculer dans l'eau à partir de la profondeur coûtait 8 images/s. Fumée coupée au-delà de 80 m de la caméra. Toutes ces valeurs sont estimées à l'œil.
- **Karts posés au sol** : `contact_shadow.gdshader` assombrit le pied de chaque pneu, d'après les essieux du kart, et le dessous du châssis. Là où les ombres du décor sont calculées d'avance,
  `Daylight.tighten_shadows()` réduit le décalage de l'ombre du soleil, qui partait à plusieurs centimètres des roues ; plus bas que 1,6, un grain apparaît sur les carrosseries.
- **Ouvrages** : le terrain est un plan percé. Un circuit déclare `dig(section)` (tranchée) et `lakes` ; `RibbonBuilder.carve()` découpe
  collisions et prairie en rectangles autour. Une tranchée doit donc suivre un axe du monde. Des lacs qui se recouvrent n'en font qu'un. `Landmarks` ajoute eau, parois, coraux, ponts
  et tunnels, sans collision ; `TrackProps.flood()` pose la zone de conduite sous-marine. Quand une route perd ses bas-côtés,
  une barrière oblique ferme l'écart. Avec `track.seamless = true` (Riviera seulement), chaussée, bas-côtés, barrières et herbe changent plutôt de largeur en
  douceur sur 18 m (`span_at()`, `_fit()`), les autres routes quittent le tracé en s'évasant (`road.gdshader`, `flared`), un seuil marque le passage à
  l'antigravité et `barrier_ends` donne les bouts de barrière à coiffer. `track.basin` est un lac profond où la route plonge sans tranchée :
  `Landmarks.basin()` en dessine le fond, `basin_floor()` en rend l'altitude, pour y poser des décors. Un pont ou une plongée est une ligne droite avec une seule bosse, positive ou négative.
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

Le K-01, Niko, leurs roues et la première version du K-03 Volt et de Zap (remplacée dans le jeu, voir plus bas) sont construits par des scripts Python lancés dans Blender 5.3, d'après les planches du projet :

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

## Modèles déposés, retopologisés (Blender)

Les treize karts du catalogue, leurs pilotes, la caisse à objet, le Frelon et la Turbine partent de modèles denses de 30 000 à 60 000 triangles, gardés dans `tools/blender/sources`.

- `tools/blender/retopo.py` remaille chaque source en quads (moitié puis miroir, zones fines comme le visage plus serrées), sépare volant et roues,
  déplie, puis cuit couleur, relief et matière depuis l'original. Karts d'environ 9 000 triangles, pilotes d'environ 10 000, roues de 500 à 800.
- `tools/blender/pilotes.py` assied le pilote, pose ses mains sur la jante et l'attache aux os de `KartDriver.Bone`.
- Reconstruire : `tools/blender/build.sh kart_fusee roue_fusee pilote_lapine`, ou `pilote_lapine_assis` pour ne refaire que la pose.
- Dans la texture de couleur, un alpha de 0,5 marque les zones à la couleur d'équipe (`team` dans `retopo.py` : la teinte d'origine à remplacer).
- Côté jeu, `KartBody.build()` a une ligne par kart : noms des modèles, roues (valeurs « ANCRAGE » affichées par `retopo.py`), axe du volant, échappements. `sculpted_helm` est le volant, tenu par
  l'os WHEEL ; `column` son axe ; `flank` l'écart des ailerons de plongée.
- Les sources n'ont qu'une couleur : rugosité et métal sont estimés d'après elle. Les visages de la lapine et du chat sont peints, donc sans clignement ni bouche mobile.
- K-03 Volt (`kart_eclair`, `roue_eclair`) et Zap (`pilote_robot`) sont des coques à arêtes vives, que QuadriFlow abîme : `hard=True` réduit la forme
  en gardant ses arêtes (`reduced`, écart moyen d'environ 1 mm), regroupe les triangles en quads quand c'est possible, et déplie par coques
  (`flatten` : pas de miettes, moins de place pour ce qui est caché, `sharp` pour une zone plus fine comme le visage). Les normales suivent les
  grandes faces, sinon les reflets ondulent sur les panneaux plats. `seal` referme la caisse après la découpe des roues et du volant.
- Roues posées contre la caisse : `islands` reprend jantes, moyeux et flancs intérieurs restés sur la caisse, `shell` protège les ailes d'après leur couleur, `hub` donne tout
  le coeur du pneu à la roue, `spokes` garde les jantes ajourées ; `sweep` retire les éclats. Après un changement, regarder la caisse sans ses roues : elles se replient en antigravité.
- Dans `pilotes.py`, `tail` fait passer une queue droite à côté du siège, `hold`, `beside` et `fingers` servent aux pinces du crabe et aux plumes du hibou.
  `moving` décrit les parties mobiles d'un personnage (oreilles ou yeux du crabe, pinces, ailes, langue) : articulation et poids de chaque point. `smooth` adoucit une épaule qui se déchire.
- Les textures de `assets/karts` sont compressées pour la carte graphique, avec versions réduites (réglage d'import « VRAM Compressed », mipmaps) : à garder pour les prochains modèles.
- Pico (`pico`, 15 000 triangles au lieu de 60 000, textures de 2048) suit la même méthode. `hook` détache le crochet (`pico_crochet`) et supprime le câble,
  que `gameplay/race/pico.gd` redessine à la bonne longueur ; les pales floues des rotors sont un shader. Les repères affichés (« ANCRAGE pico ») sont repris dans `pico_figure.gd`.
- `tools/blender/pico.py` (`build.sh pico_anime`, quelques secondes) lui donne dix os (tête, bec, queue, ailerons, nacelles, pattes) et cuit `pico_paupieres`.
  `PicoFigure` calcule ses poses à chaque image : il mouline au treuil, force et plisse les yeux en vol, cligne, puis salue d'un clin d'œil et part en pirouette. Sa taille est `Pico.SIZE`.
- Le visage de Zap reste animé : `pilotes.py` pose sur sa visière un écran (`pilote_robot_ecran.glb`, réglage `screen`) que `KartScreen` dessine.
- À l'écran : `tools/blender/atelier.sh kart_eclair pilote_robot`, ou `pilote_robot_assis` pour la seule pose.

## Décors sculptés (Blender)

Même atelier que les karts, pour le décor des circuits (`assets/decor`). Riviera n'utilise plus que ces modèles, des collines aux cageots.

- `tools/blender/maconnerie.py` : volumes en mètres (tours, voûtes, niches), cages de quads à arêtes franches, matières de pierre et d'enduit.
  Chaque modèle décrit un volume détaillé et une cage propre ; la cuisson reporte le détail de l'un sur l'autre.
- Couches cuites : couleur, relief (normal map), matière (ombre de contact, rugosité, métal), lueur.
- Trois versions selon la distance : `<nom>.glb`, puis `<nom>_loin1.glb` et `<nom>_loin2.glb`, allégées mais dépliées comme l'original. `DecorSculpt`
  passe de l'une à l'autre (`visibility_range`) ; la dernière n'affiche que couleur et ombre. Les textures ont leurs mipmaps (`importer.py`).
- `tools/blender/atelier.sh arche phare…` construit à l'écran, le modèle toujours entier dans le cadre ; `build.sh` fait la même chose sans fenêtre.
  Le calcul se fait dans un second Blender, invisible (`ouvrier.py`), et la fenêtre (`live.py`) ne fait qu'afficher ses étapes : si elle calculait
  elle-même, le bureau annoncerait « blender ne répond pas » au bout de 5 secondes.
  Les modèles dont la recette n'a pas changé sont sautés (`empreintes.json`, `--tout` pour forcer). `build.sh --essai` vérifie cages et matières en une
  seconde par modèle ; `planche.py` réunit les aperçus sur une image.
- Compter 7 à 25 s par modèle. `rangement.py` range les morceaux dépliés, `studio.py` relève positions et normales sans Cycles et peint par petits
  paquets de points voisins. Les pièces très longues se coupent en tronçons, sinon elles gâchent la texture.
- Construits au vingtième (`SCALE`), car les pas de l'atelier sont réglés pour un kart ; `DecorSculpt` les agrandit.
- `matieres.py` : matières (bois, fer, toile, tuiles, enduit, feuilles) et pièces (feuillage, toile, cordage, caisse) communes à tous les décors.
- Style : dessin animé, comme les pilotes. `made()` avive les couleurs, éclaircit les arêtes et assombrit les creux (`Part.edge`), éclaire le dessus
  (`sun`) ; `boxes()` donne de vrais chanfreins aux grosses pièces ; `crown()` compose un feuillage en touffes rondes, `flame()` un cyprès torsadé ;
  `leaflets()` dessine des feuilles qui se chevauchent. Passants, public et pêcheur sont des animaux habillés, grands yeux peints par `_eyes()`
  (`riviera_vie.py`). Riviera est fait ; les autres circuits gardent leur cuisson d'avant jusqu'à leur tour.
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
- Implantation de Riviera : `tracks/circuit_one/circuit_one.gd`, `riviera_heights.gd` et `riviera_depths.gd` (fond du port). Le tracé suit celui de Monaco, dans l'ordre : ligne droite du port,
  Sainte-Fleur, montée, place du casino, Mirabelle, épingle, tunnel, chicane, virage du port, cale et esses sous l'eau, Rascasse, boucle sur viaduc, envol. Pontons, voiliers et plans d'eau (`track.lakes`)
  ont des positions absolues : les revoir si une section change de longueur.
- `riviera_ville.py` : casino (origine au niveau de la place, soubassement de 49 m) et immeuble de la ville haute, posé au pied de la colline et agrandi
  pour que ses derniers étages arrivent à la hauteur de la route.
- `riviera_fond.py` : cité engloutie (portique, temple, triton, amphores, coffre, ancre, sous-marin, méduse), yacht, glacier et borne de barrière.
- L'envol final part de 9,4 m : le vol dure 3,6 s et se pose avant l'arrivée. À 13 m, les karts survolaient la ligne et sortaient de la route.

## Oasis : un circuit d'après sa fiche

Le tracé vient de la fiche AG02 (`tools/AG02_axe.json`), agrandie 1,4 fois en plan, hauteurs gardées (98 m), crêtes adoucies à 40° au plus.

- `python3 tools/make_oasis.py` écrit l'axe (`oasis_axis.gd`), les hauteurs du sol, le relief et les masques (`assets/decor/oasis_*.png`) ; `--trace` : l'axe
  et les hauteurs seulement. Profil et dévers se règlent dans ses tables `HEIGHT` et `ROLL`. Ensuite `tools/blender/build.sh oasis_relief`, puis importer.
- `RibbonBuilder.follow(points, sections)` suit un axe donné au lieu d'enchaîner des virages ; les sections se découpent à la distance.
- `OasisRelief` : terrain sans collision, qui doit passer sous toute la chaussée (`test_sand_stays_under_the_road`). `height(x, z)` donne l'altitude du sol.
- `Scenery.relief` : à donner sur un circuit à relief, pour que le décor se pose sur le sol et non à hauteur constante.
- `Scenery.casing` : épaisseur de la route en l'air, dos des parois et des plafonds compris.
- `OasisDecor` pose le décor ; modèles dans `tools/blender/oasis.py`. Ceux dont `M.SCALE` n'est pas 20 sont aussi dans `DecorSculpt.SCALES`.
- Une route antigravité penchée ne se teste pas avec `fits` : ses pièces proches passent en `rail`, contrôlées par `test_road_volume_is_free`.
- `add_fork(..., part = 0)` : l'autre route s'écarte à plat avant de se dresser en paroi, sinon les karts se croisent dans la torsion.
- Mesure du 2026-12-30, 1280×720, sans kart : 40 à 54 images/s le long du tour, contre 37 à 56 sur Riviera. 875 000 triangles de décor environ.

## Performances

### Passe du 2026-12-30

Riviera, 12 karts, GPU Intel intégré, écran 2560×1600, 3D à 900 lignes, image figée aux mêmes instants. Temps GPU, en ms :

| Instant | 3 s | 9 s | 20 s | 35 s |
|---|---|---|---|---|
| Avant | 15,1 | 15,6 | 13,3 | 17,0 |
| Après | 13,9 | 14,4 | 12,0 | 15,3 |

- **Ordre de dessin** : le moteur mobile trie les objets opaques par `render_priority`. Karts (−20, `KartSculpt.DRAW_ORDER`), herbe (−10), le reste,
  puis la mer (5) : ce qui est caché n'est plus calculé. Seul, 0,5 à 1,5 ms selon l'endroit. Ne pas faire passer tout le décor avant
  la route : 1 ms de gagnée au départ, 3 ms de perdues à 20 s.
- **`speed_blur.gdshader`** : la part visible du soleil est lue par sommet et non par pixel, 1 ms quand il est dans le champ, image identique.
- **Niveaux de détail** : tolérance de 1,5 pixel (`Graphics.LOD`) au lieu de 1.
- **HUD** : les points du plan partagent une image (`HudWidget.dot`) et le chrono dessine tous ses contours, puis tous ses chiffres.
  Une centaine d'appels de rendu en moins, sans gain de temps mesurable.
- **Scripts** : 4,4 → 4,1 ms par image. Un pilote derrière la caméra n'est plus posé ; au-delà de 30 m, une image sur deux.
  Le classement part de l'ordre du pas précédent ; à égalité, celui qui était devant le reste.
- **Textures de Pico** : compressées avec mipmaps, comme celles des karts.
- `set_process(false)` dans `_init()` ne sert à rien : Godot réactive `_process` à l'entrée en scène. Le mettre dans `_ready()`.
- Le GPU reste la limite. Coûts restants à 3 s : karts 3,1 ms, MSAA 2x 2,2, HUD et image finale 1,7, décor sculpté 1,5, ombres 1,4, herbe 1,0.
  Par ailleurs, afficher une fenêtre vide prend déjà 3 ms sur cet écran.

### Petites configurations

Mesures du 2026-12-31 : Intel N150 (4 cœurs, 6 W, GPU intégré), Riviera, 12 karts, plein écran 2560×1600, sans synchro verticale. Ancienne et nouvelle
versions jouées en alternance, avec les mêmes IA : sans cela, la course diffère et les images ne se comparent pas.

| Réglages | Avant | Après |
|---|---|---|
| Très bas (nouveau) | | 72 à 76 images/s |
| Bas | 55 à 58 | 67 |
| Élevé, résolution adaptative | 46 à 49 | 53 à 55 |
| Élevé, définition fixe | 49 | 49 |
| Résolution « Écran », netteté « Maximale », adaptative | 30 | 42 |

- **Détails allégés** (`Graphics.is_light()`) : le rendu arcade passe par `Environment` comme à quatre joueurs, au lieu d'une passe plein écran (1,8 ms) ;
  herbe à 34 m au lieu de 62 ; `SPLIT_LOD`. À 3 pixels de tolérance, les créneaux du pont disparaissaient.
- **Ombres basses** : là où `SunShade` est actif, le soleil ne projette plus rien en direct (0,8 ms). L'ombre de contact s'élargit alors
  (`alone` dans `contact_shadow.gdshader`), sinon les karts semblent flotter. `Daylight.tighten_shadows()` rappelle `apply_light` : au chargement,
  la lumière est réglée avant que le circuit ait ses ombres.
- **Résolution adaptative** : afficher l'image prend 3 à 5 ms que la mesure du GPU ne voit pas. Elle baisse donc dès 62 % du budget, si le GPU occupe plus de
  la moitié de l'image. Au plancher et toujours en retard (`Graphics.strained`), le flou de mouvement s'efface : à la définition de l'écran, il coûte près de 4 ms.
- **Processeur** : l'IA décide un pas de physique sur deux ; l'habillage d'un kart suit `RacingCameraRig.rhythm()` (une image sur deux au-delà de 60 m,
  sur quatre derrière les caméras) ; une seule requête réutilisée pour les rayons. Peu de gain ici, où le GPU limite. Huit pas de physique
  par image au plus : sous 15 images/s, le jeu ralentit au lieu de s'enliser.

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
  L'objectif est 60 images/s, ou la fréquence de l'écran si elle est plus basse (seuils revus le 2026-12-31, voir « Petites configurations »). Elle ne baissait que si le GPU remplit 80 % de l'image : avant le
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
