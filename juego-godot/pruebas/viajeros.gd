extends "res://pruebas/favores.gd"
## Los viajeros: llegan por la puerta, nunca más de dos, y cada uno hace lo suyo. Aviso: enseña cómo salen sus tratos.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/viajeros.tscn
## Con SOLO=romeria,mercader se prueban solo esos. Con FOTOS=<carpeta> (y sin --headless) guarda imágenes.

func _partes() -> Array:
	return ["llegadas", "caminos", "herborista", "romeria", "rastreadora", "bardo", "forastero", "mensajero", "mercader"]


func _v() -> Viajeros:
	return Viajeros._yo


## Deja en el pueblo solo a este, ya en su sitio, y al héroe a su lado.
func _solo_a(id: String) -> Viajero:
	Asaltos.al_dia().proximo = Partida.tiempo + 99999.0
	Asaltos.al_dia().dicen = {}
	Asaltos.al_dia().hecho = {}
	Favores._todo().proximo = INF
	Viajeros.todo().estan = {}
	Viajeros.todo().recados = {}
	Viajeros.todo().proximo = Partida.tiempo + 99999.0
	Viajeros.todo().estan[id] = {"hasta": Partida.tiempo + 9999.0}
	Papeles.preparar(id)
	var s: Dictionary = Viajeros.SITIOS[id]
	var p: Vector2 = s.get("alli", s.por[-1])
	await _ir(s.get("en", &"robleda"), p + Vector2(0, 1.4))
	await _pasos(60)
	var v: Viajero = _v().cuerpos.get(id)
	_ver("%s está en su sitio y se le puede hablar" % id, v != null and v.se_puede_hablar(Juego.heroe))
	return v


func _tiene(texto: String) -> Callable:
	return func(t: String) -> bool: return t.begins_with(texto)


func _llegadas() -> void:
	Partida.hora = 0.4
	Favores._todo().proximo = INF
	Asaltos.al_dia().proximo = Partida.tiempo + 99999.0
	await _ir(&"robleda", Vector2(50, 6))
	_ver("al principio no hay nadie de paso", Viajeros.todo().estan.is_empty())
	var tope := 0
	var vistos := {}
	for i in 30:
		Partida.tiempo += 100.0
		await _pasos(40)
		tope = maxi(tope, _v()._de_paso())
		for id: String in Viajeros.todo().estan:
			vistos[id] = true
	_ver("nunca más de dos a la vez (%d) y acaban pasando todos (%d)" % [tope, vistos.size()], tope == 2 and vistos.size() == 7)
	Viajeros.todo().estan = {}
	await _ir(&"robleda", Vector2(56, 7.4))
	Viajeros.todo().proximo = Partida.tiempo + 99999.0
	await _pasos(40)
	_v().llega("mercader")
	_v().llega("rastreadora")
	await _pasos(120)
	await _foto("llegan")
	var v: Viajero = _v().cuerpos.mercader
	_ver("entra andando por la puerta", v.position.x > 54.0 and v.position.x < 61.0)
	Juego.pelea_empezada.emit()
	await _pasos(200)
	v.reponer()
	_ver("si hay pelea se esconde, y después está en su sitio", v.visible and v.position.distance_to(v._casa) < 0.1)
	_v().se_va("mercader")
	await _pasos(120 * 24)
	_ver("y se va por donde vino", not is_instance_valid(v))


## Por donde pasan no hay paredes, ni muebles, ni desniveles.
func _caminos() -> void:
	await _ir(&"robleda", Vector2(0, 8))
	var alguien := _vecino("marta")
	var tramos := {}
	for id: String in Viajeros.SITIOS:
		tramos[id] = Viajeros.SITIOS[id].por
	tramos["paseo"] = Romeria.PASEO
	for id: String in tramos:
		_ver("camino de " + id, _pasa(alguien, tramos[id]))
	for cual: String in ["bosque", "pantano"]:
		await _ir(Papeles.PLANTAS[cual].zona, Papeles.PLANTAS[cual].en[0])
		for p: Vector2 in Papeles.PLANTAS[cual].en:
			var z: ZonaMapa = Juego.zona
			_ver("planta en %s: suelo firme" % p, z.libre(p.x, p.y) and z.suelo(p.x, p.y) > z.y_agua)
	await _ir(&"cementerio", Vector2(0.8, 20))
	_ver("camino del cementerio", _pasa(_vecino("ines"), Romeria.ALLI))


func _pasa(v: Vecino, por: Array) -> bool:
	var bien := true
	for i in por.size() - 1:
		var a: Vector2 = por[i]
		var b: Vector2 = por[i + 1]
		var n := ceili(a.distance_to(b) / 1.5)
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, float(k + 1) / n)
			if not v.cabe(Juego.zona.punto(p.x, p.y), Juego.zona.punto(q.x, q.y)):
				print("    no cabe entre ", p, " y ", q)
				bien = false
	return bien


func _herborista() -> void:
	var v := await _solo_a("herborista")
	await _foto("herborista")
	v.hablar()
	await _pulsa(_tiene("Las traeré"))
	for cual: String in ["bosque", "pantano"]:
		await _ir(Papeles.PLANTAS[cual].zona, Papeles.PLANTAS[cual].en[0])
		await _pasos(40)
		var hay := get_tree().get_nodes_in_group(&"interactivos").filter(func(n: Node) -> bool: return n is Papeles.Planta)
		_ver("%s: hay 5 plantas" % cual, hay.size() == 5)
		if cual == "bosque":
			Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(44.4, 46.8) + Vector3.UP * 0.1))
			await _foto("planta")
		for i in 3:
			hay[i].usar()
		await _pasos(5)
		_ver("   con tres basta y las demás desaparecen", get_tree().get_nodes_in_group(&"interactivos").all(func(n: Node) -> bool: return not n is Papeles.Planta))
		await _ir(&"robleda", Viajeros.SITIOS.herborista.por[-1] + Vector2(0, 1.4))
		await _pasos(40)
		v = _v().cuerpos.herborista
		var que := "unguento" if cual == "bosque" else "infusion"
		Partida.comida = {}
		Partida.materiales.moneda = 50
		v.hablar()
		await _pulsa(_tiene(Recursos.COMIDAS[que]))
		await _contestar(1 if cual == "bosque" else 2)
		_ver("   da uno y vende otro de %s" % que, Recursos.raciones(que) == 2 and int(Partida.materiales.moneda) == 50 - Papeles.REMEDIOS[que])
		if cual == "bosque":
			_ver("   y se queda a vivir", Viajeros.de("herborista").vive and _v()._de_paso() == 0)
			v.hablar()
			await _pulsa(_tiene("Las traeré"))
	var h := Juego.heroe
	h.guardia = 1.0
	h._gastar(0.4)
	var sin := 1.0 - h.guardia
	Recursos.comer("infusion")
	h.guardia = 1.0
	h._gastar(0.4)
	_ver("con la infusión cubrirse cansa la mitad", is_equal_approx(1.0 - h.guardia, sin / 2.0))


func _romeria() -> void:
	Partida.hora = 0.4
	for modo: String in ["la deja", "llega"]:
		var v := await _solo_a("peregrina")
		var corazones := Partida.corazones_extra
		v.hablar()
		await _pulsa(_tiene("Vamos"))
		_ver("romería, %s: empieza" % modo, Romeria.con("peregrina"))
		var antes := v.position
		Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(8, 0) + Vector3.UP * 0.1))
		await _pasos(120)
		_ver("   sola no anda", v.position.distance_to(antes) < 0.6)
		if modo == "la deja":
			await _ir(&"bosque", Vector2(3, 50))
			await _pasos(40)
			await _ir(&"robleda", Vector2(4, 11))
			await _pasos(40)
			_ver("   si te marchas, vuelve a esperar en la plaza", not Romeria.con("peregrina") and is_instance_valid(_v().cuerpos.get("peregrina")))
			continue
		await _hasta(func() -> bool:
			Juego.heroe.colocar(Transform3D(Basis(), v.position + Vector3(-0.9, 0.1, 0.9)))
			return not v.visible, 60.0)
		_ver("   sale del pueblo", Viajeros.de("peregrina").get("sale", false))
		await _ir(&"cementerio", Vector2(0, 17))
		await _pasos(40)
		var r := Romeria.actual
		_ver("   sigue en el cementerio", is_instance_valid(r) and r.fuera)
		await _hasta(func() -> bool:
			Juego.heroe.colocar(Transform3D(Basis(), r.ella.position + Vector3(1.2, 0.1, 0.9)))
			return not r.monstruos.is_empty(), 60.0)
		_ver("   salen dos esqueletos", r.monstruos.size() == 2)
		await _pasos(30)
		await _foto("romeria")
		antes = r.ella.position
		await _pasos(60)
		_ver("   y ella no sigue", r.ella.position.distance_to(antes) < 0.1)
		for c in r.monstruos.duplicate():
			c.herir(999.0, Juego.heroe.global_position)
		await _hasta(func() -> bool:
			if not is_instance_valid(r) or not is_instance_valid(r.ella):
				return true
			Juego.heroe.colocar(Transform3D(Basis(), r.ella.position + Vector3(1.2, 0.1, 0.9)))
			return Viajeros.de("peregrina").get("llego", false), 60.0)
		await _contestar(0)
		_ver("   llega, y su bendición es un corazón", Partida.corazones_extra == corazones + 1 and not Romeria.con("peregrina"))


func _rastreadora() -> void:
	var v := await _solo_a("rastreadora")
	v.hablar()
	await _contestar(0)
	var c := Asaltos.al_dia()
	c.proximo = Partida.tiempo + 60.0
	await _pasos(60)
	_ver("ve venir el ataque y dice por dónde", c.has("previsto") and v._globo.text.contains(Papeles.LADO[c.previsto.sitio]))
	await _foto("rastreadora")
	v.hablar()
	await _contestar(0)
	var sitio: String = c.previsto.sitio
	(_e.find_children("*", "Asaltos", true, false)[0] as Asaltos).empezar()
	_ver("y el ataque es ahí", c.activo.sitio == sitio and not c.has("previsto"))
	c.activo = {}


func _bardo() -> void:
	for modo: String in ["bien", "mal", "adorna"]:
		var v := await _solo_a("bardo")
		if modo == "bien":
			await _foto("bardo")
		Asaltos.al_dia().historia = {"salvada": 2} if modo == "bien" else {"huiste": 2}
		Partida.vecinos = {}
		Memoria._todo().antes = {}
		if modo == "adorna":
			Asaltos.al_dia().hecho = {"rosa": -2}
		v.hablar()
		await _pulsa(_tiene("Algo mejor" if modo == "adorna" else "La verdad"))
		await _contestar(0)
		var t := Trato.hecho("tomas")
		_ver("canción, %s: Tomás %d, Rosa %d" % [modo, t, Trato.hecho("rosa")], t == (-1 if modo == "mal" else 1) and (modo != "adorna" or Trato.hecho("rosa") == -3))
		_ver("   y lo comentan una vez", Viajeros.al_hablar("tomas").size() == 1 and Viajeros.al_hablar("tomas").is_empty())
	Asaltos.al_dia().historia = {}


func _forastero() -> void:
	var v := await _solo_a("forastero")
	Partida.materiales.hierro = 3
	Partida.materiales.madera = 2
	v.hablar()
	await _pulsa(_tiene("Cambiar el puño"))
	await _contestar(0)
	_ver("cambia el puño, cobra, y a Bruno no le hace gracia", Partida.bandera("puno") and int(Partida.materiales.hierro) == 0 and Trato.hecho("bruno") == -1)


func _mensajero() -> void:
	var v := await _solo_a("mensajero")
	Viajeros.de("mensajero").carta = "emi"
	v.hablar()
	await _pulsa(_tiene("Llevar la carta"))
	await _contestar(0)
	var tenia := int(Partida.materiales.moneda)
	await _ir(&"bosque", Vector2(3, 50))
	_vecino("emi").hablar()
	await _contestar(0)
	_ver("la carta llega y la pagan", int(Partida.materiales.moneda) == tenia + Papeles.PAGA_CARTA and not Viajeros.todo().has("carta"))


func _mercader() -> void:
	var v := await _solo_a("mercader")
	var e := Viajeros.de("mercader")
	e.trae = ["plata", "cristal", "llave"]
	e.falso = "cristal"
	Partida.materiales.merge({"moneda": 100, "plata": 0, "cristal": 0}, true)
	v.hablar()
	for i in 120:
		await get_tree().process_frame
		if _e.hud.paneles.en_dialogo():
			_e.hud.paneles._pasar()
	await _foto("mercader")
	await _pulsa(_tiene("Dos lingotes"))
	await _contestar(0)
	v.hablar()
	await _pulsa(_tiene("Tres cristales"))
	await _contestar(0)
	_ver("lo bueno es bueno y lo falso no", int(Partida.materiales.plata) == 2 and int(Partida.materiales.cristal) == 0 and int(Partida.materiales.moneda) == 100 - 18 - 16)
	_ver("y cada cosa se vende una vez", e.vendido.size() == 2)
