class_name Gobierno
## El enviado de la capital: llega el último y se queda a gobernar Robleda. En cada vida es de fiar o no lo es, y al principio no se nota:
## pide lo mismo en los dos casos, y lo que cambia es lo que hace después. Aviso: aquí se lee cómo distinguirlo.
##
## Da órdenes de una en una: útiles, raras y malas. Obedecer o negarse lo recuerdan los vecinos (Trato).
## Por el pueblo van quedando papeles y cosas suyas (INDICIOS). Con los tres se le puede acusar: si no era de fiar, el pueblo lo echa;
## si lo era, se va dolido. Si es de fiar y se queda, los ataques encuentran el pueblo mejor defendido.
##
## Todo está en Partida.ciudad.gobierno: bueno, orden (id de la que espera, o ""), hecho ("", "si", "no"), van (las que ha dado),
## proxima, indicios (los que ha visto el héroe), defensa y fin ("", "echado", "dolido" o "callado").

const ENTRE := 200.0          ## segundos de juego entre una orden y la siguiente
const QUIEN := "enviado"
const PAPELES := 3            ## los que hacen falta para acusarlo
const PREMIO := 30
const SOBORNO := 25
const TASA := 1.25            ## lo que suben los precios si no es de fiar
const RESISTE := 0.2          ## lo que aguantan de más las casas por cada orden útil cumplida, si es de fiar

## En este orden: primero ayuda, luego extraña, luego duele.
const ORDEN := ["madera", "faroles", "rosa", "hierro", "tomas", "bruno"]
const ORDENES := {
	"madera": {"paga": {"madera": 6}, "pide": ["Este pueblo tiene una muralla para mirar y ninguna para parar nada.", "Hacen falta seis de madera para apuntalar puertas. ¿Las traes tú?"], "queda": "Seis de madera. Para las puertas.",
		"si": "Entregarla", "bien": ["Ya están puestas. He clavado yo dos. Mal, pero clavadas."], "mal": ["Bien. Mis hombres se encargan de colocarla. No, no los verás. Trabajan de noche."],
		"no": ["Comprendo. Cada uno sabe lo que puede dar."]},
	"faroles": {"pide": ["Una cosa que le sonará rara. Esta noche quiero la plaza a oscuras.", "Son cuatro faroles, los del lado sur. Apáguelos cuando anochezca. Y no comente que se lo he pedido."], "queda": "Los cuatro faroles del sur de la plaza. De noche.",
		"bien": ["Gracias. Algo se guiaba por ellos para venir. Desde la colina se veía el pueblo como un plato servido.", "Debí explicárselo. No quería asustar a nadie."], "mal": ["Perfecto. Una noche tranquila. Nadie ha visto nada, ¿verdad? Pues eso."],
		"no": ["Como quiera. Las luces, encendidas. Y que miren."]},
	"rosa": {"cobra": "rosa", "pide": ["La del puesto, Rosa, debe seis monedas de impuesto.", "Dirá que no. Todos dicen que no. Cóbreselas."], "queda": "Seis monedas. Las de Rosa.",
		"carga": ["¿Seis monedas? ¿De qué? Si pagué en primavera, y tengo el papel.", "Lo tenía. Lo tenía aquí. ¿Tú me crees?"], "suelta": "Toma. Cuéntalas. Yo ya las he contado dos veces.", "defiende": "Dile a ese señor que venga él. Y tú, ven cuando quieras.",
		"bien": ["¿Se las ha cobrado? No las debía. Lo comprobé anoche.", "Quería saber si en este pueblo alguien me diría que no. Se las devuelvo yo mismo. A usted no sé qué decirle."],
		"mal": ["Seis. Muy bien. Tenga, dos para usted. El resto va a donde tiene que ir."],
		"no_bien": ["¿No se las ha cobrado? Bien. No las debía.", "Necesitaba saber si alguien aquí me diría que no a la cara. Ya lo sé. Tome, por el mal rato."], "no_mal": ["Vaya. Una persona con principios. Salen carísimas."]},
	"hierro": {"paga": {"hierro": 4}, "pide": ["Me faltan cuatro de hierro para reforzar las bisagras. Una puerta es tan fuerte como lo que la sujeta.", "¿Los trae?"], "queda": "Cuatro de hierro. Para las bisagras.",
		"si": "Entregarlo", "bien": ["Bruno las está poniendo. Me ha dicho «hm». Creo que es bueno."], "mal": ["Estupendo. Quedarán muy bien. Donde sea que queden."], "no": ["Entonces rezaremos por las bisagras."]},
	"tomas": {"cobra": "tomas", "pide": ["Dígale al guarda que esta noche deje la puerta del bosque sin cerrojo.", "No le dé explicaciones. A mí tampoco me las pida."], "queda": "El recado para Tomás. La puerta, sin cerrojo.",
		"carga": ["¿Sin cerrojo? ¿De noche? ¿Y eso quién lo dice?", "Si me lo dices tú, lo hago. Pero dímelo mirándome."], "suelta": "Sin cerrojo, pues. No voy a pegar ojo.", "defiende": "Menos mal. Ya iba a atarme yo a la puerta.",
		"da": "Decirle que la deje abierta", "niega": "Decirle que la cierre bien",
		"bien": ["Llegaron de madrugada. Dos familias, sin papeles y con un niño con fiebre. Están en casa de Marta.", "Si lo digo antes, alguien habría puesto pegas. Siempre hay alguien."],
		"mal": ["Ha salido todo muy bien. Digo entrado. Digo que ha ido todo muy bien."],
		"no_bien": ["Se la encontraron cerrada. Han dormido en el bosque, con un niño con fiebre.", "Es culpa mía. Tenía que habérselo contado."], "no_mal": ["Mis carros han tenido que dar la vuelta. ¿Qué carros? Ninguno. He dicho barros."]},
	"bruno": {"cobra": "bruno", "pide": ["El herrero trabaja sin permiso de la capital. Son diez monedas, o que apague la forja.", "Encárguese."], "queda": "Diez monedas de Bruno. O la forja apagada.",
		"carga": ["Permiso.", "Esta forja lleva encendida desde antes de que hubiera capital."], "suelta": "Hm. Ahí van diez. Y esa hoja que llevas, que te la afile él.", "defiende": "Hm. Bien.",
		"bien": ["¿Le ha cobrado? Yo confiaba en que no. Se las devolveré, y le pediré perdón. Usted debería hacer lo mismo."],
		"mal": ["Diez. ¿Ve qué fácil? Tres para usted. Así se levanta un pueblo."],
		"no_bien": ["No le ha cobrado. Me alegro. La capital me manda pedirlo, y yo mando decir que se ha perdido la carta."], "no_mal": ["Otra vez no. Empiezo a pensar que el problema de Robleda es usted."]}}
const PAGA_COBRO := {"rosa": 2, "bruno": 3}

## Lo que va quedando por el pueblo: dónde, qué es y lo que se ve según sea o no de fiar.
const INDICIOS := [
	{"en": Vector2(-5.0, 4.6), "dibujo": "objetos/carta", "que": "Papel en el suelo", "tras": 2,
		"bien": ["Una lista de deudas del pueblo, con la letra del enviado. Al lado de cada una, la misma mano ha escrito: «pagado».", "La suma del final está tachada. Debajo pone: «de mi sueldo»."],
		"mal": ["Una lista de deudas del pueblo, con la letra del enviado. Hay nombres que solo has visto en las lápidas.", "También ellos deben. También a ellos se las cobra alguien."]},
	{"en": Vector2(26.4, 24.6), "dibujo": "objetos/saco", "que": "Bulto tapado", "tras": 3,
		"bien": ["Mantas y medicinas, con el sello de la capital. En la etiqueta pone Robleda.", "Hay una nota: «No digan que las mando yo. Se sienten en deuda»."],
		"mal": ["Madera y hierro de Robleda, con el sello del enviado. En la etiqueta pone un precio.", "Es la madera de las puertas. La reconoces: cortaste tú la mitad."]},
	{"en": Vector2(-20.0, -9.4), "dibujo": "objetos/carta", "que": "Carta abierta", "tras": 4,
		"bien": ["«Se le ordena volver a la capital. Robleda no vale el gasto.»", "Detrás, sin enviar: «No»."],
		"mal": ["«Al enviado de Robleda: hace un mes que no sabemos de usted. ¿Llegó bien?»", "La carta estaba en su bolsa. La fecha es de hoy. El nombre no es el suyo."]}]


# ---- Reglas ----------------------------------------------------------------------------------------------------

static func hay() -> bool:
	return Asaltos.al_dia().has("gobierno")


static func de() -> Dictionary:
	return Asaltos.al_dia().gobierno


## ¿Le toca venir? Cuando ya se ha visto pasar a todos los demás, en esta vida o en otra.
static func toca() -> bool:
	return not hay() and not Viajeros.esta(QUIEN) and Viajeros.SITIOS.keys().all(func(id: String) -> bool: return id == QUIEN or Partida.bandera("vino_" + id))


static func llegar() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = Partida.vida * 7177 + 29
	var e := Viajeros.de(QUIEN)
	e.vive = true
	e.hasta = 1.0e12
	Asaltos.al_dia().gobierno = {"bueno": r.randi() % 2 == 0, "orden": "", "hecho": "", "van": 0, "proxima": Partida.tiempo + 60.0, "indicios": [], "defensa": 0, "faroles": [], "fin": ""}
	Juego.decir("Alguien de la capital ha entrado en Robleda. No ha saludado a nadie, y ha mirado todas las puertas.", 7.0)


## Lo que multiplica lo que aguanta una casa atacada.
static func resiste() -> float:
	return 1.0 + RESISTE * int(de().defensa) if hay() and de().bueno and de().fin == "" else 1.0


## Lo que multiplica los precios.
static func tasa() -> float:
	return TASA if hay() and not de().bueno and de().fin != "echado" and int(de().van) >= 2 else 1.0


static func _enfada(id: String, cuanto: int) -> void:
	for v: String in Asaltos.VECINOS:
		Asaltos.caer_mejor(v, cuanto if v == id else signi(cuanto))


# ---- Hablar con él ----------------------------------------------------------------------------------------------

static func _di(v: Vecino, paginas: Array, luego := Callable()) -> void:
	Juego.conversar(v.nombre, PackedStringArray(paginas), v.retrato(), luego, false)


static func hablar(v: Vecino) -> void:
	var g := de()
	if not g.get("visto", false):
		g.visto = true
		_di(v, ["Me envía la capital. Desde hoy, Robleda tiene quien la gobierne.", "Usted es quien va con la espada. Bien. Me hará falta alguien que haga cosas sin preguntar demasiado.", "O preguntando. Ya iremos viendo qué prefiere usted. Y qué prefiero yo."])
	elif g.indicios.size() >= PAPELES and g.fin == "":
		_acusar(v)
	else:
		_ordenes(v)


static func _ordenes(v: Vecino) -> void:
	var g := de()
	if g.orden != "":
		var o: Dictionary = ORDENES[g.orden]
		if g.hecho != "":
			_resultado(v, o)
		elif o.has("paga"):
			Juego.elegir("«%s»" % o.queda, [
				{"texto": "%s (%s)" % [o.si, Recursos.lista(o.paga)], "puede": Recursos.alcanza(o.paga), "pega": Recursos.lo_que_tengo(o.paga), "hace": func() -> void:
					if Recursos.pagar(o.paga):
						g.hecho = "si"
						g.defensa = int(g.defensa) + 1
						_resultado(v, o)},
				{"texto": "No pienso traerlo", "puede": true, "pega": "", "hace": _negarse.bind(v, o)},
				{"texto": "Todavía no lo tengo", "puede": true, "pega": "", "hace": Callable()}])
		else:
			Juego.elegir("«%s»" % o.queda, [
				{"texto": "En ello estoy", "puede": true, "pega": "", "hace": Callable()},
				{"texto": "No voy a hacerlo", "puede": true, "pega": "", "hace": _negarse.bind(v, o)}])
	elif int(g.van) < ORDEN.size() and Partida.tiempo >= float(g.proxima):
		var id: String = ORDEN[int(g.van)]
		var o: Dictionary = ORDENES[id]
		_di(v, o.pide, func() -> void:
			g.orden = id
			g.hecho = ""
			g.faroles = []
			g.van = int(g.van) + 1
			Partida.guardar()
			Juego.elegir("¿Qué le dices?", [
				{"texto": "Está bien", "puede": true, "pega": "", "hace": Callable()},
				{"texto": "No voy a hacerlo", "puede": true, "pega": "", "hace": _negarse.bind(v, o)}]))
	else:
		_di(v, [Guardia._una(["No tengo nada para usted. Disfrútelo.", "Gobernar es sobre todo esperar. Y mirar quién se cansa antes.", "¿Usted duerme bien? Yo tampoco."])])


static func _negarse(v: Vecino, o: Dictionary) -> void:
	de().hecho = "no"
	if o.has("cobra") and o.cobra != "tomas":
		_enfada(o.cobra, 2)
	elif o.has("paga"):
		Asaltos.caer_mejor("tomas", -1) # la puerta es cosa suya
	_resultado(v, o)


static func _resultado(v: Vecino, o: Dictionary) -> void:
	var g := de()
	var como := "bien" if g.bueno else "mal"
	var paginas: Array = o[como] if g.hecho == "si" else o.get("no_" + como, o.get("no", []))
	var monedas := 0
	if o.has("cobra") and o.cobra != "tomas":
		if g.hecho == "si":
			monedas = 0 if g.bueno else PAGA_COBRO[o.cobra]
			if g.bueno: # se lo devuelve y pide perdón: al vecino se le pasa un poco
				Asaltos.caer_mejor(o.cobra, 1)
				Viajeros.recado(o.cobra, "Me ha devuelto las monedas él mismo. Y ha pedido perdón. Tú todavía no.")
		elif g.bueno:
			monedas = 5
	if g.orden == "faroles" and g.hecho == "si" and g.bueno:
		var c := Asaltos.al_dia()
		c.proximo = maxf(c.proximo, Partida.tiempo) + 300.0
	g.orden = ""
	g.hecho = ""
	g.proxima = Partida.tiempo + ENTRE
	if monedas > 0:
		Cosas.dar("moneda", monedas, v.global_position)
	Partida.guardar()
	_di(v, paginas)
	_poner_indicios()


# ---- Los vecinos a los que manda algo ----------------------------------------------------------------------------

## ¿Tiene el héroe un recado del enviado para este vecino? Se pregunta desde dialogos.gd.
static func manda(id: String) -> bool:
	return hay() and de().fin == "" and de().orden != "" and de().hecho == "" and ORDENES[de().orden].get("cobra", "") == id


static func cumplir(id: String, v: Vecino) -> void:
	var g := de()
	var o: Dictionary = ORDENES[g.orden]
	_di(v, o.carga, func() -> void:
		Juego.elegir("Traes una orden del enviado", [
			{"texto": o.get("da", "Cobrarle"), "puede": true, "pega": "", "hace": func() -> void:
				g.hecho = "si"
				if id == "tomas":
					Asaltos.caer_mejor("tomas", 1 if g.bueno else -1)
				else:
					_enfada(id, -2)
				Partida.guardar()
				_di(v, [o.suelta])},
			{"texto": o.get("niega", "Decirle que no debe nada"), "puede": true, "pega": "", "hace": func() -> void:
				g.hecho = "no"
				if id == "tomas":
					Asaltos.caer_mejor("tomas", 1)
				else:
					_enfada(id, 2)
				Partida.guardar()
				_di(v, [o.defiende])},
			{"texto": "Nada, otro día", "puede": true, "pega": "", "hace": Callable()}]))


# ---- Acusarlo -----------------------------------------------------------------------------------------------------

static func _acusar(v: Vecino) -> void:
	var g := de()
	Juego.elegir("Sabes tres cosas de él que él no sabe que sabes", [
		{"texto": "Contarlo delante de todo el pueblo", "puede": true, "pega": "", "hace": func() -> void:
			g.fin = "dolido" if g.bueno else "echado"
			g.orden = ""
			if g.bueno:
				for id: String in Asaltos.VECINOS:
					Asaltos.caer_mejor(id, -1)
				Viajeros.recado("marta", "Pagaba él. Todo. Lo hemos sabido al limpiar su cuarto. Y lo echamos a voces.")
				Viajeros.recado("tomas", "Dejó hechas las cuentas de todo el invierno. Con letra clara, para que yo la entendiera.")
			else:
				for id: String in Asaltos.VECINOS:
					Asaltos.caer_mejor(id, 1)
				Cosas.dar("moneda", PREMIO, v.global_position)
				Viajeros.recado("rosa", "¡Seis monedas! ¡Las mías! Estaban en su bota, todavía calientes. Eres un sol.")
				Viajeros.recado("tomas", "Le di el alto. Al irse, pero se lo di. ¿Y el de verdad, el que tenía que venir? Nadie lo ha visto.")
			Partida.guardar()
			_di(v, ["¿Eso ha leído? ¿Y lo ha leído entero?", "No importa. Un pueblo que no se fía no se puede gobernar. Cuiden las puertas."] if g.bueno else
				["Vaya. Qué ordenado soy, y qué mal escondo las cosas.", "¿Quieren saber dónde está el enviado de verdad? Yo también. Le compré la ropa a un ladrón con demasiadas manos."], func() -> void:
					if is_instance_valid(Viajeros._yo):
						Viajeros._yo.se_va(QUIEN))},
		{"texto": "Decirle que calle tiene un precio", "puede": true, "pega": "", "hace": func() -> void:
			g.fin = "callado"
			if g.bueno:
				Asaltos.caer_mejor("marta", -2)
				Partida.guardar()
				_di(v, ["¿Un precio? Léalo otra vez. Despacio.", "No le voy a pagar por callar que hago mi trabajo. Pero me acordaré."])
				return
			Cosas.dar("moneda", SOBORNO, v.global_position)
			Viajeros.recado("rosa", "Los precios siguen subiendo. Alguien sabrá por qué, digo yo. Alguien siempre sabe.")
			Partida.guardar()
			_di(v, ["Ah. Ahora nos entendemos.", "Veinticinco. Y ya somos dos los que gobernamos Robleda."])},
		{"texto": "Todavía no decirle nada", "puede": true, "pega": "", "hace": _ordenes.bind(v)}])


# ---- Lo que hay por el pueblo ---------------------------------------------------------------------------------------

## Se llama desde viajeros.gd al entrar en una zona.
static func al_entrar() -> void:
	if not hay() or not Juego.zona is Robleda:
		return
	for f in Juego.get_tree().get_nodes_in_group(&"de_noche"):
		if f is Figura and f.rompible:
			var p := Vector2(f.global_position.x, f.global_position.z)
			if p.distance_to(Robleda.PLAZA) < Robleda.RADIO + 1.0 and p.y > Robleda.PLAZA.y:
				var a := Apagar.new()
				a.farol = f
				Juego.zona.cosa(a, p.x, p.y)
	_poner_indicios()


static func _poner_indicios() -> void:
	if not hay() or not Juego.zona is Robleda or de().fin != "":
		return
	for i in INDICIOS.size():
		var visto: bool = de().indicios.any(func(k: Variant) -> bool: return int(k) == i)
		if visto or int(de().van) < INDICIOS[i].tras or Juego.zona.has_node("Indicio%d" % i):
			continue
		var n := Indicio.new()
		n.name = "Indicio%d" % i
		n.n = i
		Juego.zona.cosa(n, INDICIOS[i].en.x, INDICIOS[i].en.y)


class Indicio extends Interactivo:
	var n := 0

	func _ready() -> void:
		accion = "Mirar"
		dibujar(INDICIOS[n].dibujo, 0.7 if n == 1 else 0.45)

	func usar() -> void:
		var g := Gobierno.de()
		g.indicios.append(n)
		Partida.guardar()
		Sonido.tocar("pagina")
		Juego.conversar(INDICIOS[n].que, PackedStringArray(INDICIOS[n]["bien" if g.bueno else "mal"]))
		queue_free()


class Apagar extends Interactivo:
	var farol: Figura
	var _hecho := false

	func _ready() -> void:
		accion = "Apagar el farol"
		radio = 1.6

	func disponible(quien: Node3D) -> bool:
		return not _hecho and Gobierno.hay() and Gobierno.de().orden == "faroles" and Gobierno.de().hecho == "" and Ambiente.es_de_noche() and is_instance_valid(farol) and not farol.roto and super(quien)

	func usar() -> void:
		_hecho = true
		farol.remove_from_group(&"de_noche") # hasta que se vuelva a entrar en el pueblo
		farol.de_noche(0.0)
		Sonido.tocar("llama_apaga", 0.7)
		var g := Gobierno.de()
		g.faroles.append(1)
		if g.faroles.size() >= 4:
			g.hecho = "si"
			Asaltos.caer_mejor("tobias", -1) # se tropezó con la escoba
			Viajeros.recado("tobias", "Anoche no se veía ni la escoba. Me la encontré con la espinilla. ¿Quién ha apagado la plaza?")
			Partida.guardar()
			Juego.decir("La plaza se queda a oscuras. En alguna ventana se mueve una cortina.", 5.0)
		else:
			Juego.decir("Quedan %d." % (4 - g.faroles.size()) if g.faroles.size() < 3 else "Queda uno.", 2.0)
