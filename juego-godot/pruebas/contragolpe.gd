extends Node
## Cubrirse, aguante, contragolpe, golpe cargado, trajes y daño de cada criatura. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/contragolpe.tscn

var _fallos := 0
var _e: Node
var _h: Heroe
var _hz := Engine.physics_ticks_per_second


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_contragolpe.json"
	Partida.nueva("Prueba", 0)
	Partida.marcar("bestia_plaza")
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	get_viewport().disable_3d = true
	await _pasos(3)
	_e._poner_zona(&"robleda")
	Juego.modo = Juego.Modo.JUGANDO
	_h = Juego.heroe
	await _pasos(20)
	await _mirar()
	await _aguante()
	await _contra()
	await _cargado()
	await _dano()
	_trajes()
	print("CONTRAGOLPE: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _manda(bloquea := false, carga := false, golpe := false) -> void:
	_h.control = {"mueve": Vector2.ZERO, "golpe": golpe, "esquiva": false, "bloquea": bloquea, "carga": carga}


func _limpio() -> void:
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.free()
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(0, 12) + Vector3.UP * 0.1))
	_h.reponer()
	_manda()
	await _pasos(10)


func _pon(c: Bicho, lejos: Vector3, estado := &"ronda") -> Bicho:
	Juego.zona.add_child(c)
	c.global_position = _h.global_position + lejos
	c.casa = c.global_position
	c.set_physics_process(false) # la mueve la prueba
	c.estado = estado
	return c


func _mira_a(c: Criatura) -> bool:
	var d := c.global_position - _h.global_position
	return absf(angle_difference(_h.rumbo, atan2(d.x, d.z))) < 0.15


func _mirar() -> void:
	await _limpio()
	var a := _pon(Lobo.new(), Vector3(2, 0, 0))
	var b := _pon(Lobo.new(), Vector3(-4, 0, 0))
	_manda(true)
	await _pasos(_hz / 2)
	_ver("al cubrirse quieto se vuelve hacia el más cercano", _mira_a(a))
	b.estado = &"aviso"
	await _pasos(_hz / 2)
	_ver("y hacia el que ataca, aunque esté más lejos", _mira_a(b))
	await _limpio()
	var lejos := _pon(Lobo.new(), Vector3(20, 0, 0))
	var antes := _h.rumbo
	_manda(true)
	await _pasos(_hz / 3)
	_ver("de quien está lejos no hace caso", is_equal_approx(_h.rumbo, antes) and not _mira_a(lejos))
	await _limpio()
	_pon(Estatua.new(), Vector3(3, 0, 0), &"acecha")
	antes = _h.rumbo
	_manda(true)
	await _pasos(_hz / 3)
	_ver("lo que se mueve a escondidas no se delata", is_equal_approx(_h.rumbo, antes))


func _aguante() -> void:
	await _limpio()
	_manda(true)
	var t := 0
	while not _h.agotado and t < _hz * 20:
		await _pasos(1)
		t += 1
	_ver("cubrirse cansa: aguanta %.1f s" % (t / float(_hz)), t > _hz * 2 and t < _hz * 6 and not _h.bloqueando)
	await _pasos(5)
	_ver("agotado no se cubre", not _h.bloqueando)
	await _pasos(_hz * 2)
	_ver("y al recuperar un poco, sí", not _h.agotado)
	await _limpio()
	var n := 0
	while not _h.agotado and n < 60: # aporrear el botón no puede ser gratis
		_manda(n % 2 == 0)
		await _pasos(_hz / 10)
		n += 1
	_ver("pulsar sin parar también agota (%d veces)" % (n / 2), _h.agotado)


func _contra() -> void:
	for tarde: bool in [false, true]:
		await _limpio()
		var c := _pon(Esqueleto.new(), Vector3(1.6, 0, 0), &"tajo")
		_h.rumbo = PI / 2
		c.rumbo = -PI / 2
		_manda(true)
		await _pasos(_hz / 2 if tarde else 4)
		c.estado = &"tajo"
		var antes := _h.guardia
		c.tocar_heroe(2.1)
		c.estado = &"anda" # con el escudo por delante
		if tarde:
			_ver("cubierto desde antes: para, gasta aguante y no hay contragolpe", _h.contra <= 0.0 and _h.guardia < antes and _h.corazones == 6)
			continue
		_ver("parar justo a tiempo abre el contragolpe y devuelve aguante", _h.contra > 0.0 and _h.guardia >= antes and _h.corazones == 6)
		var vida := c.vida
		_manda(false, false, true)
		await _pasos(_hz / 3)
		_ver("y el contragolpe entra aunque se cubra (%.1f)" % (vida - c.vida), vida - c.vida > 1.4)
		_ver("solo uno", _h.contra <= 0.0)


func _cargado() -> void:
	for espada: String in ["vieja", "templada"]:
		await _limpio()
		Partida.espada = espada
		var c := _pon(Lobo.new(), Vector3(1.8, 0, 0))
		c.vida = 50.0
		_h.rumbo = PI / 2
		_manda(false, true)
		await _pasos(int(_hz * 1.2))
		var lista := _h.carga >= 1.0
		_manda()
		await _pasos(_hz / 3)
		if espada == "vieja":
			_ver("con la espada vieja no hay golpe cargado", not lista and is_equal_approx(c.vida, 50.0))
		else:
			_ver("con la templada, mantener y soltar pega fuerte (%.1f)" % (50.0 - c.vida), lista and 50.0 - c.vida > 4.0)
			_ver("y gasta aguante", _h.guardia < 0.9)
			_ver("la espada en la mano es la nueva", _h.cuerpo._templada.visible and _h.cuerpo.malla.mesh != _h.cuerpo._entera)
	await _limpio()
	var e := _pon(Esqueleto.new(), Vector3(1.8, 0, 0), &"anda")
	e.rumbo = -PI / 2
	_h.rumbo = PI / 2
	_manda(false, true)
	await _pasos(int(_hz * 1.2))
	_manda()
	await _pasos(_hz / 3)
	_ver("contra un escudo, le abre la guardia", e._vendida > 0.0)
	Partida.espada = "vieja"


func _dano() -> void:
	for caso: Array in [[Murcielago.new(), 1], [Esqueleto.new(), 1], [Lobo.new(), 2], [Estatua.new(), 3]]:
		await _limpio()
		var c := _pon(caso[0], Vector3(0.5, 0, 0))
		c.aire = 0.0
		c.tocar_heroe(2.0)
		_ver("%s quita %d" % [c.nombre, caso[1]], _h.corazones == 6 - caso[1])


func _trajes() -> void:
	Partida.nueva("Prueba", 0)
	Partida.marcar("cofre_pena_oeste")
	Partida.guardar()
	Partida.nueva("Otra", 0)
	Partida.cargar()
	_ver("quien ya abrió el cofre recibe el traje", Partida.trajes == ["viaje", "montero"] and Partida.traje == "viaje")
	Trajes.poner("montero")
	_h.cuerpo.aspecto()
	_ver("al ponérselo cambia el color", _h.cuerpo.malla.material_override.get_shader_parameter(&"color_tela") == Trajes.TODOS.montero.tela)
	_ver("y corre más", Trajes.paso() > 1.0)
	Partida.guardar()
	Partida.nueva("Otra", 0)
	Partida.cargar()
	_ver("se guarda puesto", Partida.traje == "montero")
	Trajes.poner("guarda")
	_ver("lo que no se tiene no se puede poner", Partida.traje == "montero")
