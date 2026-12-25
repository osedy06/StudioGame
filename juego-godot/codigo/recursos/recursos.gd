class_name Recursos
## Reglas de los materiales y las herramientas: qué cabe, qué cuesta, cuánto se gasta y cuándo renace.
## Solo mira y cambia Partida; no dibuja nada, y así se puede probar suelto.

## En el orden en que se enseñan.
const MATERIALES := ["madera", "hierro", "cristal", "plata"]
## Lo que se puede dejar en el almacén.
const GUARDABLES := ["madera", "hierro", "cristal", "plata", "moneda"]
const NOMBRES := {"moneda": "moneda", "madera": "madera", "hierro": "hierro", "cristal": "cristal", "plata": "plata", "esencia": "esencia de alma", "llave": "llave"}
const COLORES := {"madera": Color(0.95, 0.72, 0.42), "hierro": Color(0.9, 0.85, 0.8), "cristal": Color(0.6, 0.9, 1.0), "plata": Color(0.85, 0.92, 1.0), "moneda": Color(1.0, 0.82, 0.35)}
const COMIDAS := {"pan": "Pan de ayer", "castanas": "Castañas asadas", "empanada": "Empanada", "unguento": "Ungüento de campana", "infusion": "Infusión amarga"}
const HERRAMIENTAS := {"hacha": ["", "hacha vieja", "hacha de hierro", "hacha de plata"], "pico": ["", "pico viejo", "pico de hierro", "pico de plata"]}
const ALMACEN := &"almacen"

static var ajustes: AjustesRecursos = load("res://datos/ajustes_recursos.tres")


# ---- Herramientas -------------------------------------------------------------------------------------

static func herramienta_para(material: String) -> String:
	return "hacha" if material == "madera" else "pico"


static func nivel(que: String) -> int:
	return int(Partida.herramientas[que].nivel)


static func coger(que: String) -> void:
	if nivel(que) == 0:
		Partida.herramientas[que] = {"nivel": 1, "uso": 0.0}


static func mellada(que: String) -> bool:
	return Partida.herramientas[que].uso >= ajustes.dura[nivel(que)]


static func fuerza(que: String) -> float:
	return ajustes.fuerza[nivel(que)] * (ajustes.mellada if mellada(que) else 1.0)


## Gasta la herramienta un golpe. Devuelve verdadero si se acaba de mellar.
static func gastar(que: String, material: String) -> bool:
	var antes := mellada(que)
	Partida.herramientas[que].uso += ajustes.desgasta[material]
	return mellada(que) and not antes


## Cómo está, dicho sin números.
static func estado(que: String) -> String:
	var k: float = Partida.herramientas[que].uso / ajustes.dura[nivel(que)]
	var o := "a" if que == "hacha" else "o"
	return ("como nuev" if k < 0.3 else "algo gastad" if k < 0.7 else "muy gastad" if k < 1.0 else "mellad") + o


## Golpes que hacen falta ahora mismo para romper algo de esta clase.
static func golpes(material: String) -> int:
	var f := fuerza(herramienta_para(material))
	return ceili(ajustes.aguante[material] / f) if f > 0.0 else 0


## Lo que cuesta subir de nivel, o vacío si no se puede más.
static func precio_mejora(que: String) -> Dictionary:
	var lista := ajustes.mejorar_hacha if que == "hacha" else ajustes.mejorar_pico
	return lista[nivel(que)] if nivel(que) < lista.size() else {}


static func mejorar(que: String, precio := {}) -> bool:
	var p := precio if precio else precio_mejora(que)
	if precio_mejora(que).is_empty() or not pagar(p):
		return false
	Partida.herramientas[que] = {"nivel": nivel(que) + 1, "uso": 0.0}
	return true


static func reparar(que: String, precio := {}) -> bool:
	if nivel(que) == 0 or not pagar(precio if precio else ajustes.reparar[nivel(que)]):
		return false
	Partida.herramientas[que].uso = 0.0
	return true


# ---- Bolsa y almacén -------------------------------------------------------------------------------------

## Cuánto más cabe en la bolsa. Lo que da un cofre se acepta siempre, aunque se pase.
static func hueco(material: String) -> int:
	return maxi(0, ajustes.bolsa[material] * Trofeos.bolsa() - int(Partida.materiales[material])) if ajustes.bolsa.has(material) else 9999


static func almacen_abierto() -> bool:
	return Partida.estado_edificio(ALMACEN, Edificio.Estado.EN_RUINAS) != Edificio.Estado.EN_RUINAS


static func cabe_almacen() -> int:
	return ajustes.cabe_reforzado if Partida.estado_edificio(ALMACEN, Edificio.Estado.EN_RUINAS) == Edificio.Estado.REFORZADO else ajustes.cabe_almacen


## Las monedas ocupan poco: de esas caben todas.
static func cabe(material: String) -> int:
	return 99999 if material == "moneda" else cabe_almacen()


## Lo que se tiene entre la bolsa y el almacén.
static func tengo(material: String) -> int:
	return int(Partida.materiales[material]) + int(Partida.almacen.get(material, 0))


## Pasa material de la bolsa al almacén (o al revés, si es negativo). Devuelve cuánto se ha movido.
static func mover(material: String, cuanto: int) -> int:
	var dentro := int(Partida.almacen.get(material, 0))
	var n := 0
	if cuanto > 0:
		n = mini(cuanto, mini(int(Partida.materiales[material]), maxi(0, cabe(material) - dentro)))
	else:
		n = -mini(-cuanto, mini(dentro, hueco(material)))
	Partida.materiales[material] -= n
	Partida.almacen[material] = dentro + n
	return n


## Al morir, los materiales de la bolsa se pierden; lo del almacén está a salvo. Devuelve lo que se ha perdido.
static func perder_bolsa() -> Dictionary:
	var perdido := {}
	for m: String in ajustes.se_pierde:
		if int(Partida.materiales[m]) > 0:
			perdido[m] = int(Partida.materiales[m])
			Partida.materiales[m] = 0
	return perdido


static func alcanza(precio: Dictionary) -> bool:
	for m: String in precio:
		if tengo(m) < precio[m]:
			return false
	return true


## Paga primero con lo de la bolsa y el resto con lo del almacén.
static func pagar(precio: Dictionary) -> bool:
	if not alcanza(precio):
		return false
	for m: String in precio:
		var de_bolsa := mini(precio[m], int(Partida.materiales[m]))
		Partida.materiales[m] -= de_bolsa
		if precio[m] > de_bolsa:
			Partida.almacen[m] -= precio[m] - de_bolsa
	return true


## "4 de hierro", "1 moneda", "6 monedas"
static func cuanto(clase: String, n: int) -> String:
	return ("%d moneda" if n == 1 else "%d monedas") % n if clase == "moneda" else "%d de %s" % [n, NOMBRES[clase]]


## "4 de hierro y 2 de cristal"
static func lista(precio: Dictionary) -> String:
	var t: PackedStringArray = []
	for m: String in precio:
		t.append(cuanto(m, precio[m]))
	return t[0] if t.size() == 1 else ", ".join(t.slice(0, -1)) + " y " + t[-1] if t.size() > 1 else ""


## Lo que se tiene de cada cosa que pide un precio.
static func lo_que_tengo(precio: Dictionary) -> String:
	var d := {}
	for m: String in precio:
		d[m] = tengo(m)
	return "Tienes " + lista(d) + "."


# ---- Monedas y comida --------------------------------------------------------------------------------------------

## Las monedas que suelta una criatura según la vida que tenía.
static func monedas_de(vida: float) -> int:
	return mini(ajustes.monedas_tope, ceili(vida * ajustes.monedas_por_vida)) if vida >= 1.0 else 0


static func raciones(que: String) -> int:
	return int(Partida.comida.get(que, 0))


## Quien vende puede cobrar otra cosa que el precio de siempre.
static func comprar(que: String, precio := {}) -> bool:
	if raciones(que) >= ajustes.comida_cabe or not pagar(precio if precio else {"moneda": int(ajustes.comida[que].precio)}):
		return false
	Partida.comida[que] = raciones(que) + 1
	return true


## La que le dan sin pagar aquí.
static func dar_racion(que: String) -> void:
	Partida.comida[que] = raciones(que) + 1


## Come una ración. Con todos los corazones no se gasta.
static func comer(que: String) -> bool:
	if raciones(que) == 0:
		return false
	if que == "infusion":
		if Partida.tiempo < Asaltos.al_dia().get("infusion", -1.0):
			return false
		Partida.ciudad.infusion = Partida.tiempo + ajustes.infusion_dura
	elif not Juego.heroe.curar(int(ajustes.comida[que].cura)):
		return false
	Partida.comida[que] = raciones(que) - 1
	return true


# ---- Renacer -----------------------------------------------------------------------------------------------

static func agotar(clave: String, material: String) -> void:
	Partida.agotados[clave] = {"desde": Partida.tiempo, "hasta": Partida.tiempo + ajustes.renace[material]}


## 1 = entero; de 0 a 1, lo que lleva crecido.
static func crecido(clave: String) -> float:
	if not Partida.agotados.has(clave):
		return 1.0
	var a: Dictionary = Partida.agotados[clave]
	if Partida.tiempo >= a.hasta:
		Partida.agotados.erase(clave)
		return 1.0
	return clampf(inverse_lerp(a.desde, a.hasta, Partida.tiempo), 0.0, 0.999)
