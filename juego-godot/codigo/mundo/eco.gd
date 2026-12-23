class_name Eco
extends Interactivo
## La sombra de alguien que ya pasó por aquí. Repite una y otra vez el mismo salto sobre el hueco.
## Quien se pone donde ella empieza y mira hacia donde ella mira, recuerda cómo se hace.

var hasta := Vector3.ZERO          ## a dónde llega, en metros del mundo
var _t := 0.0
var _dentro := 0.0
var _cuerpo: CuerpoHeroe
var _mat := StandardMaterial3D.new()
var _rastro := 0.0


func _ready() -> void:
	accion = ""
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.55, 0.85, 1.6, 0.55)
	_cuerpo = load("res://escenas/personajes/cuerpo_heroe.tscn").instantiate()
	add_child(_cuerpo)
	_cuerpo.vestir(_mat)
	_cuerpo.malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cuerpo.capa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var va := hasta - global_position
	_cuerpo.rotation.y = atan2(va.x, va.z)
	_cuerpo.reproducir("quieto")
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.75, 1.0)
	l.light_energy = 1.0
	l.omni_range = 4.0
	l.position.y = 1.2
	_cuerpo.add_child(l)


func disponible(_quien: Node3D) -> bool:
	return false


func _process(delta: float) -> void:
	visible = not Partida.sabe(&"dash")
	if not visible:
		return
	var antes := _t
	_t = fmod(_t + delta, 3.4)
	if antes < 1.6 and _t >= 1.6:
		_cuerpo.reproducir("dash")
	var va := hasta - global_position
	var k := clampf((_t - 1.6) / 0.28, 0.0, 1.0)
	_cuerpo.position = va * k
	_cuerpo.seguir(delta)
	_mat.albedo_color.a = 0.55 * clampf(_t * 3.0, 0, 1) * clampf((2.9 - _t) * 2.0, 0, 1)
	_rastro -= delta
	if k > 0.0 and k < 1.0 and _rastro <= 0.0:
		_rastro = 0.05
		Efectos.chispas(_cuerpo.global_position + Vector3.UP, 3, Color(0.5, 0.8, 1.0), 2.0)
	var h := Juego.heroe
	if not is_instance_valid(h) or Juego.modo != Juego.Modo.JUGANDO:
		return
	var d := (h.global_position - global_position) * Vector3(1, 0, 1)
	var bien := d.length() < 0.75 and absf(h.global_position.y - global_position.y) < 1.0 and h.adelante().dot((va * Vector3(1, 0, 1)).normalized()) > 0.6
	_dentro = _dentro + delta if bien else 0.0
	if _dentro > 1.0:
		Partida.aprender(&"dash")
		Efectos.chispas(h.global_position + Vector3.UP, 50, Color(0.5, 0.8, 1.0), 6.0)
		Efectos.destello(h.global_position + Vector3.UP * 1.5, Color(0.5, 0.75, 1), 6.0, 0.8)
		Juego.sacudir(0.2)
		Juego.conversar("", ["La sombra se queda quieta, te mira y se mete dentro de ti.", "Tus piernas recuerdan algo que nunca has hecho. (Dash: Shift o K, o A en el mando.)"], null, Callable(), false)
