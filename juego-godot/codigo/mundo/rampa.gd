class_name Rampa
extends StaticBody3D
## Cuesta de tierra. El nodo va en el pie; sube hacia -Z (hacia el fondo) y entra un poco en el terreno de arriba.

var ancho := 3.0
var alto := 1.2
var largo := 3.0


func _ready() -> void:
	collision_layer = Capas.SUELO
	collision_mask = 0
	var w := ancho / 2
	var y := alto - 0.01
	var fin := -largo - 0.9
	var m := Malla.new()
	var t := Vector2(5.12, 5.12)
	var L := Vector2(largo, alto).length()
	m.cara(Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(w, y, -largo), Vector3(-w, y, -largo), 0, L / t.y, ancho / t.x, 0)
	m.cara(Vector3(-w, y, -largo), Vector3(w, y, -largo), Vector3(w, y, fin), Vector3(-w, y, fin), 0, 0.9 / t.y, ancho / t.x, 0)
	var malla := m.terminar(_tierra("tierra"))
	m = Malla.new()
	m.triangulo(Vector3(w, 0, 0), Vector3(w, 0, -largo), Vector3(w, y, -largo), Vector2(0, y / 1.35), Vector2(largo / 1.5, y / 1.35), Vector2(largo / 1.5, 0))
	m.triangulo(Vector3(-w, 0, -largo), Vector3(-w, 0, 0), Vector3(-w, y, -largo), Vector2(largo / 1.5, y / 1.35), Vector2(0, y / 1.35), Vector2(largo / 1.5, 0))
	m.terminar(_tierra("acantilado"), malla)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	add_child(mi)
	var forma := CollisionShape3D.new()
	var c := ConvexPolygonShape3D.new()
	var p := PackedVector3Array()
	for s: float in [-w, w]:
		p.append_array([Vector3(s, 0, 0), Vector3(s, -0.5, 0), Vector3(s, y, -largo), Vector3(s, y, fin), Vector3(s, -0.5, fin)])
	c.points = p
	forma.shape = c
	add_child(forma)


static func _tierra(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/superficie.gdshader")
	m.set_shader_parameter(&"dibujo", load("res://arte/suelo/%s.png" % n))
	m.set_shader_parameter(&"relieve", load("res://arte/suelo/%s_relieve.png" % n))
	return m
