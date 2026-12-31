# Wild Rush

<img src="assets/menu/logo.webp" alt="Logo de Wild Rush" width="420">

Prototype de course de karts arcade sous Godot 4.8 (GDScript typé). Priorité actuelle : les sensations de conduite.

## Lancer

```sh
godot --path .          # menu principal
godot --path . res://gameplay/race/race.tscn         # course directe, 3 tours contre 11 IA
godot --path . res://gameplay/race/grand_prix.tscn   # Grand Prix : une coupe, classement par points
godot --path . res://gameplay/race/time_trial.tscn   # contre-la-montre avec fantôme
tools/test.sh           # tests headless, plusieurs minutes
tools/test.sh test_lab  # un seul fichier
FPS=30 tools/test.sh    # même physique, affichage simulé à 30 images/s
godot --path . --fixed-fps 60 --script res://tools/menu_pictures.gd -- portraits   # portraits du menu ; « circuits » pour les photos des circuits (avec écran)
tools/bake_shadows.sh circuit_one   # ombres du décor de Riviera, à relancer quand son décor change (30 s, avec écran)
```

Les scripts utilisent la variable `GODOT` si elle est définie, sinon la commande `godot`.

## Commandes

| Action | Clavier (positions physiques) | Manette (noms Xbox) |
|---|---|---|
| Accélérer | Z ou ↑ | A |
| Freiner, reculer | S ou ↓ | B |
| Direction | Q D ou ← → | Stick gauche, croix ← → |
| Planeur : cabrer, piquer | S ou ↓, A (AZERTY) | Stick gauche vers soi, vers l'avant |
| Saut, dérapage, figure | Espace ou Maj | RB ou RT |
| Utiliser l'objet | E | LB ou LT |
| Regarder derrière ; maintenu, lance le Palet vers l'arrière | C | Y |
| Pause et menu | Échap | Start |
| Menus : choisir, régler, valider, revenir | Flèches, Entrée, Échap, ou souris | Croix ou stick, A, B |
| Couper, rétablir le son | M | Clic du stick droit |
| Appeler Pico, qui repose le kart sur la route ; recommencer en contre-la-montre | R | Back |
| Section suivante, précédente (Physics Lab) | Page ↓, Page ↑ | Croix ↑, ↓ |

Hors du circuit, Pico le macareux vient tout seul : il accroche le kart à son treuil et le repose sur la route, à l'arrêt, en deux secondes. Si tu roules à contresens, il se place devant toi avec un panneau de demi-tour jusqu'à ce que tu te remettes dans le bon sens.

Développement : F1 télémétrie, F2, F3, F4, F7 variantes de vitesse, boost, caméra et accélération, F5 enregistrer, F6 rejouer, F8 pilote automatique.

## Multijoueur local

De 2 à 4 joueurs sur le même écran : « Multijoueur » dans le menu principal.

1. Chacun appuie sur A (manette) ou Entrée (clavier) pour entrer. Un seul joueur peut prendre le clavier.
2. Gauche et droite changent de pilote, A ou Entrée valide, B ou Échap annule puis quitte.
3. Quand tout le monde est prêt, choisir Grand Prix ou course, la cylindrée, puis la coupe ou le circuit.

À deux, l'écran est coupé côte à côte ; à trois ou quatre, en quarts. À trois, le quart libre montre la carte et les places.
Les adversaires complètent la grille jusqu'à 12 karts. La course se termine quand tous les joueurs sont arrivés.
Une manette débranchée met la partie en pause. Ces courses ne sont pas ajoutées à `results.jsonl`.

## Affichage en course

Tour et temps en haut à gauche, objets en haut au centre (les anneaux donnent la durée de la Bulle, de la Comète, du Géant et du Fantôme), carte en haut à droite, place en bas
à gauche, vitesse en bas à droite. Autour du compteur, trois arcs montrent la charge du dérapage : bleu, orange, violet. Toucher un bord la remet à zéro.

## Karts

| Kart (pilote) | Caractère | Vitesse | Accélération | Poids | Maniabilité | Mini-turbo |
|---|---|---|---|---|---|---|
| K-01 Classic (raton laveur) | Équilibré, facile à prendre en main | 10 | 10 | 10 | 10 | 10 |
| Flèche (lapine) | Kart-fusée rapide, lent à relancer | 14 | 8 | 11 | 8 | 8 |
| K-03 Volt (Zap, robot) | Très vif, léger, lent en ligne droite | 7 | 17 | 3 | 15 | 13 |
| Mastoc (bouc) | Lourd et rapide, tourne large | 13 | 10 | 19 | 8 | 9 |
| Rafale (chat) | Faite pour le dérapage | 9 | 10 | 8 | 13 | 16 |
| Dune (fennec) | Tout-terrain qui se relance bien | 11 | 13 | 12 | 11 | 10 |
| Squale (loutre) | Agile et souple dans les virages | 10 | 10 | 8 | 14 | 11 |
| Venin (vipère) | Rapide, mord dans les dérapages | 13 | 8 | 9 | 10 | 13 |
| Grappin (sanglier) | Massif, ne se laisse pas pousser | 12 | 10 | 18 | 8 | 10 |
| Nocturne (chauve-souris) | Léger et précis | 11 | 11 | 6 | 14 | 8 |
| Abysse (crabe) | Lourd, mais démarre et dérape bien | 11 | 12 | 16 | 10 | 11 |
| Escarbille (salamandre) | Très rapide une fois lancée | 15 | 8 | 20 | 7 | 9 |
| Blizzard (hibou) | Élégant, généreux en mini-turbo | 11 | 12 | 9 | 10 | 13 |

Niveaux de 1 à 20. Le kart et son pilote grandissent avec le poids : Zap est le plus petit (84 % du K-01), la locomotive la plus grande (116 %). Les adversaires prennent des karts tous différents, jamais celui du joueur. Le dernier kart, le dernier circuit et la dernière coupe choisis dans le menu sont retenus.

## Objets

Une boîte donne un objet tiré selon la place ; on peut en porter deux. Dans chaque rangée, une double caisse remplit d'un coup les deux emplacements.

| Objet | Effet |
|---|---|
| Turbine | Réacteur accroché à l'arrière : boost d'une seconde, même hors piste |
| Palet | File tout droit et rebondit sur les murs |
| Frelon | Suit la piste jusqu'au kart qui précède |
| Gelée | Piège posé derrière soi |
| Bulle | Encaisse un choc, pendant 8 s au plus ; sa paroi tremble et s'amincit les 2 dernières secondes |
| Onde | Fait déraper les karts à moins de 10 m, détruit pièges et projectiles |
| Trio | Trois palets en orbite : chacun encaisse un choc ou renverse un voisin, et part à l'appui suivant |
| Pétard | Lancé en cloche vers l'avant, ou lâché derrière en regardant en arrière ; explose au contact ou après 2 s, sans épargner personne à 6,5 m |
| Comète | 5 s d'invincibilité et de vitesse, même hors piste ; renverse ceux qu'elle touche |
| Aimant | Tire le kart vers celui qui précède, à moins de 90 m, et freine ce dernier, pendant 2,5 s au plus |
| Orage | Un nuage sur chaque kart de devant, puis la foudre : rapetissé et ralenti pendant 4 s |
| Fantôme | Vole un objet au plus proche et rend intouchable pendant 5 s ; on traverse karts et pièges |
| Boomerang | Renverse tous ceux qu'il croise, à l'aller comme au retour, balaie les pièges et revient en main pour un second lancer ; part en arrière en regardant en arrière |
| Ressort | Bond de près de 3 m par-dessus karts et pièges ; écrase qui se trouve dessous à la retombée, et donne le turbo d'une figure |
| Encre | Un poulpe arrose tous ceux de devant : 5 s de taches sur l'écran du joueur, de zigzags pour l'IA ; un turbo les sèche plus vite |
| Caisse piégée | Fausse caisse violette lâchée derrière ; à l'approche d'un kart elle ouvre la gueule, le renverse et lui croque un objet |
| Géant | Potion de croissance : 6 s d'invulnérabilité, un peu plus de vitesse, et les karts touchés repartent aplatis en galette ; la foudre rend sa taille normale |
| Tornade | Remonte la route plus vite que les karts, choisit la branche la plus fréquentée aux fourches et projette en l'air ceux qu'elle rattrape |
| Givre | La route gèle derrière soi sur une cinquantaine de mètres, pendant 11 s ; qui roule sur ce verglas patine, sans être arrêté. Il fond en une flaque sans effet |
| Échange | Permute les places avec le kart de devant, à moins de 90 m, si les deux sont au sol ; sinon l'objet reste en main |
| Requin | Jaillit de la route, avale le kart et porte le pilote sur son dos pendant 4,5 s, à 180 km/h : on ne fait que se décaler à gauche ou à droite, et il renverse ceux qu'il croise ; au-dessus d'un vide, il attend l'autre bord pour rendre le kart |
| Enclume | Son ombre grandit 1,7 s sur le premier de la course, puis elle tombe là où il allait passer et l'aplatit ; un turbo ou un coup de frein au dernier moment l'esquive |
| Vertige | Des poussins tournent autour des têtes à moins de 26 m : pendant 3,5 s, la gauche et la droite du joueur s'inversent, l'IA titube |
| Piment | Le pilote crache le feu : turbo de 2,4 s, et la route brûle derrière lui pendant 4,5 s ; qui traverse les flammes se brûle et bondit. Le bitume rougeoie encore un peu, sans danger |
| Boule de neige | Dévale la route à contresens et grossit jusqu'à 4 m de large ; renverse ceux qui suivent et éclate au troisième. Un Palet ou un Boomerang la brise |
| Sablier | Ouvre derrière soi, pendant 7 s, un dôme de 11 m où tous les autres roulent à moins de la moitié de leur vitesse, sauf en Comète, Fantôme, Géant ou Requin |

La Bulle, un palet en orbite, la Comète, le Fantôme, le Géant et le Requin protègent aussi de l'encre, du Vertige et de l'Échange. Ils arrêtent la foudre, sauf le Géant, à qui elle rend sa taille.

Chaque course jouée ajoute une ligne à `user://results.jsonl` (place, temps, chocs reçus, images/s). Rien n'est envoyé.

## Cylindrée et difficulté

La cylindrée se choisit juste après l'épreuve. Elle règle la vitesse de tous les karts, le tien compris, et le niveau des adversaires.

| Cylindrée | Vitesse du K-01 | Adversaires | Vainqueur sur Riviera, 3 tours (une course d'IA simulée par cylindrée) |
|---|---|---|---|
| 50cc | 84 km/h | Faciles | 5:52 |
| 100cc | 94 km/h | Normaux | 4:57 |
| 150cc | 104 km/h | Difficiles | 4:27 |
| 200cc | 127 km/h | Difficiles | 3:41 |

Les sauts gardent la même longueur partout ; à 200cc, les virages s'élargissent : il faut lever le pied ou déraper. Le contre-la-montre garde
un record et un fantôme par cylindrée ; ceux d'avant sont ceux de 150cc.

Sous les quatre cylindrées, « Adversaires » impose un niveau : Facile, Normal ou Difficile, au lieu d'Automatique. Les adversaires gardent la même physique et les mêmes objets que le joueur ;
changent leur rythme, leur départ, leur délai pour utiliser un objet, et leur aptitude à voir les pièges. En Facile, ils ne
cherchent pas les boîtes et ignorent les raccourcis.

## Circuits

Quatorze circuits, chacun avec son ciel, sa lumière, ses barrières, sa route, son décor et sa musique.

| Circuit | Coupe | Longueur | Ambiance et figures |
|---|---|---|---|
| Riviera | Vagues | 2687 m | Inspiré du circuit de Monaco : port, montée jusqu'au casino, épingle autour du phare, tunnel, chicane, descente au fond du port dans une cité engloutie, Rascasse ; route au plafond, grand saut, boucle, envol final en deltaplane |
| Lagune | Vagues | 2105 m | Île : plongée dans les coraux, pont suspendu, double boucle, grotte, falaise antigravité, long vol |
| Pontons du lagon | Vagues | 2211 m | Village sur pilotis au-dessus d'une eau turquoise : planches, deux tremplins, vol. Aucun sol sous la route |
| Port aux cerisiers | Vagues | 2349 m | Port japonais au soleil couchant : cerisiers, torii, pont rouge, vrille, vol |
| Mine de cuivre | Cimes | 2116 m | Vallée alpine : viaduc à wagonnets, falaises et cascades, mur antigravité, vol |
| Postes du ciel | Cimes | 2051 m | Îles volantes au-dessus d'une mer de nuages : dirigeables, vrille, saut, vol. Aucun sol sous la route |
| Palais de glace | Cimes | 2129 m | Nuit polaire : aurore, château de glace, lacets, vrille, vol, boucle |
| Oasis du soleil | Braises | 2281 m | Désert au couchant, 98 m de dénivelé : crêtes de sable, plafond autour d'un cadran solaire géant, bassin aux lotus, saut au-dessus des cascades, rempart antigravité, souk couvert |
| Serre carnivore | Braises | 2107 m | Serre victorienne envahie de plantes carnivores : viaduc de fer, vrille, saut |
| Fonderie | Braises | 2135 m | Usine dans un volcan : saut de lave, pont métallique, vrille, vol |
| Port pirate | Braises | 2136 m | Port sous l'orage : conteneurs, galions, coque antigravité, saut, vol |
| Néopolis | Minuit | 2062 m | Mégalopole de néons la nuit : viaduc, tube antigravité, grand vol |
| Cathédrale | Minuit | 2310 m | Cathédrale hantée au clair de lune : vitraux, rosace en boucle, grand orgue antigravité |
| Station abyssale | Minuit | 2185 m | Base sous-marine : tunnel de verre, coraux lumineux, raies, boucle, vrille |

Sur un tremplin, appuyer sur dérapage au moment de décoller fait une figure et donne un boost à l'atterrissage, ou à l'ouverture de
l'aile avant un vol. Chaque pilote en enchaîne trois : toupie, tonneau, salto avant ou arrière, coup de l'arrière, kart couché ; la direction en
choisit le côté. Un panneau lumineux orange annonce un tremplin, bleu un vol, cyan une zone antigravité.
Touché par un objet, le kart culbute (saltos, tonneaux d'un côté ou de l'autre), s'arrête net et reste immobile 1,5 s.
Sous l'eau, la vitesse de pointe ne change pas : le kart répond plus mollement, adhère moins et retombe plus lentement. Une hélice et deux
ailerons se déplient ; un sillage n'apparaît qu'une fois le kart entièrement immergé.

## Aspiration

Rester 0,9 s juste derrière un kart (2 à 14 m) fait couler des filets d'air bleutés autour du kart, plus nombreux et plus rapides à mesure que la charge monte. Pleine, elle donne un petit boost d'une seconde : un anneau d'air balaie le kart et les filets deviennent dorés.

## Le pilote

Mains et épaules suivent le volant ; la force centrifuge pousse le corps, la tête et la queue du pilote vers l'extérieur du virage.
Le pilote se soulève de son siège dans les sauts et s'y tasse à la réception. Il réagit aux figures et à l'arrivée, foudroie du regard le kart qui le heurte, se débat quand il est touché, flotte un peu en antigravité et sous l'eau.
Le visage de Zap, dessiné sur sa visière, change avec la course : concentré en dérapage, ravi au boost, grimaçant au choc.

Chaque personnage a son tempérament, une manie qui le prend en ligne droite et sur la grille, et un geste signature quand il touche quelqu'un,
finit dans la première moitié ou se présente au menu ; sinon, il boude, à sa façon aussi.

Chaque objet a son geste, que la caisse accompagne d'un contrecoup : Palet lancé du revers, Frelon envoyé le bras tendu, Gelée jetée par-dessus
l'épaule, Bulle dessinée à deux bras, Onde frappée des deux poings, Turbine encaissée arc-bouté, Aimant tiré comme une corde, Orage appelé du poing, Fantôme mimé,
poulpe pressé à deux mains, bras au ciel sur le Ressort, potion bue d'un trait, air brassé pour la Tornade,
poing levé pour l'Enclume, bras en moulinet pour le Vertige,
piment croqué puis mains en éventail, Boule de neige basculée par-dessus la tête, Sablier retourné d'un tour de poignets ;
la Comète déclenche le geste signature du pilote. Le geste ne retarde jamais l'objet.

| Pilote | Port | Manie | Geste signature |
|---|---|---|---|
| Raton laveur | coups d'œil sournois, queue vive | se frotte les mains | poings au ciel, puis savoure son coup |
| Lapine | sautille, oreilles au vent | tambourine sur le volant | bondit en agitant les bras |
| Zap | gestes par crans, bugue quand on le cogne | tour d'horizon complet de la tête | danse du robot |
| Bouc | un roc ; baisse les cornes au boost | coup de cornes | se frappe la poitrine, lève lentement le poing |
| Chat | affalé, longue queue lente | se lèche la patte | petit salut, puis pattes derrière la tête |
| Fennec | pile électrique, oreilles indépendantes | patte en visière | moulinets des deux bras |
| Loutre | ondule | tambour sur le ventre | nage le crawl |
| Vipère | tête qui ondule, langue qui darde | balancement hypnotique | bras en serpents, puis elle frappe |
| Sanglier | vibre avec son moteur | s'ébroue | poing dans la paume, puis les muscles |
| Chauve-souris | ailes qui battent | regard par-dessus la manche | se cache, éclate de rire, fait la révérence |
| Crabe | un œil de chaque côté | claque des pinces | danse, castagnettes en l'air |
| Salamandre | gestes saccadés de lézard | tire la corde du sifflet | imite les bielles, puis siffle |
| Hibou | tête toujours droite | regarde dans son dos sans bouger le buste | salut militaire, puis bat des ailes |

| Pilote | Figures | Attaque bien à lui |
|---|---|---|
| Raton laveur | coup de l'arrière, toupie, salto arrière | glisse sa Gelée en douce, en regardant ailleurs |
| Lapine | salto avant, toupie, salto arrière | lance à deux mains, en sautant |
| Zap | toupie (deux tours de tête), kart couché, tonneau | bras de catapulte, antennes qui clignotent |
| Bouc | kart couché, salto avant, coup de l'arrière | envoie le Palet d'un coup de cornes |
| Chat | tonneau, kart couché, toupie | une pichenette, sans regarder ; pousse la Gelée du bord |
| Fennec | salto arrière, toupie, tonneau | fait tourner son bras avant de lâcher |
| Loutre | tonneau, salto avant en plongeon, toupie | Palet en ricochet, souffle sa Bulle |
| Vipère | tonneau, coup de l'arrière, kart couché | se détend comme pour mordre, langue sortie |
| Sanglier | salto arrière, coup de l'arrière, kart couché | cogne trois fois pour l'Onde |
| Chauve-souris | salto arrière, kart couché, tonneau | lâche le Frelon d'un revers de manche, ailes ouvertes |
| Crabe | tonneau, coup de l'arrière, toupie | catapulte des deux pinces |
| Salamandre | coup de l'arrière, salto arrière, toupie | pelletée de charbon ; siffle à la Turbine |
| Hibou | kart couché, toupie au garde-à-vous, salto arrière | un grand battement d'ailes pour l'Onde |

## Raccourcis

Deux chemins de terre sur Riviera et Lagune, signalés par une pancarte en bois à flèche jaune. La terre freine : sans boost, on n'y gagne
rien ; avec une Turbine, 0,3 à 0,8 s. L'IA les prend quand elle a une Turbine.
Sur Oasis du soleil, une paroi antigravité coupe à travers le bassin : plus courte, plus étroite, à peine plus rapide.

## Grand Prix

Quatre coupes de trois ou quatre circuits : Vagues, Cimes, Braises, Minuit. Le joueur part dernier à la première manche, puis à la place de son arrivée précédente. Barème : 15, 12, 10, 9, 8… 1 point.
Quitter la scène abandonne le Grand Prix en cours.

## Contre-la-montre

Trois tours seul, avec trois Turbines et sans boîtes. Le meilleur trajet de chaque circuit est gardé dans `user://ghosts` et rejoué en fantôme
au prochain essai ; l'écart en secondes s'affiche en bas à gauche. Supprimer le fichier efface le record.

## Options

Volumes (général, musique, moteurs, effets), plein écran et « Graphismes avancés », depuis le menu principal ou la pause. Chaque réglage
s'applique aussitôt et est gardé dans `user://settings.cfg` ; supprimer ce fichier rétablit les valeurs d'origine.

| Graphismes avancés | Choix | Par défaut |
|---|---|---|
| Préréglage | Très bas, Bas, Moyen, Élevé, Ultra ; « Personnalisé » dès qu'un réglage s'en écarte | Selon la carte graphique |
| Résolution | Écran, 1440p, 1080p, 900p, 720p : toute l'image, interface comprise | 1080p |
| Netteté de la 3D | Très fluide (540 lignes), Fluide (720), Équilibrée (810), Nette (900), Très nette (1080), Maximale : la 3D seule | Nette |
| Résolution adaptative | Non, Oui : quand le GPU ne suit pas, la 3D perd en netteté, jusqu'à 50 à 65 % selon sa finesse, puis le flou de mouvement s'efface | Oui |
| Anticrénelage | Non, FXAA, SMAA, MSAA 2x, MSAA 4x | MSAA 2x |
| Ombres | Non, Basses, Moyennes, Élevées | Moyennes |
| Halo lumineux | Non, Léger, Fort | Léger |
| Flou de mouvement | Non, Léger, Fort : le décor file, le kart reste net | Léger |
| Flou du lointain | Non, Léger, Fort | Non |
| Couleurs | Naturelles, Vives | Naturelles |
| Détails | Allégés (herbe moins loin, modèles simplifiés plus tôt, aucun effet plein écran hors de l'eau), Complets | Complets |
| Synchro verticale, images/s | Non, Oui | Oui, Non |

Au premier lancement, un GPU intégré reçoit « Bas », une carte dédiée « Élevé », une machine sans GPU « Très bas » ; les valeurs par défaut du tableau
sont celles d'« Élevé ». Sur une petite configuration : « Bas » ou « Très bas », et la résolution « Écran » à éviter sur un écran très fin.

## Sons et musique

Les sons sont synthétisés par `tools/make_sounds.gd` ; aucun ne vient d'un autre jeu. Pour en remplacer un, déposer un WAV du même nom
dans `resources/sounds` et ne plus relancer l'outil, qui l'écraserait.

Les musiques sont des thèmes originaux, composés et synthétisés par `tools/make_music.py` et `tools/songs.py` (Python avec numpy, et ffmpeg) dans
`resources/music` : menu, un thème par circuit et tableau d'arrivée. En course, des percussions s'ajoutent quand le joueur mène ; au dernier
tour, le thème reprend 1,2 fois plus vite et un demi-ton plus haut ; sous l'eau, il est étouffé ; en pause, il baisse.

## Documentation

- [Architecture et modèle physique](docs/ARCHITECTURE.md)
- [Référence et provenance des valeurs](docs/REFERENCE_MK8DX.md)
- [Roadmap](docs/ROADMAP.md)

## Licence

[0BSD](LICENSE) : utilisation, modification et redistribution libres, sans condition, pour le code comme pour les modèles, les sons et les musiques.

La police Grandstander garde sa propre licence, la SIL Open Font License 1.1 (`assets/polices/OFL.txt`).
