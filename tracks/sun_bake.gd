class_name SunBake
extends Resource
## Ombres calculées d'un circuit (voir SunShade).

## Profondeur de la première surface vue du soleil, sur 16 bits.
@export var map: ImageTexture
## Du monde vers la texture : colonne et ligne (texels), profondeur (m).
@export var space: Transform3D
@export var depth: float
## Empreinte du décor au moment du calcul.
@export var footprint: PackedFloat64Array
