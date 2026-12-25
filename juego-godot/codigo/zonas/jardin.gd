class_name Jardin
extends ZonaMapa
## El Jardín de los Setos, al sur del bosque. Se entra por el norte y todo baja hacia el sur.
## Lugares: explanada de la estatua (22,5), laberinto de 8x6 celdas (4-46, 12-44), claro del fondo (24,52), pasillo de vuelta (52).
## El laberinto cambia en cada vida (codigo/acertijos/enigmas.gd). Aviso: aquí se ven los secretos.

const ORIGEN := Vector2(6, 14)       ## esquina de la primera celda
const PASO := 5.0                    ## 3 metros de pasillo y 2 de seto
const VUELTA := 51.5                 ## x del pasillo que vuelve al principio
const LIBRE := {"s": 0, "t": Terreno.HIERBA}
const SENDA := {"s": 0, "t": Terreno.TIERRA}

var _d := {}
var _setos: Array[Piezas.Seto] = []
var _estado := 0                     ## qué color está hundido: 1 los rojos, 0 los azules
var _t_bandera := 0.0


func _init() -> void:
	id = &"jardin"
	nombre = "Jardín de los Setos"


## Centro de una celda del laberinto.
static func celda(c: Vector2i) -> Vector2:
	return ORIGEN + Vector2(1.5, 1.5) + Vector2(c) * PASO


func trazar() -> void:
	_d = Enigmas.setos(Partida.vida)
	terreno.suave = false
	terreno.preparar(Vector2(-6, -8), 68, 74, 0.0, Terreno.BOSQUE)
	terreno.solido.fill(1)
	var puerta := celda(Enigmas.PUERTA_SETOS)
	camino([Vector2(puerta.x, -10), Vector2(puerta.x, 5)], 3.4, SENDA)
	elipse(puerta.x, 4, 9, 4.6, LIBRE)
	elipse(puerta.x, 4, 4, 2.6, SENDA)
	rect(puerta.x - 1.5, 5, puerta.x + 1.5, 15, SENDA)
	for x in Enigmas.SETOS.x:
		for y in Enigmas.SETOS.y:
			var c := celda(Vector2i(x, y))
			rect(c.x - 1.5, c.y - 1.5, c.x + 1.5, c.y + 1.5, SENDA)
	for k: Array in _d.pasos:
		var a := celda(k[0])
		var b := celda(k[1])
		rect(a.x - 1.5, a.y - 1.5, b.x + 1.5, b.y + 1.5, SENDA)
	# el claro del fondo y el pasillo de vuelta
	var fin := celda(_d.meta)
	rect(fin.x - 1.5, fin.y, fin.x + 1.5, 49, SENDA)
	rect(minf(fin.x, 24) - 1.5, 47, maxf(fin.x, 24) + 1.5, 50, SENDA)
	elipse(24, 53, 10, 6, LIBRE)
	elipse(24, 53, 5, 3, {"t": Terreno.LOSA})
	camino([Vector2(24, 54), Vector2(VUELTA, 54), Vector2(VUELTA, 3.5), Vector2(puerta.x, 3.5)], 3.0, SENDA)
	# un rincón que no está en el laberinto
	var falsa := celda(Vector2i(0, _fila_falsa()))
	rect(1, falsa.y - 1.5, 6, falsa.y + 1.5, SENDA)
	elipse(-1, falsa.y, 3.4, 3.0, LIBRE)


func _fila_falsa() -> int:
	return 1 + Partida.vida % 4


func poblar() -> void:
	var puerta := celda(Enigmas.PUERTA_SETOS)
	entrada(&"bosque", puerta.x, -3.5, 0)
	entrada(&"inicio", puerta.x, -3.5, 0)
	salida(puerta.x, -6.6, Vector2(6, 1.4), &"bosque", &"jardin")
	anadir(Pasos.Verja.nueva("jardin", 3.4), puerta.x, 10.5)
	for l: float in [-2.4, 2.4]:
		bloque(puerta.x + l, 3.9, 10.5, Vector3(1.6, 3.9, 1.6), "muro", "losa", 0.3)
	var g := Piezas.Guardian.new()
	g.id = "jardin"
	g.convencida.connect(_abrir_verja.bind("jardin"))
	cosa(g, puerta.x + 4.6, 7.0, "estatua")
	for p: Vector2 in [Vector2(-5.4, 1.4), Vector2(5.4, 1.4)]:
		poner("entorno/farol", puerta.x + p.x, p.y)
	poner("entorno/banco", puerta.x - 5.4, 5.6)
	sin_mapa.append(Rect2(3, 12, 45, 34)) # el laberinto no se deja dibujar
	_laberinto()
	_fondo()
	arbolar()
	hierbas(0.5, 0.03)


func _abrir_verja(cual: String) -> void:
	Partida.marcar("verja_" + cual)
	for v: Pasos.Verja in get_tree().get_nodes_in_group(&"verjas"):
		if v.id == cual:
			v.abrir()


# ---- El laberinto -----------------------------------------------------------------------------------------

func _clave_estado() -> String:
	return "setos_%d" % Partida.vida


func _laberinto() -> void:
	_estado = int(Partida.bandera(_clave_estado()))
	var hecho := Enigmas.resuelto("jardin")
	for k: Array in _d.setos:
		var a := celda(k[0])
		var b := celda(k[1])
		var s := Piezas.Seto.new()
		s.color = _d.setos[k]
		s.tamano = Vector2(2, 3) if k[0].y == k[1].y else Vector2(3, 2)
		s.fuera = not hecho and s.color == _estado
		anadir(s, (a.x + b.x) / 2, (a.y + b.y) / 2)
		_setos.append(s)
	for c: Vector2i in _d.losas:
		var l := Piezas.LosaPisada.new()
		l.pisada.connect(cambiar)
		anadir(l, celda(c).x, celda(c).y)
		puntos["losa %s" % c] = punto(celda(c).x, celda(c).y)
	# este seto no se mueve con el viento, y no hay nada detrás de sus hojas
	var z := celda(Vector2i(0, _fila_falsa())).y
	var falso := monton("arbusto", 1.5, 0.0, false, Color(0.97, 1.0, 0.97))
	for i in 5:
		falso.poner(punto(4.0 + (i % 2) * 1.2, z - 1.4 + i * 0.7), 1.05, 0.0, i % 2 == 0)
	cosa(Cosas.Cofre.nuevo("setos", {"esencia": 2, "cristal": 2}, ["Dos almas y dos cristales, dentro de un guante de jardinero.",
		"El guante está gastado por la palma. Como si alguien hubiera sujetado un seto desde dentro."]), -1.6, z, "cofre setos")


## Los setos de un color se hunden y los del otro salen.
func cambiar() -> void:
	if Enigmas.resuelto("jardin"):
		return
	_estado = 1 - _estado
	Partida.marcar(_clave_estado(), _estado == 1)
	Sonido.tocar("derrumbe", 0.35)
	Juego.sacudir(0.12)
	for s in _setos:
		s.poner(s.color == _estado, AjustesAcertijos.leer().setos_tardan)


# ---- El claro del fondo ----------------------------------------------------------------------------------------

func _fondo() -> void:
	puntos["claro del fondo"] = punto(24, 53)
	figura("objetos/estatua", 2.8, 18.6, 50.4, 0.5)
	figura("objetos/estatua", 2.8, 29.4, 50.4, 0.5)
	poner("entorno/farol", 17, 54.4)
	poner("entorno/farol", 31, 54.4)
	cosa(Cosas.Cofre.nuevo("jardin", {"corazon": 1, "plata": 2}, ["Un corazón de cristal y dos lingotes de plata.",
		"Entre los lingotes hay un hierro de dos puntas. Al cogerlo, se queda muy quieto, como si escuchara.",
		"Debajo, unas tijeras de podar con tu inicial grabada. No recuerdas haberlas tenido nunca.", "Te sientes más enter{o|a}."]), 24, 52, "cofre jardín")
	cosa(Pasos.Palanca.nueva("jardin_vuelta"), 34, 52.9, "palanca del jardín")
	anadir(Pasos.Verja.nueva("jardin_vuelta", 3.6), VUELTA, 9.0)
	for l: float in [-2.4, 2.4]:
		bloque(VUELTA + l, 3.9, 9.0, Vector3(1.6, 3.9, 1.6), "muro", "losa", 0.3)


## Al llegar al fondo, los setos se hunden todos y ya no vuelven a salir.
func _process(delta: float) -> void:
	super(delta)
	_t_bandera -= delta
	if _t_bandera > 0.0 or not is_instance_valid(Juego.heroe) or Juego.modo != Juego.Modo.JUGANDO:
		return
	_t_bandera = 0.3
	var p := Juego.heroe.global_position
	if not Enigmas.resuelto("jardin") and p.z > 47.6 and p.x < 48.0:
		Piezas.resolver("jardin")
		for s in _setos:
			s.poner(false, 1.6)


## Dentro del laberinto solo hay setos: un árbol alto taparía los pasillos.
func _tapa_algo(x: float, z: float) -> bool:
	return super(x, z) or (x > 2 and x < 56 and z > 0 and z < 62)
