class_name Robleda
extends ZonaMapa
## El pueblo entero: la plaza de siempre (se saca de escenas/zonas/plaza_robleda.tscn) y todo lo que la rodea.
## Terraza norte a 2,4 m con su muralla, barrio viejo al oeste, cementerio al suroeste, forja y huertas al este.

const E := Terreno.EMPEDRADO
const HIERBA := Terreno.HIERBA
const TIERRA := Terreno.TIERRA
const LOSA := Terreno.LOSA
const MURO := Terreno.Pared.MURO
const NATURAL := Terreno.Pared.NATURAL
const ARENA_BESTIA := Rect2(-14.4, -9.2, 28.8, 20.8)
const FORJA := Vector2(30, 1)
const CASAS := [Vector2(-5.4, -8.4), Vector2(26.6, 3.6), Vector2(3.7, -8.6), Vector2(-20, 10), Vector2(-31, -6), Vector2(39, 14), Vector2(-28, 7), Vector2(18, 22)]

var _bestia: Bestia
var _lejos := 0.0


func _init() -> void:
	id = &"robleda"
	nombre = "Robleda"


func trazar() -> void:
	terreno.suave = false
	terreno.preparar(Vector2(-48, -46), 112, 94, 0.0, HIERBA)
	var alto := {"h": 2.4, "p": MURO}
	rect(-48, -46, 64, -3, alto)
	# --- la plaza
	rect(-22, -3, -9, 4, {"h": 1.2, "p": MURO, "t": E})
	rect(-13, -3, 15, 13, {"t": E})
	rect(-9, -3, -8, 4, {"h": 0.0})
	rect(-18, -13, 17, -3, {"t": E})
	rect(-22, 4, -13, 12, {"t": TIERRA})
	# --- barrio viejo, al oeste
	rect(-46, -3, -22, 14, {"h": 1.2, "p": MURO})
	rect(-44, 3, -22, 6, {"t": E})
	camino([Vector2(-31, 4), Vector2(-31, 9), Vector2(-36, 9)], 2.4, {"t": TIERRA})
	rect(-46, -11, -18, -9, {"t": TIERRA})
	rect(-32, -12, -30, -11, {"t": TIERRA})
	camino([Vector2(-24.6, -18), Vector2(-24.6, -10)], 2.2, {"t": TIERRA})   # a la escalera de la muralla
	# --- colina de la cripta y cementerio
	rect(-42, 14, -18, 22, {"h": 2.4, "p": NATURAL})
	rect(-42, 22, -14, 38, {"t": TIERRA})
	rect(-31, 22, -26, 36, {"t": LOSA})
	camino([Vector2(-14, 31), Vector2(0, 31)], 3.0, {"t": TIERRA})
	# --- camino del sur
	rect(-2, 13, 2, 33, {"t": E})
	rect(-3, 28, 4, 34, {"t": E})
	# --- camino del este, forja y huertas
	rect(15, 4, 64, 8, {"t": E})
	rect(22, 0, 36, 5, {"t": E})
	camino([Vector2(20, 8), Vector2(20, 26), Vector2(34, 26)], 2.6, {"t": TIERRA})
	camino([Vector2(2, 24), Vector2(20, 24)], 2.6, {"t": TIERRA})
	camino([Vector2(48, 8), Vector2(48, 25), Vector2(41.6, 25.2), Vector2(34, 26)], 2.4, {"t": TIERRA}) # rodea el almacén
	elipse(44, 31, 8, 5, {"h": -1.4, "p": NATURAL, "t": TIERRA})
	rect(43, 31, 45, 33, {"h": 0.0, "t": HIERBA})
	# --- rincón tapiado en el muro de la terraza
	rect(41, -7, 45, -3, {"h": 0.0, "t": TIERRA})
	# --- terraza este: el mirador
	rect(17, -9, 52, -6, {"t": TIERRA})
	# --- muralla por la que se camina
	rect(-46, -26, 54, -24, {"h": 6.0, "p": MURO, "t": LOSA})
	rect(-1, -26, 1, -24, {"h": 2.4, "t": E})
	rect(-1, -36, 1, -13, {"t": E})
	rect(-4, -33, 4, -26, {"t": TIERRA})
	rect(54, -26, 57, 3, {"h": 6.0, "p": MURO, "t": LOSA})
	rect(54, 9, 57, 40, {"h": 2.4, "p": MURO, "t": LOSA})
	# al sur de la puerta la muralla está desmochada: si no, taparía a quien pasa
	rect(54, 3, 57, 9, {"h": 0.0, "t": E})
	# --- espesura alrededor
	var fuera := {"s": 1, "p": NATURAL}
	rect(-48, -46, -5, -26, {"s": 1, "p": NATURAL, "h": 0.0})  # fuera de la muralla el bosque queda abajo
	rect(5, -46, 64, -26, {"s": 1, "p": NATURAL, "h": 0.0})
	rect(-5, -46, 5, -26, fuera)
	rect(-4, -33, 4, -26, {"s": 0})
	rect(-4, -46, 4, -33, fuera)
	rect(-48, -26, -46, 48, fuera)
	rect(-48, 38, 64, 48, fuera)
	rect(-46, 14, -42, 38, fuera)
	rect(-46, 28, -41, 38, fuera)
	rect(-14, 14, -8, 28, fuera)
	rect(-14, 35, -3, 38, fuera)
	rect(4, 29, 30, 38, fuera)
	rect(57, -46, 64, 2, fuera)
	rect(57, 10, 64, 48, fuera)
	elipse(-9, 20, 5, 6, fuera)
	elipse(9, 19, 3.4, 3.4, fuera)
	elipse(52.4, 14.4, 2.4, 4.6, fuera)
	elipse(25.4, 17.4, 2.7, 2.6, fuera)  # sin llegar a los puestos
	elipse(-40, -19.4, 5, 3.0, fuera)
	elipse(24, -19, 5, 3.5, fuera)
	elipse(46, -17, 5, 4, fuera)
	# lo que no debe tapar un muro alto se deja libre
	rect(54, -26, 57, 40, {"s": 0})


func poblar() -> void:
	_plaza()
	_norte()
	_oeste()
	_cementerio()
	_este()
	_defensa()
	_vecinos()
	arbolar()
	hierbas(0.8, 0.02)
	entrada(&"inicio", 0, 26)
	entrada(&"portada", 2.5, 14, PI)
	entrada(&"bosque", 59, 6, -PI / 2)
	entrada(&"cripta", -28.5, 25, 0)
	entrada(&"pozo", 8.2, -5.4, 0)
	entrada(&"desague", 53, 32.4, -PI / 2)
	salida(63, 6, Vector2(1.6, 6), &"bosque", &"robleda")


## Se aprovecha la plaza ya hecha: sus casas, su escalera, sus muros que se rompen y su bestia.
func _plaza() -> void:
	var vieja: Node3D = load("res://escenas/zonas/plaza_robleda.tscn").instantiate()
	for grupo: String in ["Terreno", "Edificios", "Rompibles"]:
		var g := vieja.get_node(grupo)
		for n in g.get_children():
			if n.name in [&"PlazaBaja", &"TerrazaAlta", &"TerrazaMedia", &"Muralla", &"Hierba", &"Cartel", &"MuroCaido"]:
				continue
			g.remove_child(n)
			n.owner = null
			add_child(n)
	_bestia = vieja.get_node("Bestia") if vieja.has_node("Bestia") else vieja.find_children("*", "Bestia", true, false)[0]
	_bestia.get_parent().remove_child(_bestia)
	_bestia.owner = null
	vieja.free()
	if Partida.bandera("bestia_plaza"):
		_bestia.free()
		_bestia = null
	else:
		add_child(_bestia)
		_bestia.collision_mask |= Capas.ARENA
		_cercar()
	Posada.puerta(self, -6.9, -9.3, &"posada", "El Jarro Torcido.", -2.4)
	cosa(Pasos.Bajada.nueva("Asomarse al pozo", &"cripta", &"pozo", Farol.encendido, "Inscripción del pozo", ["«Quien apague las luces en el orden en que la traicionaron, la dejará descansar.»", "Del fondo sube un aire frío. Sin luz no ves nada ahí abajo."]), 8.2, -6.2, "pozo")
	cosa(Cosas.Letrero.nuevo("Poste del camino", ["Sur: el cementerio y la cripta de la Reina.", "Este: el Bosque de las Campanas."]), 3.4, 13.6, "poste sur")


## En la pantalla de título solo están el héroe y su pueblo: sin criaturas ni trastos entre él y las casas.
func despejar_para_el_titulo() -> void:
	for n in find_children("*", "Node3D", true, false):
		var delante: bool = n is Criatura
		if n is RigidBody3D or n is EstructuraRompible or n is Recurso or n is Interactivo:
			var p: Vector3 = n.global_position
			delante = absf(p.x) < 13.0 and p.z > 1.5 and p.z < 27.0
		if delante:
			n.queue_free()


func _cercar() -> void:
	var a := ARENA_BESTIA
	var c := a.get_center()
	for q: Array in [[Vector3(a.position.x - 0.5, 4, c.y), Vector3(1, 12, a.size.y + 2)], [Vector3(a.end.x + 0.5, 4, c.y), Vector3(1, 12, a.size.y + 2)],
			[Vector3(c.x, 4, a.position.y - 0.5), Vector3(a.size.x + 2, 12, 1)], [Vector3(c.x, 4, a.end.y + 0.5), Vector3(a.size.x + 2, 12, 1)]]:
		var s := StaticBody3D.new()
		s.collision_layer = Capas.ARENA
		s.collision_mask = 0
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q[1]
		f.shape = b
		s.add_child(f)
		s.position = q[0]
		add_child(s)


func dentro(p: Vector3, margen := 0.0) -> Vector3:
	var m := ARENA_BESTIA.grow(-margen)
	return Vector3(clampf(p.x, m.position.x, m.end.x), p.y, clampf(p.z, m.position.y, m.end.y))


func _norte() -> void:
	miradores.append(Rect2(41, -26, 13, 2.4))
	miradores.append(Rect2(-46, -26, 11, 2.4))
	# almenas y torres
	for i in 30:
		var x := -44.5 + i * 3.4
		if absf(x) > 1.8:
			bloque(x, 6.8, -25.7, Vector3(1.5, 0.8, 0.5))
	for x: float in [-3.4, 3.4]:
		bloque(x, 7.6, -25.65, Vector3(1.0, 1.6, 0.7), "muro", "losa", 0.3)
	bloque(-45.5, 9.5, -25.2, Vector3(3.4, 7.5, 3.4), "muro", "losa", 0.34)
	bloque(55.5, 9.5, -25.2, Vector3(3.4, 7.5, 3.4), "muro", "losa", 0.34)
	escalera(-24.6, -18.5, 2.4, 3.6, 0.0, 0.46)
	cosa(Cosas.Escala.nueva("muralla", Vector3(29.8, 6.0, -24.5), Vector3(29.8, 2.4, -23.0)), 29.8, -24.5)
	cosa(Cosas.Cofre.nuevo("muralla", {"corazon": 1}, ["Dentro hay un corazón de cristal que late como el tuyo.", "Te sientes más entero."]), 50, -24.8, "cofre muralla")
	figura("objetos/estandarte", 2.6, -6.5, -23.5)
	figura("objetos/estandarte", 2.6, 6.5, -23.5)
	# el derrumbe del camino del norte
	for p: Vector3 in [Vector3(-2.6, 0, -31.5), Vector3(-0.8, 0, -31.8), Vector3(1.2, 0, -31.4), Vector3(2.9, 0, -31.8), Vector3(-1.7, 0, -30.6), Vector3(0.4, 0, -30.5), Vector3(2.2, 0, -30.7)]:
		figura("objetos/rocas", azar.randf_range(1.6, 2.4), p.x, p.z, 1.0)
	cosa(Cosas.Letrero.nuevo("Poste del camino", ["Norte: las montañas. Camino cortado por un derrumbe.", "A la capital no se va por aquí. El Camino Real sale del pantano, hacia el este."]), 2.6, -27.6, "poste norte")
	_casa("cabana", -31, -14, &"casa_norte_1")
	_casa("cabana", 19, -13, &"casa_norte_2")
	_casa("casa_abandonada", 34, -13, &"casa_norte_3")
	for p: Vector2 in [Vector2(-22, -10.4), Vector2(16.5, -9.6), Vector2(-1.8, -14.5), Vector2(1.8, -22.8), Vector2(28.5, -9.6)]:
		poner("entorno/farol", p.x, p.y)
	poner("entorno/banco", 46, -5)
	cosa(Cosas.Veta.nueva("hierro"), 50.5, -21.5, "hierro mirador")
	cosa(Cosas.Veta.nueva("cristal"), -43, -23, "cristal muralla")
	# los árboles sueltos se pueden talar
	for p: Vector2 in [Vector2(-38.6, -14), Vector2(-10, -20.5), Vector2(11.5, -20.5), Vector2(-44, -10), Vector2(40, -19.8), Vector2(15.6, -21)]:
		cosa(Recurso.nuevo("madera", 1.0), p.x, p.y)


func _casa(que: String, x: float, z: float, ident: StringName) -> void:
	poner("entorno/" + que, x, z, 0.0, {"id": ident})


func _oeste() -> void:
	_casa("casa_abandonada", -41, 2, &"casa_oeste_1")
	_casa("cabana", -29, 1.5, &"casa_oeste_2")
	# bajada del barrio viejo hacia el camino de la plaza y subida a la terraza norte
	escalera(-20.16, 9.0, 3.4, 1.2, PI / 2, 0.46)
	rampa(-37, 11, 3.0, 1.2, 3.0, PI)
	muro_rompible(-39, 6.6, Vector3i(6, 5, 1), 0.2, 0.5, 21)
	muro_rompible(-43.6, 8.6, Vector3i(5, 6, 1), PI / 2, 0.4, 22)
	cosa(Cosas.Cofre.nuevo("plaza", {"corazon": 1}, ["Dentro hay un corazón de cristal que late como el tuyo.", "Te sientes más entero."], true), -44.4, 11.6, "cofre viejo")
	poner("entorno/barril", -26.6, 2.4)
	poner("entorno/caja", -25.6, 2.2)
	poner("entorno/caja", -33.4, 8.0, 0.4, {"guarda_corazon": true})
	for p: Vector2 in [Vector2(-34.6, 3.0), Vector2(-24, 7.4)]:
		poner("entorno/farol", p.x, p.y)
	# los árboles sueltos se pueden talar
	for p: Vector2 in [Vector2(-23.4, 12.4), Vector2(-44.6, -1.2), Vector2(-33, 12.4)]:
		cosa(Recurso.nuevo("madera", 0.95), p.x, p.y)


func _cementerio() -> void:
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
	var filas := [[-38, 27], [-35, 27.4], [-22, 27.2], [-19, 27], [-38.4, 31], [-35.2, 31.2], [-21.8, 31], [-18.8, 31.4], [-38, 35], [-34.8, 35], [-22, 35.2], [-18.6, 35]]
	var n := 0
	for f: Array in filas:
		figura("objetos/tumba", 1.25, f[0], f[1], 0.42)
		n += 1
	cosa(Cosas.Letrero.nuevo("Lápida", ["«%s». La fecha está borrada. La piedra parece recién tallada." % (Partida.nombre if Partida.nombre != "" else "Aquí yace nadie")], ""), -38, 35.7, "lápida")
	cosa(Cosas.Letrero.nuevo("Lápida", ["«Barrió esta plaza setenta años. Descanse.»"], ""), -21.8, 31.7)
	figura("objetos/calaveras", 0.7, -40, 24.6)
	figura("objetos/ataud_abierto", 1.6, -16.6, 24.4, 0.5)
	entrada(&"ataud", -16.6, 26.4, 0)
	cosa(Pasos.Bajada.nueva("Mirar dentro del ataúd", &"cripta", &"ataud"), -16.6, 25.4, "ataúd")
	var oculto := Cosas.Cofre.nuevo("tumba", {"cristal": 2, "esencia": 1}, ["Dos cristales y un alma, envueltos en un velo de novia."])
	oculto.add_child(Mentiras.SoloConFarol.new())
	cosa(oculto, -32.5, 18.6, "cofre oculto")
	poner("entorno/farol", -13, 29)
	poner("entorno/farol", -24.6, 33.4)
	# arriba de la colina
	cosa(Cosas.Veta.nueva("hierro"), -20.5, 19.6, "hierro colina")
	figura("objetos/tumba", 1.5, -29, 17.6, 0.45)
	cosa(Cosas.Letrero.nuevo("Tumba sin nombre", ["Solo hay cuatro marcas talladas: un sol, una luna, una rosa y una corona.", "Una mano las ha tocado tanto que casi no se ven."], ""), -29, 18.4, "tumba sin nombre")
	if Ambiente.es_de_noche():
		criatura(Esqueleto, -34, 29)
		criatura(Esqueleto, -21, 33)
	else:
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


func _este() -> void:
	add_child(Forja.new().en(punto(FORJA.x, FORJA.y)))
	_casa("cabana", 31, 22.0, &"casa_este_1")
	_almacen(43.6, 22.4)
	# puerta del bosque
	for z: float in [2.2, 9.8]:
		var alto := 7.6 if z < 5.0 else 3.2
		bloque(55.5, alto, z, Vector3(3.6, alto, 1.8), "muro", "losa", 0.34)
		figura("objetos/antorcha", 1.5, 52.9, z + 0.4, 0.2, {"brillo": 1.6})
		_fuego(52.9, z + 0.5, 1.7)
	muro_rompible(43, -3.4, Vector3i(8, 7, 1), 0.0, 0.0, 31)
	cosa(Cosas.Cofre.nuevo("tapiado", {"cristal": 1, "hierro": 2}, ["Hierro bueno y un cristal, envueltos en un trapo.", "En el trapo pone: «por si vuelven»."]), 43, -5.6, "cofre tapiado")
	cosa(Cosas.Letrero.nuevo("Poste del camino", ["Este: Bosque de las Campanas. Mina del Espejo."]), 50.5, 9.4, "poste este")
	poner("entorno/puesto", 24.5, 10.4)
	poner("entorno/puesto", 32, 10.6)
	cosa(Puesto.nuevo("El puesto de Marta", ["pan", "empanada"], "Nadie atiende. Hay un plato con monedas y un letrero: «Paga y coge. Marta cuenta»."), 32, 11.5, "puesto de Marta")
	poner("entorno/caja", 26.8, 10.6, 0.3)
	poner("entorno/barril", 34.4, 10.4)
	poner("entorno/barril", 35.2, 10.9)
	poner("entorno/caja", 22, 2.2, 0.5)
	for p: Vector2 in [Vector2(18, 3.2), Vector2(37.8, 3.2), Vector2(47, 3.2), Vector2(22, 22.4), Vector2(3, 22.6)]:
		poner("entorno/farol", p.x, p.y)
	agua(Rect2(35, 25, 18, 12), -0.35, Vector2(0.06, 0.05))
	cosa(Cosas.Cofre.nuevo("estanque", {"plata": 2, "esencia": 3}, ["Plata y almas, dentro de un zapato de niña.", "El otro zapato no está."]), 44, 31.8, "cofre estanque")
	# el desagüe del estanque: se abre desde el otro lado
	figura("objetos/rocas", 1.3, 53.2, 29.6, 0.6)
	cosa(Pasos.Bajada.nueva("Meterse en el desagüe", &"hondo", &"desague", func() -> bool: return Partida.bandera("verja_desague"),
		"Desagüe del estanque", ["Una reja vieja, cerrada por dentro. El agua del estanque se va por aquí, y baja muy despacio.", "Si acercas el oído, se oye una campana. Está muy abajo."]), 53, 31, "desagüe")
	poner("entorno/banco", 33.8, 28.4)
	cosa(Cosas.Veta.nueva("hierro"), 51.4, 36.2, "hierro estanque")
	# huerta con su cerca
	rect_huerta(10, 25.6)
	# los árboles sueltos se pueden talar
	for p: Vector2 in [Vector2(47.6, 1.6), Vector2(19.4, -1), Vector2(37.6, 0.4), Vector2(17.4, 12), Vector2(38.6, 19), Vector2(5, 15), Vector2(-17, 5.8), Vector2(-6, 15.6)]:
		cosa(Recurso.nuevo("madera", 0.95), p.x, p.y)


## La casa de almacenamiento: vacía y en ruinas hasta que el jugador la arregla con madera.
func _almacen(x: float, z: float) -> void:
	var casa: Edificio = poner("entorno/casa_abandonada", x, z, 0.0, {"id": Recursos.ALMACEN,
		"frente": load("res://arte/casas/taberna_frente.png"), "ala": load("res://arte/casas/taberna_ala.png")})
	cosa(Almacen.nuevo(casa), x - 1.95, z + 2.1, "almacén")
	cosa(HerramientaSuelta.nueva("hacha"), x - 5.6, z + 1.6, "hacha vieja")
	cosa(HerramientaSuelta.nueva("pico"), FORJA.x + 3.9, FORJA.y + 0.9, "pico viejo")


## Lo que tiene que ver con el encargo del Ladrón. Ver trato_ladron.gd.
func _encargos(rosa: Vecino) -> void:
	var b := TratoLadron.Balanza.new()
	b.rosa = rosa
	var p := Puesto.nuevo("El puesto de Rosa", ["pan", "castanas"], "Rosa cuenta las monedas dos veces.")
	p.quien = rosa
	cosa(p, 25.3, 11.4, "puesto de Rosa")
	cosa(b, 24.1, 10.9, "balanza", 0.8)
	cosa(TratoLadron.Cascabel.new(), -36.5, 35.9, "cascabel")


func rect_huerta(x: float, z: float) -> void:
	var m := monton("arbusto", 0.8, 0.3)
	for j in 3:
		for i in 6:
			m.poner(punto(x + i * 1.1, z + j * 0.95), azar.randf_range(0.7, 1.0))


## La campana de alarma y algún farol más junto a las casas que pueden atacar (asaltos.gd).
func _defensa() -> void:
	var c := Senales.CampanaAlarma.SITIO
	anadir(Senales.CampanaAlarma.new(), c.x, c.y)
	for p: Vector2 in [Vector2(-34.6, -9.8), Vector2(-26.4, -8.6), Vector2(23.6, -7.6), Vector2(-29.6, 7.4), Vector2(27.6, 27.4), Vector2(36.8, 23.4)]:
		poner("entorno/farol", p.x, p.y)
	for s: Dictionary in Asaltos.SITIOS.values():
		cosa(Obra.nueva(s.casa), s.en.x, s.en.y)


# ---- Gente --------------------------------------------------------------------------------------------------

func _vecinos() -> void:
	var c := Mundo.actual.casas
	_vecino("marta", "Marta, la tabernera", "marta", 1.72, CASAS[c.marta], 1.2)
	_vecino("bruno", "Bruno, el herrero", "bruno", 1.9, CASAS[c.bruno], 0.8)
	_vecino("tobias", "Tobías, el anciano", "tobias", 1.78, CASAS[c.tobias], 3.0)
	_vecino("lia", "Lía", "lia", 1.25, CASAS[c.lia], 4.0, true)
	_vecino("capa", "¿...?", "capa", 1.8, Vector2(-41.5, 9.6), 0.0)
	_encargos(_vecino("rosa", "Rosa, la del puesto", "rosa", 1.68, Vector2(22.6, 10.6), 0.0, true))
	_vecino("tomas", "Tomás, el guarda", "tomas", 1.85, Vector2(50, 2.8), 0.8, false)
	_vecino("ines", "Inés", "ines", 1.65, Vector2(-15.4, 29.4), 1.4, true)


func _vecino(ident: String, como: String, dibujo: String, alto: float, sitio: Vector2, paseo: float, duerme := false) -> Vecino:
	var v := Vecino.new()
	v.id = ident
	v.nombre = como
	v.modelo = dibujo
	v.alto = alto
	v.paseo = paseo
	v.duerme = duerme
	anadir(v, sitio.x, sitio.y)
	puntos["vecino " + ident] = v.position
	return v


func pelea_ganada() -> void:
	Partida.marcar("bestia_plaza")
	for i in 2:
		Botin.soltar("cristal", _bestia.global_position + Vector3.UP)
	for i in 3:
		Botin.soltar("esencia", _bestia.global_position + Vector3.UP)
	Botin.monedas(Recursos.ajustes.monedas_jefe, _bestia.global_position + Vector3.UP)
	_calma_t = 6.0


var _calma_t := 0.0


func _process(delta: float) -> void:
	super(delta)
	if _calma_t > 0.0:
		_calma_t -= delta
		if _calma_t <= 0.0:
			_vuelven()
	if _noche_pendiente and Ambiente.es_de_noche() and is_instance_valid(Juego.heroe) and Juego.heroe.global_position.distance_to(Vector3(-28, 0, 30)) > 20.0:
		_noche_pendiente = false
		criatura(Esqueleto, -34, 29)
		criatura(Esqueleto, -21, 33)
	_aparecer(delta)
	# si el héroe se marcha, la bestia vuelve a dormirse en su ruina
	if is_instance_valid(_bestia) and _bestia.viva() and _bestia.despierta() and is_instance_valid(Juego.heroe):
		var p := Juego.heroe.global_position
		_lejos = 0.0 if ARENA_BESTIA.grow(7.0).has_point(Vector2(p.x, p.z)) else _lejos + delta
		if _lejos > 3.0:
			_lejos = 0.0
			_bestia.reponer()
			_vuelven()


func _vuelven() -> void:
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		v.reponer()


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
