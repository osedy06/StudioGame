class_name Robleda
extends ZonaMapa
## El pueblo entero: la plazoleta redonda con el pozo en medio y las casas alrededor. Terraza norte a 2,4 m con su muralla,
## barrio viejo al oeste, ruinas al suroeste, forja y huertas al este. Por el sur se va al cementerio (cementerio.gd).
## Las casas, los muros que se rompen y la bestia salen de escenas/zonas/plaza_robleda.tscn.

const E := Terreno.EMPEDRADO
const HIERBA := Terreno.HIERBA
const TIERRA := Terreno.TIERRA
const LOSA := Terreno.LOSA
const MURO := Terreno.Pared.MURO
const NATURAL := Terreno.Pared.NATURAL
const PLAZA := Vector2(0, 4.5)
const RADIO := 11.0
## Lo que se mueven las ruinas de la bestia respecto a la escena de la que salen.
const RUINAS := Vector3(-26, 0, 25)
const ARENA_BESTIA := Rect2(-40.4, 15.8, 28.8, 20.8)
const FORJA := Vector2(30, 2.2)            ## la casa de la herrería; por dentro es herreria.gd
const PATIO := Vector2(-14.4, 29)      ## el patio de práctica, en las ruinas cuando ya no duerme nadie
## Por dónde anda cada vecino; en cada vida les toca un sitio, menos a Bruno, que está siempre en su yunque.
const CASAS := [Vector2(-6.2, -5.6), Vector2(4.6, -5.2), Vector2(-12.2, 9.4), Vector2(-31, -6), Vector2(39, 14), Vector2(-28, 7), Vector2(17, 20.4)]
## Quien tiene casa aquí: cómo se le llama y cuánto mide.
const GENTE := {"marta": ["Marta", 1.72], "bruno": ["Bruno", 1.9], "tobias": ["Tobías", 1.78], "lia": ["Lía", 1.25], "rosa": ["Rosa", 1.68], "tomas": ["Tomás", 1.85], "ines": ["Inés", 1.68]}
## Lo que en aquella escena era de la plaza y no de las ruinas: dónde va ahora y con qué giro.
const DE_LA_PLAZA := {
	"Taberna": [Vector3(-7.6, 0, -9.3), 0.0], "Cabana": [Vector3(8.6, 0, -9.3), 0.0], "CasaAbandonada": [Vector3(-15.2, 0, 12.2), PI / 2],
	"Pozo": [Vector3(0, 0, 4.5), 0.0], "Humo": [Vector3(-5.7, 8.8, -10.9), 0.0], "Puesto": [Vector3(12.8, 0, 0.6), 0.0],
	"Barril7": [Vector3(-12.9, 0.02, -7.4), 0.5], "Barril8": [Vector3(-13.6, 0.02, -8.2), 2.6], "Caja4": [Vector3(13.2, 0.02, -7.6), 0.3],
	"Farol1": [Vector3(-4.2, 0, -7.2), 0.0], "Farol2": [Vector3(4.2, 0, -7.2), 0.0], "Banco": [Vector3(-4.8, 0, -0.3), PI / 4]}
## La escalera grande y sus pretiles suben ahora a la terraza por detrás de la plaza.
const ESCALINATA := Vector3(0, 0, -12)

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
	# --- la plaza, al pie de la terraza: las casas dan la espalda al muro
	rect(-16, -15, 14, -3, {"h": 0.0})
	rect(-12.5, -8, 12.5, -5, {"t": E})
	rect(-3, -11, 3, -5, {"t": E})
	rect(-22, 3, -9, 6, {"t": E})
	elipse(12.6, 1.8, 3.2, 2.6, {"t": E})   # el puesto
	camino([Vector2(-14, 12.4), Vector2(-8, 11)], 2.2, {"t": TIERRA})   # a las puertas de los lados
	camino([Vector2(13, 12.8), Vector2(8, 11)], 2.2, {"t": TIERRA})
	elipse(PLAZA.x, PLAZA.y, RADIO + 0.4, RADIO + 0.4, {"t": E})
	# --- subidas a la terraza por los dos lados
	rect(-21, 0, -18, 3, {"t": E})
	rect(-21, -11, -18, -3, {"t": TIERRA})
	rect(16, 0, 19, 4, {"t": E})
	rect(16, -9, 19, -3, {"t": TIERRA})
	# --- barrio viejo, al oeste
	rect(-46, -3, -22, 16, {"h": 1.2, "p": MURO})
	rect(-44, 3, -22, 6, {"t": E})
	camino([Vector2(-31, 4), Vector2(-31, 9), Vector2(-37, 9), Vector2(-37, 13)], 2.4, {"t": TIERRA})
	rect(-46, -11, -18, -9, {"t": TIERRA})
	rect(-32, -12, -30, -11, {"t": TIERRA})
	camino([Vector2(-24.6, -18), Vector2(-24.6, -10)], 2.2, {"t": TIERRA})   # a la escalera de la muralla
	# --- paseo de la terraza, por detrás de las casas de la plaza
	camino([Vector2(-24.6, -16.8), Vector2(12.6, -16.8), Vector2(13.4, -19.8), Vector2(25.6, -19.8), Vector2(25.6, -8)], 2.0, {"t": TIERRA})
	# --- las ruinas, en su hondonada al suroeste
	rect(-46, 16, -11, 22, {"h": 2.4, "p": MURO})
	rect(-39, 22, -11, 38, {"t": E})
	rect(-46, 22, -35, 29, {"h": 1.2, "p": MURO, "t": E})
	rect(-46, 29, -39, 38, {"t": TIERRA})
	camino([Vector2(-11, 31), Vector2(0, 31)], 3.0, {"t": TIERRA})
	# --- camino del sur
	rect(-2, 14, 2, 34, {"t": E})
	# --- camino del este, forja y huertas
	rect(8, 4, 64, 8, {"t": E})
	rect(22, 0, 36, 5, {"t": E})
	rect(25, -3, 35, 2, {"t": LOSA})   # la solera de la herrería
	camino([Vector2(21, 8), Vector2(21, 26), Vector2(34, 26)], 2.6, {"t": TIERRA})
	camino([Vector2(2, 24), Vector2(21, 24)], 2.6, {"t": TIERRA})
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
	rect(-1, -36, 1, -15, {"t": E})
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
	rect(-11, 34, -2, 38, fuera)
	rect(3, 29, 30, 38, fuera)
	rect(-2, 34, 2, 48, {"s": 0, "t": TIERRA})   # por aquí se sale al cementerio
	rect(57, -46, 64, 2, fuera)
	rect(57, 10, 64, 48, fuera)
	elipse(-6.8, 22, 3.4, 4.4, fuera)
	elipse(9.4, 20, 4.0, 2.4, fuera)
	elipse(52.4, 14.4, 2.4, 4.6, fuera)
	elipse(25.4, 17.4, 2.7, 2.6, fuera)  # sin llegar a los puestos
	elipse(-40, -19.4, 5, 3.0, fuera)
	elipse(46, -17, 5, 4, fuera)
	# lo que no debe tapar un muro alto se deja libre
	rect(54, -26, 57, 40, {"s": 0})


func poblar() -> void:
	_plaza()
	_norte()
	_oeste()
	_ruinas()
	_este()
	_defensa()
	_vecinos()
	despejado.append(Rect2(-6, 33, 13, 16))   # las copas no tapan el camino del cementerio
	arbolar()
	hierbas(0.8, 0.02)
	entrada(&"inicio", 0, 26)
	entrada(&"portada", 2.5, 14, PI)
	entrada(&"bosque", 59, 6, -PI / 2)
	entrada(&"cementerio", 0, 43.4, PI)
	entrada(&"pozo", 0, 6.6, 0)
	entrada(&"desague", 53, 32.4, -PI / 2)
	salida(63, 6, Vector2(1.6, 6), &"bosque", &"robleda")
	salida(0, 47, Vector2(6, 1.6), &"cementerio", &"robleda")


## Se reparte la escena de siempre: las casas y el pozo, a la plaza; los muros que se rompen y la bestia, a las ruinas.
func _plaza() -> void:
	var vieja: Node3D = load("res://escenas/zonas/plaza_robleda.tscn").instantiate()
	for grupo: String in ["Terreno", "Edificios", "Rompibles"]:
		var g := vieja.get_node(grupo)
		for n in g.get_children():
			if n.name in [&"PlazaBaja", &"TerrazaAlta", &"TerrazaMedia", &"Muralla", &"Hierba", &"Cartel", &"MuroCaido"]:
				continue
			g.remove_child(n)
			n.owner = null
			if DE_LA_PLAZA.has(String(n.name)):
				n.position = DE_LA_PLAZA[String(n.name)][0]
				n.rotation.y = DE_LA_PLAZA[String(n.name)][1]
			elif n.name == &"EscaleraGrande" or n.name.begins_with("Pretil"):
				var otra: Node3D = n.duplicate()   # la de las ruinas se queda en las ruinas
				otra.position += RUINAS
				add_child(otra)
				n.position += ESCALINATA
			else:
				n.position += RUINAS
			add_child(n)
	_bestia = vieja.get_node("Bestia") if vieja.has_node("Bestia") else vieja.find_children("*", "Bestia", true, false)[0]
	_bestia.get_parent().remove_child(_bestia)
	_bestia.owner = null
	_bestia.position += RUINAS
	vieja.free()
	if Partida.bandera("bestia_plaza"):
		_bestia.free()
		_bestia = null
		_patio()
	else:
		add_child(_bestia)
		_bestia.collision_mask |= Capas.ARENA
		_cercar()
	Posada.puerta(self, -9.3, -7.6, &"posada", "El Jarro Torcido.", -2.4)
	cosa(Pasos.Bajada.nueva("Asomarse al pozo", &"cripta", &"pozo", Farol.encendido, "Inscripción del pozo", ["«Quien apague las luces en el orden en que la traicionaron, la dejará descansar.»", "Del fondo sube un aire frío. Sin luz no ves nada ahí abajo."]), 0, 5.8, "pozo")
	cosa(Cosas.Letrero.nuevo("Poste del camino", ["Sur: el cementerio y la cripta de la Reina. Antes, al oeste del camino, las ruinas.", "Este: el Bosque de las Campanas."]), 3.2, 17.4, "poste sur")
	var corro := Plazoleta.new()
	corro.radio = RADIO
	anadir(corro, PLAZA.x, PLAZA.y)
	var seto := monton("arbusto", 0.8, 0.3)
	var flores := monton("flores", 0.75, 0.2, false)
	for h in corro.huecos():
		(flores if azar.randf() < 0.4 else seto).poner(corro.position + h, azar.randf_range(0.75, 1.0), 0.0, azar.randf() < 0.5)
	for g: float in [PI / 4, 3 * PI / 4, 7 * PI / 4]: # el cuarto banco es el de la escena
		poner("entorno/banco", PLAZA.x + sin(g) * 6.8, PLAZA.y + cos(g) * 6.8, g + PI)
	for g: float in [0.36, 1.25, -0.36, -1.25, PI - 0.9, PI + 0.9]:
		poner("entorno/farol", PLAZA.x + sin(g) * (RADIO - 0.3), PLAZA.y + cos(g) * (RADIO - 0.3))
	poner("entorno/cabana", 14.0, 13.6, -PI / 2, {"id": &"casa_plaza_sur"})
	escalera(-19.6, 0.68, 3.0, 2.4, 0.0, 0.46)
	escalera(17.5, 0.68, 3.0, 2.4, 0.0, 0.46)


## Donde duerme la bestia: bajada desde la colina y maleza alrededor.
func _ruinas() -> void:
	rampa(-37, 13, 3.0, 1.2, 3.0, PI)
	for p: Vector2 in [Vector2(-9.4, 29), Vector2(-3, 29)]:
		poner("entorno/farol", p.x, p.y)


## En la pantalla de título solo están el héroe y su pueblo: sin criaturas ni trastos entre él y las casas.
func despejar_para_el_titulo() -> void:
	for n in find_children("*", "Node3D", true, false):
		var delante: bool = n is Criatura
		if n is RigidBody3D or n is EstructuraRompible or n is Recurso or n is Interactivo:
			var p: Vector3 = n.global_position
			delante = absf(p.x) < 13.0 and p.z > 1.5 and p.z < 27.0
		if delante:
			n.queue_free()


func _patio() -> void:
	var p := Patio.new()
	p.arena = ARENA_BESTIA
	cosa(p, PATIO.x, PATIO.y, "patio de práctica")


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
	cosa(Cosas.Cofre.nuevo("muralla", {"corazon": 1}, ["Dentro hay un corazón de cristal que late como el tuyo.", "Te sientes más enter{o|a}."]), 50, -24.8, "cofre muralla")
	figura("objetos/estandarte", 2.6, -6.5, -23.5)
	figura("objetos/estandarte", 2.6, 6.5, -23.5)
	# el derrumbe del camino del norte
	for p: Vector3 in [Vector3(-2.6, 0, -31.5), Vector3(-0.8, 0, -31.8), Vector3(1.2, 0, -31.4), Vector3(2.9, 0, -31.8), Vector3(-1.7, 0, -30.6), Vector3(0.4, 0, -30.5), Vector3(2.2, 0, -30.7)]:
		figura("objetos/rocas", azar.randf_range(1.6, 2.4), p.x, p.z, 1.0)
	cosa(Cosas.Letrero.nuevo("Poste del camino", ["Norte: las montañas. Camino cortado por un derrumbe.", "A la capital no se va por aquí. El Camino Real sale del pantano, hacia el este."]), 2.6, -27.6, "poste norte")
	_casa("cabana", -31, -14, &"casa_norte_1")
	_casa("cabana", 19, -13, &"casa_norte_2")
	_casa("casa_abandonada", 34, -13, &"casa_norte_3")
	for p: Vector2 in [Vector2(-22, -10.4), Vector2(20, -9.6), Vector2(-4.6, -15.8), Vector2(1.8, -22.8), Vector2(28.5, -9.6)]:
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
	# bajada del barrio viejo a la plaza
	escalera(-20.16, 4.5, 3.0, 1.2, PI / 2, 0.46)
	muro_rompible(-39, 6.6, Vector3i(6, 5, 1), 0.2, 0.5, 21)
	muro_rompible(-43.6, 8.6, Vector3i(5, 6, 1), PI / 2, 0.4, 22)
	cosa(Cosas.Cofre.nuevo("plaza", {"corazon": 1}, ["Dentro hay un corazón de cristal que late como el tuyo.", "Te sientes más enter{o|a}."], true), -44.4, 11.6, "cofre viejo")
	poner("entorno/barril", -26.6, 2.4)
	poner("entorno/caja", -25.6, 2.2)
	poner("entorno/caja", -33.4, 8.0, 0.4, {"guarda_corazon": true})
	for p: Vector2 in [Vector2(-34.6, 3.0), Vector2(-24, 7.4)]:
		poner("entorno/farol", p.x, p.y)
	# los árboles sueltos se pueden talar
	for p: Vector2 in [Vector2(-23.4, 12.4), Vector2(-44.6, -1.2), Vector2(-33, 12.4)]:
		cosa(Recurso.nuevo("madera", 0.95), p.x, p.y)


func _este() -> void:
	_herreria(FORJA.x, FORJA.y)
	_casa("cabana", 31, 22.0, &"casa_este_1")
	_almacen(43.6, 22.4)
	# puerta del bosque
	for z: float in [2.2, 9.8]:
		var alto := 7.6 if z < 5.0 else 3.2
		bloque(55.5, alto, z, Vector3(3.6, alto, 1.8), "muro", "losa", 0.34)
		figura("objetos/antorcha", 1.5, 52.9, z + 0.4, 0.2, {"brillo": 1.6})
		fuego(52.9, z + 0.5, 1.7)
	muro_rompible(43, -3.4, Vector3i(8, 7, 1), 0.0, 0.0, 31)
	cosa(Cosas.Cofre.nuevo("tapiado", {"cristal": 1, "hierro": 2}, ["Hierro bueno y un cristal, envueltos en un trapo.", "En el trapo pone: «por si vuelven»."]), 43, -5.6, "cofre tapiado")
	cosa(Cosas.Letrero.nuevo("Poste del camino", ["Este: Bosque de las Campanas. Mina del Espejo."]), 50.5, 9.4, "poste este")
	poner("entorno/puesto", 24.5, 10.4)
	poner("entorno/puesto", 32, 10.6)
	var de_marta := Puesto.nuevo("El puesto de Marta", ["pan", "empanada"], "Nadie atiende. Hay un plato con monedas y un letrero: «Paga y coge. Marta cuenta».")
	de_marta.de = "marta"
	cosa(de_marta, 32, 11.5, "puesto de Marta")
	poner("entorno/caja", 26.8, 10.6, 0.3)
	poner("entorno/barril", 34.4, 10.4)
	poner("entorno/barril", 35.2, 10.9)
	poner("entorno/caja", 22, 2.2, 0.5)
	for p: Vector2 in [Vector2(20.4, 3.2), Vector2(37.8, 3.2), Vector2(47, 3.2), Vector2(23, 22.4), Vector2(3, 22.6)]:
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
	for p: Vector2 in [Vector2(47.6, 1.6), Vector2(21.6, -1), Vector2(37.6, 0.4), Vector2(38.6, 19), Vector2(7.6, 17.6), Vector2(-9.6, 17.2), Vector2(-13.4, -3.4), Vector2(12.6, -2.8)]:
		cosa(Recurso.nuevo("madera", 0.95), p.x, p.y)


## La casa de Bruno: se entra por la puerta del ala, bajo el letrero del yunque.
func _herreria(x: float, z: float) -> void:
	var casa: Edificio = poner("entorno/casa_abandonada", x, z, 0.0, {"id": &"herreria", "estado": Edificio.Estado.ENTERO, "chimenea": true,
		"frente": load("res://arte/casas/taberna_frente.png"), "ala": load("res://arte/casas/taberna_ala.png")})
	var pie := casa.position + Edificio.PUERTA
	cosa(Pasos.Bajada.nueva("Entrar en la herrería", &"herreria", &"inicio"), pie.x, pie.z, "herrería")
	entrada(&"herreria", pie.x, pie.z + 1.0, 0)
	anadir(CartelForja.new(), x + 2.93, z - 0.3, 2.3)   # en la esquina de la derecha, sin tapar la ventana
	var humo: Node3D = get_node("Humo").duplicate()
	humo.position = casa.position + Vector3(2.4, 7.6, -1.5)
	add_child(humo)


## La casa de almacenamiento: vacía y en ruinas hasta que el jugador la arregla con madera.
func _almacen(x: float, z: float) -> void:
	var casa: Edificio = poner("entorno/casa_abandonada", x, z, 0.0, {"id": Recursos.ALMACEN,
		"frente": load("res://arte/casas/taberna_frente.png"), "ala": load("res://arte/casas/taberna_ala.png")})
	cosa(Almacen.nuevo(casa), x - 1.95, z + 2.1, "almacén")
	cosa(HerramientaSuelta.nueva("hacha"), x - 5.6, z + 1.6, "hacha vieja")


## Lo que tiene que ver con el encargo del Ladrón. Ver trato_ladron.gd.
func _encargos(rosa: Vecino) -> void:
	var b := TratoLadron.Balanza.new()
	b.rosa = rosa
	var p := Puesto.nuevo("El puesto de Rosa", ["pan", "castanas"], "Rosa cuenta las monedas dos veces.")
	p.quien = rosa
	p.de = "rosa"
	cosa(p, 25.3, 11.4, "puesto de Rosa")
	cosa(b, 24.1, 10.9, "balanza", 0.8)


func rect_huerta(x: float, z: float) -> void:
	var m := monton("arbusto", 0.8, 0.3)
	for j in 3:
		for i in 6:
			m.poner(punto(x + i * 1.1, z + j * 0.95), azar.randf_range(0.7, 1.0))


## La campana de alarma y algún farol más junto a las casas que pueden atacar (asaltos.gd).
func _defensa() -> void:
	var c := Senales.CampanaAlarma.SITIO
	anadir(Senales.CampanaAlarma.new(), c.x, c.y)
	for p: Vector2 in [Vector2(-34.6, -9.8), Vector2(-26.4, -8.6), Vector2(23.6, -7.6), Vector2(-29.6, 7.4), Vector2(27.6, 27.4), Vector2(36.8, 23.4), Vector2(9.4, 14.0)]:
		poner("entorno/farol", p.x, p.y)
	for s: Dictionary in Asaltos.SITIOS.values():
		cosa(Obra.nueva(s.casa), s.en.x, s.en.y)
	for e: Edificio in find_children("*", "Edificio", true, false):
		for s: Dictionary in Asaltos.SITIOS.values():
			if s.casa == e.id and s.vive != "":
				var p := PuertaVecino.nueva(s.vive, GENTE[s.vive][0], not s.vive in ["marta", "bruno"]) # en esas dos se entra
				p.rotation.y = e.rotation.y
				p.position = e.transform * PuertaVecino.SITIO
				add_child(p)


## Atacan una casa: su dueño sale a tocar la campanilla y el guarda, la campana grande.
func pedir_ayuda(dueno: String, casa: StringName) -> void:
	var hay := {}
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		hay[v.id] = v
	if hay.has("tomas") and dueno != "tomas":
		var c := Senales.CampanaAlarma.SITIO + Vector2(1.3, 0.9)
		hay.tomas.pedir_ayuda(hay.tomas.position, punto(c.x, c.y))
	if dueno == "":
		return
	for e: Edificio in find_children("*", "Edificio", true, false):
		if e.id != casa:
			continue
		var puerta := e.transform * PuertaVecino.SITIO
		if not hay.has(dueno): # Bruno está dentro de la herrería e Inés, en el cementerio
			hay[dueno] = vecino(dueno, GENTE[dueno][0], dueno, GENTE[dueno][1], Vector2(puerta.x, puerta.z), 0.0)
			hay[dueno].prestado = true
			hay[dueno].visible = false
		hay[dueno].pedir_ayuda(puerta, e.transform * PuertaVecino.TIRA)


# ---- Gente --------------------------------------------------------------------------------------------------

func _vecinos() -> void:
	var c := Mundo.actual.casas
	vecino("marta", "Marta, la tabernera", "marta", 1.72, CASAS[c.marta], 1.2)
	vecino("tobias", "Tobías, el anciano", "tobias", 1.78, CASAS[c.tobias], 3.0)
	vecino("lia", "Lía", "lia", 1.25, CASAS[c.lia], 4.0, true)
	vecino("capa", "¿...?", "capa", 1.8, Vector2(-41.5, 9.6), 0.0)
	_encargos(vecino("rosa", "Rosa, la del puesto", "rosa", 1.68, Vector2(22.6, 10.6), 0.0, true))
	vecino("tomas", "Tomás, el guarda", "tomas", 1.85, Vector2(50, 2.8), 0.8, false).valiente = true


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
			_patio()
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
