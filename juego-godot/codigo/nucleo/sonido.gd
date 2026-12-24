extends Node
## Reproduce los sonidos de la carpeta sonidos/ por su nombre: Sonido.tocar("golpe").

signal ambiente_cambiado

const AJUSTES := "user://sonido.cfg"
const JUNTOS := 45                 ## milisegundos: el mismo sonido repetido antes de esto solo suma volumen, no se oye mejor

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
var _ultima := {}                  ## nombre -> [cuándo sonó, voz, volumen]


func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(AJUSTES) == OK:
		ambiente = clampi(c.get_value("sonido", "ambiente", 2), 0, 2)
	# en una pelea suenan muchas cosas a la vez: sin este tope la suma se pasa de volumen y se oye rota
	var tope := AudioEffectHardLimiter.new()
	tope.ceiling_db = -1.0
	tope.release = 0.15
	AudioServer.add_bus_effect(0, tope)
	for i in 20:
		var voz := AudioStreamPlayer.new()
		add_child(voz)
		_voces.append(voz)


func tocar(nombre: String, volumen := 1.0, variar := 0.08) -> void:
	if silencio:
		return
	if not _cargados.has(nombre):
		_cargados[nombre] = load("res://sonidos/%s.wav" % nombre)
	var ahora := Time.get_ticks_msec()
	if _ultima.has(nombre) and ahora - _ultima[nombre][0] < JUNTOS and _ultima[nombre][1].stream == _cargados[nombre]:
		if volumen > _ultima[nombre][2]: # se queda el más fuerte
			_ultima[nombre][1].volume_db = linear_to_db(volumen * 0.6)
			_ultima[nombre][2] = volumen
		return
	var voz := _libre()
	_ultima[nombre] = [ahora, voz, volumen]
	voz.stream = _cargados[nombre]
	voz.volume_db = linear_to_db(volumen * 0.6)
	voz.pitch_scale = 1.0 + randf_range(-variar, variar)
	voz.play()


## Una voz que no esté sonando; si todas suenan, la que más lleva: cortar una reciente se oye como un chasquido.
func _libre() -> AudioStreamPlayer:
	var vieja := _voces[0]
	for v in _voces:
		if not v.playing:
			return v
		if v.get_playback_position() > vieja.get_playback_position():
			vieja = v
	return vieja
