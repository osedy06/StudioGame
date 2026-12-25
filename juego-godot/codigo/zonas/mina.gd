extends ZonaCueva
## La Mina del Espejo.
## Lugares: boca (46,56), sala de las vagonetas (45,41), lago (15,41), cristales (75,41), cámara del farol (45,19),
## galería (61,19), Paso del Vértigo (reto de saltos, 55..98 x 58), antesala del Espejo (76,17), sala del Espejo (78,-4), sima (14,20), paso a la cripta (0,40).
## La sala del Espejo mide 24x16 m. Su verja cae cuando el Caballero despierta con el héroe dentro, y se levanta al acabar.

var piezas := PiezasMina.new(self)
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
	sala(68, 8, 84, 26, 6.6)                    # antesala del Espejo
	sala(76, 4, 80, 8, 6.6, Terreno.LOSA)
	sala(66, -12, 90, 4, 6.6, Terreno.LOSA)     # sala del Espejo
	sala_redonda(75, 41, 13, 9, 5.4)            # cristales
	sala(57, 38, 63, 43, 4.2)
	sala(63, 38, 68, 43, 5.4)
	sala(74, 28, 78, 34, 5.4)
	sala(74, 24, 78, 28, 6.6)
	sala(86, 40, 91, 43, 5.4)                   # cuarto escondido
	sala(91, 38, 98, 45, 5.4)
	sala(53, 46, 57, 62, 4.2, T)                # Paso del Vértigo: entrada, foso y final
	sala(57, 55, 96, 62, 0.0, Terreno.SOMBRA)
	sala(96, 55, 98, 62, 4.8)
	esconder([Rect2(88, 40, 3, 3), Rect2(91, 38, 7, 7)])
	levantar_roca()
	for z in range(50, 62): # el tabique entre la boca y el Paso, bajo y parejo
		for x in range(50, 53):
			var n := terreno.indice(x + 0.5, z + 0.5)
			terreno.altura[n] = 5.4


func preparar_ambiente() -> void:
	luz_heroe = 1.1
	alcance_heroe = 8.0
	penumbra(Color(0.42, 0.46, 0.80), 0.30, Color(0.55, 0.62, 1.0), 0.22)


func poblar() -> void:
	super()
	entrada(&"inicio", 46, 56.4, PI)
	entrada(&"bosque", 46, 56.4, PI)
	entrada(&"cripta", 0.4, 40, PI / 2)
	entrada(&"sima", 14, 17.6, 0)
	salida(46, 59.6, Vector2(8, 1.4), &"bosque", &"mina")
	anadir(Susurro.nuevo("mina", ["Esa luz que llevas... la conozco. A quien la tuvo antes le costó el resto de su vida.",
		"No fue lo único que guardó. Pero el paso ya no es el que era, y desde entonces no ha vuelto nadie a contarlo."] if Farol.lo_tiene() else
		["No te vuelvas. Casi nadie pregunta por el que bajó sin antorcha.", "Decía que el fuego enseña lo que uno quiere ver. Lo suyo alumbraba en frío, y enseñaba lo otro.",
		"Los demás juraron que no existía, y que él tampoco. El día que cedió el suelo, siguió andando. Si te callas, aún trabaja."]), 45.5, 50)
	salida(-3.6, 40, Vector2(1.6, 4), &"cripta", &"mina")
	_vagonetas()
	_lago()
	_sima()
	_farol()
	_antesala()
	_cristales()
	_vertigo()


func _vagonetas() -> void:
	piezas.via(45, 28.0, 59)
	piezas.vagoneta(45, 38.6, 0.0, 1)
	piezas.vagoneta(48.2, 52.4, 0.7, 0, 1.25)
	piezas.vagoneta(54.6, 41.4, 1.35, 1, 0.0)
	piezas.candil(45, 49.8)
	piezas.candil(42.6, 33.2, 3.2, false)
	piezas.candil(47.4, 33.2, 3.2)
	piezas.entibado(45, 56.2, 6.4)
	piezas.candil(45, 56.4, 3.3, false)
	piezas.trastos(40.6, 47.4, 3)
	piezas.trastos(56, 38, 5)
	piezas.trastos(34.6, 41.8, 8)
	piezas.entibado(45, 49.6, 6.4)
	piezas.entibado(45, 33.0, 5.2)
	antorcha(42.8, 51)
	antorcha(37.4, 34.6)
	antorcha(53, 34.8)
	cosa(Cosas.Hoguera.nueva("mina", "Las brasas aún calientan. Si caes, despertarás aquí."), 39.5, 42, "hoguera mina")
	cosa(Cosas.Letrero.nuevo("Grabado en la roca", ["«Lo que tú haces, él lo hace. Donde tú pisas, él pisa al otro lado del espejo.»"], ""), 41, 34.8, "grabado 1")
	for p: Vector2 in [Vector2(50.6, 38), Vector2(51.6, 39), Vector2(38.2, 46), Vector2(49.2, 54.4)]:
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
	isla(10.5, 2.4, 41, Vector3(2, 2.6, 2))
	isla(15.5, 2.4, 41, Vector3(3, 2.6, 3))
	cosa(Cosas.Cofre.nuevo("lago", {"cristal": 4, "esencia": 2}, ["Cuatro cristales y dos almas. En el agua, tu reflejo tarda un poco en agacharse."]), 15.9, 40.4, "cofre lago", 2.4)
	antorcha(26, 33)
	antorcha(5, 33)
	cristales(24.6, 48.4, 1.3)
	cristales(5.4, 48.6, 1.6)
	cosa(Cosas.Veta.nueva("hierro"), 20.4, 48.6, "hierro lago")
	cosa(Cosas.Veta.nueva("cristal"), 24.6, 34, "cristal lago")
	cosa(Recurso.nuevo("plata"), 6.4, 47, "plata lago")
	for x: float in [-1.4, 2.8]: # la galería hacia la cripta, apuntalada en la pared del fondo
		piezas.entibado_de_pared(x, 38.1, 3.2)
	piezas.candil(0.7, 38.6, 2.9)
	cosa(Cosas.Letrero.nuevo("Galería de los Entierros", ["Al oeste, bajo el bosque y el pueblo, la cripta. Una hora larga a oscuras.",
		"Por aquí llevaban los mineros a los suyos, para no cruzar la plaza con ellos a hombros."]), 3.6, 38.8, "letrero galería")
	piezas.vagoneta(20.6, 33.4, 1.5, 0)
	piezas.trastos(8.2, 33.4, 13)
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
	criatura(Cangrejo, 19.2, 14.4)
	criatura(Babosa, 17, 23.6, {"grande": false})


func _farol() -> void:
	escalera(45, 30.0, 4.2, 2.4)
	antorcha(37.4, 13)
	antorcha(52.6, 13)
	for p: Vector2 in [Vector2(40, 15), Vector2(50, 15), Vector2(40, 22), Vector2(50, 22)]:
		figura("objetos/columna", 3.2, p.x, p.y, 0.5)
	bloque(45, 7.2, 17, Vector3(2.2, 0.6, 1.6), "borde", "losa")
	haz(45, 17, 3.0, 8.0)
	cosa(Cosas.Letrero.nuevo("Pedestal vacío", ["En la piedra hay un hueco con la forma exacta de un farol. No tiene polvo: el polvo está alrededor.",
		"Unas botas claveteadas salen de aquí. Junto a la derecha, un puntito a cada paso, como de alguien que se apoya en un pico."], ""), 45, 18.4, "pedestal")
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
	Juego.conversar("Farol del espejo", ["Un farol de cristal frío. Su luz no calienta, y no es como la de una antorcha.", "Bajo ella, tu sombra tarda un instante en seguirte. (Encender y apagar: {farol}.)"])


func _antesala() -> void:
	antorcha(68.8, 11)
	antorcha(83.2, 9.4)
	# la sala del Espejo
	var vencido := Partida.bandera("caballero_mina")
	_verja_espejo = Pasos.Verja.nueva("espejo", 4.2, 3.7)
	anadir(_verja_espejo, 78, 7.7)
	portico(78, 7.6, 3.7, 6.0)
	# lo que queda del montacargas, junto a la pared del norte
	piezas.vagoneta(70.6, 9.6, 0.5, 2)
	piezas.entibado_de_pared(71.6, 8.4, 3.4)
	piezas.candil(71.6, 8.7, 3.1)
	piezas.trastos(83, 12.2, 21)
	if vencido or Farol.lo_tiene(): # sin farol no se entra: dentro no habría forma de ver nada
		_verja_espejo.quitar()
	else:
		_espera_farol = true
	for x: float in [75.4, 80.6]:
		figura("objetos/estatua", 2.6, x, 9.4, 0.5)
	cosa(Cosas.Letrero.nuevo("Pie de la estatua", ["«Su armadura no se rompe. El suelo, sí.»",
		"Al fondo de la sala ya no hay nadie." if vencido else "Al fondo de la sala hay alguien de pie. Cuando levantas la mano, la levanta."], ""), 75.4, 10.4, "puerta del Espejo")
	cosa(Cosas.Letrero.nuevo("Pie de la otra estatua", ["«Lo que tú alumbras, él también lo ve.»", "«Y cuando el espejo se apague, devuélvele lo suyo.»"], ""), 80.6, 10.4, "segunda estatua")
	for x: float in [67.4, 88.6]:
		antorcha(x, -10.8)
		antorcha(x, 2.6)
	for x: float in [72, 84]:
		figura("objetos/columna", 3.6, x, -11.2, 0.5)
	puntos["sala del Espejo"] = punto(78, 1)
	if vencido:
		Trofeos.poner(self, "esquirla", 81, -5)
		haz(78, -4, 4.4, 9.0, Color(0.95, 0.9, 0.7))
		cosa(Recuerdo.nuevo("Mirarse en el cristal", "Un cristal del suelo", ["Tu reflejo tarda en mirarte. Detrás de él, alguien levanta la mano antes que tú."],
			func() -> Criatura:
				_caballero = criatura(Caballero, 78, -4)
				return _caballero), 78, -9.4, "cristal del recuerdo")
	else:
		_caballero = criatura(Caballero, 78, -4)
		_caballero.derrotada.connect(func(_c: Criatura) -> void:
			Partida.marcar("caballero_mina")
			Remate.crecer("caballero_mina")
			Trofeos.poner(self, "esquirla", 81, -5))
	criatura(Esqueleto, 80, 20)
	criatura(Murcielago, 72, 21)
	criatura(Cangrejo, 73.4, 15.0)
	cosa(Cosas.Veta.nueva("hierro"), 82.8, 24.6, "hierro antesala")
	cosa(Recurso.nuevo("plata"), 69.4, 24.6, "plata antesala")


func _cristales() -> void:
	rampa(60.2, 40.5, 5.0, 1.2, 2.8, -PI / 2)
	rampa(76, 30.8, 3.8, 1.2, 2.8)
	piezas.entibado(76, 33.4, 3.8)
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
	criatura(Cangrejo, 77.5, 38.4)
	# el cuarto que no se ve
	cosa(Cosas.Cofre.nuevo("espejo", {"corazon": 1, "esencia": 3}, ["Un corazón de cristal, y un espejo de mano. En el espejo, la pared por la que has entrado no existe.", "Te sientes más enter{o|a}."]), 95.4, 41.2, "cofre del espejo")
	cosa(Recurso.nuevo("plata"), 97, 40.4, "plata del espejo")
	cristales(92.6, 39.4, 1.6, Color(0.7, 0.5, 1.0))
	cristales(96.6, 43.8, 1.8)


## Opcional: quien quiera lo pasa, y quien no, se da la vuelta. Los números, en datos/ajustes_reto.tres.
## Al otro lado del reto espera lo que hace falta para la sala del Espejo. Quien ya tenga el farol encuentra solo el cofre.
func _vertigo() -> void:
	add_child(RetoSaltos.nuevo(self))
	var s := RetoSaltos.Senal.new()
	s.titulo = "Tablón clavado en la entrada"
	s.paginas = ["«PASO DEL VÉRTIGO. El filón bueno está al otro lado.»",
		"«El techo se cae, pero cruje antes. Las tablas aguantan un suspiro. A mitad de camino hay una cuerda para volver. No es vergüenza usarla.»"]
	cosa(s, 53.8, 50.4, "señal del Vértigo")
	piezas.entibado(55, 48.6, 3.6)
	piezas.candil(55, 48.9, 3.2)
	piezas.trastos(56.0, 56.0, 31)
	cosa(Cosas.Cofre.nuevo("vertigo2", {"corazon": 1, "plata": 4, "esencia": 3}, ["Un corazón de cristal, y plata para llenar los bolsillos. Alguien grabó en la tapa: «Yo también crucé».", "Te sientes más enter{o|a}."]), 97.2, 60.6)
	if not Farol.lo_tiene():
		bloque(97, 5.4, 57.0, Vector3(1.0, 0.6, 1.0), "borde", "losa")
		haz(97, 57, 2.2, 6.0)
		var farol := Cosas.Hallazgo.nuevo("farol", "objetos/farol_mano", _coger_farol)
		farol.position = Vector3(97, 5.4, 57.0)
		add_child(farol)
	antorcha(97.2, 55.4)
	for x: float in [60.0, 65.2, 70.4, 78.6, 84.6, 89.9, 94.0]:
		luz(x, 56.4, 6.6, Color(1.0, 0.72, 0.46), 2.0, 8.5)
	var fondo := Rocalla.new() # agujas en lo hondo del foso
	add_child(fondo)
	var az := RandomNumberGenerator.new()
	az.seed = 77
	for i in 90:
		var g := az.randf_range(0.25, 0.5)
		fondo.poner(Rocalla.AGUJA, Vector3(az.randf_range(57.6, 95.4), -0.1, az.randf_range(55.6, 61.4)), Vector3(g, az.randf_range(0.4, 1.0), g), az.randf() * TAU, Color(0.5, 0.45, 0.6))
	fondo.terminar()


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
