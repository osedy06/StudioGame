extends Node
## Graba a un jefe en la plaza haciendo sus movimientos, con el héroe cerca para comparar tamaños. Uso:
## godot --path juego-godot --fixed-fps 30 res://pruebas/clip_jefe.tscn -- <jefe> <toma> <carpeta> [un cuadro de cada N]

const CUADROS := 30

var _escena: Node
var _c: CuerpoJefe
var _camara: Camera3D
var _ancla := Vector3.ZERO        ## hacia dónde mira la cámara
var _desde := Vector3(0, 5.6, 10.5)
var _sigue := 0.0                 ## cuánto sigue la cámara al jefe
var _gira := 0.0                  ## vuelta de la cámara, radianes por segundo
var _t := 0.0
var _y := 0.0                     ## altura del suelo de la zona


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Partida.ruta = "user://partida_jefe_%s.json" % a[1]
	Partida.nueva("Prueba", 0)
	Juego.azar.seed = 11
	get_viewport().disable_3d = true
	Calidad.automatico = false
	Sonido.silencio = true
	_escena = load("res://escenas/principal.tscn").instantiate()
	if a[0] == "reina": # se graba en su sala de la cripta
		add_child(_escena)
		await _pasos(5)
		_escena._poner_zona(&"cripta")
		Juego.modo = Juego.Modo.LEYENDO
		_y = Juego.zona.punto(0, -19).y
		for n: Node3D in Juego.zona.find_children("*", "Node3D", true, false): # sin el haz violeta, que la camufla
			if Vector2(n.global_position.x, n.global_position.z + 19).length() < 0.6:
				n.visible = false
	elif a[0] == "caballero": # y él, en la suya de la mina
		add_child(_escena)
		await _pasos(5)
		_escena._poner_zona(&"mina")
		Juego.modo = Juego.Modo.LEYENDO
		_y = Juego.zona.punto(78, -4).y
		for n: Node3D in Juego.zona.find_children("*", "Node3D", true, false): # sin el haz azul, que lo destiñe
			if Vector2(n.global_position.x - 78, n.global_position.z + 4).length() < 1.6:
				n.visible = false
	else:
		await _plaza()
	for c in _escena.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	_c = load("res://escenas/criaturas/cuerpo_%s.tscn" % a[0]).instantiate()
	add_child(_c)
	if a[0] == "reina": # luz de velas, a su altura y algo delante
		var vela := OmniLight3D.new()
		vela.light_color = Color(1.0, 0.86, 0.68)
		vela.light_energy = 1.6
		vela.omni_range = 7.0
		vela.position = Vector3(0.9, 2.6, 2.2)
		_c.add_child(vela)
	if a[0] == "caballero": # la luz de un farol, para que se vea el acero
		var farol := OmniLight3D.new()
		farol.light_color = Color(1.0, 0.90, 0.76)
		farol.light_energy = 2.7
		farol.omni_range = 8.0
		farol.position = Vector3(1.2, 2.8, 2.6)
		_c.add_child(farol)
	if a[0] == "ladron": # el atardecer lo deja a contraluz
		var lampara := OmniLight3D.new()
		lampara.light_color = Color(1.0, 0.90, 0.74)
		lampara.light_energy = 2.4
		lampara.omni_range = 7.0
		lampara.position = Vector3(0.8, 2.9, 2.8)
		_c.add_child(lampara)
	_camara = Camera3D.new()
	_camara.fov = 32
	add_child(_camara)
	_camara.make_current()
	var guion: Array = call("_" + a[1])
	_c.reproducir(guion[0][0])
	for k in 4: # que no arranque desde la postura vacía
		_c.seguir(0.1)
	_mover(0.0)
	await _pasos(25)
	get_viewport().disable_3d = false
	var salto := int(a[3]) if a.size() > 3 else 1
	var n := 0
	for tramo: Array in guion:
		var o: Dictionary = tramo[2] if tramo.size() > 2 else {}
		for k: String in o:
			if k in _c:
				_c.set(k, o[k])
		_c.reproducir(tramo[0])
		var hecho := false
		for i in roundi(tramo[1] * CUADROS):
			_c.global_position += _c.global_basis.z * float(o.get("avanza", 0.0)) / CUADROS
			_c.seguir(1.0 / CUADROS)
			if o.has("impacto") and not hecho and _c.t >= o.impacto:
				hecho = true
				var p := _c.donde("puntas_d").lerp(_c.donde("puntas_i"), 0.5) if tramo[0] == "golpe" else _c.donde("pecho")
				if tramo[0] == "golpe":
					p.y = _c.global_position.y + 0.1
				Efectos.polvo(p, 22, 1.4, 1.1, 1.4)
				Efectos.grava(p, 26, 6.0)
				Juego.sacudir(0.5)
			_mover(1.0 / CUADROS)
			get_viewport().disable_3d = n % salto != 0
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if n % salto == 0:
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [a[2], a[1], n], 0.95)
			n += 1
	get_tree().quit()


func _plaza() -> void:
	add_child(_escena)
	await _pasos(10)
	_escena.empezar()
	await _pasos(40) # la zona se vuelve a montar al empezar
	Juego.criatura.process_mode = PROCESS_MODE_DISABLED
	Juego.criatura.remove_from_group(&"criaturas")
	Juego.criatura.global_position.y = -60.0
	Juego.criatura.visible = false
	for o in _escena.find_children("*", "RigidBody3D", true, false):
		o.queue_free()
	for o in _escena.find_children("*Muro*", "", true, false): # que nada tape al jefe
		o.queue_free()
	for o: Node3D in _escena.find_children("Pilar*", "", true, false):
		if o.global_position.z > 5.0:
			o.queue_free()


func _mover(delta: float) -> void:
	_t += delta
	if _sigue > 0.0:
		_ancla = _ancla.lerp(_c.global_position + Vector3(0, 1.5, 0), 1.0 - exp(-_sigue * delta))
	var tiembla := Vector3(sin(_t * 71.0), sin(_t * 93.0), 0) * Juego.temblor * 0.12
	_camara.global_position = _ancla + _desde.rotated(Vector3.UP, _gira * _t) + tiembla
	_camara.look_at(_ancla + tiembla)


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _en(jefe: Vector3, rumbo: float, heroe: Vector3, desde: Vector3, mira := Vector3.INF) -> void:
	jefe.y += _y
	heroe.y += _y
	_c.global_position = jefe
	_c.rotation.y = rumbo
	var d := jefe - heroe
	Juego.heroe.colocar(Transform3D(Basis.IDENTITY, heroe))
	Juego.heroe.rumbo = atan2(d.x, d.z)
	_desde = desde
	_ancla = jefe + Vector3(0, 1.5, 0) if mira == Vector3.INF else mira + Vector3(0, _y, 0)


func _presenta() -> Array:
	_en(Vector3(0.4, 0, 6.2), 0.25, Vector3(-2.0, 0.05, 7.3), Vector3(-2.6, 1.6, 8.6), Vector3(-0.3, 1.6, 6.4))
	_gira = 0.16
	return [["reposo", 1.3], ["escuchar", 1.5, {"oye": -0.9}], ["escuchar", 1.2, {"oye": 0.7}]]


func _camina() -> Array:
	_en(Vector3(-4.2, 0, 6.6), PI / 2 - 0.25, Vector3(4.2, 0.05, 5.0), Vector3(1.6, 2.6, 9.4))
	_sigue = 5.0
	return [["andar", 2.6, {"avanza": 1.7, "velocidad": 1.7}]]


func _zarpa() -> Array:
	_en(Vector3(0.6, 0, 5.0), -0.5, Vector3(-1.0, 0.05, 7.9), Vector3(0.6, 3.9, 7.6), Vector3(0.0, 1.5, 6.0))
	return [["reposo", 0.3], ["aviso_zarpazo", 0.8], ["zarpazo", 0.8]]


func _aplasta() -> Array:
	_en(Vector3(0.4, 0, 5.0), -0.35, Vector3(-1.3, 0.05, 8.3), Vector3(0.8, 3.9, 8.4), Vector3(0.0, 1.9, 6.0))
	return [["reposo", 0.2], ["aviso_golpe", 1.0], ["golpe", 1.0, {"impacto": 0.17}]]


func _corre() -> Array:
	_en(Vector3(-5.6, 0, 6.2), PI / 2, Vector3(0.6, 0.05, 8.7), Vector3(1.0, 3.6, 9.0))
	_sigue = 3.5
	return [["aviso_carga", 1.0], ["carga", 1.0, {"avanza": 8.5, "velocidad": 8.5}], ["choque", 0.6, {"avanza": -1.6, "impacto": 0.0}], ["aturdido", 1.4]]


func _ruge() -> Array:
	_en(Vector3(0.4, 0, 6.0), 0.1, Vector3(-3.4, 0.05, 7.0), Vector3(-1.6, 0.4, 6.4), Vector3(0.3, 2.1, 6.0))
	return [["rugido", 1.7]]


func _cae() -> Array:
	_en(Vector3(-0.4, 0, 5.6), 0.35, Vector3(-2.4, 0.05, 8.0), Vector3(0.6, 3.6, 7.8), Vector3(0.0, 1.3, 6.0))
	return [["reposo", 0.2], ["herido", 0.5], ["derrota", 3.0]]


# ---- La Reina Sin Vida, en su sala ----

func _reina_presenta() -> Array:
	_en(Vector3(0, 0, -20.0), 0.2, Vector3(-2.6, 0.05, -17.6), Vector3(-1.8, 0.9, 6.8), Vector3(-0.4, 1.6, -19.8))
	_gira = 0.14
	return [["reposo", 3.0]]


func _reina_flota() -> Array:
	_en(Vector3(-4.4, 0, -19.4), PI / 2 - 0.25, Vector3(4.4, 0.05, -18.0), Vector3(1.6, 2.4, 9.6))
	_sigue = 4.0
	return [["deslizar", 2.4, {"avanza": 2.6}], ["reposo", 0.4]]


func _reina_tajo() -> Array:
	_en(Vector3(0.6, 0, -20.0), -0.5, Vector3(-1.0, 0.05, -17.2), Vector3(0.6, 1.9, 7.0), Vector3(-0.1, 1.5, -19.2))
	return [["reposo", 0.3], ["aviso_tajo", 0.75], ["tajo", 0.8]]


func _reina_manos() -> Array:
	_en(Vector3(0.4, 0, -20.4), -0.3, Vector3(-2.2, 0.05, -16.8), Vector3(0.6, 1.8, 7.4), Vector3(-0.3, 1.6, -19.4))
	return [["reposo", 0.2], ["aviso_manos", 0.95], ["manos", 1.0]]


func _reina_lamento() -> Array:
	_en(Vector3(0.2, 0, -20.0), 0.1, Vector3(-3.0, 0.05, -17.4), Vector3(-1.4, 0.8, 7.2), Vector3(0.1, 1.8, -20.0))
	return [["aviso_lamento", 1.0], ["lamento", 1.4]]


func _reina_cae() -> Array:
	_en(Vector3(0, 0, -19.6), 0.3, Vector3(-2.4, 0.05, -17.4), Vector3(0.6, 1.9, 6.8), Vector3(-0.2, 1.2, -19.2))
	return [["derrota", 4.0]]


# ---- El Caballero del Espejo, en su sala de la mina ----

func _caballero_presenta() -> Array:
	_en(Vector3(78, 0, -5), 0.25, Vector3(75.6, 0.05, -3.0), Vector3(-1.8, 0.7, 6.0), Vector3(77.6, 1.35, -4.8))
	_gira = 0.16
	return [["reposo", 3.0]]


func _caballero_camina() -> Array:
	_en(Vector3(74.4, 0, -4.6), PI / 2 - 0.3, Vector3(81.6, 0.05, -3.4), Vector3(1.4, 2.0, 7.6))
	_sigue = 5.0
	return [["andar", 2.6, {"avanza": 1.6, "velocidad": 1.6}]]


func _caballero_tajo() -> Array:
	_en(Vector3(78.4, 0, -5.2), -0.45, Vector3(77.0, 0.05, -2.7), Vector3(0.6, 1.9, 6.4), Vector3(77.9, 1.3, -4.4))
	return [["reposo", 0.2], ["aviso_tajo", 0.7], ["tajo", 0.45, {"avanza": 0.8}], ["aviso_tajo", 0.4, {"izquierda": true}], ["tajo", 0.75, {"avanza": 0.6}]]


func _caballero_estocada() -> Array:
	_en(Vector3(75.4, 0, -5.0), PI / 2 - 0.12, Vector3(80.6, 0.05, -3.4), Vector3(0.6, 1.9, 7.4), Vector3(77.4, 1.3, -4.8))
	_sigue = 2.0
	return [["aviso_estocada", 1.0], ["estocada", 0.35, {"avanza": 8.0}], ["estocada", 0.5]]


func _caballero_cae() -> Array:
	_en(Vector3(78, 0, -5), 0.3, Vector3(75.7, 0.05, -2.9), Vector3(0.6, 1.8, 6.4), Vector3(77.8, 1.0, -4.6))
	return [["derrota", 3.9]]


# ---- El Ladrón, en la plaza (solo para enseñarlo: aún no está en el juego) ----

func _ladron_presenta() -> Array:
	_en(Vector3(0.4, 0, 6.2), 0.25, Vector3(-1.9, 0.05, 7.6), Vector3(-1.9, 0.9, 6.6), Vector3(-0.2, 1.4, 6.4))
	_gira = 0.18
	return [["reposo", 2.6]]


func _ladron_camina() -> Array:
	_en(Vector3(-3.4, 0, 6.6), PI / 2 - 0.35, Vector3(4.2, 0.05, 5.0), Vector3(1.4, 1.9, 7.6))
	_sigue = 5.0
	return [["andar", 1.7, {"avanza": 1.4, "velocidad": 1.4}], ["correr", 1.0, {"avanza": 4.6, "velocidad": 4.6}]]


func _ladron_roba() -> Array:
	_en(Vector3(-1.6, 0, 6.0), PI / 2 - 0.1, Vector3(1.6, 0.05, 6.4), Vector3(0.6, 1.8, 6.8), Vector3(-0.2, 1.3, 6.2))
	return [["aviso_robo", 0.8], ["robo", 0.16, {"avanza": 8.0}], ["robo", 0.7], ["risa", 1.6]]


func _ladron_tajos() -> Array:
	_en(Vector3(0.6, 0, 5.4), -0.45, Vector3(-0.9, 0.05, 8.1), Vector3(0.6, 2.2, 7.0), Vector3(0.0, 1.4, 6.0))
	return [["aviso_tajos", 0.85], ["tajos", 1.25, {"avanza": 0.6}]]


func _ladron_giro() -> Array:
	_en(Vector3(0.2, 0, 5.8), -0.3, Vector3(-2.6, 0.05, 8.0), Vector3(0.6, 2.4, 7.4), Vector3(-0.1, 1.4, 6.0))
	return [["aviso_giro", 0.9], ["giro", 1.6]]


func _ladron_cae() -> Array:
	_en(Vector3(0.2, 0, 6.0), 0.3, Vector3(-2.2, 0.05, 7.8), Vector3(0.6, 1.9, 6.6), Vector3(-0.1, 1.1, 6.2))
	return [["derrota", 3.4]]
