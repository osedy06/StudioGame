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
			if Recursos.nivel("pico") == 0:
				paginas.append("En la forja, al lado del yunque, tengo un pico viejo muerto de risa. Si lo quieres, es tuyo.")
			elif not Recursos.almacen_abierto():
				paginas.append("La casa de pizarra, la del camino del estanque, lleva años vacía. Unos maderos y volvería a servir para guardar trastos.")
			paginas.append(m.pista_reina.bruno)
			al_acabar = Taller.abrir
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
			if Farol.alumbra(v.global_position) > 0.3:
				paginas = ["Baja esa luz... No. Déjala. Ya era hora de que me vieras.",
					"Debajo de la capucha está tu cara. Más vieja, más cansada, y tuya.",
					"Me llamo %s. Yo también vine porque %s." % [yo, String(MOTIVOS[Partida.motivo].dicho).replace("buscas", "buscaba").replace("perdiste", "perdí").replace("huyes", "huía").replace("dejaste", "dejé").replace("quieres", "quería").replace("te llama", "me llamaba")],
					"No he caído nunca. Eso es lo que me asusta de ti: que aún no." if Partida.vida == 0 else "He caído %s. Las recuerdo todas. Tú, ninguna." % ("una vez" if Partida.vida == 1 else "%d veces" % Partida.vida)]
				if not Partida.plumas.is_empty() and Partida.plumas[0].texto != "":
					paginas.append("«%s». Eso lo escribí yo, en tu primera pluma." % Partida.plumas[0].texto)
				if not Partida.bandera("capa_llave"):
					paginas.append("Toma. Es la llave de un cofre que tengo a la espalda desde hace vidas. Nunca me atreví.")
					al_acabar = func() -> void:
						if not Partida.bandera("capa_llave"):
							Partida.marcar("capa_llave")
							Cosas.dar("llave", 1, v.global_position)
		"rosa":
			paginas = ["Pan de ayer, castañas de hoy. Del bosque ya no trae nada nadie.", "El último que fue volvió contando que un camino estaba hecho de aire. Le cobré igual."]
			if Partida.bandera("balanza"):
				paginas = ["¿Has visto mi balanza? Estaba aquí mismo.", "No, tú no. Tú no eres de esos. Tienes cara de buena gente."]
			elif Partida.bandera("balanza_dada"):
				paginas = ["Me han robado la balanza. Ahora peso a ojo.", "Y fíjate qué cosa. Desde que peso a ojo, nadie me mira mal."]
			elif Partida.bandera("ladron_pide") and not Partida.bandera("ladron_amigo"):
				paginas.append("En cuanto se hace de noche cierro y me voy a la cama. ¿Quién va a venir a robarle a una vieja?")
		"tomas":
			paginas = ["Guardo la puerta del bosque. Bueno, la guardaba. Ahora guardo la silla.", "Hay quien cruza el foso de la muralla de un salto, sin caerse. Yo con mi rodilla no lo discuto."]
			if Partida.bandera("balanza_dada"):
				paginas.append("Alguien le ha robado a Rosa. Yo guardaba la puerta de fuera. A nadie se le ocurrió guardar la de dentro.")
			elif Partida.bandera("ladron_pego") and not Partida.bandera("ladron_vencido"):
				paginas.append("¿Uno con capucha, al sur del bosque? A mí me robó la lanza, el casco y la siesta. Pero le vi soltar la siesta para coger el casco. Manos llenas, manos torpes.")
			elif not Partida.bandera("ladron_visto"):
				paginas.append("Al sur del bosque hay un encapuchado con más brazos de los que tocan. Todo el que va a pegarle vuelve andando raro.")
		"ines":
			paginas = ["Mi abuelo está ahí enterrado. Y su abuelo. Y una lápida con un nombre que cambia.", "La puerta grande lleva cerrada desde antes que mi abuelo. Alguna noche se oye cantar detrás."]
			if Partida.bandera("reina_cripta"):
				paginas = ["Esta noche no ha cantado nadie. He dormido de un tirón por primera vez.", "No me digas qué has hecho ahí abajo. Dime solo que descansa."]
	var tras := Asaltos.al_hablar(id, v, paginas, al_acabar) # si acaban de atacar, eso va primero
	Juego.conversar(v.nombre, tras.paginas, v.retrato(), tras.al_acabar)
