class_name Cementerio
extends ZonaMapa
## El cementerio, al sur de Robleda: la colina de la cripta con su fachada, las tumbas a los lados de la calle de losas
## y la tapia. Se llega por el camino del pueblo; por la verja se entra en la cripta.

const HIERBA := Terreno.HIERBA
const TIERRA := Terreno.TIERRA
const LOSA := Terreno.LOSA
const NATURAL := Terreno.Pared.NATURAL


func _init() -> void:
	id = &"cementerio"
	nombre = "Cementerio de Robleda"


func trazar() -> void:
	terreno.preparar(Vector2(-50, 12), 62, 38, 0.0, HIERBA)
	var fuera := {"s": 1, "p": NATURAL}
	rect(-50, 12, 12, 50, fuera)
	# --- el camino que viene del pueblo
	camino([Vector2(0, 10), Vector2(0, 33), Vector2(-12, 33)], 5.4, {"s": 0})
	camino([Vector2(0, 10), Vector2(0, 33), Vector2(-12, 33)], 3.4, {"t": TIERRA})
	# --- la colina de la cripta
	rect(-44, 14, -18, 22, {"s": 0, "h": 2.4, "p": NATURAL})
	rect(-18, 15, -12, 22, {"s": 0})
	# --- el campo de tumbas
	rect(-44, 22, -12, 42, {"s": 0})
	rect(-31, 22, -26, 41, {"t": LOSA})
	rect(-43, 32, -12, 34, {"t": TIERRA})
	camino([Vector2(-14.6, 33), Vector2(-14.6, 18)], 2.4, {"t": TIERRA})   # a la subida de la colina


func poblar() -> void:
	_tumbas()
	_tapia()
	_vecino("ines", "Inés", "ines", 1.65, Vector2(-18.4, 29.2), 1.0, true)
	arbolar()
	hierbas(0.8, 0.02)
	entrada(&"inicio", 0, 17, 0)
	entrada(&"robleda", 0, 17, 0)
	entrada(&"cripta", -28.5, 25, 0)
	salida(0, 13, Vector2(6, 1.6), &"robleda", &"cementerio")


## La tapia baja, con su puerta al este. Al sur es más baja: si no, taparía a quien pasa.
func _tapia() -> void:
	for t: Array in [[-12.2, 26.7, 0.6, 9.4], [-12.2, 38.6, 0.6, 7.6]]:
		bloque(t[0], 1.3, t[1], Vector3(t[2], 1.4, t[3]), "muro", "losa", 0.2)
	bloque(-28.1, 0.6, 42.3, Vector3(32.4, 0.7, 0.6), "muro", "losa", 0.2)
	bloque(-44.2, 1.3, 32.2, Vector3(0.6, 1.4, 20.4), "muro", "losa", 0.2)
	for z: float in [31.2, 34.8]:
		bloque(-12.2, 2.9, z, Vector3(1.1, 3.0, 1.1), "muro", "losa", 0.3)
	rampa(-14.4, 18.4, 3.0, 2.4, 3.6, PI / 2)
	# los árboles sueltos se pueden talar
	for p: Vector2 in [Vector2(-42.4, 24.6), Vector2(-15.4, 40.2), Vector2(-42.2, 39.6), Vector2(-24.4, 16)]:
		cosa(Recurso.nuevo("madera", 0.95), p.x, p.y)


func _tumbas() -> void:
	# fachada de la cripta, en la cara sur de la colina
	bloque(-28.5, 6.4, 21.6, Vector3(9.0, 6.4, 1.6), "muro", "losa", 0.34)
	bloque(-28.5, 7.4, 21.7, Vector3(4.6, 1.0, 1.8), "muro", "losa", 0.3)
	bloque(-32.4, 5.2, 23.0, Vector3(1.4, 5.2, 1.6), "muro", "losa", 0.3)
	bloque(-24.6, 5.2, 23.0, Vector3(1.4, 5.2, 1.6), "muro", "losa", 0.3)
	bloque(-28.5, 0.3, 23.4, Vector3(6.4, 0.3, 2.2), "borde", "losa")
	anadir(Pasos.Verja.nueva("cripta", 4.0), -28.5, 22.6)
	salida(-28.5, 23.0, Vector2(3.0, 1.0), &"cripta", &"robleda")
	var fondo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 3.4)
	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.disable_fog = true
	negro.albedo_color = Color(0.02, 0.015, 0.04)
	q.material = negro
	fondo.mesh = q
	fondo.position = Vector3(-28.5, 1.9, 22.46)
	add_child(fondo)
	for x: float in [-31.2, -25.8]:
		figura("objetos/antorcha", 1.5, x, 24.2, 0.2, {"brillo": 1.6}).position.y += 0.3 # sobre el escalón
		_fuego(x, 24.3, 1.7)
	figura("objetos/estatua", 2.6, -33.6, 25.2, 0.5)
	figura("objetos/estatua", 2.6, -23.4, 25.2, 0.5)
	if not Partida.bandera("verja_cripta"):
		cosa(Cosas.Letrero.nuevo("Verja de la cripta", ["La verja no cede. No tiene cerradura: por este lado.", "Alguien ha tallado en el dintel: «Aquí duerme la que nadie supo despedir»."], ""), -28.5, 23.9, "cripta")
	var filas := [[-38, 27], [-35, 27.4], [-22, 27.2], [-19, 27], [-38.4, 31], [-35.2, 31.2], [-21.8, 31], [-18.8, 31.4], [-38, 35], [-34.8, 35], [-22, 35.2], [-18.6, 35],
		[-38.2, 39], [-35, 38.8], [-22, 39], [-18.8, 39.2], [-41.2, 27.2], [-41, 31], [-41.4, 35.2], [-15.8, 35.2]]
	for f: Array in filas:
		figura("objetos/tumba", 1.25, f[0], f[1], 0.42)
	cosa(Cosas.Letrero.nuevo("Lápida", ["«%s». La fecha está borrada. La piedra parece recién tallada." % (Partida.nombre if Partida.nombre != "" else "Aquí yace nadie")], ""), -38, 35.7, "lápida")
	cosa(Cosas.Letrero.nuevo("Lápida", ["«Barrió esta plaza setenta años. Descanse.»"], ""), -21.8, 31.7)
	figura("objetos/calaveras", 0.7, -40, 24.6)
	figura("objetos/ataud_abierto", 1.6, -16.6, 24.4, 0.5)
	entrada(&"ataud", -16.6, 26.4, 0)
	cosa(Pasos.Bajada.nueva("Mirar dentro del ataúd", &"cripta", &"ataud"), -16.6, 25.4, "ataúd")
	var oculto := Cosas.Cofre.nuevo("tumba", {"cristal": 2, "esencia": 1}, ["Dos cristales y un alma, envueltos en un velo de novia."])
	oculto.add_child(Mentiras.SoloConFarol.new())
	cosa(oculto, -32.5, 18.6, "cofre oculto")
	for p: Vector2 in [Vector2(-32, 29), Vector2(-25, 36), Vector2(-10.4, 30.8), Vector2(2.4, 27)]:
		poner("entorno/farol", p.x, p.y)
	poner("entorno/banco", -16.4, 28.2)
	cosa(TratoLadron.Cascabel.new(), -36.5, 35.9, "cascabel")
	# arriba de la colina
	cosa(Cosas.Veta.nueva("hierro"), -20.5, 19.6, "hierro colina")
	figura("objetos/tumba", 1.5, -29, 17.6, 0.45)
	cosa(Cosas.Letrero.nuevo("Tumba sin nombre", ["Solo hay cuatro marcas talladas: un sol, una luna, una rosa y una corona.", "Una mano las ha tocado tanto que casi no se ven."], ""), -29, 18.4, "tumba sin nombre")
	_noche_pendiente = true


var _noche_pendiente := false
var _aparicion: Figura


func _fuego(x: float, z: float, y: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.6, 0.28)
	l.light_energy = 2.0
	l.omni_range = 7.0
	l.light_specular = 0.0
	anadir(l, x, z, y)


func _process(delta: float) -> void:
	super(delta)
	if _noche_pendiente and Ambiente.es_de_noche() and is_instance_valid(Juego.heroe) and Juego.heroe.global_position.distance_to(Vector3(-28, 0, 30)) > 20.0:
		_noche_pendiente = false
		criatura(Esqueleto, -34, 29)
		criatura(Esqueleto, -21, 33)
	_aparecer(delta)


## La música del pueblo dormido, también de día.
func musica() -> String:
	return "robleda_noche"


## De noche, a veces, hay alguien quieto delante de la cripta. Si te acercas, no hay nadie.
func _aparecer(delta: float) -> void:
	if not is_instance_valid(Juego.heroe):
		return
	var p := Juego.heroe.global_position
	var d := p.distance_to(Vector3(-28.5, 0.3, 24.6))
	if not _aparicion:
		if Ambiente.es_de_noche() and d > 9.0 and d < 26.0 and fmod(Partida.hora * 50.0, 2.0) < 1.0:
			_aparicion = figura("objetos/reina_quieta", 2.5, -28.5, 24.6)
			_aparicion.position.y = 0.3
	elif d < 6.5 or not Ambiente.es_de_noche():
		Efectos.polvo(_aparicion.global_position + Vector3.UP, 26, 0.8, 0.8, 1.5, Color(0.5, 0.55, 0.9))
		Sonido.tocar("esquiva", 0.6)
		_aparicion.queue_free()
		_aparicion = null
		Partida.hora = maxf(Partida.hora, 0.0)
