@tool
class_name Vecino
extends Figura
## Un vecino del pueblo. Al acercarse se puede hablar con él; si empieza una pelea, corre a esconderse.

@export var nombre := "Vecino"
@export_multiline var frases: PackedStringArray = []
## Hacia dónde huye, respecto a donde está.
@export var refugio := Vector3(0, 0, -2)

var _siguiente := 0
var _casa := Vector3.ZERO
var _huye := false
var _t := 0.0


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_casa = position
	add_to_group(&"vecinos")
	add_to_group(&"reponibles")
	Juego.pelea_empezada.connect(func() -> void: _huye = true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _huye and visible:
		position = position.move_toward(_casa + refugio, delta * 4.5)
		_malla.position.y = absf(sin(_t * 13.0)) * 0.12
		if position.distance_to(_casa + refugio) < 0.05:
			visible = false
	else:
		_malla.scale.y = 1.0 + sin(_t * 2.4 + _casa.x) * 0.012


func se_puede_hablar(quien: Node3D) -> bool:
	return visible and not _huye and not frases.is_empty() and quien.global_position.distance_to(global_position) < 2.4


func hablar() -> void:
	Juego.decir("%s: «%s»" % [nombre, frases[_siguiente]], 7.0)
	_siguiente = (_siguiente + 1) % frases.size()
	Sonido.tocar("hablar")


func reponer() -> void:
	_huye = false
	visible = true
	position = _casa
	_malla.position.y = 0.0
