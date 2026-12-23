@tool
class_name Vecino
extends Figura
## Un vecino del pueblo. Al acercarse se puede hablar con él; si empieza una pelea, corre a esconderse.

@export var nombre := "Vecino"
## Si tiene id, habla con las palabras de dialogos.gd y su conversación se abre en grande.
@export var id := ""
## Metros que se aleja paseando de su sitio.
@export var paseo := 0.0
## De noche se mete en casa.
@export var duerme := false
@export_multiline var frases: PackedStringArray = []
## Hacia dónde huye, respecto a donde está.
@export var refugio := Vector3(0, 0, -2)

var _siguiente := 0
var _casa := Vector3.ZERO
var _huye := false
var _t := 0.0
var _meta := Vector3.INF
var _espera := 2.0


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
	if duerme and not _huye:
		visible = not Ambiente.es_de_noche()
	if _huye and visible:
		position = position.move_toward(_casa + refugio, delta * 4.5)
		_malla.position.y = absf(sin(_t * 13.0)) * 0.12
		if position.distance_to(_casa + refugio) < 0.05:
			visible = false
	elif paseo > 0.0 and _pasear(delta):
		_malla.position.y = absf(sin(_t * 8.0)) * 0.06
	else:
		_malla.position.y = 0.0
		_malla.scale.y = 1.0 + sin(_t * 2.4 + _casa.x) * 0.012


func se_puede_hablar(quien: Node3D) -> bool:
	return visible and not _huye and (id != "" or not frases.is_empty()) and quien.global_position.distance_to(global_position) < 2.4


## Da un paseo corto y se para. Devuelve si está andando.
func _pasear(delta: float) -> bool:
	_espera -= delta
	if _espera > 0.0:
		return false
	if _meta == Vector3.INF:
		var a := Juego.uno_de(0, TAU)
		_meta = _casa + Vector3(sin(a), 0, cos(a)) * Juego.uno_de(0.4, 1.0) * paseo
	var antes := position
	var cerca := is_instance_valid(Juego.heroe) and Juego.heroe.global_position.distance_to(global_position) < 2.6
	if not cerca:
		position = position.move_toward(Vector3(_meta.x, position.y, _meta.z), delta * 1.1)
		_malla.scale.x = -1.0 if _meta.x < antes.x else 1.0
	if cerca or Vector2(position.x - _meta.x, position.z - _meta.z).length() < 0.05:
		_espera = Juego.uno_de(1.5, 5.0)
		_meta = Vector3.INF
	return not cerca


func hablar() -> void:
	Sonido.tocar("hablar")
	if id != "":
		Dialogos.hablar(id, self)
		return
	Juego.decir("%s: «%s»" % [nombre, frases[_siguiente]], 7.0)
	_siguiente = (_siguiente + 1) % frases.size()


func reponer() -> void:
	_huye = false
	visible = true
	position = _casa
	_malla.position.y = 0.0
