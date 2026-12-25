extends Node
## Cada vecino con su casa: atacan cualquiera, el dueño toca su campanilla, vienen monstruos distintos y el trato
## (precios, servicio) sale de lo que hizo el héroe. Aviso: cuenta secretos.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/casas.tscn

var _fallos := 0
var _e: Node


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_casas.json"
	Juego.azar.seed = 11
	Partida.nueva("Prueba", 0)
	Partida.marcar("bestia_plaza")
	Partida.hora = 0.2
	_trato()
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _pasos(5)
	_e.hud.portada.visible = false
	for sitio: String in Asaltos.SITIOS:
		await _atacan(sitio)
	await _compania()
	await _tiendas()
	print("CASAS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ir(zona: StringName, donde: Vector2) -> void:
	_e._poner_zona(zona)
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(donde.x, donde.y) + Vector3.UP * 0.1))
	_e._entrar()
	await _pasos(10)


func _a() -> Asaltos:
	return _e.find_children("*", "Asaltos", true, false)[0]


func _pon(vecino: String, n: int) -> void:
	Trato.apuntar(vecino, -9)
	Trato.apuntar(vecino, n + 3)


func _trato() -> void:
	var casas := {}
	for s: Dictionary in Asaltos.SITIOS.values():
		casas[s.vive] = s.casa
	_ver("cada vecino del pueblo tiene su casa", Asaltos.VECINOS.all(func(v: String) -> bool: return casas.has(v)))
	_ver("al empezar todos cobran lo de siempre", Asaltos.VECINOS.all(func(v: String) -> bool: return Trato.de(v) == "normal"))
	var cama := []
	for n in [-3, -1, 0, 2]:
		_pon("marta", n)
		cama.append(int(Trato.precio("marta", Recursos.ajustes.posada).moneda))
	_ver("la cama, de enfadada a amiga: %s" % [cama], cama == [9, 7, 5, 3])
	Asaltos.al_dia().erase("hecho")
	_ver("una partida de antes empieza sin rencores", Trato.de("marta") == "normal")


func _atacan(sitio: String) -> void:
	var s: Dictionary = Asaltos.SITIOS[sitio]
	var lejos := Vector2(0, 26) if s.en.y < 10.0 else Vector2(-10, 5)
	await _ir(&"robleda", lejos)
	var z := Juego.zona as Robleda
	var c := Asaltos.al_dia()
	c.danos = {}
	c.activo = {}
	c.hecho = {}
	_a().empezar("madre", sitio)
	await _pasos(120 * 25)
	var b := _a().bicho
	_ver("%s: golpea la casa (%.2f)" % [sitio, c.activo.dano], b.estado == &"asedia" and c.activo.dano > 0.05 and b.global_position.distance_to(b.casa) < 1.6)
	var hay := z.find_children("*", "Edificio", true, false).filter(func(e: Edificio) -> bool: return e.id == s.casa)
	_ver("   la casa existe y está entera", hay.size() == 1 and hay[0].estado != Edificio.Estado.EN_RUINAS)
	var gente := {}
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		gente[v.id] = v
	if s.vive != "":
		var v: Vecino = gente[s.vive]
		var pie: Vector3 = hay[0].to_global(PuertaVecino.TIRA)
		_ver("   %s toca su campanilla" % s.vive, v._toca and v.visible and v.position.distance_to(pie) < 0.2 and z.libre(pie.x, pie.z))
		if not v._toca:
			print("    ", v.position, " puerta ", v.auxilio, " visible ", v.visible, " vista ", v._a_la_vista(), " cabe ", v.cabe(v.auxilio[0], v.auxilio[1]), " casa ", v._casa)
		_ver("   y no está metida en nada", v.cabe(v.position, v.position + Vector3.BACK * 0.01))
	if s.vive != "tomas":
		_ver("   Tomás está en la campana grande", gente.tomas._toca and gente.tomas.position.distance_to(z.punto(39.8, 9.6)) < 2.4)
	var antes := Trato.hecho(s.vive) if s.vive != "" else 0
	if sitio in ["taberna", "este"]:
		c.activo.dano = 1.0
		await _pasos(120 * 27)
		_ver("   si cae, el dueño se enfada y los demás se enfrían", c.danos.has(String(s.casa)) and Trato.de(s.vive) == "enfadado" and Trato.de("lia") == "frio")
		for o in get_tree().get_nodes_in_group(&"interactivos"):
			if o is Obra and o.casa == s.casa:
				_ver("   se llega a la obra", z.libre(o.position.x, o.position.z))
				Partida.materiales.madera = 6
				o._levantar(Asaltos.ajustes.arreglar, Edificio.Estado.RECONSTRUIDO)
		_ver("   ayudar a levantarla lo arregla", Trato.de(s.vive) != "enfadado" and c.danos.is_empty())
	else:
		b.vida = 0.0
		b.morir()
		await _pasos(120 * 5)
		if s.vive != "":
			_ver("   salvarla gana a su dueño (%d a %d)" % [antes, Trato.hecho(s.vive)], Trato.hecho(s.vive) == mini(3, antes + 3))
		_ver("   todos vuelven a lo suyo", get_tree().get_nodes_in_group(&"vecinos").all(func(v: Vecino) -> bool: return v.auxilio.is_empty()) and get_tree().get_nodes_in_group(&"vecinos").filter(func(v: Vecino) -> bool: return not v is Viajero).size() == 6)


func _compania() -> void:
	Partida.ciudad.historia = {}
	_ver("el primer ataque viene solo", _a()._quien_acompana("madre").is_empty())
	Partida.ciudad.historia = {"salvada": 2}
	var bien := true
	for tipo: String in Asaltos.MONSTRUOS:
		for i in 30:
			var van := _a()._quien_acompana(tipo)
			bien = bien and van.size() == 1 and Asaltos.ESCOLTA[van[0]] != tipo
	_ver("después, con alguien distinto que no estropea su truco", bien)
	for j: String in Peligro.JEFES:
		Partida.marcar(j)
	await _ir(&"robleda", Vector2(0, 26))
	for sitio: String in Asaltos.SITIOS:
		Asaltos.al_dia().activo = {}
		Asaltos.al_dia().danos = {}
		_a().empezar("manada", sitio)
		await _pasos(30)
		var e := _a().escolta
		var clases := {}
		for b in e:
			clases[b.get_script()] = true
		var z: ZonaMapa = Juego.zona
		_ver("%s con los tres jefes vencidos: tres más, distintos y con sitio" % sitio, e.size() == 3 and clases.size() == 3 and e.all(func(b: Criatura) -> bool: return z.libre(b.position.x, b.position.z)))
		_a().bicho.vida = 0.0
		_a().bicho.morir()
		await _pasos(200)
		_ver("   al caer el que los trajo se van", e.is_empty() and get_tree().get_nodes_in_group(&"criaturas").filter(func(b: Criatura) -> bool: return b is Bicho and b.viva() and b.global_position.y > -1.0 and (b is Esqueleto or b is Tocon or b is Murcielago)).is_empty())
		if is_instance_valid(_a().bicho):
			_a().bicho.queue_free()


func _botones() -> Array:
	return _e.hud.paneles._abierto.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text) if _e.hud.paneles._abierto else []


func _tiendas() -> void:
	await _ir(&"robleda", Vector2(0, 26))
	Asaltos.al_dia().activo = {}
	Asaltos.al_dia().proximo = Partida.tiempo + 9999.0
	Partida.materiales.moneda = 100
	var puestos := {}
	for i in get_tree().get_nodes_in_group(&"interactivos"):
		if i is Puesto:
			puestos[i.de] = i
	for caso: Array in [["frio", -1, "5 monedas"], ["normal", 0, "3 monedas"], ["amigo", 2, "2 monedas"]]:
		_pon("rosa", caso[1])
		puestos.rosa.usar()
		await _pasos(4)
		_ver("Rosa, %s: %s" % [caso[0], _botones()[0]], caso[2] in _botones()[0])
		_e.hud.paneles._cerrar()
		await _pasos(4)
	_pon("rosa", -3)
	puestos.rosa.usar()
	await _pasos(4)
	_ver("Rosa, enfadada, no vende", _botones().filter(func(t: String) -> bool: return "monedas" in t).is_empty())
	while _e.hud.paneles.ocupado():
		_e.hud.paneles._pasar()
		await _pasos(4)
	Partida.herramientas.pico = {"nivel": 1, "uso": 50.0}
	_pon("bruno", -3)
	Taller.abrir()
	await _pasos(4)
	_ver("Bruno, enfadado, solo afila: %s" % [_botones()], _botones().size() == 2 and "Afilar" in _botones()[0])
	_e.hud.paneles._cerrar()
	_pon("bruno", 2)
	await _pasos(4)
	Taller.abrir()
	await _pasos(4)
	_ver("Bruno, amigo, rebaja: %s" % _botones()[0], "2 de hierro y 1 de cristal" in _botones()[0])
	_e.hud.paneles._cerrar()
	_pon("marta", -3)
	await _ir(&"posada", Vector2(3.4, -2.2))
	for i in get_tree().get_nodes_in_group(&"interactivos"):
		if i is Cosas.Cama:
			i.usar()
			break
	await _pasos(4)
	_ver("Marta, enfadada, cobra más y el banco sigue gratis: %s" % [_botones()], "9 monedas" in _botones()[0] and "gratis" in _botones()[1])
	_e.hud.paneles._cerrar()
	await _ir(&"robleda", Vector2(0, 26))
	for p in get_tree().get_nodes_in_group(&"campanillas"):
		if p is PuertaVecino and p.vecino == "lia":
			var v: Vecino = get_tree().get_nodes_in_group(&"vecinos").filter(func(x: Vecino) -> bool: return x.id == "lia")[0]
			v.visible = true
			var de_dia: String = p._contesta()
			v.visible = false
			_ver("se llama a la puerta y contesta solo si está", "No contesta" in de_dia and "«" in p._contesta())
