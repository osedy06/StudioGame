class_name Eco
extends Interactivo
## La sombra de alguien que ya pasó por aquí. Repite una y otra vez el mismo salto sobre el hueco.
## Quien se pone donde ella empieza y mira hacia donde ella mira, recuerda cómo se hace.
## Aviso: aquí se ve el secreto. Sale siempre de la orilla donde está el héroe, se inquieta cuando lo tiene cerca y
## se queda esperando, cada vez más viva, mientras él la imita.

var hasta := Vector3.ZERO          ## la otra orilla, en metros del mundo
var _de := Vector3.ZERO            ## la orilla de donde sale ahora
var _a := Vector3.ZERO
var _luz: OmniLight3D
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
	_poner_orilla(false)
	Capas.quitar_reflejo(_cuerpo)
	_cuerpo.reproducir("quieto")
	var l := OmniLight3D.new()
	_luz = l
	l.light_color = Color(0.5, 0.75, 1.0)
	l.light_energy = 1.0
	l.omni_range = 4.0
	l.position.y = 1.2
	_cuerpo.add_child(l)


func _poner_orilla(otra: bool) -> void:
	_de = hasta if otra else global_position
	_a = global_position if otra else hasta
	_cuerpo.rotation.y = atan2(_a.x - _de.x, _a.z - _de.z)


func disponible(_quien: Node3D) -> bool:
	return false


func _process(delta: float) -> void:
	visible = not Partida.sabe(&"dash")
	if not visible:
		return
	var h := Juego.heroe
	var juega := is_instance_valid(h) and Juego.modo == Juego.Modo.JUGANDO
	var va := _a - _de
	var imita := false
	var cerca := 0.0
	if juega:
		var d := (h.global_position - _de) * Vector3(1, 0, 1)
		cerca = clampf(1.6 - d.length() / 2.5, 0.0, 1.0)
		imita = d.length() < 1.15 and absf(h.global_position.y - _de.y) < 1.0 and h.adelante().dot((va * Vector3(1, 0, 1)).normalized()) > 0.6
	if imita and _dentro <= 0.0:
		_t = 0.4
		_cuerpo.reproducir("quieto")
		Sonido.tocar("aviso")
	var antes := _t
	_t = 0.4 if imita else _t + delta # mientras la imitan, espera
	if _t >= 3.4:
		_t = 0.0
		if juega:
			_poner_orilla(h.global_position.distance_to(hasta) < h.global_position.distance_to(global_position))
			va = _a - _de
	if antes < 1.6 and _t >= 1.6:
		_cuerpo.reproducir("dash")
	var k := clampf((_t - 1.6) / 0.28, 0.0, 1.0)
	_cuerpo.global_position = _de + va * k
	_cuerpo.seguir(delta)
	_dentro = _dentro + delta if imita else 0.0
	_mat.albedo_color.a = (0.55 + 0.35 * _dentro) * clampf(_t * 3.0, 0, 1) * clampf((2.9 - _t) * 2.0, 0, 1)
	_luz.light_energy = 1.0 + cerca * 1.5 + _dentro * 5.0
	_rastro -= delta
	if _rastro <= 0.0 and ((k > 0.0 and k < 1.0) or imita):
		_rastro = 0.05 if not imita else 0.12
		Efectos.chispas(_cuerpo.global_position + Vector3.UP, 3 + int(_dentro * 8.0), Color(0.5, 0.8, 1.0), 2.0 + _dentro * 2.0)
	if _dentro > 1.0:
		Partida.aprender(&"dash")
		Efectos.chispas(h.global_position + Vector3.UP, 50, Color(0.5, 0.8, 1.0), 6.0)
		Efectos.destello(h.global_position + Vector3.UP * 1.5, Color(0.5, 0.75, 1), 6.0, 0.8)
		Juego.sacudir(0.2)
		Juego.conversar("", ["La sombra se queda quieta, te mira y se mete dentro de ti.", "Tus piernas recuerdan algo que nunca has hecho. (Dash: dos toques seguidos hacia donde quieras ir, o %s.)" % Controles.texto(&"esquivar")], null, Callable(), false)
