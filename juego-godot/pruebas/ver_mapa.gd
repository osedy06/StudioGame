extends Node
## Imagen del mapa del jugador con plumas y notas: -- <zona> <salida.png> [todo]   ("todo": sin tramos por descubrir)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Sonido.silencio = true
	Calidad.automatico = false
	get_viewport().disable_3d = true
	Partida.ruta = "user://partida_prueba.json"
	Partida.nueva("Prueba", 3)
	for s: Array in MapaDibujado.SITIOS.get(a[0], []):
		Partida.banderas[s[0]] = true
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	for i in 3:
		await get_tree().process_frame
	for z: StringName in [&"robleda", &"bosque", &"cripta", &"mina"]:
		e._poner_zona(z)
		Juego.zona.guardar_mapa()
		if z == StringName(a[0]):
			break
	for z: String in e.ZONAS.keys():
		if not Partida.mapas.has(z):
			Partida.mapas[z] = {"x": 0, "z": 0, "ancho": 30, "fondo": 30, "celda": 3, "visto": "0".repeat(100)}
	Juego.modo = Juego.Modo.JUGANDO
	Juego.en_mundo = true
	e.hud.portada.visible = false
	var m: ZonaMapa = Juego.zona
	var u := m._util
	var w := int(ceil(u.size.x / 3.0))
	for n in m._visto.size():
		var x := u.position.x + (n % w) * 3.0
		var z := u.position.y + (n / w) * 3.0
		m._visto[n] = 50 if a.size() > 2 or absf(z - u.get_center().y) < 22 and x < u.position.x + u.size.x * 0.6 else 49 if absf(z - u.get_center().y) < 34 and x < u.position.x + u.size.x * 0.75 else 48
	var c := Vector2(u.get_center())
	for p: Array in [[-20, 4, "Aquí hay una piedra rara, volver con mejor pico", 0], [-17, 6, "Rosa miente", 0], [-14, 3, "", 0], [-30, -10, "En la otra vida esto estaba abierto y había alguien esperando dentro, mirar otra vez", -1], [u.size.x / 2.0 - 4, u.size.y / 2.0 - 4, "Esquina", 0], [-u.size.x / 2.0 + 3, -u.size.y / 2.0 + 3, "La otra esquina", 0]]:
		Partida.plumas.append({"zona": a[0], "x": c.x + p[0], "y": m.suelo(c.x + p[0], c.y + p[1]), "z": c.y + p[1], "texto": p[2], "vida": p[3]})
	Juego.heroe.colocar(Transform3D(Basis(), m.punto(c.x, c.y)))
	e.hud.paneles.abrir_mapa()
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
