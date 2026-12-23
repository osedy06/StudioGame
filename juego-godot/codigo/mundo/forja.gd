class_name Forja
extends StaticBody3D
## La forja de Bruno: un cobertizo de postes con tejado, el horno de piedra, el yunque y la pila de agua.

var _luz := OmniLight3D.new()
var _t := 0.0


func en(p: Vector3) -> Forja:
	position = p
	return self


func _ready() -> void:
	collision_layer = Capas.SOLIDO
	collision_mask = 0
	var madera: Material = load("res://materiales/tabla.tres")
	var muro: Material = load("res://materiales/muro.tres")
	var losa: Material = load("res://materiales/losa.tres")
	var tm := Vector2(1.5, 0.27)
	var tp := Vector2(2.818, 1.523)
	var m := Malla.new()
	for x: float in [-3.2, 3.2]:
		for z: float in [-2.9, 0.6]:
			m.caja(Vector3(x - 0.14, 0, z - 0.14), Vector3(x + 0.14, 3.0 if z > 0 else 3.9, z + 0.14), tm)
			_choque(Vector3(x, 1.5, z), Vector3(0.3, 3, 0.3))
	m.caja(Vector3(-3.4, 2.9, 0.46), Vector3(3.4, 3.14, 0.74), tm)
	m.caja(Vector3(0.9, 0, -0.35), Vector3(1.5, 0.55, 0.15), tm)
	var malla := m.terminar(madera)
	m = Malla.new()
	m.caja(Vector3(-2.9, 0, -2.9), Vector3(-0.3, 1.05, -1.5), tp)
	m.caja(Vector3(-2.9, 1.05, -2.9), Vector3(-2.5, 2.1, -1.5), tp)
	m.caja(Vector3(-0.7, 1.05, -2.9), Vector3(-0.3, 2.1, -1.5), tp)
	m.caja(Vector3(-2.9, 2.1, -2.9), Vector3(-0.3, 2.6, -1.5), tp)
	m.caja(Vector3(-2.2, 2.6, -2.8), Vector3(-1.0, 5.6, -1.8), tp)
	m.caja(Vector3(-3.3, 0, -3.1), Vector3(3.3, 2.4, -2.9), tp)
	m.terminar(muro, malla)
	m = Malla.new()
	m.caja(Vector3(0.75, 0.55, -0.4), Vector3(1.75, 0.85, 0.2), Vector2(2.818, 0.45))
	m.caja(Vector3(1.9, 0, -2.4), Vector3(2.9, 0.8, -1.4), Vector2(2.818, 0.45))
	m.terminar(losa, malla)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	add_child(mi)
	_choque(Vector3(-1.6, 1.3, -2.2), Vector3(2.6, 2.6, 1.5))
	_choque(Vector3(1.25, 0.6, -0.1), Vector3(1.0, 1.2, 0.6))
	_choque(Vector3(2.4, 0.6, -1.9), Vector3(1.0, 1.2, 1.0))
	_choque(Vector3(0, 1.2, -3.0), Vector3(6.6, 2.4, 0.3))
	# tejado de una sola agua, que deja ver el interior desde la cámara
	var t := ShaderMaterial.new()
	t.shader = load("res://sombreadores/superficie.gdshader")
	t.set_shader_parameter(&"dibujo", load("res://arte/casas/pizarra.png"))
	if ResourceLoader.exists("res://arte/casas/pizarra_relieve.png"):
		t.set_shader_parameter(&"relieve", load("res://arte/casas/pizarra_relieve.png"))
	m = Malla.new()
	m.cara(Vector3(-3.8, 3.3, -1.0), Vector3(3.8, 3.3, -1.0), Vector3(3.8, 4.5, -3.4), Vector3(-3.8, 4.5, -3.4), 0, 0.75, 1.36, 0)
	m.cara(Vector3(3.8, 3.2, -1.0), Vector3(-3.8, 3.2, -1.0), Vector3(-3.8, 4.4, -3.4), Vector3(3.8, 4.4, -3.4), 0, 0.75, 1.36, 0)
	var techo := MeshInstance3D.new()
	techo.mesh = m.terminar(t)
	add_child(techo)
	var brasas := MeshInstance3D.new()
	var c := BoxMesh.new()
	c.size = Vector3(1.7, 0.2, 1.0)
	var mb := StandardMaterial3D.new()
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.albedo_color = Color(2.4, 0.8, 0.18)
	c.material = mb
	brasas.mesh = c
	brasas.position = Vector3(-1.6, 1.12, -2.0)
	add_child(brasas)
	_luz.light_color = Color(1, 0.5, 0.2)
	_luz.omni_range = 8.0
	_luz.light_specular = 0.0
	_luz.position = Vector3(-1.6, 1.7, -0.9)
	add_child(_luz)


func _choque(centro: Vector3, tam: Vector3) -> void:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	f.position = centro
	add_child(f)


func _process(delta: float) -> void:
	_t += delta
	_luz.light_energy = 2.6 + 0.5 * sin(_t * 9.0) + 0.3 * sin(_t * 23.0)
	if fmod(_t, 0.35) < delta:
		Efectos.chispas(global_position + Vector3(-1.6, 1.3, -1.6), 2, Color(1, 0.55, 0.15), 2.4)
