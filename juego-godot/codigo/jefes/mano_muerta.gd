class_name ManoMuerta
extends Node3D
## Una mano que sale del suelo e intenta agarrar. Primero se ve el círculo y tiembla la losa; luego brota.

static var _forma: ArrayMesh

var espera := 0.85
var radio := 1.05
var _t := 0.0
var _hecho := false
var _mano := MeshInstance3D.new()


func _ready() -> void:
	add_to_group(&"temporales")
	if not _forma:
		_forma = _modelar()
	_mano.mesh = _forma
	_mano.visible = false
	_mano.rotation.y = Juego.uno_de(0, TAU)
	add_child(_mano)
	Efectos.aviso_circulo(global_position, radio, espera + 0.1)


func _physics_process(delta: float) -> void:
	if not Juego.modo in [Juego.Modo.JUGANDO, Juego.Modo.FIN]:
		return
	_t += delta
	if _t < espera:
		if Juego.azar.randf() < delta * 9.0 * _t / espera:
			Efectos.grava(global_position, 1, 2.0)
		return
	if not _hecho:
		_hecho = true
		_mano.visible = true
		Sonido.tocar("reina_mano", 0.8)
		Juego.sacudir(0.12)
		Efectos.grava(global_position, 10, 4.5)
		Efectos.polvo(global_position, 6, 0.7, 0.6)
	var u := _t - espera
	var k := 1.0 - pow(1.0 - clampf(u / 0.12, 0, 1), 3) if u < 0.75 else 1.0 - smoothstep(0.75, 1.1, u)
	_mano.position.y = -1.75 * (1.0 - k)
	_mano.scale = Vector3(1.0 - 0.25 * smoothstep(0.15, 0.4, u), 1.0, 1.0 - 0.25 * smoothstep(0.15, 0.4, u)) * 1.15
	_mano.rotation.x = sin(_t * 17.0) * 0.06
	var h := Juego.heroe
	if u < 0.22 and is_instance_valid(h):
		var d := h.global_position - global_position
		if Vector2(d.x, d.z).length() < radio and absf(d.y) < 1.4:
			h.recibir_golpe(global_position, 1.0)
	if u > 1.1:
		queue_free()


static func _modelar() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tubo(st, [[Vector3(0, 0, 0), 0.17], [Vector3(0.02, 0.55, 0.02), 0.12], [Vector3(0, 0.95, 0), 0.10], [Vector3(0, 1.08, 0), 0.17], [Vector3(0, 1.28, 0.02), 0.20], [Vector3(0, 1.36, 0.02), 0.12]])
	for i in 4:
		var x := -0.17 + i * 0.113
		var l: float = [0.85, 1.05, 1.0, 0.8][i]
		_tubo(st, [[Vector3(x, 1.27, 0), 0.062], [Vector3(x * 1.7, 1.27 + 0.24 * l, -0.05), 0.056], [Vector3(x * 2.1, 1.27 + 0.44 * l, 0.03), 0.046], [Vector3(x * 2.0, 1.27 + 0.56 * l, 0.17), 0.012]])
	_tubo(st, [[Vector3(0.12, 1.12, 0.03), 0.07], [Vector3(0.33, 1.25, 0.10), 0.058], [Vector3(0.38, 1.42, 0.20), 0.012]])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.50, 0.68, 0.72)
	m.emission_enabled = true
	m.emission = Color(0.10, 0.20, 0.28)
	m.roughness = 1.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var borde := StandardMaterial3D.new()
	borde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	borde.albedo_color = Color(0.016, 0.006, 0.02)
	borde.cull_mode = BaseMaterial3D.CULL_FRONT
	borde.grow = true
	borde.grow_amount = 0.02
	m.next_pass = borde
	var malla := st.commit()
	malla.surface_set_material(0, m)
	return malla


static func _tubo(st: SurfaceTool, puntos: Array) -> void:
	st.set_smooth_group(0)
	for i in puntos.size() - 1:
		var a: Vector3 = puntos[i][0]
		var b: Vector3 = puntos[i + 1][0]
		for j in 7:
			var p := Vector3(cos(j * TAU / 7), 0, sin(j * TAU / 7))
			var q := Vector3(cos((j + 1) * TAU / 7), 0, sin((j + 1) * TAU / 7))
			var ra: float = puntos[i][1]
			var rb: float = puntos[i + 1][1]
			for v: Vector3 in [a + p * ra, a + q * ra, b + p * rb, a + q * ra, b + q * rb, b + p * rb]:
				st.add_vertex(v)
