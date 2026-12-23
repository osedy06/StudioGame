class_name ModeloJefe
extends Resource
## Modelo de un jefe listo para usar: malla, huesos y colores. Lo crea codigo/jefes/hornear_jefe.gd.

@export var malla: Mesh
@export var piel: Skin
@export var padres: PackedInt32Array    ## de qué hueso cuelga cada uno; -1 es el primero
@export var material: Material
