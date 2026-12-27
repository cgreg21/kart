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

## Remplacer le kart provisoire

`KartVisuals` construit des primitives et ne fait que lire le contrôleur. Un modèle GLB (avant vers -Z, origine au sol,
quatre roues séparées) peut le remplacer sans toucher au gameplay.
