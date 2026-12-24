class_name Musica
extends Node
## La música: una pieza por territorio (carpeta musica/, con el nombre de la zona) y otra para cada pelea.
## Nunca suena todo el rato: cada pieza acaba, deja un silencio y vuelve. Al salir de una zona se recuerda por dónde iba.
## Se aparta cuando el oído hace falta: campanas, acertijos de notas y avisos de los ataques.

const VOLUMEN := [-60.0, -17.0, -9.0]      ## no, baja, normal
const PELEA := 2.0                         ## decibelios de más en una pelea
const SILENCIO := Vector2(35.0, 70.0)      ## segundos callada entre una vez y la siguiente
const RESPIRO := 9.0                       ## tras una pelea
## Cuánto calla con cada sonido (por cómo empieza su nombre) y hasta qué volumen baja.
const APARTA := {"nota_": [6.0, -50.0], "campana_": [4.0, -30.0], "rebato": [4.0, -30.0], "eco_sordo": [4.0, -30.0], "cascabel": [2.5, -18.0]}

var _voz := AudioStreamPlayer.new()
var _puesta := ""
var _por := {}                             ## pieza -> segundo por el que iba
var _calla := 1.5                          ## lo que falta para que vuelva a sonar la del territorio
var _baja := 0.0                           ## decibelios que está apartada ahora
var _baja_a := 0.0
var _baja_t := 0.0
var _entra := 0.0                          ## de 0 (muda) a 1
var _peleaba := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	add_child(_voz)
	_voz.finished.connect(_acaba)
	Sonido.suena.connect(_apartar)


## Lo que toca ahora mismo: la pelea manda sobre el territorio.
func toca() -> String:
	if not is_instance_valid(Juego.zona) or Juego.modo == Juego.Modo.FIN:
		return ""
	if Juego.modo == Juego.Modo.PORTADA:
		return "titulo"
	var p := _pelea()
	return p if p != "" else Juego.zona.musica()


func _pelea() -> String:
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		if not c.is_queued_for_deletion() and c.viva() and c.despierta():
			var m := c.musica()
			if m != "":
				return m
	return ""


func _acaba() -> void:
	_por.erase(_puesta)
	_puesta = ""
	_calla = randf_range(SILENCIO.x, SILENCIO.y)


func _apartar(que: String) -> void:
	for k: String in APARTA:
		if que.begins_with(k):
			_baja_a = APARTA[k][1]
			_baja_t = APARTA[k][0]
			return
	if _baja_t <= 0.5 and _peleaba and (que.begins_with("aviso") or que.ends_with("_ya")):
		_baja_a = -5.0
		_baja_t = 0.35


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.001)    # la cámara lenta no frena la música
	delta = minf(delta, 0.1)
	var quiere := "" if Sonido.silencio or Sonido.musica == 0 else toca()
	var pelea := is_instance_valid(Juego.zona) and _pelea() != ""
	if _peleaba and not pelea:
		_calla = maxf(_calla, RESPIRO)
	_peleaba = pelea
	if not pelea and quiere != "titulo":
		_calla -= delta
		if _puesta != "" and quiere != "" and _misma_zona(_puesta, quiere):
			quiere = _puesta                   # que anochezca no corta la pieza a medias
		elif _calla > 0.0:
			quiere = ""
	_baja_t -= delta
	_baja = lerpf(_baja, _baja_a if _baja_t > 0.0 else 0.0, 1.0 - exp(-(9.0 if _baja_t > 0.0 else 1.4) * delta))
	if quiere != _puesta:
		_entra = move_toward(_entra, 0.0, delta / (0.5 if pelea else 1.8))
		if _entra <= 0.0 or not _voz.playing:
			_cambiar(quiere)
	else:
		_entra = move_toward(_entra, 1.0, delta / (0.4 if pelea else 2.5))
	if _voz.playing:
		var pausa := -7.0 if Juego.modo == Juego.Modo.PAUSA else 0.0
		_voz.volume_db = VOLUMEN[Sonido.musica] + (PELEA if pelea else 0.0) + _baja + pausa + linear_to_db(maxf(_entra, 0.001))


func _misma_zona(a: String, b: String) -> bool:
	return a.trim_suffix("_noche") == b.trim_suffix("_noche")


func _cambiar(a: String) -> void:
	if _puesta != "" and _voz.playing:
		_por[_puesta] = _voz.get_playback_position()
	_voz.stop()
	_puesta = a
	_entra = 0.0
	if a == "":
		return
	var s: AudioStreamOggVorbis = load("res://musica/%s.ogg" % a)
	var gira := a.begins_with("jefe_") or a in ["asalto", "bestia"]
	s.loop = gira
	_voz.stream = s
	_voz.volume_db = -60.0
	_voz.play(0.0 if gira or a == "titulo" else _por.get(a, 0.0))
