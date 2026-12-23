extends Node
## Comprobaciones rápidas de las piezas que no se ven a simple vista. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/comprobaciones.tscn

var _fallos := 0


func _ready() -> void:
	Sonido.silencio = true
	var antes := Partida.edificios.duplicate()
	await _muro_sin_apoyo()
	await _barril_a_la_bestia()
	_estado_de_edificio()
	await _todo_vuelve_a_su_sitio()
	Partida.edificios = antes
	Partida.guardar()
	print("COMPROBACIONES: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _comprobar(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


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
