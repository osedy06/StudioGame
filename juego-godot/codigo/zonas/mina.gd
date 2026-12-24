extends ZonaCueva
## La Mina del Espejo.
## Lugares: boca (46,56), sala de las vagonetas (45,41), lago (15,41), cristales (75,41), cámara del farol (45,19),
## galería (61,19), sala de la escalera (76,17), sala del Espejo (78,-4), sima (14,20), paso a la cripta (0,40).
## La sala del Espejo mide 24x16 m. Su verja cae cuando el Caballero despierta con el héroe dentro, y se levanta al acabar.

var _caballero: Caballero
var _verja_espejo: Pasos.Verja
var _encerrado := false
var _espera_farol := false


func _init() -> void:
	id = &"mina"
	nombre = "Mina del Espejo"


func trazar() -> void:
	excavable(Vector2(-6, -14), 106, 78)
	var T := Terreno.TIERRA
	sala(42, 48, 50, 61, 4.2, T)                # boca
	sala_redonda(45, 41, 14, 9, 4.2)            # vagonetas
	camino([Vector2(45, 58), Vector2(45, 30)], 2.4, {"t": T})
	sala(4, 32, 27, 50, 2.4)                    # lago
	sala(26, 38, 32, 43, 2.4)
	sala(32, 38, 36, 43, 4.2)
	elipse(15, 41, 8, 5.4, {"h": 0.0})
	sala(-6, 38, 4, 42, 2.4)
	sala_redonda(14, 20, 10, 7, 1.8)            # sima
	sala(12, 26, 16, 32, 1.8)
	sala(42, 26, 48, 34, 4.2)                   # subida a la cámara del farol
	sala(36, 12, 54, 26, 6.6)
	sala(23, 17, 36, 20, 6.6)
	sala(54, 16, 68, 22, 6.6)                   # galería
	sala(68, 8, 84, 26, 6.6)                    # escalera de hierro
	sala(76, 4, 80, 8, 6.6, Terreno.LOSA)
	sala(66, -12, 90, 4, 6.6, Terreno.LOSA)     # sala del Espejo
	sala_redonda(75, 41, 13, 9, 5.4)            # cristales
	sala(57, 38, 63, 43, 4.2)
	sala(63, 38, 68, 43, 5.4)
	sala(74, 28, 78, 34, 5.4)
	sala(74, 24, 78, 28, 6.6)
	sala(86, 40, 91, 43, 5.4)                   # cuarto escondido
	sala(91, 38, 98, 45, 5.4)
	levantar_roca()


func preparar_ambiente() -> void:
	luz_heroe = 1.1
	alcance_heroe = 8.0
	penumbra(Color(0.42, 0.46, 0.80), 0.30, Color(0.55, 0.62, 1.0), 0.22)


func poblar() -> void:
	super()
	entrada(&"inicio", 46, 56.4, PI)
	entrada(&"bosque", 46, 56.4, PI)
	entrada(&"cripta", 0.4, 40, PI / 2)
	entrada(&"pozo", 72, 12.4, 0)
	entrada(&"sima", 14, 17.6, 0)
	salida(46, 59.6, Vector2(8, 1.4), &"bosque", &"mina")
	salida(-3.6, 40, Vector2(1.6, 4), &"cripta", &"mina")
	_vagonetas()
	_lago()
	_sima()
	_farol()
	_escalera()
	_cristales()


## Entibado de madera: dos postes y una viga.
func entibado(x: float, z: float, ancho: float, alto := 3.4) -> void:
	var m := Malla.new()
	for l: float in [-1.0, 1.0]:
		m.caja(Vector3(l * ancho / 2 - 0.16, 0, -0.16), Vector3(l * ancho / 2 + 0.16, alto, 0.16), Vector2(1.5, 0.27))
	m.caja(Vector3(-ancho / 2 - 0.35, alto - 0.1, -0.2), Vector3(ancho / 2 + 0.35, alto + 0.24, 0.2), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	anadir(mi, x, z)
	var s := StaticBody3D.new()
	s.collision_layer = Capas.SOLIDO
	s.collision_mask = 0
	for l: float in [-1.0, 1.0]:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.34, 3, 0.34)
		c.shape = b
		c.position = Vector3(l * ancho / 2, 1.5, 0)
		s.add_child(c)
	anadir(s, x, z)


## Vía de vagoneta: traviesas y dos raíles, de z0 a z1.
func via(x: float, z0: float, z1: float) -> void:
	var m := Malla.new()
	for i in int((z1 - z0) / 0.7) + 1:
		m.caja(Vector3(-0.75, 0, z0 + i * 0.7), Vector3(0.75, 0.05, z0 + i * 0.7 + 0.22), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	mi.position = Vector3(x, terreno.h(x, z0), 0)
	add_child(mi)
	var r := MeshInstance3D.new()
	var malla := Malla.new()
	for l: float in [-0.5, 0.5]:
		malla.caja(Vector3(l - 0.04, 0.05, z0), Vector3(l + 0.04, 0.13, z1), Vector2.ONE)
	var hierro := StandardMaterial3D.new()
	hierro.albedo_color = Color(0.42, 0.36, 0.36)
	hierro.roughness = 0.6
	r.mesh = malla.terminar(hierro)
	r.position = mi.position
	add_child(r)


func _vagonetas() -> void:
	via(45, 34.5, 59)
	entibado(45, 49.6, 6.4)
	entibado(45, 33.0, 5.2)
	antorcha(42.8, 51)
	antorcha(37.4, 34.6)
	antorcha(53, 34.8)
	cosa(Cosas.Hoguera.nueva("mina", "Las brasas aún calientan. Si caes, despertarás aquí."), 39.5, 42, "hoguera mina")
	cosa(Cosas.Letrero.nuevo("Grabado en la roca", ["«Lo que tú haces, él lo hace. Donde tú pisas, él pisa al otro lado del espejo.»"], ""), 41, 34.8, "grabado 1")
	for p: Vector2 in [Vector2(50.6, 38), Vector2(51.6, 39), Vector2(38.2, 46), Vector2(48.6, 53)]:
		poner("entorno/barril", p.x, p.y)
	poner("entorno/caja", 52.6, 46.4, 0.3, {"guarda_corazon": true})
	poner("entorno/caja", 51.4, 46.8, 0.1)
	cosa(Cosas.Veta.nueva("hierro"), 33.4, 36.6, "hierro vagonetas")
	figura("objetos/rocas", 1.4, 55.6, 45.4, 0.7)
	figura("objetos/calaveras", 0.7, 35.4, 45.6)
	criatura(Esqueleto, 50, 42)
	criatura(Murcielago, 41, 37)


func _lago() -> void:
	rampa(28.4, 40.5, 5.0, 1.8, 3.6, -PI / 2)
	agua(Rect2(5, 34, 20, 14), 1.5, Vector2(0.05, 0.03))
	bloque(10.5, 2.4, 41, Vector3(2, 2.6, 2), "muro", "losa")
	bloque(15.5, 2.4, 41, Vector3(3, 2.6, 3), "muro", "losa")
	cosa(Cosas.Cofre.nuevo("lago", {"corazon": 1}, ["Un corazón de cristal. En el agua, tu reflejo tarda un poco en agacharse.", "Te sientes más entero."]), 15.9, 40.4, "cofre lago", 2.4)
	antorcha(26, 33)
	antorcha(5, 33)
	cristales(24.6, 48.4, 1.3)
	cristales(5.4, 48.6, 1.6)
	cosa(Cosas.Veta.nueva("hierro"), 20.4, 48.6, "hierro lago")
	cosa(Cosas.Veta.nueva("cristal"), 24.6, 34, "cristal lago")
	cosa(Recurso.nuevo("plata"), 6.4, 47, "plata lago")
	entibado(2.6, 42.4, 0.1, 3.0)
	criatura(Murcielago, 10, 34.4)
	criatura(Murcielago, 22, 46)
	criatura(Babosa, 24, 43, {"grande": true})


## A donde van a parar los que pisan donde no hay suelo. Se sale por el sur, rompiendo la pared vieja.
func _sima() -> void:
	rampa(14, 30.4, 3.6, 0.6, 1.6, PI)
	muro_rompible(14, 29.0, Vector3i(7, 8, 1), 0.0, 0.0, 71)
	for p: Vector2 in [Vector2(8, 16), Vector2(20, 16.4), Vector2(7, 23.4), Vector2(21.4, 22.6), Vector2(11, 14.6)]:
		figura("objetos/setas", 0.95, p.x, p.y)
		luz(p.x, p.y + 0.3, 0.8, Color(0.62, 0.45, 1.0), 1.4, 5.0)
	haz(14, 17.6, 2.6, 8.0, Color(0.6, 0.6, 1.0))
	figura("objetos/calaveras", 0.8, 11.6, 20)
	figura("objetos/calaveras", 0.8, 18, 18.4)
	cosa(Cosas.Letrero.nuevo("Huesos con una nota", ["«Conté los pasos. Conté las baldosas. El suelo contó mejor que yo.»"], ""), 18, 19, "nota de la sima")
	cosa(Cosas.Cofre.nuevo("sima", {"esencia": 2, "cristal": 2}, ["Lo que llevaban encima los que cayeron antes que tú."]), 6.6, 19.4, "cofre sima")
	cosa(Cosas.Veta.nueva("cristal"), 21.8, 19.6, "cristal sima")
	criatura(Murcielago, 9, 20)
	criatura(Babosa, 17, 23.6, {"grande": false})


func _farol() -> void:
	escalera(45, 30.0, 4.2, 2.4)
	antorcha(37.4, 13)
	antorcha(52.6, 13)
	for p: Vector2 in [Vector2(40, 15), Vector2(50, 15), Vector2(40, 22), Vector2(50, 22)]:
		figura("objetos/columna", 3.2, p.x, p.y, 0.5)
	bloque(45, 7.2, 17, Vector3(2.2, 0.6, 1.6), "borde", "losa")
	haz(45, 17, 3.0, 8.0)
	var dibujo := Cosas.Hallazgo.nuevo("farol", "objetos/farol_mano", _coger_farol)
	dibujo.position = punto(45, 17) + Vector3.UP * 0.6
	add_child(dibujo)
	puntos["farol"] = punto(45, 18.2)
	cosa(Cosas.Letrero.nuevo("Grabado en la roca", ["«Bajo la luz verdadera, el suelo dice la verdad.»"], ""), 52.8, 18, "grabado 2")
	cosa(Cosas.Veta.nueva("hierro"), 37.4, 24.6, "hierro farol")
	criatura(Esqueleto, 41, 19)
	criatura(Esqueleto, 49, 20)
	# balcón sobre la sima
	antorcha(33, 17.4)
	puntos["balcón de la sima"] = punto(25, 18.5)
	# el camino hecho de aire
	for p: Vector3 in [Vector3(57, 17.5, 1.2), Vector3(59.8, 20.6, 1.2), Vector3(60.6, 17.2, 1.0), Vector3(63.4, 18.9, 1.25), Vector3(66, 21, 1.0), Vector3(66.4, 17.4, 1.1)]:
		anadir(Mentiras.SueloFalso.nuevo(p.z, &"sima"), p.x, p.y)


func _coger_farol() -> void:
	Partida.marcar("farol")
	Partida.marcar("farol_encendido")
	Efectos.destello(Juego.heroe.global_position + Vector3.UP * 1.4, Color(0.7, 0.9, 1.0), 6.0, 0.8)
	Sonido.tocar("aprender")
	Juego.conversar("Farol del espejo", ["Un farol de cristal frío. Su luz no calienta, y no es como la de una antorcha.", "Bajo ella, tu sombra tarda un instante en seguirte. (Encender y apagar: R, o el joystick izquierdo.)"])


func _escalera() -> void:
	antorcha(69.4, 9)
	antorcha(82.6, 9)
	# escalera de hierro del pozo
	var m := Malla.new()
	for l: float in [-0.4, 0.4]:
		m.caja(Vector3(l - 0.05, 0, -0.05), Vector3(l + 0.05, 5.4, 0.05), Vector2(1.5, 0.27))
	for i in 15:
		m.caja(Vector3(-0.4, 0.3 + i * 0.35, -0.04), Vector3(0.4, 0.38 + i * 0.35, 0.04), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	anadir(mi, 72, 8.5)
	haz(72, 9.4, 2.0, 7.0, Color(0.85, 0.9, 1.0))
	cosa(Pasos.Bajada.nueva("Subir por la escalera", &"robleda", &"pozo", Farol.encendido, "Escalera de hierro", ["Una escalera sube hacia la oscuridad. Sin luz no ves dónde acaba."]), 72, 9.8, "escalera del pozo")
	# la sala del Espejo
	var vencido := Partida.bandera("caballero_mina")
	_verja_espejo = Pasos.Verja.nueva("espejo", 4.2, 3.7)
	anadir(_verja_espejo, 78, 7.7)
	if vencido or Farol.lo_tiene(): # sin farol no se entra: dentro no habría forma de ver nada
		_verja_espejo.quitar()
	else:
		_espera_farol = true
	for x: float in [75.4, 80.6]:
		figura("objetos/estatua", 2.6, x, 9.4, 0.5)
	cosa(Cosas.Letrero.nuevo("Pie de la estatua", ["«Su armadura no se rompe. El suelo, sí.»",
		"Al fondo de la sala ya no hay nadie." if vencido else "Al fondo de la sala hay alguien de pie. Cuando levantas la mano, la levanta."], ""), 75.4, 10.4, "puerta del Espejo")
	cosa(Cosas.Letrero.nuevo("Pie de la otra estatua", ["«Lo que tú alumbras, él también lo ve.»"], ""), 80.6, 10.4, "segunda estatua")
	for x: float in [67.4, 88.6]:
		antorcha(x, -10.8)
		antorcha(x, 2.6)
	for x: float in [72, 84]:
		figura("objetos/columna", 3.6, x, -11.2, 0.5)
	puntos["sala del Espejo"] = punto(78, 1)
	if vencido:
		haz(78, -4, 4.4, 9.0, Color(0.95, 0.9, 0.7))
	else:
		_caballero = criatura(Caballero, 78, -4)
		_caballero.derrotada.connect(func(_c: Criatura) -> void: Partida.marcar("caballero_mina"))
	criatura(Esqueleto, 80, 20)
	criatura(Murcielago, 72, 21)
	cosa(Cosas.Veta.nueva("hierro"), 82.8, 24.6, "hierro escalera")
	cosa(Recurso.nuevo("plata"), 69.4, 24.6, "plata escalera")


func _cristales() -> void:
	rampa(60.2, 40.5, 5.0, 1.2, 2.8, -PI / 2)
	rampa(76, 30.8, 3.8, 1.2, 2.8)
	entibado(76, 33.4, 3.8)
	for p: Array in [[66.4, 36.6, 2.2], [70, 34, 1.6], [81, 33.8, 2.4], [86, 37.4, 1.8], [84.6, 45.6, 2.1], [78, 48.4, 1.5], [68.6, 47.4, 1.9], [73.4, 40, 1.4]]:
		cristales(p[0], p[1], p[2], [Color(0.45, 0.85, 1.0), Color(0.7, 0.5, 1.0), Color(0.4, 1.0, 0.85)][int(p[0]) % 3])
	for i in 26:
		var a := azar.randf() * TAU
		var r := azar.randf_range(0.55, 0.92)
		var x := 75 + cos(a) * 12.4 * r
		var z := 41 + sin(a) * 8.4 * r
		if absf(z - 41) > 2.4 and absf(x - 76) > 2.6 and libre(x, z):
			cristales(x, z, azar.randf_range(0.4, 0.8), Color.WHITE, false)
	for p: Vector2 in [Vector2(72, 45.6), Vector2(82.4, 40), Vector2(79, 36)]:
		cosa(Cosas.Veta.nueva("cristal"), p.x, p.y, "cristal %d" % p.x)
	cosa(Cosas.Letrero.nuevo("Grabado en la roca", ["«Un cofre no respira.»"], ""), 65.4, 38.8, "grabado 3")
	criatura(Mimico, 80.4, 45.4)
	criatura(Mimico, 70.4, 37.2)
	cosa(Cosas.Cofre.nuevo("cristales", {"hierro": 4}, ["Cuatro lingotes de hierro. Este cofre era un cofre."]), 75.4, 46.6, "cofre cristales")
	criatura(Murcielago, 84, 41)
	# el cuarto que no se ve
	anadir(Mentiras.ParedFalsa.nueva(Vector3(3.6, 4.8, 2.9), pared("acantilado_cueva", Vector2(5.12, 5.12), "", 0.0)), 89.2, 41.5)
	cosa(Cosas.Cofre.nuevo("espejo", {"corazon": 1, "esencia": 3}, ["Un corazón de cristal, y un espejo de mano. En el espejo, la pared por la que has entrado no existe.", "Te sientes más entero."]), 95.4, 41.2, "cofre del espejo")
	cosa(Recurso.nuevo("plata"), 97, 40.4, "plata del espejo")
	cristales(92.6, 39.4, 1.6, Color(0.7, 0.5, 1.0))
	cristales(96.6, 43.8, 1.8)


func _process(delta: float) -> void:
	super(delta)
	if _espera_farol and Farol.lo_tiene() and Juego.modo == Juego.Modo.JUGANDO:
		_espera_farol = false
		_verja_espejo.abrir()
	var pelea := is_instance_valid(_caballero) and _caballero.despierta() and is_instance_valid(Juego.heroe)
	if not _encerrado and pelea and Juego.heroe.vivo and Juego.heroe.global_position.z < 5.2:
		_encerrado = true
		_verja_espejo.cerrar()
	elif _encerrado and not pelea:
		_encerrado = false
		_verja_espejo.abrir()
