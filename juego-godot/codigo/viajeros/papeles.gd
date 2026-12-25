class_name Papeles
## Lo que dice y lo que ofrece cada viajero. Aquí están sus textos y sus tratos; cuándo vienen, en viajeros.gd.
## Aviso: cuenta qué engaña y qué no de lo que trae el mercader.

const AL_PASAR := {
	"herborista": ["Cuidado con esa mata. Muerde. Es broma. Esa no.", "¿Hueles eso? Yo tampoco. Mala señal."],
	"peregrina": ["Buenos pies tienes. Yo los tuve.", "Siéntate, que mirar de pie cansa."],
	"rastreadora": ["Pisas más con el izquierdo.", "Has venido por el camino largo."],
	"bardo": ["¡Un aplauso para quien entra!", "¿Qué rima con Robleda? Aparte de «se queda»."],
	"forastero": ["Esa hoja no la ha hecho nadie que duerma bien.", "¿Eso es una espada o un recuerdo?"],
	"mensajero": ["¿Tú te llamas como alguien de esta lista?", "Tres pueblos, dos botas. Haz la cuenta."],
	"enviado": ["Le estaba mirando los zapatos. Dicen mucho.", "Un pueblo pequeño. Todo se ve. Casi todo."],
	"mercader": ["Mira con los ojos. Compra con la nariz.", "Todo es auténtico. Casi todo."]}

const PLANTAS := {
	"bosque": {"zona": &"bosque", "dibujo": "objetos/setas", "nombre": "Seta de campana", "hacen": 3, "alto": 0.7,
		"en": [Vector2(43, 46.6), Vector2(31, 78), Vector2(27.4, 67.4), Vector2(57, 49.6), Vector2(86, 58)]},
	"pantano": {"zona": &"pantano", "dibujo": "objetos/flores", "nombre": "Flor de agua mala", "hacen": 3, "alto": 0.8,
		"en": [Vector2(55, 13), Vector2(48, 46), Vector2(66, 47), Vector2(24, 24), Vector2(97, 21)]}}
const REMEDIOS := {"unguento": 14, "infusion": 10}

const LADO := {"taberna": "Junto a la taberna", "plaza": "En la plaza, por el norte", "sureste": "Al sureste de la plaza", "forja": "Hacia la forja",
	"norte": "Arriba, en la terraza norte", "noroeste": "Al noroeste, arriba", "oeste": "Al oeste, en el barrio viejo", "este": "Al este, junto al estanque"}
const HUELLA := {"madre": "No son pies. Es un rastro ancho y húmedo, y la hierba de dentro está blanda.",
	"manada": "Muchas patas. Van juntas, y se paran juntas.", "apagaluces": "No hay huellas. Hay faroles fríos, uno detrás de otro."}

const CARTAS := {
	"nico": ["¿Para mí? Si a mí no me escribe nadie.", "Es de mi hermano. Dice que ha pescado uno así de grande. Lo dibuja y todo. Miente igual que yo."],
	"emi": ["¡Una carta! Ábrela tú. No, la abro yo. No, tú. Ya está.", "Mi madre. Que si como. Que si duermo. Que si de verdad hacía falta irme al bosque."],
	"ines": ["Aquí suelen llegar cartas para gente que ya no contesta. Esta es para mí.", "Una prima. Me pregunta si esto es muy callado. Le voy a decir que ojalá."]}
const PAGA_CARTA := 8
const NUEVAS := ["Vengo del pantano. Han vuelto a mover la pasarela, o la pasarela se ha movido sola. No me quedé a preguntar.",
	"En la mina me vi venir a mí mismo. Le di las buenas tardes. No me las devolvió.",
	"El camino de las montañas sigue cortado. Al otro lado alguien está quitando piedras. Desde dentro.",
	"En el bosque hay un claro donde el eco llega antes que la voz. Pasé de puntillas.",
	"En la capital no contestan. Llevo tres cartas para ellos y me las devuelven abiertas.",
	"En el jardín de los setos dejé una marca en una esquina. Al volver, la marca estaba en otra."]

## Lo del mercader. "bien" y "mal" es cómo se ve cuando es lo que dice ser y cuando no.
const GENERO := {
	"plata": {"n": 2, "precio": 18, "nombre": "Dos lingotes de plata", "bien": "Pesan, y dejan los dedos fríos.", "mal": "Brillan mucho. Uno flota en el vaso de agua.", "era": "Era madera con pintura. Buena pintura."},
	"cristal": {"n": 3, "precio": 16, "nombre": "Tres cristales", "bien": "Al mirar por ellos, todo se ve al revés.", "mal": "Una mosca se ha posado encima y está comiendo.", "era": "Era azúcar. Se te ha pegado a los dedos."},
	"hierro": {"n": 5, "precio": 12, "nombre": "Cinco trozos de hierro", "bien": "Manchan de rojo la manta.", "mal": "El viento ha movido uno.", "era": "Era corcho quemado."},
	"llave": {"n": 1, "precio": 24, "nombre": "Una llave vieja", "bien": "Tiene los dientes gastados, cada uno a su manera.", "mal": "Tiene los dientes todos iguales, como recién dibujados.", "era": "Se ha doblado en el bolsillo. Era estaño."},
	"esencia": {"n": 4, "precio": 15, "nombre": "Un frasco de esencia", "bien": "Si acercas el oído, alguien respira.", "mal": "Huele a menta.", "era": "Era jarabe para la tos. Al menos ya no toses."}}


## Lo que trae consigo al llegar.
static func preparar(id: String) -> void:
	var e := Viajeros.de(id)
	match id:
		"mercader":
			var trae := GENERO.keys()
			Guardia._barajar(trae)
			e.trae = trae.slice(0, 3)
			e.falso = Guardia._una(e.trae)
			e.vendido = []
		"enviado":
			Gobierno.llegar()
		"mensajero":
			e.carta = Guardia._una(CARTAS.keys())
			e.nueva = Guardia._una(NUEVAS)


static func hablar(id: String, v: Viajero) -> void:
	if Romeria.con(id):
		v.dice("Sigue, sigue. Yo hablo mientras ando.")
		return
	var e := Viajeros.de(id)
	var primera: bool = not e.get("visto", false)
	e.visto = true
	match id:
		"herborista": _herborista(e, v, primera)
		"peregrina": _peregrina(e, v)
		"rastreadora": _rastreadora(v, primera)
		"bardo": _bardo(e, v, primera)
		"forastero": _forastero(e, v, primera)
		"mensajero": _mensajero(e, v)
		"mercader": _mercader(e, v, primera)
		"enviado": Gobierno.hablar(v)


static func _di(v: Viajero, paginas: Array, luego := Callable()) -> void:
	Juego.conversar(v.nombre, PackedStringArray(paginas), v.retrato(), luego, false)


static func _op(texto: String, hace := Callable(), puede := true, pega := "") -> Dictionary:
	return {"texto": texto, "puede": puede, "pega": pega, "hace": hace}


static func _cobra(precio: int) -> bool:
	return Recursos.pagar({"moneda": precio})


# ---- La herborista ----------------------------------------------------------------------------------------------

class Planta extends Interactivo:
	var cual := ""
	var n := 0

	func _ready() -> void:
		var p: Dictionary = PLANTAS[cual]
		accion = "Coger la planta"
		dibujar(p.dibujo, p.alto, 0.0, 1.5)
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.72, 0.35)
		luz.light_energy = 2.2
		luz.omni_range = 3.0
		luz.position.y = 0.9
		add_child(luz)

	func usar() -> void:
		var e := Viajeros.de("herborista")
		e.cogidas.append(n)
		Sonido.tocar("paso_hierba", 0.9)
		Efectos.polvo(global_position + Vector3.UP * 0.3, 8, 0.4, 0.4)
		var faltan: int = PLANTAS[cual].hacen - e.cogidas.size()
		Juego.decir("%s. %s" % [PLANTAS[cual].nombre, "Ya tienes las que quería Salvia." if faltan <= 0 else "Falta una." if faltan == 1 else "Faltan %d." % faltan], 4.0)
		if faltan <= 0:
			for otra in get_tree().get_nodes_in_group(&"interactivos"):
				if otra is Planta:
					otra.queue_free()
		queue_free()


## Las que faltan por coger del encargo, si son de esta zona.
static func poner_plantas() -> void:
	if not Viajeros.esta("herborista"):
		return
	var e := Viajeros.de("herborista")
	var cual: String = e.get("pide", "")
	if cual == "" or PLANTAS[cual].zona != Juego.zona.id or e.cogidas.size() >= PLANTAS[cual].hacen:
		return
	for i: int in PLANTAS[cual].en.size():
		if not e.cogidas.any(func(k: Variant) -> bool: return int(k) == i): # del archivo vuelven con decimales
			var p := Planta.new()
			p.cual = cual
			p.n = i
			Juego.zona.cosa(p, PLANTAS[cual].en[i].x, PLANTAS[cual].en[i].y)


static func _herborista(e: Dictionary, v: Viajero, primera: bool) -> void:
	var sabe: Array = e.get_or_add("sabe", [])
	var pide: String = e.get("pide", "")
	if pide != "" and e.cogidas.size() >= PLANTAS[pide].hacen:
		sabe.append("unguento" if pide == "bosque" else "infusion")
		e.pide = ""
		if pide == "bosque":
			e.vive = true
			e.hasta = 1.0e12
			Recursos.dar_racion("unguento")
			Partida.guardar()
			_di(v, ["Estas son. Míralas, si todavía tiemblan.", "Con esto hago ungüento. Cierra lo que esté abierto, menos las puertas.", "Me gusta esta huerta. Marta dice que no es de nadie. Me quedo. Y toma, el primero no se cobra."], _tienda_remedios.bind(v))
		else:
			Recursos.dar_racion("infusion")
			Partida.guardar()
			_di(v, ["No te las habrás acercado a la boca. Bien.", "De esto sale una infusión que quita el cansancio de los brazos. El mal sabor no lo quita nada.", "Toma. La primera va por el paseo."], _tienda_remedios.bind(v))
	elif pide != "":
		_di(v, [_donde(pide)], _tienda_remedios.bind(v) if not sabe.is_empty() else Callable())
	elif sabe.is_empty():
		_pedir_plantas(v, "bosque", ["Me llamo Salvia. Voy de pueblo en pueblo mirando el suelo.", "Tu gente se cura con sopa. Yo podría hacer algo mejor, pero me faltan tres setas de campana."] if primera else ["Sigo sin mis setas."])
	elif not sabe.has("infusion") and not e.get("otra", false):
		e.otra = true
		_pedir_plantas(v, "pantano", ["Hay otra cosa que sé hacer. Pero la planta crece en el pantano, y el pantano y yo no nos hablamos."])
	else:
		e.otra = false
		_tienda_remedios(v)


static func _donde(cual: String) -> String:
	return "Crecen en el bosque, junto a los caminos. Son rojas, como las otras, pero estas dan luz. Con tres me vale." if cual == "bosque" else "En las islas del pantano, donde el suelo no se mueve, hay unas flores que dan luz. Tráeme tres, y no las huelas."


static func _pedir_plantas(v: Viajero, cual: String, cuenta: Array) -> void:
	_di(v, cuenta + [_donde(cual)], func() -> void:
		Juego.elegir("¿Se las traes?", [
			_op("Las traeré", func() -> void:
				var e := Viajeros.de("herborista")
				e.pide = cual
				e.cogidas = []
				e.hasta = maxf(e.hasta, Partida.tiempo + 1500.0) # espera a que vuelva
				v.dice("Con cuidado. Se asustan.")),
			_op("Ahora no puedo", func() -> void: v.dice("No corre prisa. A ellas menos."))]))


static func _tienda_remedios(v: Viajero) -> void:
	var opciones := []
	for que: String in Viajeros.de("herborista").sabe:
		var precio: int = REMEDIOS[que]
		var llena: bool = Recursos.raciones(que) >= Recursos.ajustes.comida_cabe
		opciones.append(_op("%s, %s (%s)" % [Recursos.COMIDAS[que], Recursos.cuanto("moneda", precio), Inventario.que_hace(que)], func() -> void:
			if _cobra(precio):
				Recursos.dar_racion(que)
				Partida.guardar()
				Sonido.tocar("cofre", 0.6)
				_tienda_remedios(v), not llena and Recursos.tengo("moneda") >= precio, "No te cabe más de esto." if llena else Recursos.lo_que_tengo({"moneda": 1})))
	opciones.append(_op("Nada más"))
	Juego.elegir("Los remedios de Salvia\n«Uno para lo que duele y otro para lo que cansa. Para lo demás, dormir.»" if opciones.size() > 2 else "Los remedios de Salvia\n«De momento, esto.»", opciones)


# ---- La peregrina -----------------------------------------------------------------------------------------------

static func _peregrina(e: Dictionary, v: Viajero) -> void:
	if e.get("llego", false):
		_di(v, ["Ya está. Un año más que no pone el mío.", "Vete tranquil{o|a}. Yo me quedo un rato a hacerle compañía."])
		return
	_di(v, ["Me llamo Adela. Nací aquí, aunque la casa ya no.", "Voy al cementerio, a mirar una lápida. Con estas rodillas llego. Lo que no sé es si me dejan llegar.", "Si vienes conmigo, te cuento una cosa del pueblo que ya no cuenta nadie."], func() -> void:
		Juego.elegir("¿La acompañas al cementerio?", [
			_op("Vamos", func() -> void: Romeria.empezar(v)),
			_op("Ahora no", func() -> void: v.dice("Las lápidas esperan muy bien."))]))


# ---- La rastreadora ---------------------------------------------------------------------------------------------

static func _rastreadora(v: Viajero, primera: bool) -> void:
	var c := Asaltos.al_dia()
	if c.has("previsto"):
		_di(v, ["%s. Míralo tú: la tierra no miente." % LADO[c.previsto.sitio], HUELLA[c.previsto.tipo], "Yo leo. Lo de pegarse no se me da."])
	elif primera:
		_di(v, ["Runa. Leo el suelo. Es lo único por aquí que dice la verdad.", "Algo ronda vuestras casas. Viene, huele y se va, hasta que un día no se va.", "Mientras esté aquí, si se acerca os aviso. Y os digo por dónde."])
	else:
		_di(v, [Guardia._una(["Hoy, nada. Un gato, dos gallinas y Tomás dando vueltas a su silla.", "Esas de ahí son tuyas. Dudaste tres veces antes de cruzar la plaza.", "Hay unas huellas que entran en el pozo. No salen. Son viejas. Creo."])])


# ---- El bardo ---------------------------------------------------------------------------------------------------

## Lo que habrá hecho en esta vida, de lo mejor a lo peor: suma y verso.
static func _hazanas() -> Dictionary:
	var bien := Memoria._en_esta(["salvada"]) * 2 + Memoria._en_esta(["tarde", "favores", "reconstruidas"])
	var mal := Memoria._en_esta(["huiste", "ignorada"]) * 2
	var verso := "Llegó por el camino y miró el pozo, / y el pozo le miró con más reposo."
	if mal > bien:
		verso = "Sonó la campana, tembló el tejado, / y quien llevaba espada miró a otro lado."
	elif Memoria._en_esta(["salvada"]) > 0:
		verso = "Vino la noche a morder la puerta / y halló una espada, y la halló despierta."
	elif Memoria._en_esta(["favores"]) > 0:
		verso = "No fue la espada, que fue la escoba, / quien quitó a Robleda la pena toda."
	elif bien > 0:
		verso = "Llegó tarde, sí, pero llegó, / y clavó la viga que se cayó."
	return {"suma": bien - mal, "verso": verso}


static func _bardo(e: Dictionary, v: Viajero, primera: bool) -> void:
	if e.has("canto"):
		_di(v, [Guardia._una(["Ya la tararean en la calle. Mal, pero la tararean.", "Una canción por visita. Si no, se gastan."])])
		return
	_di(v, ["¡Lope, para servir y para cobrar! Bueno, para cobrar.", "Yo canto lo que pasa en los pueblos. Y en este, lo que pasa eres tú."] if primera else ["¿Te has decidido? La gente se impacienta. Esa silla, por ejemplo."], func() -> void:
		Juego.elegir("¿Qué canta de ti?", [
			_op("La verdad", _cantar.bind(v, false)),
			_op("Algo mejor que la verdad", _cantar.bind(v, true)),
			_op("Nada, gracias", func() -> void: v.dice("El silencio también tiene su público."))]))


static func _cantar(v: Viajero, adorna: bool) -> void:
	Viajeros.de("bardo").canto = true
	var h := _hazanas()
	var suma: int = h.suma
	_melodia(v)
	for id: String in Asaltos.VECINOS:
		var cuanto := signi(suma)
		var dice := "He oído la canción. No sabía la mitad de eso. Gracias, por la mitad que no sabía." if suma > 0 else "He oído la canción. Se te oye huir hasta en el estribillo."
		if adorna: # quien lo sufrió sabe que no fue así
			cuanto = -1 if Trato.hecho(id) < 0 else 1
			dice = "He oído la canción. Yo estaba ahí. No fue así." if cuanto < 0 else "He oído la canción. ¡Tres dragones! Y tú sin decir nada."
		if cuanto != 0:
			Asaltos.caer_mejor(id, cuanto)
			Viajeros.recado(id, dice)
	Partida.guardar()
	_di(v, ["Ejem.", "Eran tres dragones, y uno cojeaba, / y a los tres los venció mientras bostezaba." if adorna else h.verso,
		"Por la noche se la sabrá todo el pueblo. Para bien o para lo otro."])


static func _melodia(v: Viajero) -> void:
	for n: int in [0, 2, 4, 2, 3, 1, 0]:
		if not is_instance_valid(v) or not v.is_inside_tree():
			return
		Sonido.en("nota_%d" % n, v.global_position + Vector3.UP, 0.5, 16.0, 0.0)
		await v.get_tree().create_timer(0.38).timeout


# ---- El herrero de paso -----------------------------------------------------------------------------------------

const PUNO := {"hierro": 3, "madera": 2}

static func _forastero(e: Dictionary, v: Viajero, primera: bool) -> void:
	if Partida.bandera("puno"):
		_di(v, [Guardia._una(["¿Qué tal ese puño? No contestes. Lo veo en la muñeca.", "¿Qué ha dicho Bruno? ¿Ha dicho «hm»? Lo sabía. Le ha dolido."])])
		return
	_di(v, ["Gaspar. Herrero. De los que andan, no de los que se quedan mirando un yunque.", "He visto lo que hace el de aquí. Sabe de hojas. De manos no sabe nada.", "Una espada se rompe por el filo, pero se pierde por el puño. Te hago uno a tu medida y pararás los golpes antes de pensarlo."] if primera else ["¿Y ese puño?"], func() -> void:
		Juego.elegir("Bruno se enterará. Se entera de todo lo que lleva hierro.", [
			_op("Cambiar el puño (%s)" % Recursos.lista(PUNO), func() -> void:
				if not Recursos.pagar(PUNO):
					return
				Partida.marcar("puno")
				Asaltos.caer_mejor("bruno", -1)
				Viajeros.recado("bruno", "Ese puño no es mío. Hm. Está bien hecho. No se lo digas.")
				Partida.guardar()
				Sonido.tocar("bloqueo")
				Sonido.tocar("aprender")
				_di(v, ["Cierra la mano. ¿Ves? Ahora es ella la que te agarra a ti."]), Recursos.alcanza(PUNO), Recursos.lo_que_tengo(PUNO)),
			_op("Me quedo con el de Bruno", func() -> void: v.dice("Lealtad. Eso tampoco lo sé forjar."))]))


# ---- El mensajero -----------------------------------------------------------------------------------------------

const DONDE_VIVE := {"nico": "Nico, el que pesca en el bosque", "emi": "Emi, en el campamento del bosque", "ines": "Inés, la del cementerio"}

static func _mensajero(e: Dictionary, v: Viajero) -> void:
	var para: String = e.carta
	if para == "":
		_di(v, [e.nueva])
		return
	_di(v, ["Ciro, correo de los tres valles. Eran cuatro.", e.nueva, "Me queda una carta que no puedo entregar: %s. Por ahí no paso, que tengo una bota rota y mucha imaginación." % DONDE_VIVE[para]], func() -> void:
		if Viajeros.todo().get("carta", "") != "":
			_di(v, ["Pero tú ya llevas una mía. De una en una, que se mezclan."])
			return
		Juego.elegir("¿Se la llevas tú?", [
			_op("Llevar la carta", func() -> void:
				e.carta = ""
				Viajeros.todo().carta = para
				Partida.guardar()
				_di(v, ["Paga quien la recibe. Es la única ley del correo.", "Y no la abras. Yo tampoco la he abierto. Son buenas noticias."])),
			_op("Ahora no puedo", func() -> void: v.dice("Ya. Nadie va nunca hacia donde van las cartas."))]))


## La carta llega a su dueño.
static func entregar(vecino: String) -> PackedStringArray:
	Cosas.dar("moneda", PAGA_CARTA, Juego.heroe.global_position)
	if vecino in Asaltos.VECINOS:
		Asaltos.caer_mejor(vecino, 1)
	Partida.guardar()
	return PackedStringArray(CARTAS[vecino])


# ---- El mercader -----------------------------------------------------------------------------------------------

static func _mercader(e: Dictionary, v: Viajero, primera: bool) -> void:
	if e.vendido.size() >= e.trae.size():
		_di(v, ["Me has dejado la manta vacía. La manta no se vende. Bueno, ¿cuánto das?"])
		return
	if primera:
		_di(v, ["Nadir. Traigo cosas de sitios que ya no están.", "Míralo todo bien antes de pagar. No devuelvo el dinero: me da pena separarnos."], _manta.bind(e, v))
	else:
		_manta(e, v)


static func _manta(e: Dictionary, v: Viajero) -> void:
	var opciones := []
	var ve := ""
	for que: String in e.trae:
		if e.vendido.has(que):
			continue
		var g: Dictionary = GENERO[que]
		ve += "\n%s. %s" % [g.nombre, g.mal if e.falso == que else g.bien]
		var cabe: bool = Recursos.hueco(que) >= g.n
		opciones.append(_op("%s, %s" % [g.nombre, Recursos.cuanto("moneda", g.precio)], _comprar.bind(e, v, que),
			cabe and Recursos.tengo("moneda") >= g.precio, Recursos.lo_que_tengo({"moneda": 1}) if cabe else "No te cabe en la bolsa."))
	opciones.append(_op("Nada"))
	Juego.elegir("La manta de Nadir" + ve, opciones)


static func _comprar(e: Dictionary, v: Viajero, que: String) -> void:
	var g: Dictionary = GENERO[que]
	if not _cobra(g.precio):
		return
	e.vendido.append(que)
	if e.falso == que:
		Sonido.tocar("bloqueo", 0.6)
		_di(v, [g.era, "Te dije que miraras. Yo siempre lo digo."])
	else:
		Cosas.dar(que, g.n, Juego.heroe.global_position)
		_di(v, ["Buen ojo. A mí me costó tres años aprender a mirar así."])
	Partida.guardar()
