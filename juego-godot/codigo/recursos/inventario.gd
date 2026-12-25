class_name Inventario
## Lo que lleva encima el héroe, contado para enseñarlo: equipo, lo aprendido, la bolsa y los encargos.
## Solo mira Partida; no dibuja nada, y así se puede probar suelto. Aquí nunca sale lo que aún no se ha encontrado.

const ICONOS := "res://arte/interfaz/inventario/%s.png"
const OBJETOS := "res://arte/objetos/%s.png"

const MATERIAL := {
	"moneda": "Lleva una campana acuñada. En las posadas y en los puestos la aceptan sin mirarla.",
	"madera": "Leña recién cortada. Huele a resina.",
	"hierro": "Mineral en bruto. Bruno sabe qué hacer con él.",
	"cristal": "Frío y afilado. Si lo miras mucho rato, parece que alguien mira desde dentro.",
	"plata": "Brilla aunque no le dé la luz.",
	"esencia": "Lo que queda de algo que ya no está. Está tibia.",
	"llave": "Una llave vieja y pesada. Alguna cerradura la echa de menos.",
}
const COMIDA := {"pan": "Duro por fuera. Por dentro, también. Pero llena.", "castanas": "Queman los dedos y calientan lo demás.", "empanada": "Receta de Marta. No dice de qué es.",
	"unguento": "De Salvia. Huele a bosque mojado y suena un poco al abrirlo.", "infusion": "De Salvia. Sabe a lo que sabe. Los brazos lo agradecen."}
const PICAR := {"hacha": "Talar junto a un árbol: %s. Mantener para seguir.", "pico": "Picar junto a una piedra con mineral: %s. Mantener para seguir."}


## Los apartados con lo que hay en cada uno. Cada cosa: id, dibujo, nombre, texto y, si hace falta, uso, cuantos y llena.
static func apartados() -> Array:
	return [
		{"titulo": "Equipo", "cosas": _equipo()},
		{"titulo": "Lo que has aprendido", "cosas": _aprendido()},
		{"titulo": "La bolsa", "cosas": _bolsa()},
	]


static func _cosa(id: String, dibujo: String, nombre: String, texto: String, uso := "", cuantos := -1, llena := false) -> Dictionary:
	return {"id": id, "dibujo": dibujo, "nombre": nombre, "texto": texto, "uso": uso, "cuantos": cuantos, "llena": llena}


static func _mayuscula(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


static func _equipo() -> Array:
	var c := []
	if Partida.espada == "templada":
		c.append(_cosa("espada_templada", ICONOS % "espada_templada", "Espada templada", "Bruno la templó con cristal. Ahora sí corta.", "Atacar: %s. Mantener y soltar cuando la hoja se encienda: golpe cargado." % Controles.texto(&"atacar")))
	else:
		c.append(_cosa("espada_vieja", ICONOS % "espada_vieja", "Espada vieja", "La que traías al llegar. Ha visto días mejores.", "Atacar: %s." % Controles.texto(&"atacar")))
	if Partida.tiene_escudo() and Partida.sabe(&"bloquear"): # si se lo han robado, no lo lleva
		c.append(_cosa("escudo", ICONOS % "escudo", "Escudo del centinela", "Madera, hierro y muchos golpes que no eran para ti. Con él aguantas más al cubrirte.", "Bloquear (mantener): %s." % Controles.texto(&"bloquear")))
	for que: String in Recursos.HERRAMIENTAS:
		var n := Recursos.nivel(que)
		if n > 0:
			c.append(_cosa("%s%d" % [que, n], ICONOS % ("%s%d" % [que, n]), _mayuscula(Recursos.HERRAMIENTAS[que][n]),
				"Está %s." % Recursos.estado(que), PICAR[que] % Controles.texto(&"hablar")))
	if Farol.lo_tiene():
		c.append(_cosa("farol", ICONOS % "farol", "Farol del espejo", "Un farol de cristal frío. Su luz no calienta.", "Encender y apagar: %s." % Controles.texto(&"farol")))
	if Partida.bandera("cofre_jardin"):
		c.append(_cosa("diapason", ICONOS % "diapason", "Hierro de dos puntas", "Tiembla él solo delante de algunas cosas. A saber qué tienen en común."))
	if Partida.bandera("cofre_salas"):
		c.append(_cosa("carta", OBJETOS % "carta", "Carta sin enviar", _carta()))
	if Partida.bandera("hallazgo_ojo"):
		c.append(_cosa("ojo", ICONOS % "ojo", "Flotador de vidrio", "De los que cuelgan de las redes. Dentro hay agua, y siempre está en calma. Lo que va por debajo no se le esconde."))
	if Partida.bandera("hallazgo_zapato") and not Partida.bandera("zapato_devuelto"):
		c.append(_cosa("zapato", ICONOS % "zapato", "Zapato de niña", "Es de alguien muy pequeño. Está mojado, y no se seca."))
	if Partida.bandera("balanza"):
		c.append(_cosa("balanza", ICONOS % "balanza", "Balanza de Rosa", "No es tuya."))
	if Partida.bandera("cascabel"):
		c.append(_cosa("cascabel", ICONOS % "cascabel", "Cascabel", "Pequeño, de los que se cosen a la ropa de un niño."))
	if Trofeos.tiene("vela"):
		c.append(_cosa("vela", OBJETOS % "vela", Trofeos.TODOS.vela.nombre, "No deja que se apague lo que está a punto de apagarse.", "Se ha apagado. Volverá a prender cuando descanses." if Partida.bandera("vela_gastada") else "Está encendida."))
	if Trofeos.tiene("esquirla"):
		c.append(_cosa("esquirla", OBJETOS % "esquirla", Trofeos.TODOS.esquirla.nombre, "Lo que pares justo a tiempo le duele también a quien lo lanzó."))
	if Trofeos.tiene("saco"):
		c.append(_cosa("saco", OBJETOS % "saco", Trofeos.TODOS.saco.nombre, "Cabe el doble de todo. No está claro dónde."))
	return c + _ropa()


## La letra cambia en cada vida, como todo lo demás.
static func _carta() -> String:
	var o: Array = Mundo.actual.orden_reina.map(func(l: String) -> String: return Reina.NOMBRES[l])
	return "«Primero me dejó %s. Después, %s. Cuando ya no esperaba nada, %s. Y al final, %s.» No tiene firma." % o


## Mientras solo tenga la suya no hay nada que elegir, y no sale.
static func _ropa() -> Array:
	var c := []
	if Partida.trajes.size() > 1:
		for id: String in Partida.trajes:
			var t: Dictionary = Trajes.TODOS[id]
			var q := _cosa("traje_" + id, ICONOS % ("traje_" + id), t.nombre, t.texto + (" Bruno le cosió unas almas." if Trajes.cosido(id) else ""), "La llevas puesta." if Partida.traje == id else "Pulsa para ponértela.")
			q.puesta = Partida.traje == id
			q.usar = Trajes.poner.bind(id)
			c.append(q)
	return c


static func _aprendido() -> Array:
	var c := []
	if Partida.sabe(&"dash"):
		c.append(_cosa("dash", ICONOS % "dash", "Dash", "Tus piernas recuerdan algo que nunca has hecho.", "Dash: dos toques seguidos hacia donde quieras ir, o %s." % Controles.texto(&"esquivar")))
	if Partida.sabe(&"sombra"):
		c.append(_cosa("sombra", ICONOS % "sombra", "Paso de la Reina", "Al moverte deprisa ya no apartas a nadie: pasas.", "Tu dash hiere a los monstruos que cruza y les abre la guardia." if Partida.sabe(&"dash") else "Le falta algo: aún no sabes moverte tan deprisa."))
	if Partida.sabe(&"espejo"):
		c.append(_cosa("espejo", ICONOS % "espejo", "Golpe del espejo", "El de la hoja ya no te imita: te ayuda.", "Para un golpe justo a tiempo (%s) y ataca enseguida: tu reflejo golpea contigo." % Controles.texto(&"bloquear")))
	if Partida.sabe(&"doble"):
		c.append(_cosa("doble", ICONOS % "doble", "Paso en el aire", "Algo que sonaba dentro de la bestia ahora suena bajo tus pies.", "En el aire, salta otra vez: %s." % Controles.texto(&"saltar")))
	if Partida.sabe(&"remate"):
		c.append(_cosa("remate", ICONOS % "remate", "Remate en salto", Remate.texto(), Remate.como()))
	if Partida.sabe(&"agua"):
		c.append(_cosa("agua", ICONOS % "agua", "Paso del islote", "El agua se acuerda de quién le quitó los hierros a su amigo.", "Andas por el agua, deprisa, despacio o parado, y puedes saltar desde ella."))
	if Partida.sabe(&"ligero"):
		c.append(_cosa("ligero", ICONOS % "ligero", "Pies ligeros", "Tus pies han aprendido a no pesar.", "Corre sobre el agua o el barro, y no te pares. Aguanta poco."))
	return c


static func _bolsa() -> Array:
	var c := []
	for m: String in Recursos.NOMBRES:
		var n := int(Partida.materiales[m])
		if n > 0:
			var llena := Recursos.hueco(m) == 0
			c.append(_cosa(m, OBJETOS % m, _mayuscula("monedas" if m == "moneda" else Recursos.NOMBRES[m]), MATERIAL[m], "No te cabe más." if llena else "", n, llena))
	for que: String in Recursos.COMIDAS:
		var n := Recursos.raciones(que)
		if n > 0:
			var q := _cosa(que, ICONOS % que, Recursos.COMIDAS[que], COMIDA[que], "Pulsa para tomarlo. %s." % _mayuscula(que_hace(que)), n)
			q.usar = _comer.bind(que)
			c.append(q)
	return c


static func corazones(n: int) -> String:
	return "%d corazón" % n if n == 1 else "%d corazones" % n


static func que_hace(que: String) -> String:
	return "cubrirte cansa la mitad un rato" if que == "infusion" else "recupera " + corazones(int(Recursos.ajustes.comida[que].cura))


static func _comer(que: String) -> void:
	Sonido.tocar("aprender" if Recursos.comer(que) else "bloqueo", 0.6)


# ---- Lo nuevo -----------------------------------------------------------------------------------------------

## ¿Está por mirar? Lo que se consigue sale señalado hasta que se abre el inventario.
static func es_nuevo(id: String) -> bool:
	return not Partida.inventario_visto.has(id)


static func marcar_visto() -> void:
	for a: Dictionary in apartados():
		for c: Dictionary in a.cosas:
			if es_nuevo(c.id):
				Partida.inventario_visto.append(c.id)
