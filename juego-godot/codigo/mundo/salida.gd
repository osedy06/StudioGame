class_name Salida
extends Area3D
## Paso a otra zona: al pisarla se viaja. No funciona hasta que el héroe ha estado fuera, para no rebotar al llegar.

var tamano := Vector2(2, 4)
var zona: StringName
var entrada: StringName
var _armada := false
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = Capas.HEROE
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(tamano.x, 4.0, tamano.y)
	forma.shape = caja
	forma.position.y = 1.5
	add_child(forma)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < 0.3:
		return
	var dentro := false
	for c in get_overlapping_bodies():
		dentro = dentro or c is Heroe
	if not dentro:
		_armada = true
	elif _armada and Juego.modo == Juego.Modo.JUGANDO:
		_armada = false
		Juego.viajar(zona, entrada)
