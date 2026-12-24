class_name Escudo
extends Node3D
## El escudo del centinela en el brazo del héroe: solo se ve mientras se cubre. Lo pone principal.gd una sola vez.

var _dibujo := Figura.new()
var _sale := 0.0             ## 0 guardado, 1 delante


func _ready() -> void:
	_dibujo.dibujo = load("res://arte/objetos/escudo.png")
	_dibujo.relieve = load("res://arte/objetos/escudo_relieve.png")
	_dibujo.alto = 0.72
	add_child(_dibujo)
	visible = false


func _process(delta: float) -> void:
	var h := Juego.heroe
	var vale := is_instance_valid(h) and h.visible and h.vivo
	_sale = move_toward(_sale, 1.0 if vale and h.bloqueando else 0.0, delta * 9.0) if vale else 0.0
	visible = _sale > 0.05
	if not visible:
		return
	var f := h.adelante()
	var izquierda := Vector3.UP.cross(f)
	global_position = h.global_position + f * lerpf(0.1, 0.55, _sale) + izquierda * 0.2 + Vector3.UP * (0.45 + 0.15 * _sale)
	_dibujo.scale = Vector3.ONE * lerpf(0.5, 1.0, _sale)
