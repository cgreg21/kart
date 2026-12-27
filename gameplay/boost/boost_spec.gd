class_name BoostSpec
extends Resource
## Description d'un boost. Les paramètres sont relatifs à la vitesse maximale du kart.

enum Kind { START, MINI_TURBO, PAD, TRICK, SLIPSTREAM, ITEM, ANTIGRAVITY }

@export var kind: Kind = Kind.MINI_TURBO
@export var color: Color = Color.WHITE
@export_range(0.05, 5.0, 0.01, "suffix:s") var duration: float = 0.5
## Vitesse cible pendant le boost (1.1 = +10 %).
@export_range(1.0, 2.0, 0.005) var speed_multiplier: float = 1.1
## Rapidité avec laquelle la vitesse cible est atteinte.
@export_range(0.5, 20.0, 0.1, "suffix:/s") var acceleration_response: float = 8.0
## Vrai pour les boosts qui annulent le ralentissement hors-piste.
@export var ignores_offroad: bool = false
