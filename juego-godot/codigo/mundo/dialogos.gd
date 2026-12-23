class_name Dialogos
## Lo que dice cada vecino. Las pistas salen de la baraja de cada vida (mundo.gd): alguna frase vale oro y no lo parece.

const MOTIVOS := [
	{"dibujo": "perdida", "corto": "Busco a alguien que perdí", "dicho": "buscas a alguien que perdiste"},
	{"dibujo": "huida", "corto": "Huyo de algo que dejé atrás", "dicho": "huyes de algo que dejaste atrás"},
	{"dibujo": "oro", "corto": "Quiero hacer fortuna", "dicho": "quieres hacer fortuna"},
	{"dibujo": "sueno", "corto": "Un sueño me llama", "dicho": "un sueño te llama"}]


static func hablar(id: String, v: Vecino) -> void:
	var yo := Partida.nombre if Partida.nombre != "" else "viajero"
	var otra := Partida.vida > 0
	var m := Mundo.actual
	var noche := Ambiente.es_de_noche()
	var paginas: PackedStringArray = []
	var al_acabar := Callable()
	match id:
		"marta":
			if otra:
				paginas = ["¿Nos conocemos? Tienes cara de haber dormido en el suelo, %s." % yo]
			else:
				paginas = ["¡%s! Así que te vas de aventura porque %s. Ten cuidado ahí fuera." % [yo, MOTIVOS[Partida.motivo].dicho],
					"Dicen que a la Reina de la cripta no se la vence a espadazos. Hay que entender su historia."]
			paginas.append(m.pista_reina.marta)
			if Partida.bandera("bestia_plaza"):
				paginas.append("Y gracias por lo de la plaza. Aún encuentro piedras en la sopa.")
		"bruno":
			paginas = ["Tú otra vez... ¿o es la primera? Juraría que ayer forjé algo para ti." if otra else "Si me traes hierro y cristal, te templo esa espada. Tal como está, corta el aire y poco más."]
			paginas.append(m.pista_reina.bruno)
			al_acabar = forja
		"tobias":
			paginas = ["Barro y barro, y la plaza nunca está igual que ayer." if otra else "Llevo setenta años barriendo esta plaza. La historia de la Reina me la sé de memoria.", m.pista_reina.tobias]
			if noche:
				paginas.append("De noche no barro por el cementerio. Lo que ensucia allí no se deja barrer.")
		"lia":
			paginas = ["¿Sabes qué? En el prado del bosque vive un monstruo enorme que ruge muchísimo.", "Pero yo lo he visto de cerca. Tiembla más que yo cuando me riñen."]
			if Juego.azar.randf() < 0.5:
				paginas.append("Dicen que debajo del pozo hay túneles. Mi madre dice que no me asome.")
			else:
				paginas.append("¿Te has fijado en la sombra de las cosas? A mí me gusta más que las cosas.")
		"nico":
			paginas = ["Al norte hay un claro con cuatro campanas viejas. Dicen que ahí duerme una bestia sin ojos.", "No ve nada, pero oye hasta un suspiro. Yo pesco lejos, y en silencio.", m.pista_campana.nico]
		"emi":
			paginas = ["Las zarzas de este bosque cambian de sitio. Juro que ayer el camino era otro.", m.pista_campana.emi, "Si quieres descansar, mi hoguera es tuya."]
		"capa":
			paginas = ["..." if Partida.bandera("capa_vista") else "No me mires. Todavía no puedes verme bien."]
			Partida.marcar("capa_vista")
		"rosa":
			paginas = ["Pan de ayer, castañas de hoy. Del bosque ya no trae nada nadie.", "El último que fue volvió contando que un camino estaba hecho de aire. Le cobré igual."]
		"tomas":
			paginas = ["Guardo la puerta del bosque. Bueno, la guardaba. Ahora guardo la silla.", "Hay quien cruza el foso de la muralla de un salto, sin caerse. Yo con mi rodilla no lo discuto."]
		"ines":
			paginas = ["Mi abuelo está ahí enterrado. Y su abuelo. Y una lápida con un nombre que cambia.", "La puerta grande lleva cerrada desde antes que mi abuelo. Alguna noche se oye cantar detrás."]
	Juego.conversar(v.nombre, paginas, v.retrato(), al_acabar)


static func forja() -> void:
	var t := Partida.materiales
	var hecha: bool = Partida.espada == "templada"
	Juego.elegir("La forja de Bruno", [
		{"texto": "Templar la espada (4 de hierro y 2 de cristal)", "puede": not hecha and t.hierro >= 4 and t.cristal >= 2,
			"pega": "Ya llevas la mejor que sé hacer." if hecha else "Tienes %d de hierro y %d de cristal." % [t.hierro, t.cristal], "hace": func() -> void:
				t.hierro -= 4
				t.cristal -= 2
				Partida.espada = "templada"
				Partida.guardar()
				Sonido.tocar("bloqueo")
				Sonido.tocar("aprender")
				Juego.conversar("Bruno", ["Templada con cristal. Ahora sí corta. No me la traigas mellada."])},
		{"texto": "Nada, gracias", "puede": true, "pega": "", "hace": Callable()}])
