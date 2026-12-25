class_name Favores
extends Node
## Los favores que piden los vecinos. De vez en cuando uno busca al héroe y, si acepta, empieza su faena (cada una en su archivo).
## Los pone principal.gd una sola vez. Lo hecho se guarda en Partida.ciudad.favores y se olvida al cambiar de vida.
## Un favor a medias no se guarda: si el héroe se marcha o cierra el juego, no pasa nada y se lo volverán a pedir.
## Los tiempos son segundos de juego.

const PRIMERO := 200.0        ## desde que empieza la partida
const ENTRE := 420.0          ## entre un favor y el siguiente
const OTRO_DIA := 300.0       ## si dice que no, lo que tarda ese vecino en volver a pedirlo
const REPITE := 1500.0        ## lo que tarda el mismo vecino en pedir otro

## Quien pide favores, dónde, qué grita para llamar, qué cuenta y qué contesta si no.
const PIDEN := {
	"bruno": {"zona": &"herreria", "faena": "res://codigo/favores/forjar.gd", "llama": "Tú. Me hace falta un brazo.",
		"cuenta": ["Me he abierto el hombro cargando carbón. Y tengo una hoja prometida para hoy.", "Brasas, yunque, agua. Dale cuando esté naranja: si se enfría, no cede, y si se quema, lo pierdes. ¿Me prestas el brazo?"],
		"si": "Ponerse a forjar", "no": "Ya. Pues le diré que mañana."},
	"tobias": {"zona": &"robleda", "faena": "res://codigo/favores/barrer.gd", "llama": "¡Eh! ¿Sabes coger una escoba?",
		"cuenta": ["La espalda me ha dicho que hoy no. Setenta años y va y me lo dice hoy.", "Coge mi escoba y dame una vuelta a la calle. Los montones, uno por uno. ¿Me haces ese favor?"],
		"tras": ["Mira cómo han dejado la calle. Yo solo no puedo con tanto cascote.", "Coge mi escoba. Hay que quitar esto de en medio antes de que alguien se abra la cabeza. ¿Me ayudas?"],
		"si": "Coger la escoba", "no": "Bueno. La mugre no se va a ninguna parte."},
	"tomas": {"zona": &"robleda", "faena": "res://codigo/favores/guardia.gd", "llama": "¡Tú! Ven un momento. Un momento largo.",
		"cuenta": ["Se me va la cabeza. He cenado setas y creo que no eran setas.", "Quédate tú en la puerta. Llega gente del bosque: unos son quienes dicen, y otros solo se les parecen. Escucha bien antes de abrir. ¿Me cubres?"],
		"si": "Ocupar su puesto", "no": "Pues me agarro a la lanza y que sea lo que sea.", "mientras": "No me hables, que se mueve todo."},
	"rosa": {"zona": &"robleda", "faena": "res://codigo/favores/tienda.gd", "llama": "¡Eh, tú! ¿Sabes sumar?",
		"cuenta": ["Llevo de pie desde antes del gallo y me quedan cuatro clientes. Los de siempre, que nunca piden las cosas por su nombre.", "Tú les das lo que quieren y les devuelves lo justo. Y mira bien con qué te pagan. ¿Me atiendes el puesto?"],
		"si": "Atender el puesto", "no": "Ya me parecía. Con esa cara no sumas.", "mientras": "Yo miro. Tú vende."},
	"marta": {"zona": &"robleda", "en": &"posada", "faena": "res://codigo/favores/mesas.gd", "llama": "¡Eh! Dos manos. Necesito dos manos.",
		"cuenta": ["Se me llena el Jarro esta noche y yo aquí, sin harina y sin ayudante.", "Entra tú. Van llegando, te piden, se lo llevas. Dos cosas a la vez, una por mano. Y no esperan mucho. ¿Me haces ese favor?"],
		"si": "Entrar a servir", "no": "Pues que se sirvan solos. Que Dios nos ampare."},
}

static var actual: Node3D            ## la faena que está haciendo, o null
static var _yo: Favores
static var _quien := ""              ## quien pidió el favor que se está haciendo, y su cara
static var _cara: Texture2D
var _mira := 2.0


static func _todo() -> Dictionary:
	var c := Asaltos.al_dia()
	if not c.has("favores"):
		c.favores = {"proximo": maxf(PRIMERO, Partida.tiempo + 60.0), "hechos": {}, "desde": {}}
	return c.favores


static func ocupado() -> bool:
	return is_instance_valid(actual)


static func hechos(id: String) -> int:
	return int(_todo().hechos.get(id, 0))


## ¿Tiene ahora algo que pedir?
static func pide(id: String) -> bool:
	if not PIDEN.has(id) or ocupado() or not is_instance_valid(_yo) or not Asaltos.al_dia().activo.is_empty():
		return false
	var f := _todo()
	return Juego.zona.id == PIDEN[id].zona and Partida.tiempo >= f.proximo and Partida.tiempo >= float(f.desde.get(id, 0.0)) and not Asaltos.al_dia().dicen.has(id)


func _ready() -> void:
	_yo = self


## Si alguien tiene algo que pedir y el héroe está a mano, lo llama.
func _process(delta: float) -> void:
	_mira -= delta
	if _mira > 0.0 or Juego.modo != Juego.Modo.JUGANDO or not Partida.hay() or not Juego.zona is ZonaMapa or not is_instance_valid(Juego.heroe):
		return
	_mira = 1.0
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		if pide(v.id) and v.global_position.distance_to(Juego.heroe.global_position) < Caracter.GENIO[v.id].ve and v.puede_buscar():
			_mira = 40.0 # si no le hacen caso, insiste al rato
			v.buscar(PIDEN[v.id].llama)
			return


## La conversación en que lo pide. Se llama desde dialogos.gd en lugar de la charla de siempre.
static func pedir(id: String, v: Vecino) -> void:
	var p: Dictionary = PIDEN[id]
	var cuenta: Array = p.cuenta
	if p.has("tras") and _hay_destrozo():
		cuenta = p.tras
	var quien := v.nombre
	var cara := v.retrato()
	Juego.conversar(quien, PackedStringArray(cuenta), cara, func() -> void:
		Juego.elegir("¿Le ayudas?", [
			{"texto": p.si, "puede": true, "pega": "", "hace": func() -> void: empezar(id, v)},
			{"texto": "Ahora no puedo", "puede": true, "pega": "", "hace": func() -> void:
				_todo().desde[id] = Partida.tiempo + OTRO_DIA
				Juego.conversar(quien, [p.no], cara, Callable(), false)}]), false)


## Tras un ataque hay cascotes: junto a una casa rota, o si el último fue hace poco.
static func _hay_destrozo() -> bool:
	return not Asaltos.al_dia().danos.is_empty()


static func empezar(id: String, v: Vecino) -> void:
	_quien = v.nombre
	_cara = v.retrato()
	var en: StringName = PIDEN[id].get("en", Juego.zona.id)
	if en != Juego.zona.id: # se hace bajo techo: quien lo pide se queda fuera
		Juego.viajar(en, &"inicio")
		for i in 600:
			await _yo.get_tree().process_frame
			if is_instance_valid(Juego.zona) and Juego.zona.id == en and Juego.modo == Juego.Modo.JUGANDO:
				break
		if Juego.zona.id != en:
			return
		v = null
	var faena: Node3D = load(PIDEN[id].faena).new()
	faena.vecino = v
	actual = faena
	# nadie ataca el pueblo mientras hace un favor, ni justo después
	var c := Asaltos.al_dia()
	c.proximo = maxf(c.proximo, Partida.tiempo + 240.0)
	Juego.zona.add_child(faena)


## La pantalla del juego, para los medidores. Sin interfaz (en alguna prueba), la propia faena.
static func pantalla() -> Node:
	var hud: Variant = _yo.get_parent().get(&"hud") if is_instance_valid(_yo) else null
	return hud.juego if hud else actual


## Acaba el favor. "aprecio" es lo que gana (o pierde) con ese vecino; "paga", lo que le da.
static func acabar(id: String, dice: PackedStringArray, aprecio: int, paga := {}) -> void:
	var faena := actual
	actual = null
	var f := _todo()
	f.proximo = Partida.tiempo + ENTRE
	f.desde[id] = Partida.tiempo + REPITE
	if aprecio > 0:
		f.hechos[id] = hechos(id) + 1
		Asaltos.apuntar("favores")
	Asaltos.caer_mejor(id, aprecio)
	var donde: Vector3 = Juego.heroe.global_position
	faena.queue_free()
	for clase: String in paga:
		var caben := mini(paga[clase], Recursos.hueco(clase))
		if caben > 0:
			Cosas.dar(clase, caben, donde)
		for i in paga[clase] - caben:
			Botin.soltar(clase, donde)
	Partida.guardar()
	Juego.conversar(_quien, dice, _cara, Callable(), false)
