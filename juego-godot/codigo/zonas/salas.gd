class_name Salas
extends ZonaCueva
## Las Salas Calladas, debajo de la cripta. Cuatro salas, una puerta y un cruce que se repite.
## Lugares: patio (0,0), losas (-23,0), luz (22,0), piedras (-13,19), voces (15,19), cruce (0,-19), tesoro (26,-22).
## Los acertijos están en codigo/acertijos; cambian en cada vida mientras no se resuelvan. Aviso: aquí se ven los secretos.

const ALTURA := 3.0

var _cuencos := {}
var _verja: Pasos.Verja
var _t_mira := 0.0


func _init() -> void:
	id = &"salas"
	nombre = "Las Salas Calladas"


func trazar() -> void:
	clase_pared = Terreno.Pared.MURO
	excavable(Vector2(-36, -38), 76, 68)
	terreno.suave = false
	var L := Terreno.LOSA
	var T := Terreno.TIERRA
	sala(-10, -7, 10, 7, ALTURA, L)               # patio
	sala(-2, 7, 2, 16, ALTURA, L)                 # entrada
	sala(-12, -2, -10, 2, ALTURA, L)              # losas
	sala(-34, -6, -12, 6, ALTURA, L)
	sala(10, -2, 14, 2, ALTURA, L)                # luz
	sala(14, -6, 30, 6, ALTURA, L)
	sala(-8, 7, -6, 14, ALTURA, L)                # piedras
	sala(-10, 8, -8, 11, ALTURA, L)
	sala(-20, 14, -6, 24, ALTURA, T)
	sala(6, 7, 8, 13, ALTURA, L)                  # voces
	sala(6, 13, 24, 25, ALTURA, L)
	sala(-2, -12, 2, -7, ALTURA, L)               # el cruce
	sala(-8, -26, 8, -12, ALTURA, L)
	sala(-2, -34, 2, -26, ALTURA, L)
	sala(-16, -21, -8, -17, ALTURA, L)
	sala(8, -21, 16, -17, ALTURA, L)
	sala(20, -28, 32, -16, ALTURA, L)             # tesoro
	sala(25, -16, 28, -6, ALTURA, L)
	for c: Vector2i in Enigmas.piedras(Partida.vida).columnas:
		rect(-20 + c.x * 2, 14 + c.y * 2, -18 + c.x * 2, 16 + c.y * 2, {"s": 1, "t": Terreno.SOMBRA})
	levantar_roca()


func preparar_ambiente() -> void:
	luz_heroe = 1.0
	penumbra(Color(0.46, 0.52, 0.86), 0.46, Color(0.6, 0.72, 1.0), 0.36)


func poblar() -> void:
	super()
	entrada(&"inicio", 0, 11.5, PI)
	entrada(&"cripta", 0, 11.5, PI)
	entrada(&"losas", -16.4, 1.0, -PI / 2)
	entrada(&"tesoro", 23, -19, PI / 2)
	salida(0, 15.2, Vector2(4, 1.2), &"cripta", &"salas")
	sin_mapa.append(Rect2(-21, 13, 16, 12))
	_patio()
	_las_cuatro()
	_el_cruce()
	_tesoro()


func _patio() -> void:
	antorcha(-3.0, 8.0 - 1.4)
	antorcha(3.0, 8.0 - 1.4)
	for p: Vector2 in [Vector2(-9, -6.2), Vector2(9, -6.2)]:
		antorcha(p.x, p.y)
	for x: float in [-7, 7]:
		figura("objetos/columna", 3.4, x, -3.6, 0.5)
		figura("objetos/columna", 3.4, x, 4.0, 0.5)
	haz(0, 0.5, 4.0, 9.0)
	var i := 0
	for q: String in Enigmas.NOMBRES: # uno por sala, delante de la puerta
		var c := Piezas.Cuenco.new()
		c.encendido = Enigmas.resuelto(q)
		anadir(c, [-5.0, -3.0, 3.0, 5.0][i], -5.6)
		_cuencos[q] = c
		i += 1
	_verja = Pasos.Verja.nueva("salas_norte", 4.2, 3.7)
	anadir(_verja, 0, -8.0)
	figura("objetos/calaveras", 0.7, 8.4, 2.8)
	figura("objetos/calaveras", 0.7, -1.4, 13.6)


func _las_cuatro() -> void:
	# el suelo que cede
	var s := SueloQueCede.new()
	s.maqueta = Vector3(17.3, 0, 1.75)
	anadir(s, -32, -6)
	var fuego := Piezas.Cuenco.new()
	fuego.encendido = true
	anadir(fuego, -33.2, -5.0)
	cristales(-33.2, 5.0, 1.5, Color(0.3, 0.75, 1.0))
	luz(-25, 0, 3.6, Color(0.65, 0.72, 1.0), 2.2, 14.0)
	antorcha(-12.8, 5.2)
	puntos["losas"] = punto(-33, 0)
	# la luz
	anadir(SalaDeLuz.new(), 16, -4)
	puntos["luz"] = punto(15, 5)
	# las piedras
	var p := SalaDePiedras.new()
	anadir(p, -19, 15)
	cosa(Piezas.Tirador.nuevo(p.devolver), -9.3, 9.0, "palanca de las piedras")
	luz(-16, 19, 3.8, Color(1.0, 0.8, 0.6), 1.8, 11.0)
	luz(-9, 19, 3.8, Color(1.0, 0.8, 0.6), 1.8, 11.0)
	puntos["piedras"] = punto(-7, 13)
	# las voces
	var v := SalaDeVoces.new()
	v.sala = Rect2(6, 13, 18, 12)
	anadir(v, 9, 20.4)
	puntos["voces"] = punto(15, 22)


func _el_cruce() -> void:
	var c := Cruces.new()
	c.acabado.connect(func() -> void: Juego.cruzar.emit(entradas[&"tesoro"]))
	anadir(c, 0, -19)
	haz(0, -19, 3.6, 9.0)
	for l: float in [-3.0, 3.0]:
		antorcha(l, -25.4)
	puntos["cruce"] = punto(0, -16)


func _tesoro() -> void:
	antorcha(21, -27.2)
	antorcha(31, -27.2)
	haz(26, -24, 4.4, 9.0, Color(0.95, 0.9, 0.7))
	figura("objetos/estatua", 2.6, 22.6, -26.4, 0.5)
	figura("objetos/estatua", 2.6, 29.4, -26.4, 0.5)
	cosa(Cosas.Cofre.nuevo("salas", {"corazon": 1, "plata": 3, "esencia": 3}, ["Un corazón de cristal, plata y tres almas que se quejan de que las despierten.",
		"También una carta doblada cuatro veces, sin sello ni nombre.",
		"Y una hoja arrancada de un cuaderno. La letra es la tuya: «Quinta vez que llego hasta aquí. Esta vez me acordaré».", "Te sientes más enter{o|a}."]), 26, -24, "cofre salas")
	cosa(Pasos.Palanca.nueva("salas_tesoro"), 30.6, -18, "palanca del tesoro")
	anadir(Pasos.Verja.nueva("salas_tesoro", 3.2, 3.6), 26.5, -8.4)
	entradas[&"tesoro"].origin.y += 0.05


func _process(delta: float) -> void:
	super(delta)
	_t_mira -= delta
	if _t_mira > 0.0:
		return
	_t_mira = 0.4
	var todas := true
	for q: String in _cuencos:
		var si := Enigmas.resuelto(q)
		todas = todas and si
		if si != _cuencos[q].encendido:
			_cuencos[q].poner(si)
	if todas and not Partida.bandera("verja_salas_norte"):
		Partida.marcar("verja_salas_norte")
		_verja.abrir()
