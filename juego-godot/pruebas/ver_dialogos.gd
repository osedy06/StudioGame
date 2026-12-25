extends Node
## Imágenes de la tarjeta de diálogo con quien se pida. Uso: xvfb-run -a godot --path . res://pruebas/ver_dialogos.tscn -- <carpeta> [id...]
## Con un guion delante (-marta) se ve lo que dice al pasar, sin abrir la tarjeta.

const ZONA := {"nico": &"bosque", "emi": &"bosque", "ines": &"cementerio", "ubalda": &"pantano", "vera": &"pantano", "cosme": &"pantano", "fermin": &"pantano"}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba.json"
	Partida.nueva("Edu", 3)
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	get_viewport().disable_3d = true
	for que: String in a.slice(1):
		var id := que.trim_prefix("-")
		await _pasos(3)
		e._poner_zona(ZONA.get(id, &"robleda"))
		Juego.modo = Juego.Modo.JUGANDO
		await _pasos(3)
		var v: Vecino = get_tree().get_nodes_in_group(&"vecinos").filter(func(x: Vecino) -> bool: return x.id == id)[0]
		v.paseo = 0.0
		e._colocar(Transform3D(Basis(), v.global_position + Vector3(0.9, 0.1, 1.2)))
		e.camara.colocar_en_heroe()
		e.camara._distancia = 9.0
		e.hud.get_node("Portada").visible = false
		await _pasos(20)
		if que.begins_with("-"):
			e.camara._distancia = 6.0
			v._calla = 0.0
		else:
			v.hablar()
			e.hud.paneles._letras = 9999.0
		await _pasos(12)
		get_viewport().disable_3d = false
		await _pasos(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].path_join("dialogo-%s.png" % id))
		get_viewport().disable_3d = true
		if e.hud.paneles.ocupado():
			e.hud.paneles._cerrar()
	get_tree().quit()


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame
