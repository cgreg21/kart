# Kart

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

De 2 à 4 joueurs sur le même écran : « Multijoueur local » dans le menu principal.

1. Chacun appuie sur A (manette) ou Entrée (clavier) pour entrer. Un seul joueur peut prendre le clavier.
2. Gauche et droite changent de kart, A ou Entrée valide, B ou Échap annule puis quitte.
3. Quand tout le monde est prêt, choisir course ou Grand Prix, la difficulté, puis le circuit ou la coupe.

À deux, l'écran est coupé côte à côte ; à trois ou quatre, en quarts. À trois, le quart libre montre la carte et les places.
Les adversaires complètent la grille jusqu'à 12 karts. La course se termine quand tous les joueurs sont arrivés.
Une manette débranchée met la partie en pause. Ces courses ne sont pas ajoutées à `results.jsonl`.

## Affichage en course

Tour et temps en haut à gauche, objets en haut au centre (l'anneau bleu est la durée de la Bulle), carte en haut à droite, place en bas
à gauche, vitesse en bas à droite. Autour du compteur, trois arcs montrent la charge du dérapage : bleu, orange, violet.

## Karts

| Kart | Caractère | Vitesse | Accélération | Poids | Maniabilité | Mini-turbo |
|---|---|---|---|---|---|---|
| K-01 Classic | Équilibré, conduit par Niko | 10 | 10 | 10 | 10 | 10 |
| Flèche | Kart-fusée rapide, lent à relancer | 15 | 5 | 11 | 6 | 6 |
| K-03 Volt | Très vif, léger, lent en ligne droite, conduit par Zap | 6 | 18 | 3 | 17 | 14 |
| Mastoc | Lourd et rapide, tourne large | 15 | 8 | 19 | 5 | 8 |
| Rafale | Faite pour le dérapage | 9 | 9 | 8 | 13 | 17 |
| Dune | Tout-terrain qui se relance bien | 10 | 15 | 14 | 11 | 9 |

Niveaux de 1 à 20. Le dernier kart, le dernier circuit et la dernière coupe choisis dans le menu sont retenus.

## Objets

Une boîte donne un objet tiré selon la place ; on peut en porter deux.

| Objet | Effet |
|---|---|
| Turbine | Boost d'une seconde, même hors piste |
| Palet | File tout droit et rebondit sur les murs |
| Frelon | Suit la piste jusqu'au kart qui précède |
| Gelée | Piège posé derrière soi |
| Bulle | Encaisse un choc, pendant 8 s au plus |
| Onde | Fait déraper les karts à moins de 10 m, détruit pièges et projectiles |

Chaque course jouée ajoute une ligne à `user://results.jsonl` (place, temps, chocs reçus, images/s). Rien n'est envoyé.

## Difficulté

Facile, Normal ou Difficile, à côté du choix du kart. Les adversaires gardent la même physique et les mêmes objets que le joueur ;
changent leur rythme, leur départ, leur délai pour utiliser un objet, et leur aptitude à voir les pièges. En Facile, ils ne
cherchent pas les boîtes et ignorent les raccourcis.

## Circuits

Quatorze circuits, chacun avec son ciel, sa lumière, ses barrières, sa route, son décor et sa musique.

| Circuit | Coupe | Longueur | Ambiance et figures |
|---|---|---|---|
| Riviera | Vagues | @circuit_one@ | Inspiré du circuit de Monaco : port, montée jusqu'au casino, épingle autour du phare, tunnel, chicane, descente au fond du port dans une cité engloutie, Rascasse ; route au plafond, grand saut, boucle, envol final en deltaplane |
| Lagune | Vagues | @circuit_two@ | Île : plongée dans les coraux, pont suspendu, double boucle, grotte, falaise antigravité, long vol |
| Pontons du lagon | Vagues | @pontons@ | Village sur pilotis au-dessus d'une eau turquoise : planches, deux tremplins, vol. Aucun sol sous la route |
| Port aux cerisiers | Vagues | @cerisiers@ | Port japonais au soleil couchant : cerisiers, torii, pont rouge, vrille, vol |
| Mine de cuivre | Cimes | @mine@ | Vallée alpine : viaduc à wagonnets, falaises et cascades, mur antigravité, vol |
| Postes du ciel | Cimes | @courrier@ | Îles volantes au-dessus d'une mer de nuages : dirigeables, vrille, saut, vol. Aucun sol sous la route |
| Palais de glace | Cimes | @glace@ | Nuit polaire : aurore, château de glace, lacets, vrille, vol, boucle |
| Oasis du soleil | Braises | @oasis@ | Désert au couchant, 98 m de dénivelé : crêtes de sable, plafond autour d'un cadran solaire géant, bassin aux lotus, saut au-dessus des cascades, rempart antigravité, souk couvert |
| Serre carnivore | Braises | @serre@ | Serre victorienne envahie de plantes carnivores : viaduc de fer, vrille, saut |
| Fonderie | Braises | @fonderie@ | Usine dans un volcan : saut de lave, pont métallique, vrille, vol |
| Port pirate | Braises | @pirates@ | Port sous l'orage : conteneurs, galions, coque antigravité, saut, vol |
| Néopolis | Minuit | @neopolis@ | Mégalopole de néons la nuit : viaduc, tube antigravité, grand vol |
| Cathédrale | Minuit | @cathedrale@ | Cathédrale hantée au clair de lune : vitraux, rosace en boucle, grand orgue antigravité |
| Station abyssale | Minuit | @station@ | Base sous-marine : tunnel de verre, coraux lumineux, raies, boucle, vrille |

Sur un tremplin, appuyer sur dérapage au moment de décoller fait une figure et donne un boost à l'atterrissage, ou à l'ouverture de
l'aile avant un vol. Un panneau lumineux orange annonce un tremplin, bleu un vol, cyan une zone antigravité.
Touché par un objet, le kart s'arrête net et reste immobile 1,5 s.
Sous l'eau, la vitesse de pointe ne change pas : le kart répond plus mollement, adhère moins et retombe plus lentement. Une hélice et deux
ailerons se déplient ; un sillage n'apparaît qu'une fois le kart entièrement immergé.

## Aspiration

Rester 0,9 s juste derrière un kart (2 à 14 m) fait apparaître des filets d'air, puis donne un petit boost d'une seconde.

## Le pilote

Mains et épaules suivent le volant ; la force centrifuge pousse le corps, la tête et la queue de Niko vers l'extérieur du virage.
Le pilote lève les bras sur une figure et à l'arrivée, lance ses objets, brandit les poings quand il touche quelqu'un, foudroie du regard
le kart qui le heurte, se débat quand il est touché, flotte un peu en antigravité et sous l'eau, où Niko baisse ses lunettes.
Niko a aussi un visage animé : il cligne des yeux, regarde vers le virage, se concentre en dérapage, jubile au boost, grimace au choc,
s'étonne en antigravité et retient son souffle sous l'eau.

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
| Préréglage | Bas, Moyen, Élevé, Ultra ; « Personnalisé » dès qu'un réglage s'en écarte | Élevé |
| Résolution | Écran, 1440p, 1080p, 900p, 720p : toute l'image, interface comprise | 1080p |
| Netteté de la 3D | Fluide (720 lignes), Équilibrée (810), Nette (900), Très nette (1080), Maximale : la 3D seule | Nette |
| Résolution adaptative | Non, Oui : la 3D perd en netteté, jusqu'à 65 %, quand le GPU ne suit pas | Oui |
| Anticrénelage | Non, FXAA, SMAA, MSAA 2x, MSAA 4x | MSAA 2x |
| Ombres | Non, Basses, Moyennes, Élevées | Moyennes |
| Halo lumineux | Non, Léger, Fort | Léger |
| Flou de mouvement | Non, Léger, Fort : le décor file, le kart reste net | Léger |
| Flou du lointain | Non, Léger, Fort | Non |
| Couleurs | Naturelles, Vives | Naturelles |
| Synchro verticale, images/s | Non, Oui | Oui, Non |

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
