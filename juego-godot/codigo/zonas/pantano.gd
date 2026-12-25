class_name Pantano
extends ZonaMapa
## El pantano y Juncal, el pueblo de en medio. Todo es agua honda (-2 m) y las islas asoman a 0.
## Los vados están a -0,45: parecen agua honda, pero se anda por ellos.
## Lugares: embarcadero (60,12), Juncal (60,50), islote de los juncos (24,22), barrizal (24,45), claro del barro (24,72),
## árboles ahogados (98,22), calzada rota (118,22), orilla sur (98,60), islote (103,73.6), hojas grandes (99,84), torre (58,83).
## Aviso: aquí se ven los secretos.

const Y := -0.35
const VADO := {"h": -0.45, "t": Terreno.TIERRA}
const VERDE := {"h": 0.0, "t": Terreno.HIERBA}
const TIERRA := {"h": 0.0, "t": Terreno.TIERRA}
const VADO_OESTE := [Vector2(54, 17), Vector2(46, 23), Vector2(45, 32), Vector2(49.8, 40.6)]
const VADO_ESTE := [Vector2(66, 17), Vector2(74, 23), Vector2(75, 32), Vector2(71.6, 41)]

var _gente: Array[Vecino] = []
var _refleja := {}                ## vecino -> su reflejo


func _init() -> void:
	id = &"pantano"
	nombre = "Pantano de Juncal"


## De los dos vados del norte, solo uno llega. Cambia con cada vida.
static func bueno_es_oeste(vida: int) -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = vida * 4447 + 17
	return r.randi() % 2 == 0


func trazar() -> void:
	terreno.preparar(Vector2(0, 0), 126, 108, -2.0, Terreno.TIERRA)
	# --- la orilla, cerrada de árboles
	for r: Rect2 in [Rect2(0, 0, 126, 5), Rect2(0, 0, 6, 108), Rect2(120, 0, 6, 108), Rect2(0, 103, 126, 5)]:
		rect(r.position.x, r.position.y, r.end.x, r.end.y, {"h": 0.0, "s": 1, "t": Terreno.BOSQUE})
	for e: Array in [[10, 6, 12, 5], [36, 4, 10, 5], [84, 4, 12, 4], [116, 6, 10, 7], [4, 40, 6, 12], [4, 98, 12, 9], [122, 50, 7, 12], [120, 98, 12, 10], [34, 105, 14, 5], [84, 106, 12, 5]]:
		elipse(e[0], e[1], e[2], e[3], {"h": 0.0, "s": 1, "t": Terreno.BOSQUE})
	# --- vados: el que miente se corta a mitad
	var oeste := bueno_es_oeste(Mundo.actual.vida)
	for v: Array in [[VADO_OESTE, oeste], [VADO_ESTE, not oeste]]:
		camino(v[0], 3.4, VADO)
		if not v[1]:
			elipse(v[0][2].x, v[0][2].y - 3.0, 4.0, 4.6, {"h": -2.0})
	camino([Vector2(76, 46), Vector2(85, 38), Vector2(92, 28)], 3.6, VADO)
	# --- islas
	var libre_ := {"s": 0}
	elipse(60, 12, 9.5, 6.2, VERDE.merged(libre_))
	camino([Vector2(60, 0), Vector2(60, 13)], 3.6, TIERRA.merged(libre_))
	elipse(60, 50, 19, 12, VERDE)
	elipse(47, 49, 8.5, 8.5, VERDE)             # sitio para la posada, con paso por detrás
	elipse(60, 52, 12, 7, TIERRA)
	elipse(60, 54, 5.4, 2.6, VADO)              # la alberca de Juncal
	elipse(24, 22, 10.5, 7.6, VERDE.merged(libre_))
	rect(21, 28, 27, 63, TIERRA)                # el barrizal
	elipse(24, 45.5, 4.6, 3.0, VERDE)
	elipse(24, 72, 12, 9, VERDE)
	elipse(98, 22, 11, 8, VERDE)
	rect(104, 20, 126, 24, {"h": 0.0, "t": Terreno.LOSA, "s": 0, "p": Terreno.Pared.MURO})
	elipse(98, 60, 9, 6, VERDE)
	elipse(63, 70, 2.4, 2.2, VERDE)
	elipse(58, 89, 12, 9.4, VERDE)
	rect(53, 80, 63, 86, {"h": 6.0, "t": Terreno.LOSA, "p": Terreno.Pared.MURO})


func preparar_ambiente() -> void:
	ambiente.tinte = Color(0.88, 1.0, 0.86)
	ambiente.niebla = 0.016


func tinte_en(_x: float, _z: float) -> Color:
	return Color(0.82, 0.86, 0.72)


func poblar() -> void:
	entrada(&"bosque", 60.2, 5.4, 0)
	entrada(&"inicio", 60.2, 5.4, 0)
	entrada(&"raiz", 32.4, 73.6, 0)
	anadir(Susurro.nuevo("pantano", ["Mira el agua. Más abajo. Eso que te mira no soy yo.",
		"Una niña sacó una bola de vidrio en la red. Quien la llevaba veía lo que hay debajo, y no lo que flota. A los mayores no les gustó lo que vieron, y la encerraron.",
		"Para no olvidar la cuenta la dejaron tallada en la madera. Bien, y también mal, por si alguien preguntaba. El agua sabe cuál es cuál."]), 60, 13)
	salida(60, 1.2, Vector2(6, 1.4), &"bosque", &"pantano")
	agua(Rect2(-26, -26, 178, 160), Y, Vector2.ZERO, {"verde": 1.0})
	_embarcadero()
	_juncal()
	_oeste()
	_este()
	_sur()
	_estacas()
	_plantas()
	_restos()
	arbolar()
	hierbas(0.6, 0.02)


## Pasarela de tablas entre dos puntos, sin barandas. Con "hueco" le falta un trozo en medio.
func pasarela(a: Vector2, b: Vector2, ancho := 2.6, y := 0.0) -> void:
	var d := b - a
	var largo := d.length()
	var m := Malla.new()
	var n := int(largo / 0.52)
	var w := ancho / 2
	for i in n:
		var z := i * largo / n
		var tuerce := azar.randf_range(-0.12, 0.12)
		m.caja(Vector3(-w + tuerce, -0.1, z + 0.02), Vector3(w + tuerce, 0.06 + azar.randf_range(-0.02, 0.02), z + largo / n - 0.03), Vector2(1.5, 0.27))
	for i in int(largo / 3.4) + 1:
		for l: float in [-1.0, 1.0]:
			var z := minf(largo - 0.1, i * 3.4 + 0.1)
			m.caja(Vector3(l * w - 0.1, -2.0, z - 0.1), Vector3(l * w + 0.1, azar.randf_range(0.2, 0.55), z + 0.1), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	var s := StaticBody3D.new()
	s.collision_layer = Capas.SUELO
	s.collision_mask = 0
	var f := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ancho, 0.4, largo + 0.3)
	f.shape = caja
	f.position = Vector3(0, -0.15, largo / 2)
	s.add_child(f)
	s.add_child(mi)
	s.position = Vector3(a.x, y, a.y)
	s.rotation.y = atan2(d.x, d.y)
	add_child(s)


func _farol(x: float, z: float) -> void:
	poner("entorno/farol_pantano", x, z)


func _seco(x: float, z: float, alto := 5.6) -> void:
	figura("objetos/arbol_seco", alto, x, z, 0.4, {"viento": 0.25})


func _embarcadero() -> void:
	cosa(Cosas.Letrero.nuevo("Poste del embarcadero", ["Juncal, al otro lado. Pregunta por la Regidora.", "La madera está hinchada, como si hubiera pasado años bajo el agua."], "objetos/cartel", 1.6), 63.4, 8.8, "poste embarcadero")
	_farol(56.6, 8.4)
	poner("entorno/barril", 66.4, 11.4)
	poner("entorno/caja", 53.6, 11, 0.3)
	# lo que queda de la pasarela que iba derecha al pueblo
	pasarela(Vector2(60, 17.4), Vector2(60, 21.2), 2.6)
	pasarela(Vector2(61.2, 34.4), Vector2(61.2, 38.8), 2.6)
	var oeste := bueno_es_oeste(Mundo.actual.vida)
	for v: Array in [[VADO_OESTE, oeste], [VADO_ESTE, not oeste]]:
		var ruta := PackedVector3Array()
		var antes: Vector2 = v[0][0]
		for p: Vector2 in v[0]:
			for k in ([1.0] if p == antes else [0.34, 0.67, 1.0]):
				var q := antes.lerp(p, k)
				ruta.append(Vector3(q.x, Y, q.y))
			antes = p
		add_child(Fatuo.nuevo(ruta, v[1], Y))


# ---- Juncal ---------------------------------------------------------------------------------------------

## El pueblo se ahogó una noche entera, y nadie se lo ha dicho. Solo Fermín, que llegó después, sigue vivo.
## Donde hay agua se nota: ellos no se reflejan. Con el farol encendido, no están.
func _juncal() -> void:
	for c: Array in [["cabana", 46.6, 49, &"juncal_1"], ["cabana", 66.6, 46.6, &"juncal_2"], ["casa_abandonada", 55.2, 46, &"juncal_3"]]:
		poner("entorno/" + c[0], c[1], c[2], 0.0, {"id": c[3]})
	for p: Vector2 in [Vector2(53, 49), Vector2(66.4, 57.6), Vector2(52, 58.4)]:
		_farol(p.x, p.y)
	Posada.puerta(self, 44.9, 50.7, &"posada_juncal", "Juncal recibe a todo el mundo.", 2.6)
	figura("objetos/hoguera", 0.95, 49.4, 53.6, 0.55, {"brillo": 1.6})
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.62, 0.3)
	l.light_energy = 2.4
	l.omni_range = 9.0
	l.light_specular = 0.0
	anadir(l, 49.4, 54.2, 1.2)
	poner("entorno/banco", 46.6, 55.6)
	poner("entorno/barril", 72.6, 50.4)
	poner("entorno/caja", 73.6, 51, 0.4, {"guarda_corazon": true})
	poner("entorno/puesto", 72, 55.4)
	cosa(Puesto.nuevo("Un puesto sin nadie", ["pan"], "El pan está puesto en fila, muy recto. No hay nadie. Hay un cuenco para las monedas."), 72, 56.3, "puesto de Juncal")
	var c := Campana.new()
	c.clase = "bronce"
	anadir(c, 60, 48)
	cosa(Cosas.Letrero.nuevo("La campana de Juncal", ["«Para avisar cuando suba el agua.» El badajo está atado con una cinta con el sello de la capital."], ""), 61.6, 48.2, "campana de Juncal")
	var ya := Partida.bandera("juncal_en_paz")
	if not ya:
		_vecino("ubalda", "Ubalda, la Regidora", 1.76, Vector2(58.2, 50.4))
		_vecino("vera", "Vera", 1.3, Vector2(63.4, 50.6))
		_vecino("cosme", "Cosme, el de las redes", 1.8, Vector2(42.2, 53.4), 1.0)
	_vecino("fermin", "Fermín, el barquero", 1.7, Vector2(60.6, 50.4))
	var r := Reflejo.nuevo(load("res://arte/vecinos/fermin_reflejo.png"), 1.8, Y, 0.62)
	add_child(r)
	_refleja["fermin"] = r


func _vecino(ident: String, como: String, alto: float, sitio: Vector2, paseo := 0.0) -> void:
	var v := Vecino.new()
	v.id = ident
	v.nombre = como
	v.modelo = ident
	v.dibujo = load("res://arte/retratos/%s.png" % ident)
	v.alto = alto
	v.paseo = paseo
	anadir(v, sitio.x, sitio.y)
	puntos["vecino " + ident] = v.position
	_gente.append(v)


## Alguien les ha contado la verdad: se van, uno a uno, sin ruido.
func despedir() -> void:
	for v in _gente:
		if v.id != "fermin" and is_instance_valid(v):
			Efectos.polvo(v.global_position + Vector3.UP, 24, 0.7, 0.7, 2.4, Color(0.6, 0.9, 0.9))
			Efectos.destello(v.global_position + Vector3.UP, Color(0.6, 1.0, 0.95), 4.0, 0.9)
			v.queue_free()
	_gente = _gente.filter(func(v: Vecino) -> bool: return v.id == "fermin")
	Sonido.tocar("reina_aire", 0.5)


# ---- Alrededor ------------------------------------------------------------------------------------------

func _oeste() -> void:
	pasarela(Vector2(43.4, 41.8), Vector2(30.6, 26.2), 2.4)
	_farol(29.6, 25.4)
	_seco(17.4, 19.4)
	for p: Vector2 in [Vector2(20.4, 25.6), Vector2(29.4, 18.4)]:
		cosa(Recurso.nuevo("madera", 0.95), p.x, p.y)
	cosa(Cosas.Veta.nueva("hierro"), 16.6, 25.4, "hierro juncos")
	criatura(Babosa, 24, 20, {"grande": true, "charco": true})
	# el barrizal: dos trechos con un mogote en medio
	anadir(Fango.nuevo(Vector2(8.4, 11.4)), 24, 36.4)
	anadir(Fango.nuevo(Vector2(8.4, 11.4)), 24, 55.4)
	cosa(Cosas.Cofre.nuevo("mogote", {"hierro": 3, "cristal": 2}, ["Hierro y cristal, dentro de una bota llena de barro.", "La otra bota asoma un poco más allá. Está puesta."]), 25.6, 45, "cofre mogote")
	# el claro del barro manso
	var manso := Fango.nuevo(Vector2(6.4, 5.4), true)
	manso.manso = true
	manso.destino = &"hondo"
	manso.entrada = &"inicio"
	anadir(manso, 21, 73)
	puntos["barro manso"] = punto(21, 73)
	for p: Vector2 in [Vector2(17, 70.6), Vector2(25.2, 71), Vector2(17.4, 76), Vector2(24.6, 76.2)]:
		figura("objetos/calaveras" if p.x > 24.8 else "objetos/setas", 0.7, p.x, p.y)
	cosa(Cosas.Letrero.nuevo("Cruz de palo", ["«Aquí se echó a dormir mi hermano. No lo busquéis: se le veía contento.»"], "objetos/tumba", 1.1), 21, 68.6, "cruz de palo")
	_seco(31.6, 70, 6.4)
	figura("objetos/raiz", 2.2, 33.6, 71.6, 0.3)
	_seco(14.8, 67.4)
	cosa(Cosas.Veta.nueva("cristal"), 28.4, 77.6, "cristal barro")
	criatura(Tocon, 29.6, 75.6)
	figura("criaturas/tocon", 0.8, 14.8, 74.6, 0.35)


func _este() -> void:
	criatura(Ahogado, 85, 38)
	criatura(Ahogado, 76, 28)
	criatura(Ahogado, 45, 28)
	for p: Vector2 in [Vector2(92.6, 17.6), Vector2(103, 26), Vector2(97.4, 15.8)]:
		_seco(p.x, p.y, 6.0)
	cosa(Recurso.nuevo("plata"), 90.4, 21.4, "plata pantano")
	for p: Vector2 in [Vector2(100.4, 17.6), Vector2(94.8, 26.4)]:
		cosa(Recurso.nuevo("madera", 1.0), p.x, p.y)
	criatura(Babosa, 99, 22, {"grande": true, "charco": false})
	# la calzada que va hacia el centro del mundo, cortada
	for x: float in [107, 113]:
		poner("entorno/farol", x, 20.6) # de hierro: los puso la capital
	figura("objetos/estatua", 2.6, 110, 20.6, 0.5)
	for p: Vector2 in [Vector2(117.4, 20.8), Vector2(118.6, 22), Vector2(117.6, 23.2), Vector2(120, 21.2), Vector2(120.2, 23)]:
		figura("objetos/rocas", azar.randf_range(1.7, 2.4), p.x, p.y, 1.0)
	muro_rompible_cerrado(119, 22)
	cosa(Cosas.Letrero.nuevo("Mojón de la calzada", ["Camino Real. A la capital, tres jornadas.", "La han derrumbado desde el otro lado: las piedras caen hacia aquí."], "objetos/tumba", 1.2), 115.4, 21, "mojón")
	pasarela(Vector2(98, 29.2), Vector2(98, 54.6), 2.6)
	# la orilla sur y su islote
	figura("objetos/hoguera", 0.7, 96, 60)
	poner("entorno/banco", 93.4, 60.6)
	cosa(Cosas.Letrero.nuevo("Campamento abandonado", ["Tres mantas, una olla y un cuaderno mojado.", "«Día 1: el islote está al norte. Día 2: el islote está al sur. Día 3: nos vamos.»"], ""), 97, 61, "campamento abandonado")
	_islote()


# ---- El islote que cambia de sitio ----------------------------------------------------------------------

const HOJAS: Array[Vector2] = [Vector2(93.5, 68.5), Vector2(91.8, 72.4), Vector2(91.6, 76.6), Vector2(94, 80), Vector2(98.4, 80), Vector2(102.8, 78.8),
	Vector2(107.2, 80), Vector2(91.8, 84), Vector2(96.2, 84), Vector2(100.6, 84), Vector2(105, 84), Vector2(94, 88), Vector2(98.4, 88), Vector2(102.8, 88), Vector2(107.2, 88)]
var _caminante: Caminante


## Está vivo. Las hojas llevan hasta él, y son lo único que se pisa cuando se levanta.
func _islote() -> void:
	for p in HOJAS:
		var j := Hoja.new()
		j.position = Vector3(p.x, Y + Hoja.ALTO, p.y)
		add_child(j)
	_caminante = Caminante.new()
	_caminante.en_paz = Partida.bandera("caminante_pantano")
	_caminante.position = Vector3(103, Y, 73.6)
	add_child(_caminante)
	puntos["islote"] = Vector3(103, 0.4, 73.6)
	# lo llevaba escondido entre las raíces: solo lo enseña cuando ya no le duele nada
	var c := Cosas.Cofre.nuevo("islote", {"cristal": 3, "esencia": 2}, ["Cristal y almas. El cofre está atado a una raíz, para que no se resbale."])
	c.position = Vector3(-0.9, CuerpoCaminante.altura(-0.9, -0.9) - 0.05, -0.9)
	_caminante.cuerpo.lomo.add_child(c)
	puntos["cofre islote"] = Vector3(102.1, 0.4, 72.7)
	if _caminante.en_paz:
		return
	c.visible = false
	c.process_mode = Node.PROCESS_MODE_DISABLED # escondido tampoco estorba
	_caminante.derrotada.connect(func(_c: Criatura) -> void:
		Partida.marcar("caminante_pantano")
		Remate.crecer("caminante_pantano")
		c.visible = true
		c.process_mode = Node.PROCESS_MODE_INHERIT)


## Si la hoja de la que se cayó ya no está, a la más cercana que aguante.
func vuelta(segura: Transform3D) -> Transform3D:
	if not is_instance_valid(_caminante) or not _caminante.despierta():
		return segura
	var p := segura.origin
	var mejor: Hoja
	for j: Hoja in get_tree().get_nodes_in_group(&"hojas"):
		if j.debajo(p, 0.3) and j.firme():
			return segura
		if j.firme() and (not mejor or j.global_position.distance_to(p) < mejor.global_position.distance_to(p)):
			mejor = j
	if not mejor or suelo(p.x, p.z) > Y:
		return segura
	return Transform3D(Basis(), mejor.global_position + Vector3.UP * 0.05)


# ---- Las estacas: la cuenta está tallada dos veces, y la que miente no se refleja --------------------------

const SIGNOS := ["pez", "garza", "luna"]
const ESTACAS := [[Vector2(36.4, 36), "pez", "junto a la pasarela del oeste"], [Vector2(112, 24.9), "pez", "junto a la calzada"],
	[Vector2(96.2, 40), "garza", "junto a la pasarela larga"], [Vector2(56, 62.7), "garza", "detrás de Juncal"],
	[Vector2(58.1, 19.6), "luna", "junto al embarcadero"], [Vector2(30, 29.1), "luna", "junto a los juncos"]]
var _ruedas: Array[Estacas.Rueda] = []
var _jaula: Estacas.Jaula


## Las seis cuentas de esta vida, en el orden de ESTACAS: [muescas, dice la verdad].
static func cuentas(vida: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = vida * 977 + 5
	var s := []
	for i in 3:
		var buena := r.randi_range(1, 5)
		var mala := (buena + r.randi_range(0, 3)) % 5 + 1
		s.append_array([[buena, true], [mala, false]] if r.randi() % 2 == 0 else [[mala, false], [buena, true]])
	return s


func _estacas() -> void:
	var c := cuentas(Mundo.actual.vida)
	for i in 6:
		var e := Estacas.Estaca.nueva(ESTACAS[i][1], ESTACAS[i][2], c[i][0], c[i][1], Y)
		var p: Vector2 = ESTACAS[i][0]
		e.position = Vector3(p.x, Y, p.y)
		puntos["estaca " + ESTACAS[i][2]] = Vector3(p.x, 0.0, p.y)
		add_child(e)
	_jaula = Estacas.Jaula.new()
	anadir(_jaula, 103, 58.4)
	var ojo := Cosas.Hallazgo.nuevo("ojo", "objetos/flotador", func() -> void:
		Sonido.tocar("aprender")
		Juego.conversar("Flotador de vidrio", ["Una bola de vidrio verde, de las que cuelgan de las redes. Dentro hay agua, y no se mueve aunque la agites.",
			"Al mirar el pantano a través de ella, el fondo deja de estar oscuro."]))
	ojo.position = punto(103, 58.4) + Vector3.UP * 0.75
	add_child(ojo)
	_jaula.dentro = ojo
	_jaula.abrir(Partida.bandera("estacas"), true)
	for i in 3:
		var r := Estacas.Rueda.new()
		r.signo = SIGNOS[i]
		cosa(r, 100.6 + i * 1.7, 62.2, "rueda " + SIGNOS[i])
		_ruedas.append(r)
	cosa(Piezas.Tirador.nuevo(_probar), 99.4, 59.6, "palanca de la jaula")


func _probar() -> void:
	if Partida.bandera("estacas"):
		return
	var c := cuentas(Mundo.actual.vida)
	for i in 3:
		var buena: int = c[i * 2][0] if c[i * 2][1] else c[i * 2 + 1][0]
		if _ruedas[i].cuenta != buena:
			Sonido.tocar("eco_sordo", 0.8)
			for r in _ruedas:
				r.poner(0)
			return
	Partida.marcar("estacas")
	_jaula.abrir(true)


## Pared que no se ve, detrás de las piedras: por ahora la calzada acaba aquí.
func muro_rompible_cerrado(x: float, z: float) -> void:
	var s := StaticBody3D.new()
	s.collision_layer = Capas.SOLIDO
	s.collision_mask = 0
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.0, 6, 5)
	f.shape = b
	s.add_child(f)
	anadir(s, x, z, 2.0)


func _sur() -> void:
	# el islote de en medio: lo que el agua dejó allí es de alguien del pueblo
	figura("objetos/arbol_seco", 2.6, 64.0, 69.4, 0.2)
	cosa(Cosas.Hallazgo.nuevo("zapato", "objetos/zapato", func() -> void:
		Juego.conversar("Zapato de niña", ["Un zapato rojo muy pequeño, enganchado en una rama.", "Está mojado, pero hace días que aquí no llega el agua. Alguien lo estará echando en falta."])), 62.6, 70.5, "zapato")
	miradores.append(Rect2(53, 80, 10, 6))
	escalera(58, 94.4, 3.0, 6.0, 0.0, 0.42)
	for x: float in [53.8, 62.2]:
		bloque(x, 6.8, 80.6, Vector3(1.4, 1.6, 1.2), "muro", "losa", 0.3)
	for x: float in [56, 58, 60]:
		bloque(x, 6.3, 80.4, Vector3(1.0, 0.6, 0.6))
	cosa(Cosas.Cofre.nuevo("torre", {"traje": "guarda"}, ["El uniforme azul de un guarda, con sus hombreras, y un catalejo sin lente.", "Es exactamente de tu talla. Puedes cambiarte de ropa desde el inventario."]), 61, 83.4, "cofre torre")
	cosa(Cosas.Letrero.nuevo("Pretil de la torre", ["«Desde aquí vi abrir las compuertas. Allí no llovía.»"], ""), 57, 81.8, "pretil")
	# la capital, lejísimos
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(25, 10.1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.72                          # la distancia la aclara
	m.albedo_texture = load("res://arte/cielo/capital.png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(87, 11.0, -12)       # al nordeste, como en el mapamundi; la cámara no ve más allá de 120 m
	mi.rotation.y = -0.3
	add_child(mi)


func _plantas() -> void:
	var j := monton("juncos", 2.4, 0.5, false)
	var pasto := monton("pasto", 1.15, 0.45, false)
	var n := monton("nenufar", 0.5, 0.0, false)
	for i in 900:
		var x := azar.randf_range(4, 122)
		var z := azar.randf_range(4, 104)
		if terreno.h(x, z) > -1.0:
			continue
		var orilla := 9.0
		var honda := true
		for d: Vector2 in [Vector2(1.4, 0), Vector2(-1.4, 0), Vector2(0, 1.4), Vector2(0, -1.4)]:
			var h := terreno.h(x + d.x, z + d.y)
			honda = honda and h < -1.0
			if h > -0.1:
				orilla = 1.4
		if orilla < 2.0 and azar.randf() < 0.75:
			# un pelo sobre el agua: si la tocan, la espuma dibuja una raya recta al pie
			j.poner(Vector3(x, Y + 0.05, z), azar.randf_range(0.6, 1.0), 0.0, azar.randf() < 0.5)
		elif honda and azar.randf() < 0.5: # los nenúfares solo crecen donde cubre
			n.poner(Vector3(x, Y, z), azar.randf_range(0.8, 1.3), 0.0, azar.randf() < 0.5)
	var suerte := RandomNumberGenerator.new() # aparte, para no mover lo que se reparte después
	suerte.seed = 41
	for i in 1500: # espigas en el borde de las islas
		var x := suerte.randf_range(4, 122)
		var z := suerte.randf_range(4, 104)
		if absf(terreno.h(x, z)) > 0.1 or terreno.t(x, z) != Terreno.HIERBA or not libre(x, z):
			continue
		if [Vector2(1.6, 0), Vector2(-1.6, 0), Vector2(0, 1.6), Vector2(0, -1.6)].any(func(d: Vector2) -> bool: return terreno.h(x + d.x, z + d.y) < -1.0):
			pasto.poner(Vector3(x, 0, z), suerte.randf_range(0.7, 1.1), 0.0, suerte.randf() < 0.5)


## Lo que flota o se hunde alrededor de las islas. Todo en agua honda y lejos de los vados, de las hojas y de las estacas.
func _restos() -> void:
	for r: Array in [["palafito", 4.6, 32.4, 52, 0.7, -0.6], ["palafito", 4.6, 84.6, 53.4, -0.6, -0.7], ["palafito", 4.6, 43.6, 67.6, 2.6, -0.9],
			["barca", 1.1, 71.8, 11.6, 0.5, -0.16], ["barca", 1.1, 67.4, 64.2, -0.35, -0.16], ["barca", 1.1, 88.2, 63.6, 1.9, -0.45],
			["amarre", 1.5, 70.2, 13.2, 0.0, 0.0], ["amarre", 1.5, 65.0, 62.8, 2.0, 0.0], ["amarre", 1.5, 36.6, 48.4, 1.0, 0.0]]:
		var f := figura("objetos/" + r[0], r[1], r[2], r[3], 0.3)
		f.position.y = Y + r[5]
		f.rotation.y = r[4]
		if r[0] == "barca": # escorada, como quedó
			f.rotation.z = 0.06
	for p: Vector2 in [Vector2(37.6, 17), Vector2(82, 15.6), Vector2(13, 33), Vector2(35.6, 63), Vector2(72.6, 73), Vector2(41, 82), Vector2(82, 70), Vector2(108, 45), Vector2(13.4, 90)]:
		figura("objetos/mangle", 6.4, p.x, p.y, 0.6, {"viento": 0.3}).position.y = Y - 0.12
	for p: Vector3 in [Vector3(17.2, 23.6, 0.4), Vector3(30.8, 66.4, 2.0), Vector3(105.6, 26.2, 1.1), Vector3(65.6, 93, 3.0)]:
		figura("objetos/tronco_hueco", 2.2, p.x, p.y, 0.5).rotation.y = p.z


func _process(delta: float) -> void:
	super(delta)
	for v in _gente:
		if not is_instance_valid(v):
			continue
		if v.id == "fermin":
			_refleja.fermin.seguir(v.global_position + Vector3(0, 0, 0.5), 1.0 if v.visible else 0.0)
		elif not v._huye:
			v.visible = Farol.alumbra(v.global_position) < 0.3
