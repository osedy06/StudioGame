class_name Remate
## El remate en salto (tres golpes, salto y ataque) lo enseña el Ladrón, por las malas o por las buenas.
## Cada jefe vencido, antes o después, le añade algo. Lo que hace cada cosa está en heroe.gd.

const MEJORAS := {
	"bestia_claro": "Al caer, tiembla el suelo y hiere a todos los que estén cerca.",
	"reina_cripta": "Vuelas hacia el enemigo desde más lejos y, mientras giras, nada te toca.",
	"caballero_mina": "Tu reflejo repite el golpe un instante después.",
	"caminante_pantano": "Al caer levantas una ola que llega mucho más lejos."}


static func tiene(jefe: String) -> bool:
	return Partida.sabe(&"remate") and Partida.bandera(jefe)


static func como() -> String:
	var x := Controles.texto(&"atacar")
	return "Tres golpes seguidos, %s y otra vez %s en el aire: %s, %s, %s, %s, %s." % [Controles.texto(&"saltar"), x, x, x, x, Controles.texto(&"saltar"), x]


## Lo que ya sabe hacer, para el inventario.
static func texto() -> String:
	var t := "Saltas, das la vuelta y caes con todo el peso de la espada."
	for j: String in MEJORAS:
		if Partida.bandera(j):
			t += " " + MEJORAS[j]
	return t


static func ensenar() -> void:
	if Partida.habilidades.has("remate"):
		return
	Partida.aprender(&"remate")
	Juego.conversar("", ["Lo has visto hacerlo con cuatro brazos. Con dos también sale. (Remate en salto. %s)" % como()], null, Callable(), false)


## Al caer un jefe, si ya sabe el remate, se le cuenta qué ha ganado.
static func crecer(jefe: String) -> void:
	if tiene(jefe):
		Juego.decir("Tu remate en salto ha mejorado. " + MEJORAS[jefe], 7.0)
