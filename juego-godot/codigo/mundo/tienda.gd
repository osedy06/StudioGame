class_name Tienda
extends StaticBody3D
## Tienda de lona de un campamento.

func en(p: Vector3) -> Tienda:
	position = p
	return self


func _ready() -> void:
	collision_layer = Capas.SOLIDO
	collision_mask = 0
	var lona := ShaderMaterial.new()
	lona.shader = load("res://sombreadores/superficie.gdshader")
	lona.set_shader_parameter(&"dibujo", load("res://arte/casas/paja.png"))
	lona.set_shader_parameter(&"relieve", load("res://arte/casas/paja_relieve.png"))
	lona.set_shader_parameter(&"tinte", Color(1.0, 0.72, 0.6))
	var m := Malla.new()
	var A := 1.9
	var L := 3.2
	var H := 2.4
	m.cara(Vector3(-A, 0, 0), Vector3(-A, 0, 0) + Vector3(A, H, 0), Vector3(0, H, -L), Vector3(-A, 0, -L), 0, 1, 1, 0)
	m.cara(Vector3(-A, 0, -L), Vector3(0, H, -L), Vector3(0, H, 0), Vector3(-A, 0, 0), 0, 1, 1, 0)
	m.cara(Vector3(A, 0, 0), Vector3(A, 0, -L), Vector3(0, H, -L), Vector3(0, H, 0), 0, 1, 1, 0)
	m.cara(Vector3(0, H, 0), Vector3(0, H, -L), Vector3(A, 0, -L), Vector3(A, 0, 0), 0, 1, 1, 0)
	var malla := m.terminar(lona)
	m = Malla.new()
	m.caja(Vector3(-0.08, 0, -0.1), Vector3(0.08, H + 0.4, 0.06), Vector2(1.5, 0.27))
	m.terminar(load("res://materiales/tabla.tres"), malla)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	add_child(mi)
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(3.2, 2.2, L)
	c.shape = b
	c.position = Vector3(0, 1.1, -L / 2)
	add_child(c)
