class_name AguaEspejo
extends SubViewport
## Reflejo plano del agua: una cámara gemela, puesta del revés bajo la superficie, dibuja la escena a menos tamaño.
## Solo trabaja con agua en pantalla y con los efectos altos (calidad.gd).

const ESCALA := 0.4
const LEJOS := 38.0

var _camara := Camera3D.new()
var _aguas: Array[Dictionary] = []   ## {mat, y, visto, cuanto}


static func nuevo(aire: Environment) -> AguaEspejo:
	var e := AguaEspejo.new()
	e._camara.environment = aire
	return e


func _ready() -> void:
	process_priority = 100               # después de la cámara del juego
	process_mode = PROCESS_MODE_ALWAYS
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	positional_shadow_atlas_size = 0     # las hogueras no repiten sus sombras
	_camara.cull_mask = Capas.DIBUJO_QUIETO | Capas.DIBUJO_VIVO
	add_child(_camara)


## Con `vivos` a falso solo se refleja el decorado: en el pantano, quién se refleja lo decide reflejo.gd.
func poner(m: MeshInstance3D, mat: ShaderMaterial, cuanto: float, vivos := true) -> void:
	if not vivos:
		_camara.cull_mask = Capas.DIBUJO_QUIETO
	m.layers = Capas.DIBUJO_SIN_REFLEJO
	var v := VisibleOnScreenNotifier3D.new()
	v.layers = Capas.DIBUJO_SIN_REFLEJO  # que no lo despierte la propia cámara gemela
	v.aabb = m.get_aabb().grow(0.1)
	m.add_child(v)
	mat.set_shader_parameter(&"espejo", get_texture())
	_aguas.append({"mat": mat, "malla": m, "visto": v, "cuanto": cuanto})


func _process(_delta: float) -> void:
	var c := get_parent().get_viewport().get_camera_3d()
	var cerca := {}
	if Calidad.con_reflejos() and c and not get_parent().get_viewport().disable_3d and c.projection == Camera3D.PROJECTION_PERSPECTIVE:
		for a in _aguas:
			if a.visto.is_on_screen() and c.global_position.y > a.malla.global_position.y:
				if cerca.is_empty() or _lejos(a.malla, c) < _lejos(cerca.malla, c):
					cerca = a
	for a in _aguas: # una sola lámina a la vez: la más cercana, y las que estén a su altura
		var va: bool = not cerca.is_empty() and absf(a.malla.global_position.y - cerca.malla.global_position.y) < 0.3
		a.mat.set_shader_parameter(&"refleja", a.cuanto if va else 0.0)
	render_target_update_mode = SubViewport.UPDATE_DISABLED if cerca.is_empty() else SubViewport.UPDATE_ALWAYS
	if cerca.is_empty():
		return
	var tam := Vector2i(get_parent().get_viewport().get_visible_rect().size * ESCALA)
	if size != tam:
		size = tam
	var y: float = cerca.malla.global_position.y
	var t := c.global_transform
	var giro := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	_camara.global_transform = Transform3D(Basis(-giro.call(t.basis.x), giro.call(t.basis.y), giro.call(t.basis.z)), Vector3(t.origin.x, 2.0 * y - t.origin.y, t.origin.z))
	_camara.fov = c.fov
	_camara.keep_aspect = c.keep_aspect
	_camara.near = c.near
	_camara.far = LEJOS


func _lejos(m: MeshInstance3D, c: Camera3D) -> float:
	var caja := m.global_transform * m.get_aabb()
	var p := c.global_position - c.global_basis.z * 15.0
	return p.clamp(caja.position, caja.end).distance_squared_to(p)
