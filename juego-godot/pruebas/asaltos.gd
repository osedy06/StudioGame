extends Node
## Reglas de los ataques a Robleda, sin nadie a los mandos: cuándo empiezan, señales en cada zona, casa rota, volver a tiempo o no,
## aprecio, premios, reconstruir, dormir, guardar y otra vida. Aviso: cuenta secretos.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/asaltos.tscn

var _fallos := 0
var _e: Node
var _campanas := 0


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_asaltos.json"
	Juego.azar.seed = 5
	_carteles()
	Partida.nueva("Prueba", 0)
	Juego.campana_sonada.connect(func(_c: String, _d: Vector3) -> void: _campanas += 1)
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _pasos(5)
	await _ir(&"robleda", Vector2(0, 26))
	await _defender()
	await _hablan()
	await _se_rompe()
	await _reconstruir()
	await _desde_lejos()
	await _dormir()
	await _otra_vida()
	await _partida_de_antes()
	print("ASALTOS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _a() -> Asaltos:
	return _e.find_children("*", "Asaltos", true, false)[0]


func _ir(zona: StringName, donde: Vector2) -> void:
	_e._poner_zona(zona)
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.free()
	Juego.zona.set(&"_bestia", null)
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(donde.x, donde.y) + Vector3.UP * 0.1))
	_e._entrar()
	await _pasos(20)


func _carteles() -> void:
	var completas := true
	for d: Dictionary in [Voces.PREMIO, Voces.FRIO, Voces.TARDE, Voces.HUISTE, Voces.IGNORADA, Voces.AUSENTE, Voces.MI_CASA, Asaltos.ajustes.premios]:
		for v: String in Asaltos.VECINOS:
			completas = completas and d.has(v)
	_ver("todos los vecinos tienen algo que decir en cada caso", completas)
	var ok := true
	for vida in 40:
		Partida.nueva("Prueba", 0)
		Partida.vida = vida
		var c := Asaltos.al_dia()
		var premian := Asaltos.VECINOS.filter(func(v: String) -> bool: return Asaltos.aprecio(v) + 1 >= Asaltos.ajustes.premia).size()
		for i in 9:
			for v: String in Asaltos.VECINOS:
				Asaltos.caer_mejor(v, 1)
		ok = ok and premian == 4 and Asaltos.aprecio(c.terco) < 0 and Asaltos.VECINOS.filter(func(v: String) -> bool: return Asaltos.aprecio(v) > 0).size() == 6
	_ver("en 40 vidas: el primer día premian 4 de 7, y siempre hay uno al que no se convence", ok)


func _vecinos_fuera() -> int:
	return get_tree().get_nodes_in_group(&"vecinos").filter(func(v: Vecino) -> bool: return v.visible).size()


func _defender() -> void:
	var c := Asaltos.al_dia()
	_ver("al empezar la partida no hay ataque", c.activo.is_empty() and c.proximo > Partida.tiempo + 100.0)
	Partida.hora = 0.2
	c.proximo = Partida.tiempo
	await _pasos(120)
	_ver("recién llegado aún no empieza", Asaltos.al_dia().activo.is_empty())
	for i in 40:
		await _pasos(60)
		if not c.activo.is_empty():
			break
	_ver("al rato, estando en Robleda, atacan", not c.activo.is_empty() and is_instance_valid(_a().bicho))
	var lejos := Juego.heroe.global_position.distance_to(_a().bicho.global_position)
	_ver("llega lejos del héroe (%d m)" % lejos, lejos > 15.0)
	_ver("suena la alarma sin tocar las campanas del claro", int(c.activo.toques) == 1 and _campanas == 0 and get_tree().get_nodes_in_group(&"temporales").any(func(n: Node) -> bool: return n is Senales.Bengala))
	await _pasos(400)
	var tomas: Vecino = get_tree().get_nodes_in_group(&"vecinos").filter(func(v: Vecino) -> bool: return v.id == "tomas")[0]
	_ver("el guarda está tocando la campana, no escondido", tomas.visible and tomas._toca)
	_ver("los demás se esconden, piden ayuda o no se mueven de su rincón (%d a la vista)" % _vecinos_fuera(), _vecinos_fuera() <= 3)
	_ver("nadie acaba dentro de una pared", get_tree().get_nodes_in_group(&"vecinos").all(func(v: Vecino) -> bool: return Juego.zona.libre(v.position.x, v.position.z) and v.cabe(v.position, v.position)))
	_ver("golpea la casa y la va rompiendo", c.activo.dano > 0.02 and _a().bicho.estado == &"asedia")
	_ver("sin pelear no es una pelea: se puede guardar", not Juego.en_pelea())
	var antes := {}
	for v: String in Asaltos.VECINOS:
		antes[v] = Asaltos.aprecio(v)
	_a().bicho.vida = 0.0
	_a().bicho.morir()
	await _pasos(5)
	_ver("al vencerlo a tiempo la casa sigue entera", c.activo.is_empty() and c.danos.is_empty() and int(c.historia.salvada) == 1)
	_ver("y se cae mejor a casi todos", Asaltos.VECINOS.all(func(v: String) -> bool: return Asaltos.aprecio(v) > antes[v] or v == c.terco or antes[v] == 3))
	_ver("el siguiente tarda", c.proximo > Partida.tiempo + 300.0)
	await _pasos(700)
	_ver("los vecinos vuelven a salir", _vecinos_fuera() >= 6)


func _hablan() -> void:
	var cuantos := await _hablan_aqui()
	await _ir(&"cementerio", Vector2(-10, 33))   # Inés está allí, y también se ha enterado
	cuantos += await _hablan_aqui()
	await _ir(&"herreria", Vector2(0, 2))        # y Bruno, en su herrería
	cuantos += await _hablan_aqui()
	_ver("premian los que te aprecian y el dueño de la casa (%d), y los demás no (%d)" % [cuantos.x, cuantos.y], cuantos.x + cuantos.y == 7 and cuantos.x in [4, 5])
	await _ir(&"robleda", Vector2(0, 26))


## Cuántos vecinos de esta zona premian y cuántos hablan con frialdad.
func _hablan_aqui() -> Vector2i:
	var premiados := 0
	var frios := 0
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		if not v.id in Asaltos.VECINOS:
			continue
		var suya: bool = Asaltos.al_dia().dicen[v.id].suya
		var gusta := Asaltos.aprecio(v.id) >= 1 or suya
		var antes := Partida.materiales.duplicate()
		Juego.heroe.colocar(Transform3D(Basis(), v.global_position + Vector3(0, 0.1, 1.2)))
		await _pasos(3)
		v.hablar()
		var dicho: String = Partida.notas.filter(func(n: Dictionary) -> bool: return n.quien == v.nombre).map(func(n: Dictionary) -> String: return n.texto)[0]
		await _cerrar()
		var sube := 0
		for m: String in antes:
			sube += int(Partida.materiales[m]) - int(antes[m])
		if gusta and sube > 0 and (dicho in Voces.PREMIO[v.id] or suya and dicho == Voces.MI_CASA[v.id].salvada):
			premiados += 1
		elif not gusta and sube == 0 and dicho in Voces.FRIO[v.id]:
			frios += 1
		else:
			print("    raro: ", v.id, " aprecio ", Asaltos.aprecio(v.id), " sube ", sube, " «", dicho, "»")
		antes = Partida.materiales.duplicate()
		v.hablar()
		await _cerrar()
		if Partida.materiales != antes:
			_ver("%s solo premia una vez" % v.id, false)
	return Vector2i(premiados, frios)


func _se_rompe() -> void:
	var c := Asaltos.al_dia()
	await _ir(&"robleda", Vector2(0, 26))
	_a().empezar("madre", "norte")
	var b := _a().barra
	await _pasos(60)
	_ver("la barra de la casa empieza llena", b.queda > 0.99)
	await _pasos(120 * 6)
	_ver("baja con los golpes, a la par que el daño (%.3f y %.3f)" % [1.0 - b.queda, c.activo.dano], b.queda < 0.99 and absf(1.0 - b.queda - c.activo.dano) < 0.03)
	var lejos := Juego.heroe.global_position
	Juego.heroe.global_position = Juego.zona.punto(21, -4) + Vector3.UP * 0.1
	_a().bicho.enfadar()
	var habia := b.queda
	await _pasos(50)
	_ver("y no baja mientras el monstruo pelea con el héroe (%.3f, %.3f, %s)" % [habia, b.queda, _a().bicho.estado], b.queda == habia)
	Juego.heroe.global_position = lejos
	_a().bicho.ir(&"asedia")
	c.activo.dano = 0.999
	await _pasos(60)
	_ver("al romperse se queda vacía (%.4f)" % b.queda, b.queda == 0.0)
	_ver("si nadie la defiende, la casa se rompe", c.danos.has("casa_norte_2") and Partida.estado_edificio(&"casa_norte_2", 0) == Edificio.Estado.DANADO)
	var antes := Asaltos.aprecio("marta")
	await _pasos(120 * 27)
	_ver("y el monstruo se va; caes peor", c.activo.is_empty() and Asaltos.aprecio("marta") == antes - 1 and int(c.historia.huiste) == 1)
	await _pasos(120)
	_ver("no queda ningún monstruo suelto", get_tree().get_nodes_in_group(&"criaturas").is_empty())


func _reconstruir() -> void:
	var o: Obra
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n is Obra and n.casa == &"casa_norte_2":
			o = n
	Juego.heroe.colocar(Transform3D(Basis(), o.global_position + Vector3(0, 0.1, 0.8)))
	await _pasos(10)
	_ver("la casa rota se puede mirar de cerca", o.disponible(Juego.heroe))
	Partida.materiales.madera = 10
	Partida.materiales.hierro = 4
	var antes := Asaltos.aprecio("marta")
	o.usar()
	await _pasos(3)
	for b: Button in _e.hud.paneles._abierto.find_children("*", "Button", true, false):
		if b.text.begins_with("Dejarla mejor"):
			b.pressed.emit()
			break
	await _pasos(60)
	_ver("con madera y hierro queda reforzada y se gasta", Partida.estado_edificio(&"casa_norte_2", 0) == Edificio.Estado.REFORZADO and Partida.materiales.madera == 0 and not o.disponible(Juego.heroe))
	_ver("quien ayuda cae mejor a los que dudaban", Asaltos.aprecio("marta") == antes + (1 if antes <= 0 else 0))
	var c := Asaltos.al_dia()
	c.danos["casa_oeste_2"] = Partida.tiempo + 1.0
	Partida.poner_estado_edificio(&"casa_oeste_2", Edificio.Estado.DANADO)
	await _pasos(200)
	_ver("si no, los vecinos la arreglan con el tiempo", c.danos.is_empty() and Partida.estado_edificio(&"casa_oeste_2", 9) == Edificio.Estado.ENTERO)


func _desde_lejos() -> void:
	var c := Asaltos.al_dia()
	await _ir(&"bosque", Vector2(20, 49))
	_campanas = 0
	_a().empezar("manada", "oeste")
	await _pasos(30)
	_ver("en el bosque se oye y se ve", c.activo.has("oido") and _campanas == 0 and get_tree().get_nodes_in_group(&"temporales").any(func(n: Node) -> bool: return n is Senales.Bengala))
	Partida.tiempo += 25.0
	await _pasos(30)
	await _ir(&"robleda", Vector2(50, 6))
	_ver("si se vuelve a tiempo, el ataque está en marcha", _a().bicho is Manada and _a().bicho.estado == &"asedia" and c.danos.is_empty() and c.activo.dano > 0.05)
	Partida.guardar()
	Partida.cargar()
	c = Asaltos.al_dia()
	await _pasos(10)
	_ver("guardar y abrir a mitad lo conserva", c.activo.tipo == "manada" and c.activo.dano > 0.05)
	await _ir(&"bosque", Vector2(20, 49))
	for i in 11:
		Partida.tiempo += 20.0
		await _pasos(5)
	_ver("si se marcha y no vuelve, la rompen", c.danos.has("casa_oeste_2") and c.activo.is_empty())
	c.danos.clear()
	for caso: Array in [[&"bosque", Vector2(20, 49), "ignorada", -1], [&"cripta", Vector2(0, 22), "ausente", 0], [&"mina", Vector2(46, 55), "ausente", 0]]:
		await _ir(caso[0], caso[1])
		var antes := Asaltos.aprecio("lia")
		Asaltos.caer_mejor("lia", 2)
		antes = Asaltos.aprecio("lia")
		_a().empezar("madre", "este")
		await _pasos(10)
		for i in 11:
			Partida.tiempo += 20.0
			await _pasos(5)
		_ver("%s sin volver: %s, aprecio %+d" % [caso[0], c.dicen.lia.caso, Asaltos.aprecio("lia") - antes], c.dicen.lia.caso == caso[2] and Asaltos.aprecio("lia") == antes + caso[3] and c.danos.has("casa_este_1"))
		c.danos.clear()
	# con el héroe lejos, a veces esperan a que vuelva
	var atacan := 0
	for i in 200:
		c.activo = {}
		c.espera = false
		_a()._quiza_empieza(c)
		atacan += int(not c.activo.is_empty())
	c.activo = {}
	c.danos = {}
	_ver("lejos, atacan %d de 200 y las demás esperan" % atacan, atacan > 50 and atacan < 110)
	c.espera = false
	c.proximo = Partida.tiempo + 9999.0


func _dormir() -> void:
	var c := Asaltos.al_dia()
	await _ir(&"robleda", Vector2(0, 26))
	_a().empezar("madre", "oeste")
	await _pasos(30)
	Partida.tiempo += 300.0
	await _pasos(60)
	_ver("quien se echa a dormir en pleno ataque la pierde", c.activo.is_empty() and c.danos.has("casa_oeste_2"))


func _otra_vida() -> void:
	var c := Asaltos.al_dia()
	_a().empezar("manada", "este")
	await _pasos(30)
	Juego.modo = Juego.Modo.FIN
	_e.repetir()
	await _pasos(400)
	c = Asaltos.al_dia()
	_ver("en otra vida no queda ataque ni casa rota", int(c.vida) == 1 and c.activo.is_empty() and c.danos.is_empty() and Partida.estado_edificio(&"casa_oeste_2", 0) == Edificio.Estado.ENTERO and _a().bicho == null)
	_ver("pero el pueblo recuerda lo vivido", int(c.historia.salvada) == 1 and int(c.historia.reconstruidas) == 1)


func _partida_de_antes() -> void:
	Partida.guardar()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Partida.ruta))
	d.erase("ciudad")
	d.tiempo = 5000.0
	var f := FileAccess.open(Partida.ruta, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	Partida.ciudad = {}
	Partida.cargar()
	await _pasos(5)
	_ver("una partida de la 0.7.0 abre y el primer ataque espera un rato", Asaltos.al_dia().proximo > 5200.0 and Asaltos.al_dia().activo.is_empty())


func _cerrar() -> void:
	for i in 200:
		await get_tree().process_frame
		if not _e.hud.paneles.ocupado() and Juego.modo == Juego.Modo.JUGANDO:
			return
		if _e.hud.paneles._dialogo.visible:
			_e.hud.paneles._pasar()
		elif _e.hud.paneles.ocupado():
			var b: Array = _e.hud.paneles._abierto.find_children("*", "Button", true, false)
			(b[-1] as Button).pressed.emit()
