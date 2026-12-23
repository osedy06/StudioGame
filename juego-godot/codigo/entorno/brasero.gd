extends Node3D
## Fuego en lo alto de un pilar. Si el pilar se queda sin su parte de arriba, cae y se apaga entre brasas.

var encendido := true
var _energia := 2.2
var _t := 0.0


func _ready() -> void:
	add_to_group(&"reponibles")
	var e := get_parent() as EstructuraRompible
	if e:
		position.y = e.celdas.y * e.ladrillo.y
		e.golpeada.connect(_mirar_apoyo.bind(e))


func _process(delta: float) -> void:
	_t += delta
	$Luz.light_energy = _energia * (1.0 + 0.2 * sin(_t * 11.0 + global_position.x) + 0.13 * sin(_t * 23.0)) if encendido else 0.0


func _mirar_apoyo(_quedan: float, e: EstructuraRompible) -> void:
	if not encendido:
		return
	var arriba := e.celdas.y - 1
	var hay := 0
	for k in e.celdas.z:
		for i in e.celdas.x + 1:
			hay += int(e._esta(i, arriba, k))
	if hay >= 2:
		return
	encendido = false
	visible = false
	Efectos.chispas(global_position, 50, Color(1, 0.45, 0.1), 9.0)
	Efectos.destello(global_position, Color(1, 0.55, 0.25), 7.0, 0.5)


func reponer() -> void:
	encendido = true
	visible = true
