class_name Corredor
extends Node3D
## Alguien que cruza el agua corriendo, una y otra vez. Unas veces llega. Otras duda, se para, y ya no llega.
## Aviso: aquí se ve el secreto. Quien entra en esta agua corriendo, aprende a no hundirse.

var hasta := Vector3.ZERO
var y_agua := 0.0
var _de := Vector3.ZERO
var _t := 0.0
var _duda := false
var _paso := 0.0
var _cuerpo: CuerpoHeroe
var _mat := StandardMaterial3D.new()
var _cuenta := false                 ## ya sabe, y falta decirle cómo se hace


func _ready() -> void:
	add_to_group(&"cambia_en_cada_vida") # no sale en la miniatura del mapa
	_de = global_position
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.45, 0.95, 0.85, 0.5)
	_mat.render_priority = 2
	_cuerpo = load("res://escenas/personajes/cuerpo_heroe.tscn").instantiate()
	add_child(_cuerpo)
	_cuerpo.vestir(_mat)
	_cuerpo.malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cuerpo.capa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cuerpo.rotation.y = atan2(hasta.x - _de.x, hasta.z - _de.z)
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.9, 0.8)
	l.light_energy = 1.2
	l.omni_range = 4.5
	l.position.y = 1.2
	_cuerpo.add_child(l)


func _physics_process(_delta: float) -> void:
	var h := Juego.heroe
	if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h):
		return
	if _cuenta and h.is_on_floor():
		_cuenta = false
		Juego.conversar("", ["El agua no te ha soltado: es que no le has dado tiempo.", "Tus pies han aprendido a no pesar. (Corre sobre el agua o el barro, y no te pares. Aguanta poco.)"], null, Callable(), false)
		return
	if Partida.sabe(&"ligero"):
		return
	var p := h.global_position
	if h.corriendo and Vector2(h.velocity.x, h.velocity.z).length() > 4.0 and p.y < y_agua + 0.3 and Juego.zona.agua_en(p.x, p.z) > -90.0 and not h.is_on_floor():
		Partida.aprender(&"ligero")
		_cuenta = true
		Efectos.chispas(p + Vector3.UP, 40, Color(0.5, 1.0, 0.9), 6.0)
		Efectos.destello(p + Vector3.UP, Color(0.5, 1.0, 0.9), 5.0, 0.7)


func _process(delta: float) -> void:
	_cuerpo.visible = not Partida.sabe(&"ligero")
	if not _cuerpo.visible or Juego.modo == Juego.Modo.PAUSA:
		return
	var largo := _de.distance_to(hasta)
	var dura := largo / 5.6
	_t += delta
	var k := clampf((_t - 1.2) / dura, 0.0, 1.0)
	var baja := 0.0
	var corta := 1.2 + dura * 0.55
	if _duda and _t > corta:
		k = 0.55
		baja = smoothstep(0.5, 1.8, _t - corta)
	_cuerpo.reproducir("correr" if k > 0.0 and k < 1.0 and not (_duda and _t > corta) else "quieto")
	_cuerpo.seguir(delta)
	var p := _de.lerp(hasta, k)
	var en_agua: bool = Juego.zona is ZonaMapa and Juego.zona.terreno.h(p.x, p.z) < y_agua - 0.2
	p.y = (y_agua if en_agua else Juego.zona.suelo(p.x, p.z)) - baja * 2.1
	_cuerpo.global_position = p
	_mat.albedo_color.a = 0.5 * clampf(_t * 2.0, 0, 1) * (1.0 - baja) * (1.0 - smoothstep(dura + 2.0, dura + 2.6, _t))
	_paso -= delta
	if en_agua and baja == 0.0 and k < 1.0 and _paso <= 0.0:
		_paso = 0.27
		Efectos.chispas(p, 4, Color(0.6, 1.0, 0.95), 2.2)
	if _t > dura + 3.4:
		_t = 0.0
		_duda = not _duda
