extends "res://pruebas/favores.gd"
## Los viajeros: llegan por la puerta, nunca más de dos, y cada uno hace lo suyo. Aviso: enseña cómo salen sus tratos.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/viajeros.tscn
## Con SOLO=romeria,mercader se prueban solo esos. Con FOTOS=<carpeta> (y sin --headless) guarda imágenes.

func _partes() -> Array:
	return ["llegadas", "caminos", "herborista", "romeria", "rastreadora", "bardo", "forastero", "mensajero", "mercader", "encapuchado", "gobierno"]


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
	for i in 40:
		Partida.tiempo += 100.0
		await _pasos(40)
		tope = maxi(tope, _v()._de_paso())
		for id: String in Viajeros.todo().estan:
			vistos[id] = true
	_ver("nunca más de dos a la vez (%d) y acaban pasando todos (%d)" % [tope, vistos.size()], tope == 2 and vistos.size() == 8 and vistos.keys()[-1] == "enviado")
	Viajeros.todo().estan = {}
	Asaltos.al_dia().erase("gobierno")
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


func _encapuchado() -> void:
	Partida.hora = 0.4
	Viajeros.todo().estan = {}
	Viajeros.todo().proximo = INF
	Asaltos.al_dia().proximo = Partida.tiempo + 99999.0
	Favores._todo().proximo = INF
	await _ir(&"robleda", Vector2(-41.5, 11.2))
	_vecino("capa").hablar()
	await _contestar(0)
	_ver("sin conocer al Ladrón no pide nada", not Partida.bandera("capa_llama_1"))
	Partida.marcar("ladron_visto")
	await _ir(&"robleda", Vector2(-41.5, 11.2))
	await _pasos(120 * 7)
	_ver("te llama", Partida.bandera("capa_llama_1"))
	_vecino("capa").hablar()
	await _pulsa(_tiene("No"))
	await _contestar(0)
	_ver("decir que no lo deja igual", not Partida.bandera("capa_pide_1") and Encapuchado.tiene())
	_vecino("capa").hablar()
	await _pulsa(_tiene("¿Por qué?"))
	await _pulsa(_tiene("Sí"))
	_ver("un recado cada vez", Partida.bandera("capa_pide_1") and not Partida.bandera("capa_pide_2"))
	var llegan := 0
	for b in Encapuchado.BANCOS:
		var dentro := Vector2(0, 4.5) + (b - Vector2(0, 4.5)) * 0.8
		Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(dentro.x, dentro.y) + Vector3.UP * 0.1))
		await _pasos(10)
		llegan += int(_cerca("Dejar el guante") != null)
	_ver("sirve cualquier banco (%d)" % llegan, llegan == 4)
	_cerca("Dejar el guante").usar()
	await _contestar(0)
	_ver("y con uno basta", Partida.bandera("capa_hecho_1") and _cerca("Dejar el guante") == null)
	_vecino("capa").hablar()
	await _pulsa(_tiene("Sí"))
	await _ir(&"cementerio", Encapuchado.TUMBA + Vector2(0, 1.0))
	await _pasos(40)
	_cerca("Encender la vela").usar()
	await _contestar(0)
	_ver("de día la vela no vale", not Partida.bandera("capa_hecho_2"))
	Partida.hora = 0.7
	await _pasos(10)
	_cerca("Encender la vela").usar()
	await _contestar(0)
	await _foto("vela")
	_ver("de noche sí", Partida.bandera("capa_hecho_2"))
	Partida.hora = 0.4
	await _ir(&"robleda", Vector2(-41.5, 11.2))
	await _pasos(40)
	_vecino("capa").hablar()
	await _pulsa(_tiene("Sí"))
	Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(46, -3.9) + Vector3.UP * 0.1))
	await _pasos(120 * 5)
	_ver("en el mirador hay que esperar", not Partida.bandera("capa_hecho_3"))
	_ver("y alguien saluda", await _hasta(func() -> bool: return Partida.bandera("capa_hecho_3"), 10.0))
	await _pasos(60)
	await _foto("saluda")
	await _pasos(120 * 4)
	_ver("y ya no está", get_tree().get_nodes_in_group(&"vecinos").filter(func(v: Vecino) -> bool: return v.modelo == "capa").size() == 1)
	_vecino("capa").hablar()
	await _contestar(0)
	_ver("da el cordón y no pide más", Partida.bandera("cordon") and not Encapuchado.tiene())
	await _ir(&"bosque", Vector2(56, 93))
	var antes := Partida.corazones_extra
	TratoLadron.hablar(_e.find_children("*", "Ladron", true, false)[0])
	await _contestar(0)
	_ver("al Ladrón le vale", Partida.bandera("ladron_amigo") and not Partida.bandera("cordon") and Partida.corazones_extra == antes + 1)


func _enviado(bueno: bool) -> Viajero:
	Asaltos.al_dia().erase("gobierno")
	var v := await _solo_a("enviado")
	Gobierno.de().bueno = bueno
	v.hablar()
	await _contestar(0)
	return v


func _gobierno() -> void:
	for bueno: bool in [true, false]:
		Partida.hora = 0.4
		var v := await _enviado(bueno)
		var g := Gobierno.de()
		print("  -- %s, obedeciendo" % ("de fiar" if bueno else "no de fiar"))
		if bueno:
			await _foto("enviado")
		for id: String in Gobierno.ORDEN:
			g.proxima = 0.0
			Partida.hora = 0.4
			Asaltos.al_dia().hecho = {}
			Viajeros.todo().recados = {}
			v.hablar()
			await _pulsa(_tiene("Está bien"))
			if g.orden != id:
				_ver("orden " + id, false)
				continue
			var o: Dictionary = Gobierno.ORDENES[id]
			var antes := int(Partida.materiales.moneda)
			if o.has("paga"):
				Partida.materiales.merge(o.paga, true)
				v.hablar()
				await _pulsa(_tiene(o.si))
			elif id == "faroles":
				Partida.hora = 0.7
				await _pasos(5)
				for a in get_tree().get_nodes_in_group(&"interactivos"):
					if a is Gobierno.Apagar and g.hecho == "":
						var dentro := Vector2(0, 4.5) + (Vector2(a.position.x, a.position.z) - Vector2(0, 4.5)) * 0.9
						Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(dentro.x, dentro.y) + Vector3.UP * 0.1))
						await _pasos(5)
						_cerca("Apagar el farol").usar()
				if bueno:
					await _foto("faroles")
				_ver("los cuatro faroles se apagan", g.hecho == "si")
				v.hablar()
			else:
				if id == "bruno":
					await _ir(&"herreria", Vector2(0, 1.6))
				_vecino(id).hablar()
				await _pulsa(_tiene(o.get("da", "Cobrarle")))
				await _contestar(0)
				if id == "bruno":
					await _ir(&"robleda", Viajeros.SITIOS.enviado.por[-1] + Vector2(0, 1.4))
					await _pasos(40)
					v = _v().cuerpos.enviado
				v.hablar()
			await _contestar(0)
			var gana := int(Partida.materiales.moneda) - antes
			_ver("orden %s: cumplida, %d monedas, Rosa %d, Tomás %d, Bruno %d" % [id, gana, Trato.hecho("rosa"), Trato.hecho("tomas"), Trato.hecho("bruno")],
				g.orden == "" and gana == (0 if bueno else Gobierno.PAGA_COBRO.get(id, 0)))
		_ver("ya no manda más", int(g.van) == 6)
		_ver("casas %.1f, precios %.2f" % [Gobierno.resiste(), Gobierno.tasa()], is_equal_approx(Gobierno.resiste(), 1.4 if bueno else 1.0) and is_equal_approx(Gobierno.tasa(), 1.0 if bueno else 1.25))
		var papeles := get_tree().get_nodes_in_group(&"interactivos").filter(func(n: Node) -> bool: return n is Gobierno.Indicio)
		_ver("hay tres indicios", papeles.size() == 3)
		for p in papeles:
			_ver("   se llega a %s" % p.name, _vecino("marta").cabe(p.position + Vector3(0, 0, 0.9), p.position) and Juego.zona.libre(p.position.x, p.position.z))
			if p.n == 0 and bueno:
				Juego.heroe.colocar(Transform3D(Basis(), p.position + Vector3(0.9, 0.1, 0.9)))
				await _foto("indicio")
			p.usar()
			await _contestar(0)
		Asaltos.al_dia().hecho = {}
		v.hablar()
		await _pulsa(_tiene("Contarlo"))
		await _contestar(0)
		_ver("acusarlo: %s, Lía %d" % [g.fin, Trato.hecho("lia")], g.fin == ("dolido" if bueno else "echado") and Trato.hecho("lia") == (-1 if bueno else 1) and not Viajeros.esta("enviado"))
		_ver("y ya no gobierna", Gobierno.resiste() == 1.0 and Gobierno.tasa() == 1.0 and not Gobierno.toca())
		v = await _enviado(bueno)
		g = Gobierno.de()
		Viajeros.todo().recados = {}
		g.van = 2
		g.proxima = 0.0
		v.hablar()
		await _pulsa(_tiene("No voy"))
		await _contestar(0)
		_ver("negarse a cobrar a Rosa: Rosa %d, Lía %d" % [Trato.hecho("rosa"), Trato.hecho("lia")], Trato.hecho("rosa") == 2 and Trato.hecho("lia") == 1 and g.orden == "")
	Asaltos.al_dia().erase("gobierno")
