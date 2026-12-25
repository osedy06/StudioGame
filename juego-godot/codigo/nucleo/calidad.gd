extends Node
## Ajusta los efectos de luz al ordenador. En equipos lentos quita brillos y sombras finas, nunca nitidez.

const AJUSTES := "user://imagen.cfg"

var nivel := 2
var automatico := true
var bruma := true        ## niebla con volumen y reflejo del agua: solo con los efectos altos, y se pueden quitar aparte
var reflejos := true
var _lentos := 0.0
var _espera := 5.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var c := ConfigFile.new()
	if c.load(AJUSTES) == OK:
		if c.has_section_key("imagen", "nivel"):
			automatico = false
			nivel = clampi(c.get_value("imagen", "nivel"), 0, 2)
		bruma = c.get_value("imagen", "bruma", true)
		reflejos = c.get_value("imagen", "reflejos", true)
		if not c.get_value("imagen", "completa", true):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	aplicar.call_deferred()


func siguiente() -> void:
	automatico = false
	nivel = (nivel + 2) % 3
	aplicar()
	_recordar()


func cambiar_bruma() -> void:
	bruma = not bruma
	aplicar()
	_recordar()


func cambiar_reflejos() -> void:
	reflejos = not reflejos
	_recordar()


## Lo mira agua_espejo.gd en cada cuadro.
func con_reflejos() -> bool:
	return reflejos and nivel == 2


func completa() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


func cambiar_pantalla() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if completa() else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_recordar()


func _recordar() -> void:
	var c := ConfigFile.new()
	if not automatico: # si lo ajusta solo el juego, que siga haciéndolo
		c.set_value("imagen", "nivel", nivel)
	c.set_value("imagen", "bruma", bruma)
	c.set_value("imagen", "reflejos", reflejos)
	c.set_value("imagen", "completa", completa())
	c.save(AJUSTES)


func _process(delta: float) -> void:
	var real := delta / maxf(0.001, Engine.time_scale)
	_espera -= real
	if not automatico or _espera > 0.0 or nivel == 0 or not DisplayServer.window_is_focused() or real > 0.4:
		return
	_lentos = _lentos + real if real > 0.027 else maxf(0.0, _lentos - real * 0.5)
	if _lentos > 2.5:
		_lentos = 0.0
		_espera = 4.0
		nivel -= 1
		aplicar()


func aplicar() -> void:
	var v := get_viewport()
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][nivel]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][nivel], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][nivel])
	for s: DirectionalLight3D in get_tree().get_nodes_in_group(&"sol"):
		s.light_angular_distance = 1.2 if nivel == 2 else 0.0 # la sombra se difumina al alejarse de quien la da
	for n in get_tree().get_nodes_in_group(&"ambiente"):
		var e: Environment = n.environment
		e.ssao_enabled = nivel == 2
		e.glow_enabled = nivel >= 1
		e.volumetric_fog_enabled = nivel == 2 and bruma
	for l in get_tree().get_nodes_in_group(&"luces_con_sombra"):
		l.shadow_enabled = nivel == 2
