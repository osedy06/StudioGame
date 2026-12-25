extends Node
## Mira unos sitios de una zona desde los cuatro lados, con la cámara del juego, y los junta en una imagen (una fila por sitio).
## -- <zona> <salida.png> <x,z> [x,z]... [baja]   (con «baja», con la cámara acercada y mirando al horizonte)

const LADO := Vector2i(640, 360)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = 0.5
	Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_giros_%s.json" % a[0]
	Partida.nueva("Prueba", 3)
	Partida.hora = 0.3
	for z in ["robleda", "bosque", "cripta", "mina", "jardin", "salas", "pantano", "hondo"]:
		Partida.marcar("susurro_" + z)
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	await _pasos(3)
	e._poner_zona(StringName(a[0]))
	Juego.modo = Juego.Modo.JUGANDO
	e.hud.visible = false
	var baja := a[-1] == "baja"
	var sitios := a.slice(2, -1 if baja else a.size())
	var hoja := Image.create(LADO.x * 4, LADO.y * sitios.size(), false, Image.FORMAT_RGB8)
	for i in sitios.size():
		var x := float(sitios[i].get_slice(",", 0))
		var z := float(sitios[i].get_slice(",", 1))
		e._colocar(Transform3D(Basis(), Juego.zona.punto(x, z) + Vector3.UP * 0.1))
		e.camara.colocar_en_heroe()
		for k in 4:
			var giro: float = 0.12 + k * PI / 2
			e.camara._giro_deseado = giro
			e.camara._cae = -1.0 if baja else 0.0
			Juego.giro = giro
			await get_tree().create_timer(1.6).timeout
			get_viewport().disable_3d = false
			await _pasos(4)
			await RenderingServer.frame_post_draw
			var foto := get_viewport().get_texture().get_image()
			get_viewport().disable_3d = true
			foto.convert(Image.FORMAT_RGB8)
			foto.resize(LADO.x, LADO.y, Image.INTERPOLATE_BILINEAR)
			hoja.blit_rect(foto, Rect2i(Vector2i.ZERO, LADO), Vector2i(k * LADO.x, i * LADO.y))
			print(a[0], " ", sitios[i], " giro ", k, " inclinación %.2f" % e.camara.inclinacion)
	hoja.save_jpg(a[1], 0.85)
	get_tree().quit()


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame
