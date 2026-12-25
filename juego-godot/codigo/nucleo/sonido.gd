extends Node
## Reproduce los sonidos de la carpeta sonidos/ por su nombre: Sonido.tocar("golpe").

signal suena(nombre: String)       ## algo acaba de sonar; la música lo usa para apartarse

const AJUSTES := "user://sonido.cfg"
const NORMAL := 0.7                ## donde empiezan las barras: por encima suena más fuerte que de fábrica
const JUNTOS := 45                 ## milisegundos: el mismo sonido repetido antes de esto solo suma volumen, no se oye mejor

## Los que tienen varias versiones: se elige una al azar, nunca la misma dos veces seguidas.
const VARIAS := {"espada": 3, "espada_templada": 3, "golpe": 3, "golpe_duro": 3, "paso_tierra": 4, "paso_hierba": 4, "paso_piedra": 4, "paso_barro": 4}

var silencio := false
var _voces: Array[AudioStreamPlayer] = []
var _cargados := {}
var _otras: Array[AudioStreamPlayer3D] = []
var _salio := {}                   ## nombre -> qué versión sonó la última vez
var _niveles := {&"Master": 1.0, &"Musica": NORMAL, &"Ambiente": NORMAL, &"Efectos": NORMAL}
var _ultima := {}                  ## nombre -> [cuándo sonó, voz, volumen]


func _ready() -> void:
	for bus: StringName in [&"Musica", &"Ambiente", &"Efectos"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_leer()
	# en una pelea suenan muchas cosas a la vez: sin este tope la suma se pasa de volumen y se oye rota
	var tope := AudioEffectHardLimiter.new()
	tope.ceiling_db = -1.0
	tope.release = 0.15
	AudioServer.add_bus_effect(0, tope)
	for i in 24:
		var voz := AudioStreamPlayer.new()
		voz.bus = &"Efectos"
		add_child(voz)
		_voces.append(voz)
	for i in 16:
		var voz := AudioStreamPlayer3D.new()
		voz.bus = &"Efectos"
		voz.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED # el volumen se calcula desde el héroe; esto solo da el lado
		voz.attenuation_filter_cutoff_hz = 20500.0
		voz.panning_strength = 0.8
		add_child(voz)
		_otras.append(voz)


## Volumen elegido, de 0 a 1, para &"Master" (todo), &"Musica", &"Ambiente" o &"Efectos".
func nivel(bus: StringName) -> float:
	return _niveles[bus]


func poner_nivel(bus: StringName, v: float) -> void:
	_niveles[bus] = clampf(v, 0.0, 1.0)
	_aplicar(bus)
	var c := ConfigFile.new()
	for b: StringName in _niveles:
		c.set_value("volumen", b, _niveles[b])
	c.save(AJUSTES)


func _aplicar(bus: StringName) -> void:
	var i := AudioServer.get_bus_index(bus)
	var v: float = _niveles[bus] / (1.0 if bus == &"Master" else NORMAL)
	AudioServer.set_bus_mute(i, v <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, v * v)))


func _leer() -> void:
	var c := ConfigFile.new()
	if c.load(AJUSTES) == OK:
		for bus: StringName in _niveles:
			_niveles[bus] = clampf(c.get_value("volumen", bus, _niveles[bus]), 0.0, 1.0)
		if c.has_section("sonido"): # hasta la 0.18.0 solo había no, bajo y normal
			_niveles[&"Musica"] = [0.0, 0.4, NORMAL][clampi(c.get_value("sonido", "musica", 2), 0, 2)]
			_niveles[&"Ambiente"] = [0.0, 0.4, NORMAL][clampi(c.get_value("sonido", "ambiente", 2), 0, 2)]
	for bus: StringName in _niveles:
		_aplicar(bus)


## El archivo de ese sonido; si tiene varias versiones, otra que la de antes.
func _archivo(nombre: String) -> AudioStream:
	if nombre == "paso":
		nombre = "paso_" + (Juego.zona.pisada() if is_instance_valid(Juego.zona) else "tierra")
	if VARIAS.has(nombre):
		var n: int = VARIAS[nombre]
		_salio[nombre] = (_salio.get(nombre, 0) + randi_range(1, n - 1)) % n
		nombre = "%s_%d" % [nombre, _salio[nombre] + 1]
	if not _cargados.has(nombre):
		_cargados[nombre] = load("res://sonidos/%s.wav" % nombre)
	return _cargados[nombre]


func tocar(nombre: String, volumen := 1.0, variar := 0.08) -> void:
	if silencio:
		return
	suena.emit(nombre)
	var ahora := Time.get_ticks_msec()
	if _ultima.has(nombre) and ahora - _ultima[nombre][0] < JUNTOS and _ultima[nombre][1].stream == _ultima[nombre][3]:
		if volumen > _ultima[nombre][2]: # se queda el más fuerte
			_ultima[nombre][1].volume_db = linear_to_db(volumen * 0.6)
			_ultima[nombre][2] = volumen
		return
	var voz: AudioStreamPlayer = _libre(_voces)
	voz.stream = _archivo(nombre)
	_ultima[nombre] = [ahora, voz, volumen, voz.stream]
	voz.volume_db = linear_to_db(volumen * 0.6)
	voz.pitch_scale = 1.0 + randf_range(-variar, variar)
	voz.play()


## Un sonido que sale de un sitio: más flojo cuanto más lejos del héroe y del lado en que está.
## alcance: a cuántos metros deja de oírse.
func en(nombre: String, donde: Vector3, volumen := 1.0, alcance := 24.0, variar := 0.08) -> void:
	if silencio or not is_instance_valid(Juego.heroe):
		return
	var v := volumen * clampf(1.2 * (1.0 - donde.distance_to(Juego.heroe.global_position) / alcance), 0.0, 1.0)
	if v < 0.02:
		return
	suena.emit(nombre)
	var voz: AudioStreamPlayer3D = _libre(_otras)
	voz.global_position = donde
	voz.stream = _archivo(nombre)
	voz.volume_db = linear_to_db(v * 0.6)
	voz.pitch_scale = 1.0 + randf_range(-variar, variar)
	voz.play()


## Una voz que no esté sonando; si todas suenan, la que más lleva: cortar una reciente se oye como un chasquido.
func _libre(voces: Array) -> Node:
	var vieja: Node = voces[0]
	for v: Node in voces:
		if not v.playing:
			return v
		if v.get_playback_position() > vieja.get_playback_position():
			vieja = v
	return vieja
