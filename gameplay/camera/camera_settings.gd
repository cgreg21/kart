class_name CameraSettings
extends Resource
## Profil de caméra. Cadrage et effet des boosts mesurés sur vidéo, le reste estimé (docs/REFERENCE_MK8DX.md).

@export_group("Cadrage")
@export_range(1.0, 15.0, 0.05, "suffix:m") var distance: float = 4.9
@export_range(0.0, 8.0, 0.05, "suffix:m") var height: float = 2.45
## Point visé : hauteur au-dessus du kart et avance sur la trajectoire.
@export_range(0.0, 4.0, 0.05, "suffix:m") var look_height: float = 1.05
@export_range(0.0, 15.0, 0.1, "suffix:m") var look_ahead: float = 3.0
@export_range(30.0, 110.0, 0.5, "suffix:°") var fov: float = 62.0
## Supplément à deux joueurs : chaque vue est plus haute que large, le champ horizontal en souffrirait.
@export_range(0.0, 30.0, 0.5, "suffix:°") var narrow_fov: float = 10.0

@export_group("Orientation")
## 0 = suit la trajectoire réelle, 1 = suit le nez du kart.
@export_range(0.0, 1.0, 0.01) var chassis_influence: float = 0.12
@export_range(0.5, 30.0, 0.1, "suffix:/s") var yaw_response: float = 12.0
@export_range(0.5, 30.0, 0.1, "suffix:/s") var up_response: float = 10.0
## Décalage latéral du point visé vers l'intérieur du virage.
@export_range(0.0, 5.0, 0.05, "suffix:m") var steer_anticipation: float = 0.35
@export_range(0.0, 5.0, 0.05, "suffix:m") var drift_anticipation: float = 1.1
@export_range(0.5, 20.0, 0.1, "suffix:/s") var anticipation_response: float = 7.0
@export_range(0.0, 15.0, 0.1, "suffix:°") var drift_roll: float = 1.8

@export_group("Vertical")
@export_range(0.5, 40.0, 0.1, "suffix:/s") var ground_vertical_response: float = 16.0
@export_range(0.5, 40.0, 0.1, "suffix:/s") var air_vertical_response: float = 6.0
@export_range(0.0, 5.0, 0.05, "suffix:m") var max_vertical_lag: float = 1.3

@export_group("Vitesse et boost")
## Élargissement à pleine vitesse normale, puis supplément pendant un boost.
@export_range(0.0, 30.0, 0.5, "suffix:°") var speed_fov: float = 0.0
@export_range(0.0, 40.0, 0.5, "suffix:°") var boost_fov: float = 7.0
@export_range(-3.0, 5.0, 0.05, "suffix:m") var boost_distance: float = 0.25
@export_range(0.5, 30.0, 0.1, "suffix:/s") var boost_attack: float = 8.0
@export_range(0.5, 30.0, 0.1, "suffix:/s") var boost_release: float = 2.4

@export_group("Vol plané")
@export_range(-3.0, 6.0, 0.05, "suffix:m") var glide_distance: float = 0.3
@export_range(-3.0, 6.0, 0.05, "suffix:m") var glide_height: float = 0.2
@export_range(0.5, 20.0, 0.1, "suffix:/s") var glide_response: float = 3.0

@export_group("Sauvetage")
## Recul et hauteur en plus quand Pico porte le kart : on les voit tous les deux.
@export_range(0.0, 10.0, 0.05, "suffix:m") var rescue_distance: float = 3.0
@export_range(-3.0, 6.0, 0.05, "suffix:m") var rescue_height: float = 0.3
## Point visé, relevé vers Pico.
@export_range(0.0, 5.0, 0.05, "suffix:m") var rescue_look: float = 1.25
## Recul gardé malgré les obstacles.
@export_range(0.0, 10.0, 0.05, "suffix:m") var rescue_clearance: float = 6.0
@export_range(0.5, 20.0, 0.1, "suffix:/s") var rescue_response: float = 9.0

@export_group("Obstacles")
@export_range(0.05, 1.0, 0.01, "suffix:m") var obstacle_margin: float = 0.3
@export_range(0.5, 20.0, 0.1, "suffix:/s") var obstacle_release: float = 4.0
