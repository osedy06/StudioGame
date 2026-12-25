class_name Fatuo
extends Node3D
## Un fuego fatuo. Espera, y cuando te acercas se adelanta un poco. Unos llevan a buen sitio y otros al fondo.
## Aviso: aquí se ve el secreto. El que dice la verdad se refleja en el agua.

var camino: PackedVector3Array = []
var verdad := true
var y_agua := 0.0
var _i := 0
var _t := 0.0
var _k := 1.0                       ## cuánto brilla
var _figura := MeshInstance3D.new()
var _mat := StandardMaterial3D.new()
var _luz := OmniLight3D.new()
var _reflejo: Reflejo


static func nuevo(ruta: PackedVector3Array, es_verdad: bool, superficie: float) -> Fatuo:
	var f := Fatuo.new()
	f.camino = ruta
	f.verdad = es_verdad
	f.y_agua = superficie
	return f


func _ready() -> void:
	add_to_group(&"cambia_en_cada_vida") # no sale en la miniatura del mapa
	var tex: Texture2D = load("res://arte/objetos/fatuo.png")
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_texture = tex
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat.render_priority = 2
	q.material = _mat
	_figura.mesh = q
	_figura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_figura)
	_luz.light_color = Color(0.45, 0.8, 1.0)
	_luz.omni_range = 5.0
	_luz.light_specular = 0.0
	add_child(_luz)
	if verdad:
		_reflejo = Reflejo.nuevo(tex, 1.1, y_agua, 0.75)
		add_child(_reflejo)
	Capas.quitar_reflejo(self) # el suyo, si lo tiene, ya va dibujado
	global_position = camino[0]


func _process(delta: float) -> void:
	_t += delta
	var h := Juego.heroe
	if not is_instance_valid(h) or Juego.modo == Juego.Modo.PAUSA:
		return
	var fin := _i == camino.size() - 1
	var d := h.global_position.distance_to(global_position)
	if Juego.modo == Juego.Modo.JUGANDO:
		if not fin and d < 3.6:
			_i += 1
		elif _i > 0 and d > 13.0: # nadie lo sigue: vuelve a esperar al principio
			_k = move_toward(_k, 0.0, delta * 1.5)
			if _k <= 0.0:
				_i = 0
				global_position = camino[0]
	var va := global_position.distance_to(camino[_i]) > 0.1
	global_position = global_position.move_toward(camino[_i], delta * 4.6)
	var quiere := 0.0 if fin and not va and d < 5.0 else 1.0
	if d <= 13.0 or _i == 0:
		_k = move_toward(_k, quiere, delta * 1.2)
	var late := 0.85 + 0.15 * sin(_t * 5.0) * sin(_t * 1.7)
	_figura.position = Vector3(sin(_t * 1.3) * 0.12, 1.15 + sin(_t * 2.1) * 0.14, 0)
	_mat.albedo_color = Color(1.25, 1.25, 1.25, _k * late)
	_luz.position = _figura.position
	_luz.light_energy = 1.7 * _k * late
	if _reflejo:
		_reflejo.seguir(global_position + Vector3(_figura.position.x, 0, 0.55), _k * late)
