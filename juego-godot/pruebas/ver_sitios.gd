extends Node
## Muchas capturas de una zona de una sola vez, como se ve al jugar: una por sitio, juntas en láminas de 3x3.
## -- <zona> <salida sin extensión> <x,z[,giro[,hora]]>... (o «puntos»: todos los sitios marcados) [vida=N] [grande] [hud]

const LADO := Vector2i(640, 360)


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var grande := "grande" in a
	var con_hud := "hud" in a
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = 1.0 if grande else 0.45
	Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_sitios_%s.json" % a[0]
	Partida.nueva("Prueba", 3)
	Partida.hora = 0.3
	for z in MapaDibujado.NOMBRES:
		Partida.marcar("susurro_" + z)
	for t: String in a:
		if t.begins_with("vida="):
			Partida.vida = int(t.substr(5))
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	await _pasos(3)
	e._poner_zona(StringName(a[0]))
	Juego.modo = Juego.Modo.JUGANDO
	e.hud.visible = con_hud
	var sitios := []
	for t: String in a.slice(2):
		if t == "puntos":
			for p: String in Juego.zona.puntos:
				var q: Vector3 = Juego.zona.puntos[p]
				if not sitios.any(func(o: Array) -> bool: return Vector2(o[0], o[1]).distance_to(Vector2(q.x, q.z)) < 5.0):
					sitios.append([q.x, q.z, 0.12, 0.3, p])
		elif "," in t:
			var n := t.split_floats(",")
			sitios.append([n[0], n[1], n[2] if n.size() > 2 else 0.12, n[3] if n.size() > 3 else 0.3, t])
	var hoja := Image.create(LADO.x * 3, LADO.y * 3, false, Image.FORMAT_RGB8)
	for i in sitios.size():
		var s: Array = sitios[i]
		e._colocar(Transform3D(Basis(), Juego.zona.punto(s[0], s[1]) + Vector3.UP * 0.1))
		e.camara.colocar_en_heroe()
		e.camara._distancia = 17.0
		Partida.hora = s[3]
		e.camara._giro_deseado = s[2]
		Juego.giro = s[2]
		await get_tree().create_timer(1.0).timeout
		get_viewport().disable_3d = false
		await _pasos(6) # el reflejo del agua y la bruma tardan unos cuadros en llegar
		await RenderingServer.frame_post_draw
		var foto := get_viewport().get_texture().get_image()
		get_viewport().disable_3d = true
		foto.convert(Image.FORMAT_RGB8)
		print(i, " ", s[4], " ", Vector2(s[0], s[1]).snappedf(0.1))
		if grande:
			foto.save_jpg("%s_%d.jpg" % [a[1], i], 0.9)
			continue
		foto.resize(LADO.x, LADO.y, Image.INTERPOLATE_BILINEAR)
		hoja.blit_rect(foto, Rect2i(Vector2i.ZERO, LADO), Vector2i(i % 9 % 3, i % 9 / 3) * LADO)
		if i % 9 == 8 or i == sitios.size() - 1:
			hoja.save_jpg("%s_%d.jpg" % [a[1], i / 9], 0.85)
			hoja.fill(Color.BLACK)
	OS.kill(OS.get_process_id()) # Godot se cuelga al cerrar con Vulkan por software


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame
