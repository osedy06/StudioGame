@tool
extends MeshInstance3D
## Caja de madera de 85 cm con el mismo dibujo en las seis caras.

@export var material: Material


func _ready() -> void:
	var m := Malla.new()
	m.caja(Vector3(-0.425, 0, -0.425), Vector3(0.425, 0.85, 0.425), Vector2(0.85, 0.85))
	mesh = m.terminar(material)
