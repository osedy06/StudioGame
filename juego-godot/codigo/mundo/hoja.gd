class_name Hoja
extends AnimatableBody3D
## Hoja de nenúfar enorme: aguanta a una persona. Si le dan fuerte, tiembla, se hunde y al rato vuelve a subir.

const RADIO := 1.35
const ALTO := 0.15                       ## lo que asoma del agua

var _t := -1.0
var _cruje := 0.0
var _vuelve := 0.0
var _peso := 0.0
var _casa := Vector3.ZERO
var _dibujo := MeshInstance3D.new()
var _forma := CollisionShape3D.new()
static var _malla: ArrayMesh


func _ready() -> void:
	add_to_group(&"hojas")
	_casa = position
	collision_layer = Capas.SUELO
	collision_mask = 0
	if not _malla:
		_malla = _hacer()
	_dibujo.mesh = _malla
	_dibujo.rotation.y = hash(position) % 628 / 100.0
	add_child(_dibujo)
	var c := CylinderShape3D.new()
	c.radius = RADIO
	c.height = 0.3
	_forma.shape = c
	_forma.position.y = -0.15
	add_child(_forma)


func firme() -> bool:
	return _t < 0.0


## ¿Está este punto sobre la hoja?
func debajo(p: Vector3, margen := 0.0) -> bool:
	return Vector2(p.x - _casa.x, p.z - _casa.z).length() < RADIO + margen


func hundir(cruje: float, vuelve: float) -> void:
	if _t >= 0.0:
		return
	_t = 0.0
	_cruje = cruje
	_vuelve = vuelve
	Sonido.en("suelo_cruje", global_position, 0.8)


func subir() -> void:
	if _t >= 0.0:
		_t = maxf(_t, _cruje + _vuelve)


func _physics_process(delta: float) -> void:
	if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(Juego.heroe):
		return
	if _t < 0.0:
		var pisa := Juego.heroe.is_on_floor() and debajo(Juego.heroe.global_position, 0.2) and absf(Juego.heroe.global_position.y - _casa.y) < 0.4
		_peso = move_toward(_peso, 1.0 if pisa else 0.0, delta * 4.0)
		_dibujo.position.y = -0.05 * _peso
		return
	_t += delta
	if _t < _cruje:
		_dibujo.position = Vector3(sin(_t * 60.0), 0, cos(_t * 47.0)) * 0.06 * (_t / _cruje)
	elif _t < _cruje + _vuelve:
		if not _forma.disabled:
			_forma.disabled = true
			Sonido.en("salpicar", global_position, 0.6)
			Efectos.chispas(global_position, 16, Color(0.5, 0.75, 0.7), 4.0)
		_dibujo.position = Vector3(0, maxf(-2.2, _dibujo.position.y - delta * 2.2), 0)
	else:
		_dibujo.position.y = move_toward(_dibujo.position.y, 0.0, delta * 3.0)
		if _dibujo.position.y >= -0.02:
			_t = -1.0
			_forma.disabled = false


## Redonda, con su corte y el borde vuelto hacia arriba.
static func _hacer() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 34
	var filas := [[0.0, 0.0, Color(0.5, 0.62, 0.3)], [0.72, 0.0, Color(0.33, 0.5, 0.25)], [1.0, 0.03, Color(0.27, 0.43, 0.22)], [1.07, 0.15, Color(0.44, 0.52, 0.27)], [1.03, -0.12, Color(0.2, 0.26, 0.16)]]
	for i in n:
		var a := 0.16 + (TAU - 0.32) * i / n
		var b := 0.16 + (TAU - 0.32) * (i + 1) / n
		for j in filas.size() - 1:
			var q := []
			for k: Array in [[filas[j], a, i], [filas[j], b, i + 1], [filas[j + 1], b, i + 1], [filas[j + 1], a, i]]:
				var r: float = k[0][0] * RADIO * (1.0 + 0.025 * sin(k[1] * 7.0))
				var tono: Color = k[0][2]
				q.append([Vector3(sin(k[1]) * r, k[0][1], cos(k[1]) * r), tono.darkened(0.13 if k[2] % 4 == 0 else 0.0)])
			for v: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(q[v][1])
				st.add_vertex(q[v][0])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var malla := st.commit()
	malla.surface_set_material(0, m)
	return malla
