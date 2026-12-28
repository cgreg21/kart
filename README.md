# Kart

Prototype de course de karts arcade sous Godot 4.8 (GDScript typé). Priorité actuelle : les sensations de conduite.

## Lancer

```sh
godot --path .          # jouer dans le Physics Lab (F9 : basculer vers la course)
godot --path . res://gameplay/race/race.tscn   # course directe, 3 tours contre 11 IA
tools/test.sh           # tests headless, environ 10 s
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
| Regarder derrière | C | Y |
| Pause | Échap | Start |
| Replacer le kart | R | Back |
| Section suivante, précédente | Page ↓, Page ↑ | Croix ↑, ↓ |

Développement : F1 télémétrie, F2, F3, F4, F7 variantes de vitesse, boost, caméra et accélération, F5 enregistrer, F6 rejouer, F8 pilote automatique.
L'action `use_item` est déjà mappée mais n'a pas encore d'effet.

## Documentation

- [Architecture et modèle physique](docs/ARCHITECTURE.md)
- [Référence et provenance des valeurs](docs/REFERENCE_MK8DX.md)
- [Roadmap](docs/ROADMAP.md)
