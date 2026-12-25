extends Node
## Comprobaciones rápidas de las piezas que no se ven a simple vista. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/comprobaciones.tscn

var _fallos := 0


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba.json"
	Partida.nueva("Prueba", 0)
	await _muro_sin_apoyo()
	await _barril_a_la_bestia()
	await _trucos()
	await _boton_de_bloqueo()
	await _funda_y_escudo()
	await _correr_o_dash()
	_estado_de_edificio()
	await _todo_vuelve_a_su_sitio()
	await _portada_y_partida()
	print("COMPROBACIONES: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _comprobar(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## El título va sin criaturas y al atardecer; al continuar vuelven las criaturas, los trastos y la hora guardada.
func _portada_y_partida() -> void:
	_escena.free() # la de las pruebas de antes, que tiene a la bestia
	Partida.nueva("Prueba", 0)
	Partida.hora = 0.2
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	await _pasos(30)
	_comprobar("en el título no hay criaturas", get_tree().get_nodes_in_group(&"criaturas").is_empty())
	_comprobar("en el título atardece", is_equal_approx(Ambiente.hora(), 0.46))
	await e.empezar()
	await _pasos(10)
	_comprobar("al jugar vuelven las criaturas", not get_tree().get_nodes_in_group(&"criaturas").is_empty())
	_comprobar("al jugar vuelve la hora guardada", absf(Ambiente.hora() - 0.2) < 0.02)
	_comprobar("al jugar ya no está la portada", Juego.modo == Juego.Modo.JUGANDO and not e.hud.portada.visible)
	e.queue_free()


## Pulsa de verdad cada botón de bloqueo: cubre desde el principio; si se lo han robado, no.
func _boton_de_bloqueo() -> void:
	_escena.repetir()
	await _pasos(20)
	var h := Juego.heroe
	Juego.criatura.process_mode = PROCESS_MODE_DISABLED
	h.control = {}
	var raton := InputEventMouseButton.new()
	raton.button_index = MOUSE_BUTTON_RIGHT
	var ele := InputEventKey.new()
	ele.physical_keycode = KEY_L
	var hombro := InputEventJoypadButton.new()
	hombro.button_index = JOY_BUTTON_LEFT_SHOULDER
	var habilidades := Partida.habilidades.duplicate()
	for caso: Array in [["clic derecho", raton], ["L", ele], ["L1 del mando", hombro]]:
		for sabe: bool in [false, true]:
			Partida.habilidades = []
			Partida.robado = {} if sabe else {"bloquear": true}
			h.invulnerable = 0.0
			h.aturdido = 0.0
			h.derribado = 0.0
			h.guardia = 1.0
			h.corazones = 6
			caso[1].pressed = true
			Input.parse_input_event(caso[1].duplicate())
			await _pasos(20)
			var paro := h.recibir_golpe(h.global_position + h.adelante() * 2.0) == &"bloqueo"
			caso[1].pressed = false
			Input.parse_input_event(caso[1].duplicate())
			await _pasos(50)
			_comprobar("%s %s" % [caso[0], "para el golpe" if sabe else "no cubre si se lo han robado"], paro == sabe and h.corazones == (6 if sabe else 5) and not h.bloqueando)
	Partida.habilidades = habilidades
	Partida.robado = {}
	Juego.criatura.process_mode = PROCESS_MODE_INHERIT


## La espada sale al pelear y vuelve sola a la funda; el escudo aguanta más que la hoja y desaparece si se lo roban.
func _funda_y_escudo() -> void:
	_escena.repetir()
	await _pasos(5)
	var h := Juego.heroe
	var c := h.cuerpo
	var espera := int((h.ajustes.guardar_tras + 1.0) * Engine.physics_ticks_per_second)
	Juego.criatura.process_mode = PROCESS_MODE_DISABLED
	Juego.criatura.estado = Bestia.Estado.DORMIDA
	_comprobar("empieza con la espada en la funda", c.enfundada and c._guardada.visible and c.malla.mesh != c._entera)
	h.control = {"mueve": Vector2.ZERO, "golpe": true, "esquiva": false}
	await _pasos(3)
	_comprobar("al atacar la saca al momento", not c.enfundada and not c._guardada.visible and c.malla.mesh == c._entera)
	await _pasos(espera)
	_comprobar("sin nadie cerca la guarda sola", c.enfundada and c._guardada.visible)
	h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "bloquea": true}
	await _pasos(3)
	_comprobar("al cubrirse la saca al momento", h.bloqueando and not c.enfundada)
	h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	await _pasos(espera)
	h.sin_espada(true)
	_comprobar("si se la quitan, la funda queda vacía", not c._guardada.visible and c.malla.mesh != c._entera)
	h.sin_espada(false)
	Juego.criatura.estado = Bestia.Estado.DESCANSA
	h.global_position = Juego.criatura.global_position + Vector3(0, 0, 6)
	await _pasos(espera)
	_comprobar("con una criatura despierta cerca la lleva en la mano", not c.enfundada)
	var gasta := []
	for lo_tiene: bool in [false, true]:
		Partida.habilidades = ["bloquear"] if lo_tiene else []
		h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "bloquea": true}
		h.guardia = 1.0
		h.invulnerable = 0.0
		await _pasos(40) # que no cuente como parada a tiempo, que es gratis
		_comprobar("el escudo %s" % ("se ve en el brazo" if lo_tiene else "no se ve antes de conseguirlo"), c.escudo.visible == lo_tiene)
		h.guardia = 1.0 # tenerla alta también cansa: aquí solo cuenta el golpe
		h.recibir_golpe(h.global_position + h.adelante() * 2.0)
		gasta.append(1.0 - h.guardia)
		h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
		await _pasos(120)
	_comprobar("con escudo cada golpe gasta la mitad de guardia (%.2f y %.2f)" % gasta, is_equal_approx(gasta[0], gasta[1] * 2.0) and gasta[1] > 0.0)
	Partida.robado = {"bloquear": true}
	await _pasos(2)
	_comprobar("si le roban el escudo deja de verse", not c.escudo.visible)
	Partida.robado = {}
	Partida.habilidades = []
	h.control = {}
	Juego.criatura.process_mode = PROCESS_MODE_INHERIT


func _tecla(cual: Key, pulsa: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = cual
	e.keycode = cual
	e.pressed = pulsa
	Input.parse_input_event(e)


## Con el dash aprendido: Shift solo corre, dos toques seguidos o la K hacen el dash, y Ctrl camina en sigilo.
func _correr_o_dash() -> void:
	_escena.repetir()
	Juego.criatura.process_mode = PROCESS_MODE_DISABLED
	await _pasos(5)
	var h := Juego.heroe
	h.control = {}
	Partida.habilidades = ["dash"]
	# cada caso: qué se espera y las teclas, con cuántos pasos de física dura cada cosa
	for caso: Array in [["Shift y dirección corre sin dash", false, true, [[KEY_SHIFT, true, 5], [KEY_D, true, 90], [KEY_D, false, 0], [KEY_SHIFT, false, 0]]],
			["dos toques seguidos hacen el dash", true, false, [[KEY_D, true, 8], [KEY_D, false, 8], [KEY_D, true, 60], [KEY_D, false, 0]]],
			["dos toques separados no", false, false, [[KEY_D, true, 8], [KEY_D, false, 50], [KEY_D, true, 60], [KEY_D, false, 0]]],
			["dos direcciones distintas no", false, false, [[KEY_D, true, 8], [KEY_D, false, 8], [KEY_W, true, 60], [KEY_W, false, 0]]],
			["la K hace el dash", true, false, [[KEY_K, true, 10], [KEY_K, false, 30]]]]:
		var hubo := false
		var corrio := false
		for paso: Array in caso[3]:
			_tecla(paso[0], paso[1])
			for i in paso[2]:
				await _pasos(1)
				hubo = hubo or h.esquivando > 0.0
				corrio = corrio or h.corriendo
		await _pasos(90)
		_comprobar(caso[0], hubo == caso[1] and corrio == caso[2])
	_tecla(KEY_CTRL, true)
	_tecla(KEY_A, true)
	await _pasos(40)
	var v := Vector2(h.velocity.x, h.velocity.z).length()
	_comprobar("Ctrl camina en sigilo, despacio y sin bloquear (%.1f m/s)" % v, h.sigilo and not h.bloqueando and is_equal_approx(v, h.ajustes.velocidad_sigilo))
	_tecla(KEY_CTRL, false)
	_tecla(KEY_A, false)
	Partida.habilidades = []
	Juego.criatura.process_mode = PROCESS_MODE_INHERIT


func _muro_sin_apoyo() -> void:
	var muro := EstructuraRompible.new()
	muro.celdas = Vector3i(3, 10, 2)
	muro.material = load("res://materiales/muro.tres")
	add_child(muro)
	await _pasos(2)
	var antes := muro.quedan()
	_comprobar("un pilar entero está completo", antes > 0.99 and muro.sin_apoyo().is_empty())
	muro.romper_en(muro.to_global(muro.caja(1, 2, 0).get_center()), 1.6, Vector3.FORWARD * 5.0)
	await _pasos(4)
	_comprobar("al quitarle la base cae también lo de arriba (queda %d %%)" % roundi(muro.quedan() * 100), muro.quedan() < 0.35)
	_comprobar("lo que cae son trozos con peso", Escombro.activos.size() > 0)
	muro.reponer()
	_comprobar("reponer lo deja como al principio", is_equal_approx(muro.quedan(), antes))
	muro.queue_free()
	Escombro.limpiar()


var _escena: Node


func _barril_a_la_bestia() -> void:
	_escena = load("res://escenas/principal.tscn").instantiate()
	_escena.zona_inicial = load("res://escenas/zonas/plaza_robleda.tscn") # la plaza suelta, sin el resto del mundo
	add_child(_escena)
	await _pasos(10)
	_escena.empezar()
	var b: Bestia = Juego.criatura
	b._p = Vector3(2.2, 0, 4.0)
	b.rumbo = -PI / 2
	b.estado = Bestia.Estado.RONDA
	b._piensa = 99.0
	Juego.heroe.global_position = Vector3(-4.1, 0.05, 4.6)
	await _pasos(20)
	var vida := b.vida
	Juego.heroe._atacar(PI / 2)
	var aturdida := false
	for i in 120:
		await get_tree().physics_frame
		aturdida = aturdida or b.estado == Bestia.Estado.ATURDIDA
	_comprobar("un barril lanzado con la espada hiere y aturde a la bestia", aturdida and b.vida < vida)
	b._firme = 0.0
	b.rumbo = 0.0
	b._ir(Bestia.Estado.RONDA)
	vida = b.vida
	_comprobar("de frente se cubre y no recibe daño", b.recibir_espada(1.0, b._p + Vector3(0, 0, 3)) == &"bloqueo" and b.vida == vida)
	b._ir(Bestia.Estado.RONDA)
	_comprobar("por la espalda sí se la hiere", b.recibir_espada(1.0, b._p - Vector3(0, 0, 3)) == &"golpe" and b.vida < vida)


func _estado_de_edificio() -> void:
	var casa: Edificio = null
	for n in _escena.find_children("*", "Edificio", true, false):
		if n.id:
			casa = n
			break
	_comprobar("hay una casa con nombre para guardar", casa != null)
	if not casa:
		return
	casa.cambiar_estado(Edificio.Estado.EN_RUINAS)
	Partida.edificios = {}
	Partida.cargar()
	_comprobar("la casa en ruinas se recuerda al volver a abrir", Partida.estado_edificio(casa.id, 0) == Edificio.Estado.EN_RUINAS)


func _todo_vuelve_a_su_sitio() -> void:
	Juego.destrozar(Vector3(-5.5, 1.0, 3.6), 3.0, Vector3.LEFT * 4.0)
	await _pasos(30)
	Juego.heroe.recibir_golpe(Vector3.ZERO)
	_escena.repetir()
	await _pasos(60)
	var enteros := true
	for m in _escena.find_children("*", "EstructuraRompible", true, false):
		enteros = enteros and m.quedan() > 0.999
	_comprobar("«Empezar de nuevo» repone los muros", enteros)
	_comprobar("«Empezar de nuevo» quita los escombros (hay %d)" % Escombro.activos.size(), Escombro.activos.is_empty())
	_comprobar("«Empezar de nuevo» repone la vida de los dos", Juego.criatura.vida == Juego.criatura.vida_maxima
		and Juego.heroe.corazones == Juego.heroe.ajustes.corazones)


func _hasta(b: Bestia, estados: Array, tope := 600) -> float:
	var t := 0.0
	while t < tope and not b.estado in estados:
		await get_tree().physics_frame
		t += 1.0
	return t / Engine.physics_ticks_per_second


## Lo que rompe el patrón tiene que tener siempre una pista y una respuesta.
func _trucos() -> void:
	var b: Bestia = Juego.criatura
	var E := Bestia.Estado
	var h := Juego.heroe
	_escena.repetir()
	await _pasos(20)
	b._p = Vector3(2.0, 0, 4.0)
	h.global_position = Vector3(2.0, 0.05, 7.0)
	b.rumbo = 0.0
	b._lado = 0
	b._ir(E.ZARPA_AVISO)
	var espera: float = await _hasta(b, [E.ZARPAZO])
	_comprobar("el zarpazo de verdad enciende la garra (aviso de %.2f s)" % espera, b.patas[0]._mano.material_overlay != null)
	h.invulnerable = 9.0
	b._ir(E.ZARPA_AVISO)
	b._finta = true
	var encendida := false
	while b.estado == E.ZARPA_AVISO:
		await get_tree().physics_frame
		encendida = encendida or b.patas[0]._mano.material_overlay != null
	_comprobar("la finta no la enciende y acaba en otra cosa", not encendida and b.estado in [E.AIRE, E.PISA_AVISO, E.EMBISTE_AVISO])
	b._ir(E.ZARPA_AVISO)
	b._finta = true
	_comprobar("golpearla durante la finta le duele", b.recibir_espada(1.0, b._p + b._adelante() * 3.0) == &"golpe")
	# la piedra: quieto le da, apartándose cuando se enciende no
	for quieto: bool in [true, false]:
		_escena.repetir()
		await _pasos(20)
		h.corazones = 6
		h.invulnerable = 0.0
		h.global_position = Vector3(-4.0, 0.05, 7.6)
		b._p = Vector3(3.0, 0, 7.0)
		b.rumbo = -PI / 2
		b._ir(E.PIEDRA_AVISO)
		for i in 480: # la bestia a veces retiene la piedra: hay que darle tiempo a caer
			await get_tree().physics_frame
			b._piensa = 99.0
			if not quieto and (b._marca or b.estado != E.PIEDRA_AVISO):
				h.control = {"mueve": Vector2(0, -1), "golpe": false, "esquiva": false}
		h.control = {}
		_comprobar("la piedra %s" % ("da a quien se queda quieto" if quieto else "falla si se camina a un lado cuando se enciende"), (h.corazones < 6) == quieto)
	# última sorpresa
	_escena.repetir()
	await _pasos(20)
	h.global_position = Vector3(-6.0, 0.05, 7.0)
	b._p = Vector3(2.0, 0, 6.0)
	b._carta = true
	b.estado = E.RONDA
	b._piensa = 99.0
	b._herir(b.vida_maxima * 0.8)
	await _hasta(b, [E.TENDIDA])
	_comprobar("la última sorpresa llega y la pelea sigue", b.estado == E.TENDIDA and Juego.modo == Juego.Modo.JUGANDO)
	_comprobar("hay forma de aprovecharla", b.recibir_espada(1.0, b._p - b._adelante() * 3.0) == &"golpe" and b.estado == E.ATURDIDA)
