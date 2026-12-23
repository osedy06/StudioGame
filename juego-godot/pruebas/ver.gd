extends Node
## Guarda una imagen de cualquier punto del mundo. Uso:
## godot --path . res://pruebas/ver.tscn -- <zona> <x> <z> <salida.png> [hora] [mapa|juego] [vida]
## "mapa" mira desde arriba toda la zona; "juego" es lo que se ve al jugar.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_viewport().disable_3d = true
	Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba.json"
	Partida.nueva("Prueba", 3)
	Partida.vida = int(a[6]) if a.size() > 6 else 0
	Partida.hora = float(a[4]) if a.size() > 4 else 0.3
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	await _pasos(3)
	var t := Time.get_ticks_msec()
	e._poner_zona(StringName(a[0]))
	print("zona lista en ", Time.get_ticks_msec() - t, " ms")
	Juego.modo = Juego.Modo.JUGANDO
	var x := float(a[1])
	var z := float(a[2])
	e._colocar(Transform3D(Basis(), Juego.zona.punto(x, z) + Vector3.UP * 0.1))
	e.camara.colocar_en_heroe()
	e.camara._distancia = 17.0
	Partida.hora = float(a[4]) if a.size() > 4 else 0.3
	await _pasos(30)
	e.hud.get_node("Portada").visible = false
	if a.size() > 5 and a[5] == "mapa":
		var c := Camera3D.new()
		var zona: ZonaMapa = Juego.zona
		add_child(c)
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.size = zona.terreno.fondo * 0.95 if x == 0 and z == 0 else 50.0
		c.far = 400
		var m := zona.limites.get_center() if x == 0 and z == 0 else Vector2(x, z)
		c.position = Vector3(m.x, 0, m.y) + Vector3(0, 100, 70)
		c.look_at(Vector3(m.x, 0, m.y))
		c.make_current()
		e.hud.visible = false
	get_viewport().disable_3d = false
	await _pasos(4)
	await RenderingServer.frame_post_draw
	print("dibujos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triángulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_viewport().get_texture().get_image().save_png(a[3])
	get_tree().quit()


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame
