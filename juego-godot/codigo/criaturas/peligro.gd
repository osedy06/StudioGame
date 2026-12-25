class_name Peligro
## Lo que cambia ahí fuera según avanza el jugador. Con cada jefe vencido, las criaturas aprenden algo nuevo,
## van más acompañadas y aguantan un poco más. No se dice en ningún sitio: se nota. Lo que hace cada una con su nivel
## está en su archivo.

const JEFES := ["bestia_claro", "reina_cripta", "caballero_mina"]
const AGUANTE := 0.15             ## vida de más por cada jefe vencido
## Las que se suman: [desde cuántos jefes, clase, x, z, cambios].
static var REFUERZOS := {
	"bosque": [[1, Lobo, 46, 50.5, {}], [1, Babosa, 35.5, 79, {"grande": true}], [2, Tocon, 87, 59.5, {}], [2, Lobo, 119.5, 31.5, {}],
		[3, Esqueleto, 59.5, 50, {}], [3, Esqueleto, 105.5, 47, {}]],
	"cripta": [[1, Esqueleto, 23, 9.6, {}], [2, Murcielago, -19.5, -1.5, {}], [2, Sudario, 5.4, 10, {}], [3, Esqueleto, 18.6, 11, {"maestro": true}]],
	"mina": [[1, Murcielago, 42.6, 37.8, {}], [2, Esqueleto, 77, 21.5, {}], [2, Cangrejo, 45, 22.6, {}], [3, Cangrejo, 53, 41, {}]],
	"pantano": [[1, Babosa, 27, 21.5, {"grande": true}], [2, Ahogado, 80, 32, {}], [3, Ahogado, 49, 27, {}]],
}


## De 0 a 3.
static func nivel() -> int:
	return JEFES.filter(func(j: String) -> bool: return Partida.bandera(j)).size()


static func reforzar(zona: ZonaMapa) -> void:
	for r: Array in REFUERZOS.get(String(zona.id), []):
		if nivel() >= r[0]:
			zona.criatura(r[1], r[2], r[3], r[4])
