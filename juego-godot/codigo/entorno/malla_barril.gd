@tool
extends MeshInstance3D
## Barril torneado: un perfil que da la vuelta completa.

@export var material: Material


func _ready() -> void:
	var perfil := [Vector2(0.001, 0), Vector2(0.3, 0), Vector2(0.37, 0.25), Vector2(0.4, 0.48), Vector2(0.37, 0.71), Vector2(0.3, 0.96), Vector2(0.27, 0.96), Vector2(0.27, 0.9), Vector2(0.001, 0.9)]
	var m := Malla.new()
	for i in 14:
		var a := i * TAU / 14
		var b := (i + 1) * TAU / 14
		for j in perfil.size() - 1:
			var p: Vector2 = perfil[j]
			var q: Vector2 = perfil[j + 1]
			var v0 := 1.0 - p.y if j < 5 else 0.5
			var v1 := 1.0 - q.y if j < 5 else 0.3
			m.cara(Vector3(sin(a) * p.x, p.y, cos(a) * p.x), Vector3(sin(b) * p.x, p.y, cos(b) * p.x), Vector3(sin(b) * q.x, q.y, cos(b) * q.x), Vector3(sin(a) * q.x, q.y, cos(a) * q.x), i / 14.0, v0, (i + 1) / 14.0, v1)
	mesh = m.terminar(material)
