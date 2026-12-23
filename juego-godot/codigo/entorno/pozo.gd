@tool
extends StaticBody3D
## Pozo de la plaza: brocal de piedra, agua y tejadillo.


func _ready() -> void:
	collision_layer = Capas.SOLIDO
	collision_mask = 0
	var m := ArrayMesh.new()
	var muro := Malla.new()
	var borde := Malla.new()
	var agua := Malla.new()
	var p := func(i: int, r: float, y: float) -> Vector3: return Vector3(sin(i * TAU / 12) * r, y, cos(i * TAU / 12) * r)
	for i in 12:
		var u := i * 0.19
		muro.cara(p.call(i, 1.0, 0.0), p.call(i + 1, 1.0, 0.0), p.call(i + 1, 1.0, 0.8), p.call(i, 1.0, 0.8), u, 0.5, u + 0.19, 0.0)
		muro.cara(p.call(i + 1, 0.74, 0.2), p.call(i, 0.74, 0.2), p.call(i, 0.74, 0.8), p.call(i + 1, 0.74, 0.8), u, 0.4, u + 0.19, 0.0)
		borde.cara(p.call(i, 1.08, 0.62), p.call(i + 1, 1.08, 0.62), p.call(i + 1, 1.08, 0.88), p.call(i, 1.08, 0.88), u, 1, u + 0.19, 0)
		borde.cara(p.call(i, 1.08, 0.88), p.call(i + 1, 1.08, 0.88), p.call(i + 1, 0.72, 0.88), p.call(i, 0.72, 0.88), u, 1, u + 0.19, 0)
		agua.triangulo(Vector3(0, 0.55, 0), p.call(i, 0.76, 0.55), p.call(i + 1, 0.76, 0.55), Vector2(0.5, 0.5), Vector2(0.5 + sin(i * TAU / 12) * 0.3, 0.5), Vector2(0.5, 0.5 + cos(i * TAU / 12) * 0.3))
	muro.terminar(load("res://materiales/muro.tres"), m)
	borde.terminar(load("res://materiales/borde.tres"), m)
	agua.terminar(load("res://materiales/agua.tres"), m)
	var palos := Malla.new()
	for s: float in [-0.95, 0.95]:
		palos.caja(Vector3(s - 0.08, 0, -0.08), Vector3(s + 0.08, 2.4, 0.08), Vector2(1.5, 0.27))
	palos.terminar(load("res://materiales/tabla.tres"), m)
	var techo := Malla.new()
	for s: float in [-1.0, 1.0]:
		var a := Vector3(-1.2 * s, 1.95, 0.8 * s)
		var b := Vector3(1.2 * s, 1.95, 0.8 * s)
		var c := Vector3(1.2 * s, 2.9, 0)
		var d := Vector3(-1.2 * s, 2.9, 0)
		techo.cara(a, b, c, d, 0, 0.25, 0.4688, 0)
		techo.cara(b, a, d, c, 0, 0.25, 0.4688, 0)
	techo.terminar(load("res://materiales/tejas.tres"), m)
	var malla := MeshInstance3D.new()
	malla.mesh = m
	add_child(malla, false, Node.INTERNAL_MODE_BACK)
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 1.1
	cil.height = 2.6
	forma.shape = cil
	forma.position.y = 1.3
	add_child(forma, false, Node.INTERNAL_MODE_BACK)
