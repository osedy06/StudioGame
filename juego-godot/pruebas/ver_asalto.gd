extends Node
## Guarda imágenes de cómo se nota un ataque desde cualquier punto del mundo. Uso (con ventana, no --headless):
## godot --path . res://pruebas/ver_asalto.tscn -- <zona> <x> <z> <hora> <salida sin .jpg> <segundos,segundos> <va|rota|quedo|dano que ya lleva, de 0 a 1> <sitio> [monstruo]
## "va": empieza el ataque. "rota": la casa cae enseguida. "quedo": ya no hay monstruo, solo la casa dañada.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_viewport().disable_3d = true
	Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_senal.json"
	Partida.nueva("Prueba", 3)
	Partida.hora = float(a[3])
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	await _p(10)
	e._poner_zona(StringName(a[0]))
	Juego.modo = Juego.Modo.JUGANDO
	e._colocar(Transform3D(Basis(), Juego.zona.punto(float(a[1]), float(a[2])) + Vector3.UP * 0.1))
	e.camara.colocar_en_heroe()
	e.hud.get_node("Portada").visible = false
	await _p(60)
	var s: Asaltos = null
	for hijo in e.get_children():
		if hijo is Asaltos:
			s = hijo
	if a[6] == "quedo":
		var casa: StringName = Asaltos.SITIOS[a[7]].casa
		Asaltos.al_dia().danos[String(casa)] = Partida.tiempo + 600.0
		Partida.poner_estado_edificio(casa, Edificio.Estado.DANADO)
		s._humear(casa)
	else:
		s.empezar(a[8] if a.size() > 8 else "madre", a[7])
		if a[6] == "rota":
			Asaltos.al_dia().activo.dano = 0.999
			s.bicho.ir(&"asedia")
		elif a[6].is_valid_float():
			Asaltos.al_dia().activo.dano = float(a[6])
			s.bicho.alerta = 0.0
			s.barra.empezar(s.bicho, float(a[6]), false)
	var n := 0
	for t: String in a[5].split(","):
		var hasta := int(float(t) * 120)
		await _p(hasta - n)
		n = hasta
		get_viewport().disable_3d = false
		get_tree().paused = true
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[4] + "_" + t + ".jpg", 0.92)
		get_viewport().disable_3d = true
		get_tree().paused = false
	print("activo ", Asaltos.al_dia().activo, " danos ", Asaltos.al_dia().danos)
	get_tree().quit()


func _p(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
