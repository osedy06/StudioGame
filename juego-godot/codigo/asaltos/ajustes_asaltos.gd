class_name AjustesAsaltos
extends Resource
## Números de los ataques a Robleda. Se cambian en datos/ajustes_asaltos.tres desde el Inspector.
## Los tiempos son segundos de juego: un día entero dura 840.

@export_group("Cuándo")
## Lo que tarda el primero desde que empieza la partida (o desde que se abre una partida de antes).
@export var primero := 300.0
## Entre un ataque y el siguiente, un rato al azar entre estos dos.
@export var entre := Vector2(660, 1080)
## Si toca y el héroe está en otra zona, probabilidad de que ataquen igualmente. Si no, esperan a que vuelva.
@export_range(0, 1) var sin_heroe := 0.4
## Los que pueden acompañar como mucho al mini jefe. Los dos primeros ataques vienen solos.
@export var escolta_tope := 3
## Qué parte de su vida normal traen: son un estorbo, no otra pelea.
@export_range(0.2, 1) var escolta_vida := 0.6
@export_group("La casa")
## Lo que aguanta la casa si nadie distrae al monstruo.
@export var aguanta := 80.0
## Lo que aguanta mientras el héroe vuelve desde otra zona.
@export var aguanta_lejos := 210.0
## Lo que se queda el monstruo cuando ya la ha roto.
@export var se_queda := 25.0
## Lo que tardan los vecinos en arreglarla.
@export var arreglo := 600.0
## Lo que cuesta ayudarles a levantarla, y dejarla reforzada.
@export var arreglar := {"madera": 6}
@export var reforzar := {"madera": 10, "hierro": 4}
## Cuánto más aguanta una casa reforzada.
@export var reforzada := 1.8
@export_group("Aprecio")
## Con cuánto aprecio premia un vecino al que se defiende a tiempo, y al que llega tarde pero vence.
@export var premia := 1
@export var premia_tarde := 2
## Lo que piensa el dueño cuando salvan su casa, cuando la dejan caer y cuando ayudan a levantarla.
@export var casa_salvada := 3
@export var casa_perdida := -3
@export var casa_levantada := 3
@export_group("Trato")
## Lo que cobra cada vecino según lo que el héroe ha hecho por él: 1 es el precio de siempre.
@export var precios := {"enfadado": 1.8, "frio": 1.4, "normal": 1.0, "amigo": 0.6}
@export_group("Mini jefes")
@export var vida_manada := 20.0
## Lo que recupera cuando el héroe golpea a uno que no es.
@export var cura_manada := 1.2
@export var vida_apagaluces := 16.0
## Daño que aguanta la babosa antes de partirse.
@export var aguante_madre := 4.5
@export_group("Premios")
@export var premios := {"marta": {"esencia": 2}, "bruno": {"hierro": 3}, "tobias": {"cristal": 1}, "lia": {"plata": 1},
	"rosa": {"madera": 5}, "tomas": {"hierro": 2}, "ines": {"esencia": 3}}
