extends Node
## Fotografía la pantalla de título del juego de verdad. Uso:
## godot --path juego-godot res://pruebas/portada.tscn -- <salida.png> [con_partida]
## Con la variable VISTAS="x,y,z,mx,my,mz;..." prueba otros encuadres (sitio de la cámara y a dónde mira).


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Partida.ruta = "user://partida_portada.json"
	Partida.nueva("Prueba" if a.size() > 1 else "", 0)
	Calidad.automatico = false
	Sonido.silencio = true
	get_viewport().disable_3d = true
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	for i in 60:
		await get_tree().process_frame
	get_viewport().disable_3d = false
	var vistas := OS.get_environment("VISTAS")
	if vistas == "":
		await _foto(a[0])
	else:
		e.camara.process_mode = PROCESS_MODE_DISABLED
		var n := 0
		for v in vistas.split(";"):
			var f := v.split_floats(",")
			if f.size() > 6:
				Juego.heroe.colocar(Transform3D(Basis(), Vector3(f[6], f[7], f[8])))
			e.camara.global_position = Vector3(f[0], f[1], f[2])
			e.camara.look_at(Vector3(f[3], f[4], f[5]))
			await _foto(a[0].replace(".png", "_%d.png" % n))
			n += 1
	get_tree().quit()


func _foto(donde: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(donde)
