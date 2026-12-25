extends ZonaCueva
## La cripta de la Reina, bajo la colina del cementerio.
## Lugares: vestíbulo (0,22), nave (0,10), antecámara (0,-3), sala de la Reina (0,-19), osario (21,12),
## capilla (16,-4), galería de las estatuas (-19,11), tribuna (-18,-1), paso a la mina (25,-5).
## La sala de la Reina mide 24x16 m. Su verja cae cuando ella despierta con el héroe dentro, y se levanta al acabar.

var _reina_viva: Reina
var _verja_reina: Pasos.Verja
var _encerrado := false


func _init() -> void:
	id = &"cripta"
	nombre = "La cripta"


func trazar() -> void:
	clase_pared = Terreno.Pared.MURO
	excavable(Vector2(-30, -30), 66, 62)
	terreno.suave = false
	var L := Terreno.LOSA
	sala(-4, 18, 4, 28, 3.0, L)                 # vestíbulo
	sala(-8, 2, 8, 18, 3.0, L)                  # nave
	sala(-8, -8, 8, 2, 4.2, L)                  # antecámara
	sala(-2, -11, 2, -8, 4.2, L)
	sala(-12, -27, 12, -11, 4.2, L)             # sala de la Reina
	sala(8, 8, 14, 12, 3.0, L)                  # ala este
	sala(14, 4, 28, 20, 0.6, Terreno.TIERRA)  # osario
	sala(23, -2, 26, 4, 0.6, Terreno.TIERRA)
	sala(20, -8, 30, -2, 0.6, Terreno.ROCA)   # antesala de la mina
	sala(30, -6, 36, -3, 0.6, Terreno.ROCA)
	sala(8, -6, 10, -2, 4.2, L)               # foso y capilla
	sala(10, -7, 12, 5, 0.6, Terreno.TIERRA)
	sala(10, 3, 14, 6, 0.6, Terreno.TIERRA)
	sala(12, -7, 19, -1, 4.2, L)
	sala(30, 13, 34, 18, 0.6, L)              # cuarto escondido
	sala(28, 14, 30, 17, 0.6, Terreno.TIERRA)
	sala(-12, 8, -8, 12, 3.0, L)                # ala oeste
	sala(-27, 4, -12, 18, 3.0, L)
	sala(-27, -6, -11, 4, 6.6, L)                 # tribuna
	sala(-11, -6, -8, -2, 6.6, L)
	esconder([Rect2(28, 14, 2, 3), Rect2(30, 13, 4, 5)])
	levantar_roca()


func preparar_ambiente() -> void:
	penumbra(Color(0.50, 0.52, 0.95), 0.50, Color(0.62, 0.72, 1.0), 0.42)


func poblar() -> void:
	super()
	entrada(&"inicio", 0, 23, PI)
	entrada(&"robleda", 0, 23, PI)
	entrada(&"ataud", 24, 15.6, PI)
	entrada(&"salas", -22.5, -3.0, 0)
	entrada(&"mina", 30.6, -4.5, -PI / 2)
	entrada(&"pozo", 26, -4.6, 0)
	anadir(Susurro.nuevo("cripta", ["Todos rezan por la Reina. Nadie pregunta a quién escribía.",
		"Una noche lo puso todo en un papel, sin tachar nada. Lo dobló cuatro veces y no lo mandó nunca.",
		"Quien lo encontró no se atrevió a quemarlo. Prefirió mandar callar a las salas que lo guardan. Desde entonces, allí abajo solo contesta quien sabe escuchar."]), 0, 18)
	salida(0, 27, Vector2(5, 1.2), &"cementerio", &"cripta")
	salida(34, -4.5, Vector2(1.6, 3), &"mina", &"cripta")
	_nave()
	_este()
	_oeste()
	_reina()


func _nave() -> void:
	anadir(Pasos.Verja.nueva("cripta", 8.4, 3.6), 0, 25.4)
	for x: float in [-3.1, 3.1]:
		bloque(x, 6.4, 25.4, Vector3(1.9, 3.4, 0.9), "muro", "losa", 0.3)
	cosa(Pasos.Palanca.nueva("cripta"), -3.0, 20.4, "palanca de la verja")
	antorcha(3.2, 18.8)
	antorcha(-3.2, 18.8)
	escalera(0, 3.94, 6.0, 1.2)
	for z: float in [6.0, 10.6, 15.2]:
		for x: float in [-4.6, 4.6]:
			figura("objetos/columna", 3.6, x, z, 0.5)
	for p: Vector2 in [Vector2(6.6, 3.0), Vector2(-6.6, 3.0), Vector2(6.8, 16.4), Vector2(-6.8, 16.4)]:
		antorcha(p.x, p.y)
	for p: Vector2 in [Vector2(6.8, 13.6), Vector2(-6.8, 6.4), Vector2(-6.8, 13.6)]:
		anadir(Ataud.new(), p.x, p.y)
	figura("objetos/ataud_abierto", 1.5, 6.8, 6.4, 0.6)
	haz(0, 10.5, 4.2, 9.0)
	figura("objetos/calaveras", 0.7, 2.6, 16.8)
	figura("objetos/calaveras", 0.7, -3.4, 8.4)
	poner("entorno/caja", 3.0, 23.6, 0.3)
	poner("entorno/barril", -3.1, 23.4)
	criatura(Sudario, 3.0, 8.0)
	# antecámara
	for x: float in [-3.4, 3.4]:
		antorcha(x, -7.2)
		figura("objetos/estandarte", 2.4, x * 1.75, -7.5)
	var vencida := Partida.bandera("reina_cripta")
	cosa(Cosas.Letrero.nuevo("La puerta de la Reina", ["Cuatro huecos con cera seca: un sol, una luna, una rosa, una corona.",
		"Debajo, arañado con prisa: «Lo dejó escrito. Yo lo bajé donde nadie habla».",
		"Al otro lado no se oye nada. Nada de nada." if vencida else "Al otro lado alguien canta muy bajo. Cuando acercas la mano, se calla."], ""), 2.6, -7.0, "puerta de la Reina")
	cosa(Cosas.Hoguera.nueva("cripta", "El fuego no da humo. Alguien lo cuida. Si caes, despertarás aquí."), -5.0, -1.4, "hoguera cripta")
	figura("objetos/tumba", 1.3, 5.6, -0.6, 0.42)


func _este() -> void:
	antorcha(11, 8.6)
	escalera(17.68, 10, 4.0, 2.4, PI / 2, 0.46)
	cosa(Pasos.Bajada.nueva("Subir por el ataúd", &"cementerio", &"ataud"), 24, 17.6, "subida del ataúd")
	figura("objetos/ataud_abierto", 1.6, 24, 18.6, 0.5)
	haz(24, 17.4, 2.6, 8.0, Color(0.8, 0.85, 1.0))
	antorcha(27, 4.8)
	antorcha(16.4, 4.8)
	for p: Vector2 in [Vector2(27, 7.4), Vector2(20, 5.2), Vector2(15, 14.6), Vector2(26.6, 19), Vector2(17.4, 18.6), Vector2(22, 11.6)]:
		figura("objetos/calaveras", 0.75, p.x, p.y)
	for p: Vector2 in [Vector2(19, 15.4), Vector2(15.4, 17.4)]:
		anadir(Ataud.new(), p.x, p.y)
	cosa(Cosas.Veta.nueva("hierro"), 16.2, 13.6, "hierro osario")
	poner("entorno/caja", 26.8, 10, 0.4, {"guarda_corazon": true})
	poner("entorno/barril", 26.9, 11.4)
	criatura(Esqueleto, 21, 8)
	# la verja de la mina se levanta desde el otro lado
	anadir(Pasos.Verja.nueva("osario", 3.2, 3.6), 24.5, 3.0)
	cosa(Pasos.Palanca.nueva("osario"), 21.6, -3.2, "palanca del osario")
	antorcha(28.6, -7.4)
	cosa(Cosas.Letrero.nuevo("Galería de los Entierros", ["Al este, bajo el pueblo y el bosque, la mina. Una hora larga a oscuras.",
		"Alguien ha grabado debajo una raya por cada minero que hizo el camino a hombros. Son muchas."]), 29.4, -6.6, "letrero galería")
	figura("objetos/rocas", 1.5, 20.8, -7.2, 0.8)
	cosa(Cosas.Veta.nueva("cristal"), 22.8, -7.2, "cristal antesala")
	# la escalera del pozo: justo encima está la plaza de Robleda
	var m := Malla.new()
	for l: float in [-0.4, 0.4]:
		m.caja(Vector3(l - 0.05, 0, -0.05), Vector3(l + 0.05, 5.4, 0.05), Vector2(1.5, 0.27))
	for i in 15:
		m.caja(Vector3(-0.4, 0.3 + i * 0.35, -0.04), Vector3(0.4, 0.38 + i * 0.35, 0.04), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	anadir(mi, 26, -7.5)
	haz(26, -6.8, 2.0, 7.0, Color(0.85, 0.9, 1.0))
	cosa(Pasos.Bajada.nueva("Subir por la escalera", &"robleda", &"pozo", Farol.encendido, "Escalera de hierro", ["Una escalera sube hacia la oscuridad. Sin luz no ves dónde acaba."]), 26, -6.4, "escalera del pozo")
	# el cuarto que no se ve
	cosa(Cosas.Cofre.nuevo("osario", {"esencia": 3, "hierro": 3}, ["Almas y hierro, bajo un vestido de boda sin estrenar.",
		"Y una nota: «La vistieron de reina el mismo día que la enterraron. Nadie avisó a la novia»."]), 32.4, 14.6, "cofre osario")
	luz(32, 15.5, 2.0, Color(0.7, 0.5, 1.0), 1.2, 5.0)
	# al otro lado del foso
	antorcha(18.2, -6.4)
	cosa(Cosas.Cofre.nuevo("capilla", {"traje": "luto"}, ["Ropa de luto, envuelta en encaje negro. Nadie llegó a estrenarla.", "Es exactamente de tu talla. Puedes cambiarte de ropa desde el inventario."]), 17, -4, "cofre capilla")
	figura("objetos/estatua", 2.5, 14.2, -6.3, 0.5)
	figura("objetos/calaveras", 0.75, 11.4, -5.4)
	criatura(Babosa, 11.6, 1.4, {"grande": true})
	criatura(Sudario, 15.4, -3.0)


func _oeste() -> void:
	antorcha(-10, 8.6)
	haz(-19.5, 12, 4.0, 9.0)
	for p: Vector2 in [Vector2(-14, 6), Vector2(-17.6, 6), Vector2(-14, 15.6), Vector2(-18, 15.8), Vector2(-25.6, 15.6)]:
		figura("objetos/estatua", 2.5, p.x, p.y, 0.5)
	for p: Vector2 in [Vector2(-21.4, 15.8), Vector2(-16, 10.9), Vector2(-25.4, 11)]:
		criatura(Estatua, p.x, p.y)
	cosa(Cosas.Letrero.nuevo("Placa", ["«A los que juraron no apartar la vista de ella.»"], ""), -17.6, 7.2, "placa de las estatuas")
	antorcha(-12.8, 4.8)
	antorcha(-26.2, 5.0)
	escalera(-22.4, 9.52, 3.0, 3.6, 0.0, 0.46)
	# tribuna: desde arriba se ve la nave, y se puede saltar a la antecámara
	antorcha(-12.4, -5.2)
	antorcha(-25.6, -5.2)
	figura("objetos/estandarte", 2.4, -19, -5.5)
	for z: float in [-5.4, -2.6]: # pretil roto: desde la cámara no se nota que ahí hay un salto
		bloque(-8.3, 7.2, z, Vector3(0.5, 0.6, 1.2), "muro", "losa", 0.2)
	cosa(Cosas.Cofre.nuevo("tribuna", {"cristal": 2, "esencia": 2}, ["Dos cristales y dos almas, dentro de una caja de música que ya no suena."]), -19, -3.6, "cofre tribuna")
	figura("objetos/columna", 3.4, -15, 2.6, 0.5)
	figura("objetos/columna", 3.4, -19.2, 2.6, 0.5)
	figura("objetos/ataud_abierto", 1.6, -22.5, -5.4, 0.5)
	cosa(Pasos.Bajada.nueva("Mirar dentro del ataúd", &"salas", &"cripta"), -22.5, -4.4, "bajada a las salas")
	criatura(Murcielago, -15, -1)
	criatura(Murcielago, -24, -2)


func _reina() -> void:
	figura("objetos/trono", 3.6, 0, -25.4, 1.0)
	for x: float in [-10.4, 10.4]:
		for z: float in [-25, -13]:
			antorcha(x, z)
	for x: float in [-6, 6]:
		figura("objetos/estandarte", 2.8, x, -26.4)
	puntos["sala de la Reina"] = punto(0, -14)
	_verja_reina = Pasos.Verja.nueva("reina", 4.2, 3.7)
	anadir(_verja_reina, 0, -8.2)
	_verja_reina.quitar()
	if Partida.bandera("reina_cripta"):
		Trofeos.poner(self, "vela", 3, -20)
		haz(0, -19, 5.0, 9.0, Color(0.95, 0.9, 0.7)) # por primera vez entra luz de verdad
		cosa(Recuerdo.nuevo("Sentarse en el trono", "El trono", ["Está frío. Cierras los ojos y alguien empieza a cantar muy bajo, otra vez, desde el principio."],
			func() -> Criatura:
				_reina_viva = criatura(Reina, 0, -19)
				return _reina_viva), 0, -23.8, "trono del recuerdo")
		return
	_reina_viva = criatura(Reina, 0, -19)
	_reina_viva.derrotada.connect(func(_c: Criatura) -> void:
		Partida.marcar("reina_cripta")
		Remate.crecer("reina_cripta")
		Trofeos.poner(self, "vela", 3, -20))


func _process(delta: float) -> void:
	super(delta)
	var pelea := is_instance_valid(_reina_viva) and _reina_viva.despierta() and is_instance_valid(Juego.heroe)
	if not _encerrado and pelea and Juego.heroe.vivo and Juego.heroe.global_position.z < -10.8:
		_encerrado = true
		_verja_reina.cerrar()
	elif _encerrado and not pelea:
		_encerrado = false
		_verja_reina.abrir()
