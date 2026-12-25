class_name Dialogos
## Lo que dice cada vecino. Las pistas salen de la baraja de cada vida (mundo.gd): alguna frase vale oro y no lo parece.

const MOTIVOS := [
	{"dibujo": "perdida", "corto": "Busco a alguien que perdí", "dicho": "buscas a alguien que perdiste"},
	{"dibujo": "huida", "corto": "Huyo de algo que dejé atrás", "dicho": "huyes de algo que dejaste atrás"},
	{"dibujo": "oro", "corto": "Quiero hacer fortuna", "dicho": "quieres hacer fortuna"},
	{"dibujo": "sueno", "corto": "Un sueño me llama", "dicho": "un sueño te llama"}]


static func hablar(id: String, v: Vecino) -> void:
	if Favores.pide(id):
		Favores.pedir(id, v)
		return
	if Favores.ocupado() and Favores.actual.vecino == v and Favores.PIDEN[id].has("mientras"):
		v._decir_al_aire(Favores.PIDEN[id].mientras)
		return
	if Gobierno.manda(id):
		Gobierno.cumplir(id, v)
		return
	if id == "capa" and Encapuchado.tiene() and Farol.alumbra(v.global_position) <= 0.3:
		Encapuchado.hablar(v)
		return
	var yo := Partida.nombre if Partida.nombre != "" else "viajer{o|a}"
	var otra := Partida.vida > 0
	var m := Mundo.actual
	var noche := Ambiente.es_de_noche()
	var paginas: PackedStringArray = []
	var al_acabar := Callable()
	var clave := ""           # lo que repite si no tiene nada nuevo que contar
	match id:
		"marta":
			if otra:
				paginas = ["¿Nos conocemos? Tienes cara de haber dormido en el suelo, %s." % yo]
			else:
				paginas = ["¡%s! Así que te vas de aventura porque %s. Ten cuidado ahí fuera." % [yo, MOTIVOS[Partida.motivo].dicho],
					"Dicen que a la Reina de la cripta no se la vence a espadazos. Hay que entender su historia."]
			clave = m.pista_reina.marta
			paginas.append(clave)
			if Partida.bandera("bestia_plaza"):
				paginas.append("Y gracias por lo de las ruinas. Aún encuentro piedras en la sopa.")
		"bruno":
			paginas = ["Tú otra vez... ¿o es la primera? Juraría que ayer forjé algo para ti." if otra else "Si me traes hierro y cristal, te templo esa espada. Tal como está, corta el aire y poco más." if Partida.espada != "templada" else "Esa hoja ya lleva mi marca. Trátala bien."]
			if Recursos.nivel("pico") == 0:
				paginas.append("En la forja, al lado del yunque, tengo un pico viejo muerto de risa. Si lo quieres, es tuyo.")
			elif not Recursos.almacen_abierto():
				paginas.append("La casa de pizarra, la del camino del estanque, lleva años vacía. Unos maderos y volvería a servir. Lo que llevas encima cae contigo. Lo que dejas bajo techo, no.")
			if Partida.bandera("cofre_vertigo2"):
				if not Partida.bandera("bruno_maestro"):
					paginas.append("¿Y esa plata? Espera... La letra de la tapa. Así escribía mi maestro.")
					Partida.marcar("bruno_maestro")
			elif not Partida.bandera("reto_visto"):
				paginas.append("Mi maestro bajó a la mina y no subió. Veinte años hace. Hay quien dice que, si te quedas callad{o|a}, aún se le oye picar.")
			clave = m.pista_reina.bruno
			paginas.append(clave)
			al_acabar = Taller.abrir
		"tobias":
			paginas = ["Barro y barro, y la plaza nunca está igual que ayer." if otra else "Llevo setenta años barriendo esta plaza. La historia de la Reina me la sé de memoria.", m.pista_reina.tobias]
			clave = m.pista_reina.tobias
			if noche:
				paginas.append("De noche no barro por el cementerio. Lo que ensucia allí no se deja barrer.")
		"lia":
			paginas = ["¿Sabes qué? En el prado del bosque vive un monstruo enorme que ruge muchísimo.", "Pero yo lo he visto de cerca. Tiembla más que yo cuando me riñen."]
			if Juego.azar.randf() < 0.5:
				paginas.append("Dicen que debajo del pozo hay túneles. Mi madre dice que no me asome.")
			else:
				paginas.append("¿Te has fijado en la sombra de las cosas? A mí me gusta más que las cosas.")
		"nico":
			paginas = ["Al norte hay un claro con cuatro campanas que nadie toca. Yo pesco lejos, y no silbo.", "¿Que por qué? Mi abuela me contaba una cosa...", m.pista_campana.nico]
			clave = m.pista_campana.nico
			if Partida.bandera("bestia_claro"):
				paginas = ["El claro está en silencio, pero ahora es silencio del bueno.", "Mi abuela tenía razón en todo menos en una cosa: decía que no habría quien pudiera."]
				clave = ""
		"emi":
			paginas = ["Las zarzas de este bosque cambian de sitio. Juro que ayer el camino era otro.", m.pista_campana.emi, "Si quieres descansar, mi hoguera es tuya."]
			clave = m.pista_campana.emi
			if Partida.bandera("bestia_claro"):
				paginas = ["Las zarzas siguen cambiando de sitio. Entonces no era ella.", "La hoguera sigue siendo tuya, si quieres descansar."]
				clave = paginas[1]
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
		"ubalda":
			if not Partida.bandera("juncal_visto"):
				paginas = ["Bienvenid{o|a} a Juncal, %s. Aquí no falta de nada. Aquí nunca ha faltado de nada." % yo,
					"Si vas al barrizal del oeste, un consejo de Regidora: no te pares. Corre, corre todo lo que puedas.",
					"La capital nos manda recado cada invierno. Este año se retrasa. Siempre se retrasa."]
			elif Partida.bandera("juncal_callado"):
				paginas = ["No sé qué viste ahí abajo, ni te lo voy a preguntar. Sé que has vuelto callad{o|a}.", "Cuando necesites a Juncal, toca esa campana. Iremos. No tenemos otro sitio adonde ir."]
			else:
				paginas = ["Traes barro de muy hondo en las botas, %s." % yo, "Dime qué has visto. No me mires así. Dímelo."]
				al_acabar = _verdad_de_juncal
		"vera":
			paginas = ["Mi madre no me deja asomarme a la alberca. Dice que me voy a asustar.", "Una luz me dijo que la siguiera. Era muy bonita. No me acuerdo de lo que pasó después."]
			if Juego.azar.randf() < 0.5:
				paginas = ["He perdido un zapato. El otro lo tengo guardado, por si vuelve.", "¿Tú duermes? Yo antes dormía."]
			if _trae_zapato():
				paginas = ["¡Mi zapato! Creía que se lo había llevado el agua. Lo perdí el día que me quitaron la bola de vidrio.",
					"Era mía, la saqué yo de la red. La encerraron en la otra orilla, donde acaba la pasarela más larga. Dijeron que era por mi bien.",
					"Toma. Esto también salió en la red, y a ti no te lo van a quitar."]
				al_acabar = _devolver_zapato.bind(v)
		"cosme":
			paginas = ["Echo la red y sale vacía. La echo otra vez y sale vacía. Mañana será mejor.", "El vado del este tiene buena pesca. Algo tira de la red desde abajo, así que pesca hay."]
		"fermin":
			if Partida.bandera("juncal_en_paz"):
				paginas = ["Esta mañana he puesto cuatro platos, por costumbre.", "Has hecho lo que yo no me atreví en veinte años. No sé si darte las gracias."]
				if _trae_zapato(): # Vera ya no está para recogerlo
					paginas = ["Ese zapato era de Vera. Lo buscó hasta el último día. Trae, lo pondré con el otro.",
						"Lo perdió cuando le quitaron su bola de vidrio. La encerraron en la otra orilla, donde acaba la pasarela más larga.",
						"Ella guardaba esto. Creo que te lo habría dado."]
					al_acabar = _devolver_zapato.bind(v)
			else:
				paginas = ["Llegué a Juncal el día después de la riada. No me dejaron marcharme. Son buena gente.", "Al barro no le gusta la prisa. A mí me ha soltado siempre, y ya ves lo que corro yo."]
				paginas.append("Mi hermano se echó a descansar en un barro que no respiraba. A los tres días me saludó desde debajo del agua." if noche or Juego.azar.randf() < 0.6 else "De las luces, me fío de las que se miran en el agua. Como la gente.")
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
			if Partida.bandera("verja_cripta"):
				paginas = ["Mi abuelo está ahí enterrado. Y su abuelo. Y una lápida con un nombre que cambia.", "La puerta grande está abierta. No la abrí yo, y las marcas del cerrojo son de dentro."]
			if Partida.bandera("reina_cripta"):
				paginas = ["Esta noche no ha cantado nadie. He dormido de un tirón por primera vez.", "No me digas qué has hecho ahí abajo. Dime solo que descansa."]
	# lo que cambia algo (devolver una cosa, contar la verdad) se dice tal cual; lo demás depende de lo que recuerda
	var normal := id != "capa" and (not al_acabar.is_valid() or id == "bruno")
	var fijas := paginas
	if normal:
		if clave == "":
			clave = paginas[-1]
		if not Asaltos.al_dia().dicen.has(id):
			al_acabar = Memoria.preguntar(id, v, al_acabar)
		paginas = Memoria.charlar(id, paginas, clave)
	if id != "capa":
		paginas = Viajeros.al_hablar(id) + paginas
	var antes := paginas.size()
	var tras := Asaltos.al_hablar(id, v, paginas, al_acabar) # si acaban de atacar, eso va primero
	# al cuaderno va lo que puede servir, no la charla
	for i in tras.paginas.size():
		if i < tras.paginas.size() - antes or tras.paginas[i] in fijas:
			Partida.apuntar(v.nombre, tras.paginas[i])
	Juego.conversar(v.nombre, tras.paginas, v.retrato(), tras.al_acabar, false)


static func _trae_zapato() -> bool:
	return Partida.bandera("hallazgo_zapato") and not Partida.bandera("zapato_devuelto")


static func _devolver_zapato(v: Vecino) -> void:
	Partida.marcar("zapato_devuelto")
	Cosas.dar("esencia", 2, v.global_position)
	Cosas.dar("plata", 2, v.global_position)


## Aviso: aquí se ve el secreto de Juncal. Las dos respuestas tienen su precio, y no se dice cuál.
static func _verdad_de_juncal() -> void:
	Juego.elegir("¿Qué le dices?", [
		{"texto": "Contarle lo que has visto", "puede": true, "pega": "", "hace": func() -> void:
			Partida.corazones_extra += 1
			Juego.heroe.curar(99)
			Juego.conversar("Ubalda, la Regidora", ["Entonces la campana no llegó a sonar.", "Vera lo sabía. Creo que lo sabíamos todos.", "Gracias. Llévate esto: a mí ya no me late."], load("res://arte/retratos/ubalda.png"), func() -> void:
				Partida.marcar("juncal_en_paz")
				if Juego.zona is Pantano:
					Juego.zona.despedir())},
		{"texto": "Decirle que no había nada", "puede": true, "pega": "", "hace": func() -> void:
			Partida.marcar("juncal_callado")
			Juego.conversar("Ubalda, la Regidora", ["Nada. Bien. Nada es una buena noticia.", "Juncal no olvida a quien le hace un favor, aunque no sepa cuál."], load("res://arte/retratos/ubalda.png"))}])
