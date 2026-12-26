extends Node
## Comprueba que los efectos de Effekseer salen con los golpes de verdad y se borran solos. Necesita pantalla. Uso:
## xvfb-run -a godot --fixed-fps 60 --path . res://pruebas/estallidos.tscn [-- <carpeta para tres imágenes de cada uno>]

const NOMBRES := ["golpe", "parada", "curar"]

var _fallos := 0
var _carpeta := ""
var _camara: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_carpeta = a[0] if a.size() > 0 else ""
	get_viewport().disable_3d = true
	Calidad.automatico = false
	Calidad.nivel = 2
	Sonido.silencio = true
	Partida.ruta = "user://partida_estallidos.json"
	Partida.nueva("Prueba", 0)
	Partida.habilidades = ["bloquear", "dash", "remate"]
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	e.zona_inicial = load("res://escenas/zonas/plaza_robleda.tscn")
	add_child(e)
	await _pasos(10)
	e.empezar()
	var h := Juego.heroe
	Juego.criatura.process_mode = PROCESS_MODE_DISABLED
	h.colocar(Transform3D(Basis.IDENTITY, Vector3(-1.5, 0.05, 8.6)))
	h.rumbo = -PI / 2 # de lado, para que nada tape el golpe
	for c in e.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	_camara = Camera3D.new()
	_camara.fov = 34
	add_child(_camara)
	_camara.make_current()
	await _pasos(25)
	_camara.look_at_from_position(h.global_position + Vector3(0, 3.2, 7.0), h.global_position + Vector3.UP)
	for n: String in NOMBRES:
		_ver("carga " + n, Efectos._efk.has(n) and Efectos._efk[n] != null)

	h.corazones = 1
	h.curar(1)
	await _sale("curar", 14)

	h.bloqueando = true
	h._bloquea_desde = h._t
	h._parar_golpe(h.global_position + h.adelante() * 2.0, 0.5)
	h.invulnerable = 0.0 # que no parpadee en la imagen
	await _sale("parada", 3)
	h._bloquea_desde = -10.0
	h._parar_golpe(h.global_position + h.adelante() * 2.0, 0.5)
	await _pasos(2)
	_ver("parar tarde no lo saca", _vivos().is_empty())
	h.bloqueando = false
	await _pasos(60)

	Efectos.estallido("golpe", h.global_position + h.adelante() * 1.2 + Vector3.UP, 0.16, Color(1.0, 0.75, 0.45, 0.8))
	await _sale("golpe", 3)

	Calidad.nivel = 0
	Efectos.estallido("golpe", h.global_position, 0.16)
	_ver("con los efectos bajos no sale", _vivos().is_empty())
	print("ESTALLIDOS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _vivos() -> Array:
	return Juego.zona.get_children().filter(func(n: Node) -> bool: return n.is_class("EffekseerEmitter3D") and not n.is_queued_for_deletion())


func _sale(nombre: String, cuadro: int) -> void:
	_ver("sale " + nombre, _vivos().size() == 1)
	if _carpeta != "":
		get_viewport().disable_3d = false
		await _pasos(cuadro)
		for i in 3:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [_carpeta, nombre, i])
			await _pasos(cuadro)
		get_viewport().disable_3d = true
	await _pasos(240)
	_ver("se borra " + nombre, _vivos().is_empty())


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame
