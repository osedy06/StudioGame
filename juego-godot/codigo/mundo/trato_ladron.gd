class_name TratoLadron
## Lo que se habla con el Ladrón y lo que encarga. No quiere pelear: hay cinco maneras de tratar con él.
## Aviso: este archivo cuenta soluciones.
##
## - Robarle la balanza a Rosa (solo se puede cuando ella no está). Paga bien y enseguida, pero en el pueblo se nota.
##   Si te arrepientes y la dejas en su sitio, a él también le hace gracia: nadie lo había hecho.
## - Buscarle un cascabel: está donde está escrito el nombre del jugador, la lápida del cementerio.
## - Llevarle el cordón que da el encapuchado del barrio viejo por sus tres recados (viajeros/encapuchado.gd).
## - Convencerlo: tres preguntas que no se aciertan adivinando, sino fijándose.
## - Aceptarle un duelo limpio, o pegarle sin más: ver codigo/jefes/ladron.gd.
##
## Banderas: ladron_visto, ladron_pego, ladron_pide, balanza (cogida), balanza_vuelta, balanza_dada, cascabel, cordon, ladron_amigo, ladron_socio, ladron_vencido.

const QUIEN := "¿...?"

static var _enfadado := -1        ## vida y visita en que falló las preguntas: hasta volver, no hay otra


static var _prestado := ""        ## lo que le ha quitado mientras hablaban
static var _suelto := 0.0


## Pase lo que pase con la conversación, lo que quita hablando vuelve. Lo llama el Ladrón en cada cuadro.
static func vigilar(delta: float) -> void:
	_suelto = _suelto + delta if _prestado != "" and Juego.modo == Juego.Modo.JUGANDO else 0.0
	if _suelto > 0.4:
		_devuelve()


static func _devuelve() -> void:
	if _prestado != "":
		Ladron.quitar(_prestado, false)
	_prestado = ""


static func _cara() -> Texture2D:
	return load("res://arte/retratos/ladron.png")


static func _di(paginas: PackedStringArray, luego := Callable()) -> void:
	Sonido.tocar("hablar", 0.8)
	Juego.conversar("El Ladrón" if Partida.bandera("ladron_visto") else QUIEN, paginas, _cara(), luego)


static func hablar(l: Ladron) -> void:
	var yo := Partida.nombre if Partida.nombre != "" else "viajer{o|a}"
	if Partida.bandera("cordon") and Partida.bandera("ladron_visto"):
		_cordon(l)
		return
	if Partida.bandera("ladron_amigo"):
		if not Partida.habilidades.has("remate"): # amigos desde antes de que lo enseñara
			_truco()
			return
		_di(["Mira quién viene. Enséñame las manos. Bien. Ahora mira las mías." if Juego.azar.randf() < 0.5 else "%s. Hoy no te he quitado nada. Cuéntalo si quieres." % yo], cambiar)
		return
	if not Partida.bandera("ladron_visto"):
		var antes: PackedStringArray = ["¡Quieto, quieto, quieto! ¿Tú siempre saludas con esa cara?",
			"Ya sé lo que parezco. Capucha, dientes, demasiadas manos. Se me acerca la gente y ya vienen peleando.",
			"Yo no peleo. Es carísimo. Yo hago tratos."]
		if Partida.bandera("ladron_pego"):
			antes = ["Ah. Tú. Guarda eso, anda, que ya sabemos cómo acaba.", "Yo no peleo por gusto. Yo hago tratos."]
		Juego.conversar(QUIEN, antes, _cara(), func() -> void:
			Partida.marcar("ladron_visto")
			menu(l))
		return
	if Partida.bandera("cascabel"):
		_cascabel(l)
	elif Partida.bandera("balanza_vuelta"):
		_devuelta(l)
	elif Partida.bandera("balanza"):
		_entregar(l)
	else:
		_di(["¿Traes algo, o vienes a mirarme los bolsillos?"], menu.bind(l))


static func menu(l: Ladron) -> void:
	Juego.elegir("¿Qué le dices?", [
		{"texto": "¿Qué trato?", "puede": true, "pega": "", "hace": _tratos.bind(l)},
		{"texto": "No tienes por qué robar", "puede": _enfadado != Partida.vida, "pega": "Se ha dado la vuelta. Hoy ya no escucha.", "hace": _pregunta_una.bind(l)},
		{"texto": "Suelta todo lo que llevas", "puede": true, "pega": "", "hace": func() -> void:
			_di(["¿Soltar? Esa palabra no la conozco.", "Pero me gusta cómo la dices. Mira, te reto yo. Un duelo limpio: sin robar. Palabra de honor. La tengo casi nueva.",
				"Si me tumbas, te enseño mi mejor golpe. Si te tumbo yo, me río un rato y tan amigos."], _reto.bind(l))},
		{"texto": "Me voy", "puede": true, "pega": "", "hace": Callable()}])


static func _reto(l: Ladron) -> void:
	Juego.elegir("¿Aceptas el duelo?", [
		{"texto": "Acepto", "puede": true, "pega": "", "hace": func() -> void:
			_di(["Cuatro contra dos. Fíjate bien en cómo pego, que luego viene el examen."], l.retar)},
		{"texto": "Hoy no", "puede": true, "pega": "", "hace": func() -> void:
			_di(["Listo. Los listos duran más y se divierten menos."])}])


## El héroe se quedó sin fuerzas en el duelo. Nadie muere por esto.
static func perdido() -> void:
	_di(["¡Basta, basta! Que te rompes, y luego dirán que he sido yo.", "Lo de saltar no te lo esperabas, ¿eh? Vuelve cuando quieras. Yo no me canso de ganar."])


static func _tratos(l: Ladron) -> void:
	Partida.marcar("ladron_pide")
	_di(["Dos cosas me faltan, y tengo cuatro manos. Echa cuentas.",
		"Una es de otra persona: la balanza de Rosa, la del puesto. La quiero. No preguntes, que luego se sabe.",
		"La otra es mía. Se me cayó un cascabel. Lo perdí donde está escrito tu nombre.",
		"Con una me vale. La primera la pago mejor. La segunda la agradezco más."], func() -> void:
			Juego.elegir("¿Qué respondes?", [
				{"texto": "¿Cómo que donde está escrito mi nombre?", "puede": true, "pega": "", "hace": func() -> void:
					_di(["Bien grande. Y lo raro es que tú ya lo habrás leído, o lo leerás. Todos pasan por ahí."])},
				{"texto": "¿Para qué quieres una balanza?", "puede": true, "pega": "", "hace": func() -> void:
					_di(["Para pesar una cosa que dice Rosa.", "Mientras ella esté delante, ni la mires. Tiene mejor vista que yo, y yo tengo la capucha."])},
				{"texto": "Me lo pienso", "puede": true, "pega": "", "hace": Callable()}]))


# ---- Los encargos -----------------------------------------------------------------------------------------

static func _entregar(l: Ladron) -> void:
	Juego.elegir("Llevas la balanza de Rosa bajo la capa", [
		{"texto": "Dársela", "puede": true, "pega": "", "hace": func() -> void:
			Partida.marcar("balanza_dada")
			Partida.marcar("balanza", false)
			Partida.marcar("ladron_socio")
			Partida.marcar("ladron_amigo")
			_di(["Ja. Lo has hecho. Ni siquiera has preguntado si estaba mal.",
				"Mira. Pongo la misma piedra en un plato, y luego en el otro. ¿Ves? No pesa igual. Está trucada.",
				"Rosa llevaba años robando un puñadito a cada uno. Nadie le puso capucha.",
				"Lo tuyo, lo prometido. Y no pongas esa cara: ahora somos dos los que no sabemos si hemos hecho bien."], func() -> void:
					Cosas.dar("plata", 2, l.global_position)
					Cosas.dar("cristal", 2, l.global_position)
					Cosas.dar("hierro", 4, l.global_position)
					_truco())},
		{"texto": "Todavía no", "puede": true, "pega": "", "hace": func() -> void:
			_di(["Tarda lo que quieras. Pesa más cada hora, ¿a que sí?"])}])


static func _devuelta(l: Ladron) -> void:
	Partida.marcar("balanza_vuelta", false)
	Partida.marcar("ladron_amigo")
	_di(["Me han contado una cosa rarísima. Que alguien robó la balanza de Rosa... y la volvió a dejar.",
		"Llevo toda la vida quitando cosas y nunca se me había ocurrido la otra mitad del truco.",
		"Abre la mano. No, no te falta nada. Esta vez es al revés."], _corazon.bind(l))


static func _cascabel(l: Ladron) -> void:
	Partida.marcar("cascabel", false)
	Partida.marcar("ladron_amigo")
	_di(["...", "Suena igual. Creí que sonaría más pequeño.",
		"¿No vas a preguntar qué hacía yo delante de una tumba con tu nombre? Bien. Hay quien pregunta demasiado pronto.",
		"Te dejo una cosa a cambio. Esta no la robé. Me la dio alguien que se parecía mucho a ti."], _corazon.bind(l))


static func _cordon(l: Ladron) -> void:
	Partida.marcar("cordon", false)
	Sonido.tocar("cascabel")
	var amigos := Partida.bandera("ladron_amigo")
	Partida.marcar("ladron_amigo")
	_di(["...", "Seis. Eran seis. Llevo toda la vida diciendo que eran seis, y todos que no, que uno.",
		"Te lo ha dado el que se sienta en el barrio viejo. No hace falta que lo digas. Una vez me vendió su nombre. Me lo cobró barato, y se fue más contento que yo.",
		"No tengo manos para darte las gracias. Bueno, sí. Cuatro."], func() -> void:
			if not amigos:
				_corazon(l)
				return
			Cosas.dar("plata", 2, l.global_position)
			Cosas.dar("cristal", 3, l.global_position)
			Partida.guardar())


static func _corazon(l: Ladron) -> void:
	Partida.corazones_extra += 1
	Partida.guardar()
	Juego.heroe.curar(99)
	Juego.heroe.corazones_cambiados.emit(Juego.heroe.corazones)
	Sonido.tocar("cofre")
	Efectos.chispas(l.global_position + Vector3.UP * 1.2, 30, Color(1, 0.4, 0.4), 5.0)
	Juego.conversar("", ["Un corazón de cristal que late como el tuyo. Te sientes más enter{o|a}."], null, _truco, false)


## Quien se lo gana de palabra aprende lo mismo que quien le vence.
static func _truco() -> void:
	if Partida.habilidades.has("remate"):
		return
	_di(["Espera. Ya que no me vas a pegar, mira cómo se pega.", "Uno, dos, tres. Todos esperan el cuarto en el suelo. Pues no: salta."], Remate.ensenar)


# ---- Convencerlo ----------------------------------------------------------------------------------------------

static func _pregunta_una(l: Ladron) -> void:
	# Mientras habla le quita algo de verdad: se ve. Unas veces la sombra, otras la espada, otras nada.
	var quita: String = ["espada", "sombra", ""][Juego.azar.randi() % 3]
	if quita == "sombra" and Ambiente.es_de_noche():
		quita = "espada"
	_di(["Que no tengo por qué, dice. Qué bonito. ¿Y tú qué sabes de mí?",
		"Hagamos una cosa. Tres preguntas. Si aciertas las tres, te escucho."], func() -> void:
			if quita != "":
				_prestado = quita
				Ladron.quitar(quita, true)
				Sonido.tocar("ladron_coge", 0.35)
			_di(["Mientras yo hablaba, ¿qué te he quitado?"], _elige.bind("¿Qué te falta?", [
				["La sombra", quita == "sombra"], ["Un corazón", false], ["La espada", quita == "espada"], ["Nada", quita == ""]],
				func(bien: bool) -> void:
					_devuelve()
					if bien:
						_pregunta_dos(l)
					else:
						_falla(["No. Te miras poco.", "Toma, que es tuyo. Vuelve cuando tengas los ojos abiertos." if quita != "" else "No te había quitado nada. Lo has puesto tú."]))))


static func _pregunta_dos(l: Ladron) -> void:
	_di(["Vaya. Casi nadie se da cuenta. Toma, toma, no me mires así.",
		"Segunda. ¿Quién te ha dicho que yo soy un ladrón?"], _elige.bind("¿Quién te lo ha dicho?", [
			["Lo dice todo el pueblo", false], ["Tú, hace un momento", false], ["Nadie: lo pensé al verte", true], ["Tus sacos", false]],
			func(bien: bool) -> void:
				if bien:
					_pregunta_tres(l)
				else:
					_falla(["Mentira. Haz memoria: nadie te lo ha dicho.", "Eso es lo que me cansa. Vuelve otro rato."])))


static func _pregunta_tres(l: Ladron) -> void:
	_di(["Eso es. Viste una capucha y pusiste el resto tú sol{o|a}. No te preocupes. Les pasa a todos.",
		"Cada vez que alguien cae, este mundo se baraja otra vez. Y siempre sobra algo: una cuchara, un juguete, un nombre.",
		"Este caballito de madera era de Lía. Pregúntale. Te jurará que nunca tuvo ninguno.",
		"Última. ¿Por qué lo llevo yo?"], _elige.bind("¿Por qué lo lleva él?", [
			["Porque se lo quitaste", false], ["Porque vale algo", false], ["Porque te gusta jugar", false], ["Porque nadie más se acuerda", true]],
			func(bien: bool) -> void:
				if not bien:
					_falla(["Ibas tan bien.", "Vuelve cuando pienses un poco peor del mundo y un poco mejor de mí."])
					return
				Partida.marcar("ladron_amigo")
				_di(["...", "Cuatro manos, y siempre llenas de cosas que ya no son de nadie. ¿Sabes lo que cansa eso?",
					"Está bien. Dejo en paz los bolsillos. Los de la gente que se acuerda, al menos.",
					"Y tú llévate esto. Se le cayó a alguien que llegó más lejos que tú."], _corazon.bind(l))))


static func _elige(titulo: String, opciones: Array, contesta: Callable) -> void:
	var lista := []
	for o: Array in opciones:
		lista.append({"texto": o[0], "puede": true, "pega": "", "hace": contesta.bind(o[1])})
	Juego.elegir(titulo, lista)


static func _falla(paginas: PackedStringArray) -> void:
	_enfadado = Partida.vida
	_di(paginas)


# ---- Cambiar cosas -----------------------------------------------------------------------------------------------

static func cambiar() -> void:
	var m := Partida.materiales
	var caro := 1 if Partida.bandera("ladron_socio") else 0 # al que robó por él le cobra más: ya sabe de qué va
	var a := 3 + caro
	var b := 2 + caro
	Juego.elegir("El Ladrón abre los sacos", [
		{"texto": "%d de hierro por 1 de cristal" % a, "puede": m.hierro >= a, "pega": "Tienes %d de hierro." % m.hierro, "hace": _trueque.bind("hierro", a, "cristal", 1)},
		{"texto": "%d de esencia por 1 de cristal" % b, "puede": m.esencia >= b, "pega": "Tienes %d de esencia." % m.esencia, "hace": _trueque.bind("esencia", b, "cristal", 1)},
		{"texto": "%d de cristal por 1 de plata" % b, "puede": m.cristal >= b, "pega": "Tienes %d de cristal." % m.cristal, "hace": _trueque.bind("cristal", b, "plata", 1)},
		{"texto": "1 de cristal por 2 de hierro", "puede": m.cristal >= 1, "pega": "No tienes cristal.", "hace": _trueque.bind("cristal", 1, "hierro", 2)},
		{"texto": "Nada, hoy no", "puede": true, "pega": "", "hace": Callable()}])


static func _trueque(de: String, n: int, a: String, cuantos: int) -> void:
	Partida.materiales[de] -= n
	Sonido.tocar("ladron_coge")
	Cosas.dar(a, cuantos, Juego.heroe.global_position)
	Partida.guardar()


# ---- Si has querido pelear -----------------------------------------------------------------------------------------

static func vencido(l: Ladron) -> void:
	var limpio: PackedStringArray = ["¡Vale, vale! Limpio. Limpísimo. Qué vergüenza.", "Cuatro manos, y me tumbas con dos. Ya te dije que yo no peleaba.",
		"Un trato es un trato. Uno, dos, tres. Todos esperan el cuarto en el suelo. Pues no: salta.",
		"Y quédate el saco, que pesa. Lo que hay dentro no es mío. Tampoco tuyo. Alguien lo echará de menos... o no, y eso es peor."]
	if l.duelo:
		l._devolver_corazones()
	Juego.conversar(l.nombre, limpio if l.duelo else PackedStringArray(["Ya... ya está. Todo tuyo. Cuéntalo si quieres, no falta nada.",
		"Nadie me había dejado robarle tanto. Casi me haces feliz.",
		"Te dije que yo no peleaba. ¿Lo ves? Se me da fatal.",
		"Quédate el saco. Lo que hay dentro no es mío. Tampoco tuyo. Alguien lo echará de menos... o no, y eso es peor."]), _cara(), func() -> void:
			Partida.marcar("ladron_vencido")
			Partida.marcar("ladron_visto")
			for i in 7:
				Botin.soltar(["cristal", "cristal", "hierro", "hierro", "hierro", "esencia", "esencia"][i], l.global_position)
			Botin.monedas(Recursos.ajustes.monedas_jefe, l.global_position)
			Trofeos.poner(Juego.zona as ZonaMapa, "saco", 59, 90)
			l.marcharse()
			Remate.ensenar())


# ---- Lo que hay que robar y lo que hay que encontrar -------------------------------------------------------------------

static func _pieza(padre: Node3D, malla: Mesh, donde: Vector3, color: Color, brillo := 0.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.position = donde
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	if brillo > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = brillo
	m.material_override = mat
	padre.add_child(m)


static func _caja(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _rueda(r: float, alto: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 0.7
	c.height = alto
	c.radial_segments = 8
	return c


## La balanza de Rosa. Solo se puede tocar cuando no hay nadie en el puesto. Quien se la lleva puede arrepentirse.
class Balanza extends Interactivo:
	var rosa: Vecino
	var _dibujo := Node3D.new()

	func _ready() -> void:
		radio = 2.1
		add_child(_dibujo)
		var oro := Color(0.78, 0.56, 0.2)
		TratoLadron._pieza(_dibujo, TratoLadron._caja(0.3, 0.05, 0.2), Vector3(0, 0.025, 0), Color(0.32, 0.2, 0.12))
		TratoLadron._pieza(_dibujo, TratoLadron._caja(0.045, 0.46, 0.045), Vector3(0, 0.26, 0), oro)
		TratoLadron._pieza(_dibujo, TratoLadron._caja(0.56, 0.04, 0.04), Vector3(0, 0.47, 0), oro)
		for s: float in [-1.0, 1.0]:
			TratoLadron._pieza(_dibujo, TratoLadron._caja(0.015, 0.22, 0.015), Vector3(0.26 * s, 0.35, 0), oro.darkened(0.3))
			TratoLadron._pieza(_dibujo, TratoLadron._rueda(0.11, 0.04), Vector3(0.26 * s, 0.23, 0), oro)
		_ver()

	func _ver() -> void:
		_dibujo.visible = not Partida.bandera("balanza") and not Partida.bandera("balanza_dada")
		accion = "Coger la balanza" if _dibujo.visible else "Dejar la balanza en su sitio"

	func disponible(quien: Node3D) -> bool:
		if not super(quien) or Partida.bandera("balanza_dada") or Partida.bandera("ladron_vencido"):
			return false
		return Partida.bandera("balanza") or (Partida.bandera("ladron_pide") and not Partida.bandera("ladron_amigo") and not Partida.bandera("balanza_vuelta"))

	func usar() -> void:
		if Partida.bandera("balanza"):
			Partida.marcar("balanza", false)
			Partida.marcar("balanza_vuelta")
			Sonido.tocar("ladron_coge", 0.6)
			_ver()
			Juego.conversar("", ["La dejas donde estaba. Pesa menos ahora que al cogerla."], null, Callable(), false)
			return
		if is_instance_valid(rosa) and rosa.visible:
			Juego.conversar(rosa.nombre, ["Las manos, donde yo las vea.", "Que duermo poco, pero duermo tranquila. No me cambies eso."], rosa.retrato())
			return
		Partida.marcar("balanza")
		Sonido.tocar("ladron_coge")
		_ver()
		Juego.conversar("", ["Te guardas la balanza de Rosa bajo la capa.", "No te ha visto nadie. Eso es lo peor."], null, Callable(), false)


## El cascabel perdido. Se oye antes de verse.
class Cascabel extends Interactivo:
	var _t := 0.0

	func _ready() -> void:
		accion = "Recoger"
		radio = 1.5
		var bola := SphereMesh.new()
		bola.radius = 0.09
		bola.height = 0.17
		bola.radial_segments = 8
		bola.rings = 5
		TratoLadron._pieza(self, bola, Vector3(0, 0.09, 0), Color(1.0, 0.78, 0.25), 0.35)
		TratoLadron._pieza(self, TratoLadron._caja(0.12, 0.02, 0.02), Vector3(0, 0.06, 0.08), Color(0.1, 0.06, 0.03))

	func _process(delta: float) -> void:
		if not is_instance_valid(Juego.heroe):
			return
		visible = Partida.bandera("ladron_pide") and not Partida.bandera("cascabel") and not Partida.bandera("ladron_amigo") and not Partida.bandera("ladron_vencido")
		_t -= delta
		if visible and _t <= 0.0 and Juego.heroe.global_position.distance_to(global_position) < 9.0:
			_t = 3.4
			Sonido.tocar("cascabel", clampf(1.0 - Juego.heroe.global_position.distance_to(global_position) / 10.0, 0.1, 0.7))
			Efectos.chispas(global_position + Vector3.UP * 0.15, 3, Color(1, 0.85, 0.4), 1.4)

	func usar() -> void:
		Partida.marcar("cascabel")
		Sonido.tocar("cascabel")
		Juego.conversar("", ["Un cascabel pequeño, de los que se cosen a la ropa de un niño.", "Alguien ha limpiado la hierba alrededor de la lápida."], null, Callable(), false)
