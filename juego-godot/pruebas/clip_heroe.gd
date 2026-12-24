extends Node
## Graba al héroe en la plaza haciendo cada movimiento, sin tocar la partida del jugador. Uso:
## godot --path juego-godot --fixed-fps 30 res://pruebas/clip_heroe.tscn -- <toma> <carpeta>
## Tomas: andar, correr, escalera, espada, bloquear, dash. Guarda un JPG por cuadro.

const CUADROS := 30

var _escena: Node
var _h: Heroe
var _camara: Camera3D
var _mira := Vector3.ZERO
var _desde := Vector3(0, 2.6, 5.2)   ## de dónde mira la cámara, respecto al héroe


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Partida.ruta = "user://partida_clip_%s.json" % a[0]
	Partida.nueva("Prueba", 0)
	Partida.habilidades = ["bloquear", "dash"]
	Juego.azar.seed = 11
	get_viewport().disable_3d = true
	Calidad.automatico = false
	Sonido.silencio = true
	_escena = load("res://escenas/principal.tscn").instantiate()
	_escena.zona_inicial = load("res://escenas/zonas/plaza_robleda.tscn")
	add_child(_escena)
	await _pasos(10)
	_escena.empezar()
	_h = Juego.heroe
	# la bestia no sale en este clip
	Juego.criatura.process_mode = PROCESS_MODE_DISABLED
	Juego.criatura.remove_from_group(&"criaturas")
	Juego.criatura.global_position.y = -60.0
	Juego.criatura.visible = false
	for o in _escena.find_children("*", "RigidBody3D", true, false): # sitio libre para moverse
		o.queue_free()
	for c in _escena.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	_camara = Camera3D.new()
	_camara.fov = 34
	add_child(_camara)
	_camara.make_current()
	var guion: Array = call("_" + a[0])
	await _pasos(25)
	get_viewport().disable_3d = false
	var n := 0
	for tramo: Array in guion:
		for i in int(tramo[0] * CUADROS):
			var c: Dictionary = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": false, "bloquea": false}
			var pide: Dictionary = tramo[1]
			for k: String in pide:
				if not k in ["golpe", "esquiva", "ataque"] or i == 0:
					c[k] = pide[k]
			if c.mueve is Vector2 and c.mueve != Vector2.ZERO: # direcciones del mundo, no de la cámara
				var l := Basis(Vector3.UP, -Juego.giro) * Vector3(c.mueve.x, 0, c.mueve.y)
				c.mueve = Vector2(l.x, l.z)
			_h.control = c
			if i == 0 and pide.has("ataque"):
				_h.recibir_golpe(_h.global_position + _h.adelante() * 2.0)
			await get_tree().process_frame
			_seguir()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [a[1], a[0], n], 0.95)
			n += 1
	get_tree().quit()


func _process(_delta: float) -> void:
	if _camara:
		_seguir()


func _seguir() -> void:
	var p := _h.global_position + Vector3(0, 0.95, 0)
	_mira = p if _mira == Vector3.ZERO or _mira.distance_to(p) > 4.0 else _mira.lerp(p, 0.12)
	_camara.global_position = _mira + _desde
	_camara.look_at(_mira)


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _en(donde: Vector3, rumbo: float) -> void:
	_h.colocar(Transform3D(Basis.IDENTITY, donde))
	_h.rumbo = rumbo


func _andar() -> Array:
	_en(Vector3(-1.9, 0.05, 8.7), 0.5)
	return [[0.8, {}], [1.7, {"mueve": Vector2(1, -0.08)}], [0.4, {}]]


func _correr() -> Array:
	_en(Vector3(-1.9, 0.05, 8.4), PI / 2)
	_desde = Vector3(0.8, 2.6, 5.8)
	return [[0.2, {}], [0.85, {"mueve": Vector2(1, 0), "corre": true}], [1.0, {"mueve": Vector2(-1, 0.03), "corre": true}], [0.6, {"mueve": Vector2(0.9, -0.1), "corre": true}], [0.4, {}]]


func _escalera() -> Array:
	_en(Vector3(0.3, 0.05, 2.9), PI)
	_desde = Vector3(5.2, 2.6, 3.4)
	return [[0.2, {}], [2.0, {"mueve": Vector2(0, -1)}], [1.0, {"mueve": Vector2(0, 1), "corre": true}]]


func _espada() -> Array:
	_en(Vector3(-1.5, 0.05, 8.6), 1.1)
	return [[0.3, {}], [0.27, {"golpe": true}], [0.27, {"golpe": true}], [0.8, {"golpe": true}]]


func _bloquear() -> Array:
	_en(Vector3(-0.5, 0.05, 8.6), 0.9)
	return [[0.3, {}], [0.5, {"bloquea": true}], [0.6, {"bloquea": true, "ataque": true}], [0.8, {"bloquea": true, "mueve": Vector2(0.8, 0.6)}],
		[0.6, {"bloquea": true, "ataque": true}], [0.3, {}]]


func _dash() -> Array:
	_en(Vector3(-1.7, 0.05, 8.5), PI / 2)
	_desde = Vector3(0.6, 2.8, 6.4)
	return [[0.3, {}], [0.6, {"mueve": Vector2(1, 0), "esquiva": true}], [0.65, {"mueve": Vector2(-0.95, 0.2), "esquiva": true}],
		[0.45, {"mueve": Vector2(1, -0.15), "esquiva": true}], [0.4, {}]]
