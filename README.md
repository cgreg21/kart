# Kart

Prototype de course de karts arcade sous Godot 4.8 (GDScript typé). Priorité actuelle : les sensations de conduite.

## Lancer

```sh
godot --path .          # menu principal
godot --path . res://gameplay/race/race.tscn         # course directe, 3 tours contre 11 IA
godot --path . res://gameplay/race/grand_prix.tscn   # Grand Prix : tous les circuits, classement par points
godot --path . res://gameplay/race/time_trial.tscn   # contre-la-montre avec fantôme
tools/test.sh           # tests headless, environ 1 min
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
| Replacer le kart ; recommencer en contre-la-montre | R | Back |
| Section suivante, précédente (Physics Lab) | Page ↓, Page ↑ | Croix ↑, ↓ |

Développement : F1 télémétrie, F2, F3, F4, F7 variantes de vitesse, boost, caméra et accélération, F5 enregistrer, F6 rejouer, F8 pilote automatique.

## Affichage en course

Tour et temps en haut à gauche, objets en haut au centre (l'anneau bleu est la durée de la Bulle), carte en haut à droite, place en bas
à gauche, vitesse en bas à droite. Autour du compteur, trois arcs montrent la charge du dérapage : bleu, orange, violet.

## Karts

| Kart | Caractère | Vitesse | Accélération | Poids | Maniabilité | Mini-turbo |
|---|---|---|---|---|---|---|
| K-01 Classic | Équilibré, conduit par Niko | 10 | 10 | 10 | 10 | 10 |
| Flèche | Monoplace rapide, lente à relancer | 15 | 5 | 11 | 6 | 6 |
| Puce | Très vive, légère, lente en ligne droite | 6 | 18 | 3 | 17 | 14 |
| Mastoc | Lourd et rapide, tourne large | 15 | 8 | 19 | 5 | 8 |
| Rafale | Faite pour le dérapage | 9 | 9 | 8 | 13 | 17 |
| Dune | Tout-terrain qui se relance bien | 10 | 15 | 14 | 11 | 9 |

Niveaux de 1 à 20. Le dernier kart et le dernier circuit choisis dans le menu sont retenus.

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

- **Circuit 1**, côte méditerranéenne, 2,2 km : village et port, aqueducs fleuris, tunnel sous une colline, pont de pierre sur un lac, deux sauts, mur antigravité prolongé en vrille, vol plané, passage sous
  le même lac, boucle verticale avant l'arrivée.
- **Lagune**, île, 2,1 km : plongée entre les coraux, pont suspendu, tremplin, double boucle, grotte, falaise antigravité, grand saut, vrille, long vol
  au-dessus du sable.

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

Deux chemins de terre par circuit, signalés par une pancarte en bois à flèche jaune. La terre freine : sans boost, on n'y gagne
rien ; avec une Turbine, 0,3 à 0,8 s. L'IA les prend quand elle a une Turbine.

## Grand Prix

Le joueur part dernier à la première manche, puis à la place de son arrivée précédente. Barème : 15, 12, 10, 9, 8… 1 point.
Quitter la scène abandonne le Grand Prix en cours.

## Contre-la-montre

Trois tours seul, avec trois Turbines et sans boîtes. Le meilleur trajet de chaque circuit est gardé dans `user://ghosts` et rejoué en fantôme
au prochain essai ; l'écart en secondes s'affiche en bas à gauche. Supprimer le fichier efface le record.

## Options

Volumes (général, moteurs, effets), plein écran et « Graphismes avancés », depuis le menu principal ou la pause. Chaque réglage
s'applique aussitôt et est gardé dans `user://settings.cfg` ; supprimer ce fichier rétablit les valeurs d'origine.

| Graphismes avancés | Choix | Par défaut |
|---|---|---|
| Préréglage | Bas, Moyen, Élevé, Ultra ; « Personnalisé » dès qu'un réglage s'en écarte | Élevé |
| Résolution | Écran, 1440p, 1080p, 900p, 720p : toute l'image, interface comprise | 1080p |
| Netteté de la 3D | Fluide (720 lignes), Équilibrée (810), Nette (900), Très nette (1080), Maximale : la 3D seule | Nette |
| Anticrénelage | Non, FXAA, SMAA, MSAA 2x, MSAA 4x | MSAA 2x |
| Ombres | Non, Basses, Moyennes, Élevées | Moyennes |
| Halo lumineux | Non, Léger, Fort | Léger |
| Flou de mouvement | Non, Léger, Fort : le décor file, le kart reste net | Léger |
| Flou du lointain | Non, Léger, Fort | Non |
| Couleurs | Naturelles, Vives | Naturelles |
| Synchro verticale, images/s | Non, Oui | Oui, Non |

## Sons

Les sons sont synthétisés par `tools/make_sounds.gd` ; aucun ne vient d'un autre jeu. Pour en remplacer un, déposer un WAV du même nom
dans `resources/sounds` et ne plus relancer l'outil, qui l'écraserait. Il n'y a pas encore de musique.

## Documentation

- [Architecture et modèle physique](docs/ARCHITECTURE.md)
- [Référence et provenance des valeurs](docs/REFERENCE_MK8DX.md)
- [Roadmap](docs/ROADMAP.md)
