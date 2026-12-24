extends "res://pruebas/jugadores.gd"
## Graba lo que suena en la pelea con la bestia de la plaza y mide si se pasa de volumen (eso se oye como distorsión).
## Va a velocidad real. Uso:
## godot --headless --path juego-godot res://pruebas/sonido_pelea.tscn -- <machaca|aprende> <segundos> <semilla> [salida.wav]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_tipo = a[0]
	Partida.ruta = "user://partida_sonido.json"
	Partida.nueva("Prueba", 0)
	Calidad.automatico = false
	_escena = load("res://escenas/principal.tscn").instantiate()
	_escena.zona_inicial = load("res://escenas/zonas/plaza_robleda.tscn")
	add_child(_escena)
	await _tick(10)
	_escena.empezar()
	Juego.azar.seed = int(a[2])
	seed(int(a[2]))
	_azar.seed = int(a[2])
	_escena.repetir()
	await _tick(5)
	Juego.heroe.global_position = Vector3(1, 0.05, 6.5)
	Juego.criatura.despertar()
	var oido := AudioEffectCapture.new() # al final de la cadena: lo mismo que llega a los altavoces
	oido.buffer_length = 2.0
	AudioServer.add_bus_effect(0, oido)
	var todo := PackedVector2Array()
	while _t < float(a[1]):
		_jugar()
		if Juego.heroe.corazones < 3: # que la pelea no se acabe
			Juego.heroe.corazones = 6
		await get_tree().physics_frame
		_t += 1.0 / Engine.physics_ticks_per_second
		todo.append_array(oido.get_buffer(oido.get_frames_available()))
	var pico := 0.0
	var pasadas := 0
	for m in todo:
		var v := maxf(absf(m.x), absf(m.y))
		pico = maxf(pico, v)
		pasadas += int(v > 1.0)
	print("SONIDO %s: %d s, pico %.2f, muestras pasadas de volumen %d (%.2f %%)" % [_tipo, todo.size() / AudioServer.get_mix_rate(), pico, pasadas, 100.0 * pasadas / maxi(1, todo.size())])
	if a.size() > 3:
		var bytes := PackedByteArray()
		bytes.resize(todo.size() * 4)
		for i in todo.size():
			bytes.encode_s16(i * 4, int(clampf(todo[i].x, -1, 1) * 32767))
			bytes.encode_s16(i * 4 + 2, int(clampf(todo[i].y, -1, 1) * 32767))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.stereo = true
		w.mix_rate = int(AudioServer.get_mix_rate())
		w.data = bytes
		w.save_to_wav(a[3])
	get_tree().quit(int(pico > 1.0))
