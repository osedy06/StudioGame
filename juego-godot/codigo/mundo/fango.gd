class_name Fango
extends Node3D
## Barro hondo. Quien se mueve se hunde, y quien corre se hunde antes; quieto, el barro lo devuelve poco a poco.
## Ni el dash ni los saltos lo evitan: el dash hunde y apenas avanza, y al caer de un salto se clava tanto más cuanto más ha volado.
## Con "manso" es al revés: solo se traga a quien se deja. Y no lo ahoga: lo lleva a otra parte.
## Aviso: aquí se ve el secreto.

const HUNDE_ANDANDO := 0.36            ## partes del cuerpo por segundo
const HUNDE_CORRIENDO := 0.8
const DEVUELVE := 0.5
const FRENA := 0.45
const HUNDE_DASH := 1.5
const CLAVA := 1.5                     ## por segundo en el aire: un salto entero casi se lo traga, y con algo más, del todo
const AIRE_LIBRE := 0.12               ## un escalón o un tropiezo no es un salto

var tamano := Vector2(6, 6)
var redondo := false
var manso := false
var destino := &""
var entrada := &""
var _dentro := false
var _quieto := 0.0
var _aire := 0.0
var _suena := 0.0


static func nuevo(tam: Vector2, es_redondo := false) -> Fango:
	var f := Fango.new()
	f.tamano = tam
	f.redondo = es_redondo
	return f


func _ready() -> void:
	add_to_group(&"fango")
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = tamano
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/fango.gdshader")
	mat.set_shader_parameter(&"burbujas", 0.0 if manso else 1.0)
	mat.set_shader_parameter(&"redondo", redondo)
	q.material = mat
	m.mesh = q
	m.position.y = 0.03
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func contiene(p: Vector3) -> bool:
	return absf(p.y - global_position.y) <= 0.6 and encima(p)


## Está sobre el barro, aunque sea por el aire.
func encima(p: Vector3) -> bool:
	var d := (p - global_position).abs()
	var u := Vector2(d.x, d.z) / (tamano * 0.46)
	return u.length() < 1.0 if redondo else maxf(u.x, u.y) < 1.0


func _physics_process(delta: float) -> void:
	var h := Juego.heroe
	if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h):
		return
	var en_aire := not h.is_on_floor()
	if en_aire and h.vivo:
		_aire += delta
	if not h.vivo or not encima(h.global_position) or h.global_position.y > global_position.y + 6.0 or h.ligero():
		if _dentro:
			_dentro = false
			h.hundido = 0.0
			_quieto = 0.0
		if not en_aire:
			_aire = 0.0
		return
	if en_aire: # quien salta desde el barro no llega lejos
		if _dentro:
			h.frena = FRENA
		return
	if _aire > AIRE_LIBRE and not manso:
		h.hundido += _aire * CLAVA
		Sonido.tocar("salpicar", 0.6)
		Efectos.grava(h.global_position, 10, 3.0, Color(0.2, 0.15, 0.1), 0.1)
	_aire = 0.0
	_dentro = true
	h.frena = FRENA
	var v := Vector2(h.velocity.x, h.velocity.z).length()
	var mueve := v > 0.3 or h.golpe_k() >= 0.0
	_quieto = 0.0 if mueve else _quieto + delta
	var cambia := 0.0
	if manso:
		cambia = -DEVUELVE if mueve else (0.32 if _quieto > 0.7 else 0.0)
	else:
		cambia = HUNDE_DASH if h.esquivando > 0.0 else (HUNDE_CORRIENDO if h.corriendo else HUNDE_ANDANDO) if mueve else -DEVUELVE
	h.hundido = clampf(h.hundido + cambia * delta, 0.0, 1.0)
	_suena -= delta
	if _suena <= 0.0 and mueve:
		_suena = 0.42
		Sonido.tocar("salpicar", 0.18 + 0.3 * h.hundido)
		Efectos.grava(h.global_position, 3, 2.0, Color(0.2, 0.15, 0.1), 0.09)
	if h.hundido >= 1.0:
		_dentro = false
		h.hundido = 0.0
		if manso:
			Sonido.tocar("salpicar", 0.4)
			Juego.viajar(destino, entrada)
		else:
			Juego.tragado.emit()
