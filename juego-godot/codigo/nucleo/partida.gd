extends Node
## Lo que el mundo recuerda entre una sesión y otra: quién eres, qué sabes hacer, qué has visto y qué has abierto.
## Se guarda en la carpeta de datos del jugador. Se usa desde cualquier sitio como `Partida`.

signal edificio_cambiado(id: StringName, estado: int)
signal habilidad_aprendida(id: StringName)
signal guardada

const VERSION := 6
const MATERIALES := {"madera": 0, "hierro": 0, "cristal": 0, "plata": 0, "esencia": 0, "llave": 0, "moneda": 0}
const HERRAMIENTAS := {"hacha": {"nivel": 0, "uso": 0.0}, "pico": {"nivel": 0, "uso": 0.0}}

## Las pruebas automáticas usan otro archivo para no tocar la partida del jugador.
var ruta := "user://partida.json"

var nombre := ""
var motivo := 0
var vida := 0                 ## cuántas veces ha caído: cada vida baraja el mundo
var hora := 0.47              ## 0 amanecer, 0.25 mediodía, 0.5 atardecer, 0.75 medianoche
var habilidades := []         ## "bloquear", "dash"
var corazones_extra := 0
var espada := "vieja"
var trajes := ["viaje"]       ## la ropa que tiene; en trajes.gd está lo que hace cada una
var traje := "viaje"          ## la que lleva puesta
var aspecto := {}            ## cuerpo y colores elegidos; en aspecto.gd está lo que hay. Lo que falte, como siempre
var materiales := MATERIALES.duplicate()
var herramientas := HERRAMIENTAS.duplicate(true)  ## nivel (0 = no la tiene) y lo que se ha usado desde que está afilada
var almacen := {}             ## material -> cuánto hay guardado en la casa de Robleda
var agotados := {}            ## árboles talados y piedras picadas: clave -> {desde, hasta}, en segundos de juego
var tiempo := 0.0             ## segundos jugados: con esto se cuenta lo que tarda en renacer cada cosa
var banderas := {}            ## cofres abiertos, atajos, criaturas únicas vencidas...
var edificios := {}
var descanso := {}            ## {zona, x, y, z} donde se despierta al caer
var lugar := {}               ## {zona, x, y, z} donde se guardó
var mapas := {}               ## por zona, lo ya visto (0 nada, 1 en otra vida, 2 en esta)
var plumas := []              ## {zona, x, y, z, texto, vida}
var notas := []               ## {quien, texto, vida, zona}
var ciudad := {}              ## ataques a Robleda y lo que cada vecino piensa del héroe: lo lleva asaltos.gd
var vecinos := {}             ## lo que cada vecino recuerda del héroe en esta vida: lo lleva memoria.gd
var comida := {}              ## raciones que lleva: clase -> cuántas
var inventario_visto := ["espada_vieja"]     ## lo que ya ha mirado en el inventario; lo demás sale como nuevo
var robado := {}              ## habilidades que alguien le ha quitado por un rato; no se guarda


func _ready() -> void:
	cargar()


func _process(delta: float) -> void:
	if Juego.modo == Juego.Modo.JUGANDO:
		tiempo += delta


## ¿Sabe hacerlo ahora? ("bloquear", "dash", "ligero")
func sabe(id: StringName) -> bool:
	return (id == &"bloquear" or habilidades.has(String(id))) and not robado.has(String(id))


## Cubrirse sabe desde el principio; el escudo del centinela aguanta más golpes. Se guarda como "bloquear" desde las primeras partidas.
func tiene_escudo() -> bool:
	return habilidades.has("bloquear")


func aprender(id: StringName) -> void:
	if habilidades.has(String(id)):
		return
	habilidades.append(String(id))
	habilidad_aprendida.emit(id)
	guardar()


func bandera(id: String) -> bool:
	return bool(banderas.get(id, false))


func marcar(id: String, valor := true) -> void:
	banderas[id] = valor
	guardar()


## Apunta en el cuaderno lo oído o leído, palabra por palabra y una sola vez por vida.
func apuntar(quien: String, texto: String) -> void:
	for n: Dictionary in notas:
		if n.quien == quien and n.texto == texto and int(n.vida) == vida:
			return
	notas.append({"quien": quien, "texto": texto, "vida": vida, "zona": String(Juego.zona.territorio()) if Juego.zona is ZonaMapa else "robleda"})


func estado_edificio(id: StringName, por_defecto: int) -> int:
	return int(edificios.get(String(id), por_defecto))


func poner_estado_edificio(id: StringName, estado: int) -> void:
	edificios[String(id)] = estado
	edificio_cambiado.emit(id, estado)
	guardar()


func hay() -> bool:
	return nombre != ""


func nueva(como: String, por_que: int, con := {}) -> void:
	nombre = como
	motivo = por_que
	aspecto = con.duplicate()
	vida = 0
	hora = 0.47
	habilidades = []
	corazones_extra = 0
	espada = "vieja"
	trajes = ["viaje"]
	traje = "viaje"
	materiales = MATERIALES.duplicate()
	robado.clear()
	herramientas = HERRAMIENTAS.duplicate(true)
	almacen = {}
	agotados = {}
	tiempo = 0.0
	banderas = {}
	edificios = {}
	descanso = {}
	lugar = {}
	mapas = {}
	plumas = []
	notas = []
	ciudad = {}
	vecinos = {}
	comida = {}
	inventario_visto = ["espada_vieja"]


const CAMPOS := ["nombre", "motivo", "vida", "hora", "habilidades", "corazones_extra", "espada", "trajes", "traje", "aspecto", "materiales", "banderas",
	"herramientas", "almacen", "agotados", "tiempo", "edificios", "descanso", "lugar", "mapas", "plumas", "notas", "ciudad", "vecinos", "comida", "inventario_visto"]


func guardar() -> void:
	var d := {"version": VERSION}
	for c: String in CAMPOS:
		d[c] = get(c)
	# Primero en un archivo aparte: si se va la luz a mitad, la partida anterior sigue entera.
	var f := FileAccess.open(ruta + ".nuevo", FileAccess.WRITE)
	if not f:
		return
	f.store_string(JSON.stringify(d))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(ruta + ".nuevo"), ProjectSettings.globalize_path(ruta))
	guardada.emit()


func cargar() -> void:
	if not FileAccess.file_exists(ruta):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if not d is Dictionary:
		return
	for c: String in CAMPOS:
		if d.has(c) and typeof(d[c]) == typeof(get(c)) or (d.has(c) and get(c) is int and d[c] is float):
			set(c, d[c])
	# las partidas de antes no traen los materiales y herramientas nuevos
	materiales.merge(MATERIALES)
	herramientas.merge(HERRAMIENTAS.duplicate(true))
	Trajes.poner_al_dia()
	if bandera("ladron_vencido") and not habilidades.has("remate"): # lo venció antes de que lo enseñara
		habilidades.append("remate")
	if bandera("reina_cripta") and not habilidades.has("sombra"):
		habilidades.append("sombra")
	if bandera("caballero_mina") and not habilidades.has("espejo"):
		habilidades.append("espejo")
	if bandera("caminante_pantano") and not habilidades.has("agua"):
		habilidades.append("agua")
	if int(d.get("version", 0)) < 4:
		_girar("cripta", 0.0, -36, -30)
	if int(d.get("version", 0)) < 5:
		_girar("hondo", 82.0, -4, -4)
	if int(d.get("version", 0)) < 6:
		_mudar_cementerio()


## Hasta la 0.23 el cementerio era una esquina de Robleda. Ahora es otra zona, con las mismas medidas.
func _mudar_cementerio() -> void:
	for l: Dictionary in [lugar, descanso] + plumas + notas:
		if l.get("zona", "") != "robleda":
			continue
		var era: bool = l.quien in ["Lápida", "Tumba sin nombre", "Verja de la cripta"] if l.has("quien") else l.x > -42.0 and l.x < -14.0 and l.z > 14.0 and l.z < 38.0
		if era:
			l.zona = "cementerio"


## Hasta la 0.12 la cripta estaba al revés: se salía de la mina por la izquierda y se aparecía también por la izquierda.
## Hasta la 0.14, con lo hondo pasaba lo mismo: Robleda queda al oeste y se salía por el este.
## A quien ya las conocía se le da la vuelta a su mapa, sus plumas y el sitio donde estaba.
## "suma" es lo que suman la x de antes y la de ahora; "de" y "a", dónde empezaba y dónde empieza el mapa.
func _girar(zona: String, suma: float, de: int, a: int) -> void:
	for l: Dictionary in [lugar, descanso] + plumas:
		if l.get("zona", "") == zona:
			l.x = suma - l.x
	var m: Dictionary = mapas.get(zona, {})
	if m.is_empty() or m.x != de:
		return
	var w := int(ceil(m.ancho / m.celda))
	var dado := ""
	for j in range(0, m.visto.length(), w):
		dado += m.visto.substr(j, w).reverse()
	m.visto = dado
	m.x = a
