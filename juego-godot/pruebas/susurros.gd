extends Node
## Quien susurra en cada territorio, los objetos que premian cada prueba y las peleas de jefes que se pueden volver a vivir.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/susurros.tscn
## Aviso: aquí se ven los secretos.

const SITIOS := {&"mina": &"bosque", &"bosque": &"robleda", &"cripta": &"robleda", &"pantano": &"bosque"}
var _fallos := 0
var _e: Node


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba_susurros.json"
	Partida.nueva("Prueba", 0)
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _segundos(0.5)
	for z: StringName in SITIOS:
		await _susurro(z)
	await _premio_mina()
	await _llaves()
	await _otra_vez(&"cripta", "reina_cripta", Vector2(0, -22.6))
	await _otra_vez(&"mina", "caballero_mina", Vector2(78, -8.2))
	printerr("SUSURROS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _susurro(z: StringName) -> void:
	await _ir(z, SITIOS[z])
	var s: Array = Juego.zona.get_children().filter(func(n: Node) -> bool: return n is Susurro)
	_ver("%s: hay alguien esperando" % z, s.size() == 1)
	Juego.heroe.global_position = s[0].global_position + Vector3(0.5, 0.2, 0.5)
	await _segundos(2.5)
	_ver("%s: se acerca y habla" % z, _e.hud.paneles.ocupado() and Partida.bandera("susurro_" + z))
	await _charla()
	await _segundos(1.5)
	_ver("%s: y se va" % z, not is_instance_valid(s[0]) and Juego.modo == Juego.Modo.JUGANDO)
	await _ir(&"robleda", &"inicio")
	await _ir(z, SITIOS[z])
	_ver("%s: una sola vez" % z, not Juego.zona.get_children().any(func(n: Node) -> bool: return n is Susurro and not n.is_queued_for_deletion()))


func _premio_mina() -> void:
	await _ir(&"mina", &"bosque")
	var f := _de("farol")
	_ver("el farol espera al otro lado del reto", f != null and f.global_position.x > 96.0)
	Juego.heroe.global_position = Vector3(97.0, 4.9, 58.4)
	await _segundos(0.3)
	_ver("y se alcanza con la mano", f.disponible(Juego.heroe))
	f.usar()
	await _charla()
	_ver("con él se tiene la luz", Farol.lo_tiene())
	await _ir(&"robleda", &"inicio")
	await _ir(&"mina", &"bosque")
	_ver("quien ya lo tiene no encuentra otro, pero sí un cofre nuevo", _de("farol") == null and _de("vertigo2") != null)


func _llaves() -> void:
	Partida.marcar("cofre_salas")
	Partida.marcar("cofre_jardin")
	for vida in 4:
		Mundo.crear(vida)
		var carta: String = Inventario.apartados()[0].cosas.filter(func(c: Dictionary) -> bool: return c.id == "carta")[0].texto
		var donde: Array = Mundo.actual.orden_reina.map(func(l: String) -> int: return carta.find(Reina.NOMBRES[l]))
		var bien := donde.duplicate()
		bien.sort()
		_ver("vida %d: la carta dice el orden de esa vida" % vida, donde == bien and donde[0] > 0)
	Mundo.crear(0)
	await _ir(&"bosque", &"robleda")
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	for c: Campana in get_tree().get_nodes_in_group(&"campanas"):
		Juego.heroe.global_position = c.global_position + Vector3(0, 0.2, 2.0)
		c._tiembla = 0.0
		await _segundos(0.2)
		_ver("el hierro ante la campana de %s" % c.clase, (c._tiembla > 0.0) == (c.clase in Mundo.actual.campanas_buenas))


func _otra_vez(z: StringName, bandera: String, sitio: Vector2) -> void:
	Partida.marcar(bandera)
	await _ir(z, SITIOS[z])
	var r: Recuerdo = Juego.zona.get_children().filter(func(n: Node) -> bool: return n is Recuerdo)[0]
	Juego.heroe.global_position = Juego.zona.punto(sitio.x, sitio.y)
	await _segundos(0.3)
	_ver("%s: con el jefe vencido se puede volver a vivir" % z, r.disponible(Juego.heroe))
	r._revivir()
	await _charla()
	await _segundos(0.5)
	_ver("%s: el jefe vuelve, y no hay otro a la vez" % z, is_instance_valid(r._jefe) and r._jefe.viva() and not r.disponible(Juego.heroe))
	if r._jefe is Caballero: # la revancha es la pelea entera, con su duelo final
		for i in 3:
			Juego.heroe.curar(99)
			r._jefe._caer_en(r._jefe.grietas[i])
			await _segundos(0.3)
		_ver("mina: la revancha acaba también en duelo", r._jefe.ultima)
	r._jefe.queue_free()
	await _segundos(0.3)
	_ver("%s: la partida sigue como estaba" % z, Partida.bandera(bandera) and r.disponible(Juego.heroe))


func _de(id: String) -> Interactivo:
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n.get("id") == id and not n.is_queued_for_deletion():
			return n
	return null


func _ir(z: StringName, por: StringName) -> void:
	_e.viajar(z, por)
	await _segundos(1.6)


func _segundos(s: float) -> void:
	for i in int(s * 120):
		await get_tree().physics_frame


func _charla() -> void:
	for i in 80:
		await _segundos(0.1)
		if not _e.hud.paneles.ocupado():
			return
		_e.hud.paneles._pasar()


func _ver(que: String, bien: bool) -> void:
	printerr("  bien  " if bien else "  MAL   ", que)
	if not bien:
		_fallos += 1
