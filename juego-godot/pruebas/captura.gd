extends Node
## Abre el juego, prepara una situación y guarda una imagen. Uso:
## godot --path juego-godot res://pruebas/captura.tscn -- <situación> <salida.png>

var _escena: Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Juego.azar.seed = 11
	get_viewport().disable_3d = true # solo se dibujan los últimos cuadros: así tarda poco
	Calidad.automatico = false
	Sonido.silencio = true
	_escena = load("res://escenas/principal.tscn").instantiate()
	_escena.zona_inicial = load("res://escenas/zonas/plaza_robleda.tscn") # la plaza suelta, sin el resto del mundo
	add_child(_escena)
	await _pasos(20)
	await call(StringName("_" + a[0]))
	get_viewport().disable_3d = false
	await _pasos(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _portada() -> void:
	await _pasos(10)


func _jugar(donde: Vector3) -> void:
	_escena.empezar()
	Juego.heroe.global_position = donde
	Juego.heroe._y_visible = donde.y
	_escena.camara.colocar_en_heroe()
	_escena.camara._distancia = 19.0
	Juego.decir("", 0.0)


func _inicio() -> void:
	_jugar(Vector3(0, 0.05, 6.5))
	await _pasos(60)


func _terraza() -> void:
	_jugar(Vector3(-3.6, 2.45, -6.4))
	await _pasos(60)


func _colocar_bestia(donde: Vector3, rumbo: float) -> Bestia:
	var b: Bestia = Juego.criatura
	b.reponer()
	b._p = donde
	b.rumbo = rumbo
	b._alto = 1.7
	for q in b.patas:
		q.pie = b._apoyo(q)
	b.estado = Bestia.Estado.RONDA
	b._agacha = 0.0
	b._piensa = 99.0
	return b


func _embestida() -> void:
	_jugar(Vector3(-1.0, 0.05, 6.0))
	var b := _colocar_bestia(Vector3(4.5, 0, 6.4), -PI / 2)
	await _pasos(20)
	b._preparar_embestida(0.3)
	b.rumbo = -PI / 2
	for i in 400:
		await get_tree().process_frame
		if b.estado == Bestia.Estado.ATURDIDA:
			break
	await _pasos(int(OS.get_environment("ESPERA")) if OS.has_environment("ESPERA") else 9)


func _pilar() -> void:
	_jugar(Vector3(-1.5, 0.05, 6.4))
	var b := _colocar_bestia(Vector3(-0.2, 0, 3.6), -PI / 2)
	await _pasos(20)
	b._embiste_rumbo = -PI / 2
	b.rumbo = -PI / 2
	b._recorrido = 0.0
	b._ir(Bestia.Estado.EMBISTE)
	for i in 400:
		await get_tree().process_frame
		if b.estado == Bestia.Estado.ATURDIDA:
			break
	await _pasos(int(OS.get_environment("ESPERA")) if OS.has_environment("ESPERA") else 14)


func _zarpazo() -> void:
	_jugar(Vector3(-0.6, 0.05, 6.6))
	var b := _colocar_bestia(Vector3(1.6, 0, 4.0), -0.7)
	await _pasos(10)
	b._ir(Bestia.Estado.ZARPA_AVISO)
	for i in 200:
		await get_tree().process_frame
		if b.estado == Bestia.Estado.ZARPAZO:
			break
	await _pasos(4)


func _piedra() -> void:
	_jugar(Vector3(-4.0, 0.05, 6.2))
	var b := _colocar_bestia(Vector3(2.0, 0, 5.0), -1.4)
	await _pasos(10)
	b._ir(Bestia.Estado.PIEDRA_AVISO)
	for i in 200:
		await get_tree().process_frame
		if b.t > 0.8:
			break


func _pisoton() -> void:
	_jugar(Vector3(-3.0, 0.05, 7.0))
	var b := _colocar_bestia(Vector3(1.5, 0, 4.0), -1.0)
	await _pasos(10)
	b._ir(Bestia.Estado.PISA_AVISO)
	for i in 200:
		await get_tree().process_frame
		if b.estado == Bestia.Estado.DESCANSA:
			break
	await _pasos(18)


func _barril() -> void:
	_jugar(Vector3(-4.1, 0.05, 4.6))
	var b := _colocar_bestia(Vector3(2.2, 0, 4.0), -PI / 2)
	await _pasos(10)
	Juego.heroe.rumbo = PI / 2
	Juego.heroe._atacar(PI / 2)
	await _pasos(int(OS.get_environment("ESPERA")) if OS.has_environment("ESPERA") else 24)


func _pausa() -> void:
	_jugar(Vector3(0, 0.05, 6.5))
	await _pasos(20)
	_escena.hud.alternar_pausa()
	await _pasos(3)


func _creditos() -> void:
	_escena.hud._ver_creditos()
	await _pasos(3)


func _hablar() -> void:
	_jugar(Vector3(-4.6, 2.45, -7.6))
	await _pasos(40)
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		if v.nombre == "Marta":
			v.hablar()
	await _pasos(3)


func _final() -> void:
	_jugar(Vector3(-1.5, 0.05, 6.4))
	var b := _colocar_bestia(Vector3(2.5, 0, 4.6), -1.2)
	await _pasos(10)
	b._herir(99.0)
	await _pasos(260)


## Avisos de ataque en condiciones difíciles.
func _aviso(estado: Bestia.Estado, heroe: Vector3, donde: Vector3, giro := 0.12, polvo := false) -> void:
	_jugar(heroe)
	var d := heroe - donde
	var b := _colocar_bestia(donde, atan2(d.x, d.z))
	_escena.camara._giro_deseado = giro
	await _pasos(90)
	b._piensa = 99.0
	b._ir(estado)
	for i in 300:
		await get_tree().process_frame
		if b._marca:
			break
	if polvo:
		Efectos.polvo(b.global_position + b._adelante() * 2.0, 26, 2.0, 1.3, 1.6)
		Efectos.grava(b.global_position + b._adelante() * 2.0, 30, 7.0)
	await _pasos(6)


func _piedra_lejos() -> void:
	await _aviso(Bestia.Estado.PIEDRA_AVISO, Vector3(-7, 0.05, 7.6), Vector3(3.5, 0, 6.5))


func _piedra_muro() -> void:
	await _aviso(Bestia.Estado.PIEDRA_AVISO, Vector3(3.0, 0.05, 8.2), Vector3(4.2, 0, 2.2))


func _brazos_polvo() -> void:
	await _aviso(Bestia.Estado.ZARPA_AVISO, Vector3(-0.6, 0.05, 7.2), Vector3(1.6, 0, 4.6), 0.12, true)


func _brazos_girada() -> void:
	await _aviso(Bestia.Estado.ZARPA_AVISO, Vector3(1.0, 0.05, 3.6), Vector3(1.6, 0, 6.8), 0.7)


func _tendida() -> void:
	_jugar(Vector3(-2.5, 0.05, 6.6))
	var b := _colocar_bestia(Vector3(2.5, 0, 4.6), -1.0)
	await _pasos(20)
	b._tenderse()
	for i in 400:
		await get_tree().process_frame
		if b.t > 1.7:
			break


## El héroe de cerca, en la plaza.
func _heroe() -> void:
	_jugar(Vector3(-1.0, 0.05, 6.8))
	Juego.heroe.rumbo = 0.35
	await _pasos(40)
	_escena.camara.process_mode = PROCESS_MODE_DISABLED
	var p: Vector3 = Juego.heroe.global_position
	_escena.camara.global_position = p + Vector3(0.4, 2.2, 3.4)
	_escena.camara.look_at(p + Vector3.UP * 1.1)
	await _pasos(5)
