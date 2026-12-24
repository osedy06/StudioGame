extends Node
## Comprueba el botón del sonido de ambiente y guarda una imagen de la pausa: -- <salida.png>

func _ready() -> void:
	Partida.ruta = "user://partida_prueba.json"
	Partida.nueva("Prueba", 3)
	process_mode = PROCESS_MODE_ALWAYS
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	for i in 5:
		await get_tree().process_frame
	e._poner_zona(&"robleda")
	Juego.modo = Juego.Modo.JUGANDO
	Juego.en_mundo = true
	e.hud.portada.visible = false
	await get_tree().create_timer(3.0).timeout
	var antes := Sonido.ambiente
	e.hud.alternar_pausa()
	var b: Button = e.hud._boton_ambiente
	for i in 3:
		b.pressed.emit()
		await get_tree().create_timer(0.3).timeout
		print("AMBIENTE ", b.text, " | suena ", e._fondo.playing, " a ", e._fondo.volume_db, " dB")
	print("AMBIENTE vuelve a lo de antes: ", Sonido.ambiente == antes)
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
