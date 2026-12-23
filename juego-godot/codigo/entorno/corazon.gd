extends Area3D
## Corazón que sale de algunas cajas. Se recoge al tocarlo.

var _t := 0.0


func _ready() -> void:
	add_to_group(&"temporales")
	collision_layer = 0
	collision_mask = Capas.HEROE
	body_entered.connect(_tocado)


func _process(delta: float) -> void:
	_t += delta
	$Dibujo.position.y = 0.45 + sin(_t * 3.0) * 0.1


func _tocado(cuerpo: Node3D) -> void:
	if cuerpo is Heroe and cuerpo.curar(1):
		Efectos.chispas(global_position + Vector3.UP * 0.5, 16, Color(1, 0.3, 0.35), 4.0)
		Sonido.tocar("esquiva_perfecta", 0.8)
		queue_free()
