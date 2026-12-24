extends Node
## Reproduce los sonidos de la carpeta sonidos/ por su nombre: Sonido.tocar("golpe").

signal ambiente_cambiado

const AJUSTES := "user://sonido.cfg"

var silencio := false
var ambiente := 2:                 ## sonido de fondo: 0 apagado, 1 bajo, 2 normal
	set(v):
		ambiente = v
		var c := ConfigFile.new()
		c.set_value("sonido", "ambiente", v)
		c.save(AJUSTES)
		ambiente_cambiado.emit()
var _voces: Array[AudioStreamPlayer] = []
var _cargados := {}
var _siguiente := 0


func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(AJUSTES) == OK:
		ambiente = clampi(c.get_value("sonido", "ambiente", 2), 0, 2)
	for i in 20:
		var voz := AudioStreamPlayer.new()
		add_child(voz)
		_voces.append(voz)


func tocar(nombre: String, volumen := 1.0, variar := 0.08) -> void:
	if silencio:
		return
	if not _cargados.has(nombre):
		_cargados[nombre] = load("res://sonidos/%s.wav" % nombre)
	var voz := _voces[_siguiente]
	_siguiente = (_siguiente + 1) % _voces.size()
	voz.stream = _cargados[nombre]
	voz.volume_db = linear_to_db(volumen * 0.6)
	voz.pitch_scale = 1.0 + randf_range(-variar, variar)
	voz.play()
