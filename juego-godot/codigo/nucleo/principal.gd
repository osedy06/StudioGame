extends Node
## Escena de arranque. En la partida normal lleva al héroe de zona en zona, guarda y lo despierta cuando cae.
## Con "zona_inicial" puesta funciona como una sala suelta: así la usan las pruebas de la plaza.

const ZONAS := {&"robleda": "res://codigo/zonas/robleda.gd", &"cementerio": "res://codigo/zonas/cementerio.gd", &"bosque": "res://codigo/zonas/bosque.gd",
	&"cripta": "res://codigo/zonas/cripta.gd", &"mina": "res://codigo/zonas/mina.gd",
	&"jardin": "res://codigo/zonas/jardin.gd", &"salas": "res://codigo/zonas/salas.gd",
	&"pantano": "res://codigo/zonas/pantano.gd", &"hondo": "res://codigo/zonas/hondo.gd",
	&"posada": "res://codigo/zonas/posada.gd", &"posada_juncal": "res://codigo/zonas/posada_juncal.gd",
	&"herreria": "res://codigo/zonas/herreria.gd"}
## Casas por dentro: ni salen en el mapamundi ni tienen avance propio. herramientas/entregar.sh lleva la misma lista.
const INTERIORES := [&"posada", &"posada_juncal", &"herreria"]

@export var zona_inicial: PackedScene

var zona_actual: StringName
var _ultimos := 6
var _segura := Transform3D()
var _t_segura := 0.0
var _t_guardar := 25.0
var _cambiando := false
var _fondo := AudioStreamPlayer.new()

@onready var hud: CanvasLayer = $Interfaz
@onready var camara: Camera3D = $Camara


func _ready() -> void:
	hud.empezar.connect(empezar)
	hud.repetir.connect(repetir)
	hud.salir.connect(salir)
	Juego.en_mundo = zona_inicial == null
	add_child(Musica.new())
	if zona_inicial:
		cargar_zona(zona_inicial)
		return
	hud.comenzar.connect(_nueva)
	Juego.viaje.connect(viajar)
	Juego.caer.connect(_caer)
	Juego.cruzar.connect(_cruzar)
	Juego.tragado.connect(_al_agua)
	add_child(Farol.new())
	add_child(Asaltos.new())
	add_child(Favores.new())
	add_child(Viajeros.new())
	Juego.descansado.connect(_descansar)
	Juego.pelea_terminada.connect(_fin_de_pelea)
	Partida.habilidad_aprendida.connect(func(_id: StringName) -> void: Sonido.tocar("aprender"))
	_fondo.process_mode = PROCESS_MODE_ALWAYS
	_fondo.bus = &"Ambiente"
	add_child(_fondo)
	var h: Heroe = load("res://escenas/personajes/heroe.tscn").instantiate()
	add_child(h)
	_atar_heroe()
	Mundo.crear(Partida.vida)
	_poner_zona(&"robleda", 0.46)
	Juego.zona.despejar_para_el_titulo()
	Juego.criatura = null
	_colocar(Juego.zona.entradas[&"portada"])
	hud.portada_del_mundo()
	Juego.modo = Juego.Modo.PORTADA


func _atar_heroe() -> void:
	var h := Juego.heroe
	Capas.separar_vivo(h)
	h.corazones_cambiados.connect(func(n: int) -> void:
		if n < _ultimos:
			hud.herida()
		_ultimos = n
		hud.corazones(n, h.maximo()))
	hud.corazones(h.maximo(), h.maximo())
	_ultimos = h.maximo()


func cargar_zona(escena: PackedScene) -> void:
	for n in $Zona.get_children():
		n.queue_free()
	var z := escena.instantiate()
	$Zona.add_child(z)
	Capas.separar_vivo(z)
	var criaturas := z.find_children("*", "Criatura", true, false)
	Juego.criatura = criaturas[0] if not criaturas.is_empty() else null
	_atar_heroe()


func empezar() -> void:
	if not Juego.en_mundo:
		Juego.modo = Juego.Modo.JUGANDO
		camara.colocar_en_heroe()
		Juego.decir("Algo duerme entre las ruinas.", 7.0)
		return
	if not Partida.hay():
		hud.paneles.preguntar_quien()
		return
	await hud.velo(1.0)
	var l := Partida.lugar
	if l.is_empty():
		_poner_zona(&"robleda")
		_colocar(Juego.zona.entradas[&"inicio"])
	else:
		_poner_zona(StringName(l.zona))
		await _colocar_guardado(Vector3(l.x, l.y + 0.1, l.z))
	_entrar()


func _nueva(como: String, motivo: int, aspecto := {}) -> void:
	await hud.velo(1.0)
	Partida.nueva(como, motivo, aspecto)
	Mundo.crear(0)
	_poner_zona(&"robleda")
	_colocar(Juego.zona.entradas[&"inicio"])
	Partida.guardar()
	_entrar()


func _entrar() -> void:
	Juego.heroe.reponer()
	hud.corazones(Juego.heroe.corazones, Juego.heroe.maximo())
	Juego.modo = Juego.Modo.JUGANDO
	camara.colocar_en_heroe()
	Juego.decir(Juego.zona.nombre, 4.0)
	await hud.velo(0.0, 0.7)


# ---- Zonas ---------------------------------------------------------------------------------------------

## `hora` fija la luz de la pantalla de título; al jugar manda la hora de la partida.
func _poner_zona(a: StringName, hora := -1.0) -> void:
	if is_instance_valid(Juego.zona) and Juego.zona is ZonaMapa and Juego.modo != Juego.Modo.PORTADA:
		Juego.zona.guardar_mapa()
	Efectos.limpiar()
	Juego.criatura = null
	for n in $Zona.get_children():
		$Zona.remove_child(n)
		n.free()
	zona_actual = a
	Ambiente.hora_titulo = hora
	var z: ZonaMapa = load(ZONAS[a]).new()
	$Zona.add_child(z)
	Capas.separar_vivo(z)
	_sonar_fondo()


func _colocar(donde: Transform3D) -> void:
	Juego.heroe.rumbo = donde.basis.get_euler().y
	Juego.heroe.colocar(Transform3D(Basis(), donde.origin))
	_segura = Transform3D(Basis(), donde.origin)


## Un sitio guardado puede haber quedado dentro de una pared si el mapa ha cambiado de una versión a otra:
## entonces se aparece en el hueco libre más cercano.
func _colocar_guardado(p: Vector3) -> void:
	p.y = maxf(p.y, Juego.zona.suelo(p.x, p.z) + 0.1) # donde antes era más bajo, encima del suelo de ahora
	_colocar(Transform3D(Basis(), p))
	for i in 2: # los choques de la zona nueva no existen hasta el paso siguiente
		await get_tree().physics_frame
	_colocar(Transform3D(Basis(), hueco_cerca(p)))


## El punto libre más cercano a "p", a su misma altura; si no hay ninguno, "p".
func hueco_cerca(p: Vector3) -> Vector3:
	var cuerpo := CapsuleShape3D.new()
	cuerpo.radius = 0.25
	cuerpo.height = 1.2
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = cuerpo
	consulta.collision_mask = Capas.SOLIDO | Capas.LIMITE
	var espacio := Juego.heroe.get_world_3d().direct_space_state
	for anillo in 17:
		var radio := anillo * 0.5
		for i in maxi(1, anillo * 6):
			var q := p + Vector3(radio, 0, 0).rotated(Vector3.UP, TAU * i / maxi(1, anillo * 6))
			consulta.transform.origin = q + Vector3.UP * 1.0
			if not espacio.intersect_shape(consulta, 1).is_empty() or (Juego.zona is ZonaMapa and Juego.zona.terreno.cerrado(q.x, q.z)):
				continue
			if anillo == 0:
				return p
			var suelo := Juego.suelo_en(q.x, q.z, p.y + 1.2)
			if absf(suelo - p.y) < 0.6 and suelo > Juego.zona.y_agua and suelo > Juego.zona.suelo(q.x, q.z) - 0.3: # y no por debajo de una terraza
				return Vector3(q.x, suelo + 0.1, q.z)
	return p


func viajar(a: StringName, entrada: StringName) -> void:
	if _cambiando:
		return
	_cambiando = true
	Juego.modo = Juego.Modo.LEYENDO
	await hud.velo(1.0)
	if a != zona_actual:
		_poner_zona(a)
	_colocar(Juego.zona.entradas[entrada])
	camara.colocar_en_heroe()
	Juego.modo = Juego.Modo.JUGANDO
	guardar()
	Juego.decir(Juego.zona.nombre, 3.0)
	_cambiando = false
	await hud.velo(0.0, 0.5)


func guardar() -> void:
	var p := _segura.origin
	Partida.lugar = {"zona": String(zona_actual), "x": p.x, "y": p.y, "z": p.z}
	Juego.zona.guardar_mapa()
	Partida.guardar()


func salir() -> void:
	if Juego.en_mundo and Partida.hay() and Juego.heroe.vivo:
		guardar()
	get_tree().quit()


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST and Juego.en_mundo and Partida.hay() and Juego.modo in [Juego.Modo.JUGANDO, Juego.Modo.PAUSA] and Juego.heroe.vivo:
		guardar()


## Descansar cura (en el banco de una posada, solo hasta la mitad), guarda, hace volver a las criaturas y, si es de noche,
## espera al amanecer.
func _descansar(donde: Node3D) -> void:
	var p := Juego.heroe.global_position
	Partida.descanso = {"zona": String(zona_actual), "x": p.x, "y": p.y, "z": p.z, "id": donde.get("id")}
	_segura = Transform3D(Basis(), p)
	if Ambiente.es_de_noche():
		# la noche que se duerme también cuenta para lo que está creciendo
		var dormido := fposmod(0.04 - Partida.hora, 1.0) * Ambiente.MINUTOS * 60.0
		Partida.tiempo += dormido
		Partida.hora = 0.04
	Trofeos.descansar()
	var hasta := ceili(Juego.heroe.maximo() / 2.0) if donde.get("a_medias") == true else Juego.heroe.maximo()
	Juego.heroe.curar(maxi(0, hasta - Juego.heroe.corazones))
	guardar()
	await get_tree().process_frame
	while Juego.modo == Juego.Modo.LEYENDO:
		await get_tree().process_frame
	_cambiando = true
	Juego.modo = Juego.Modo.LEYENDO
	await hud.velo(1.0)
	_poner_zona(zona_actual)
	_colocar(Transform3D(Basis(), p + Vector3.UP * 0.05))
	camara.colocar_en_heroe()
	Juego.modo = Juego.Modo.JUGANDO
	_cambiando = false
	await hud.velo(0.0, 0.6)


func _fin_de_pelea(victoria: bool) -> void:
	if victoria:
		Juego.zona.pelea_ganada()
	elif Juego.en_mundo:
		# en el momento de caer, y guardado: cerrar el juego en esta pantalla no devuelve nada
		var perdido := Recursos.perder_bolsa()
		if not perdido.is_empty():
			hud.contar_perdida(perdido)
			Partida.guardar()


func repetir() -> void:
	get_tree().paused = false
	if not Juego.en_mundo:
		Juego.zona.reponer()
		Juego.modo = Juego.Modo.JUGANDO
		camara.colocar_en_heroe()
		return
	if _cambiando:
		return
	_cambiando = true
	await hud.velo(1.0)
	# Se despierta en otra vida: el mundo se baraja, el mapa visto se vuelve sepia y se conserva lo aprendido.
	Juego.zona.guardar_mapa()
	Partida.vida += 1
	Trofeos.descansar()
	Partida.agotados = {}   # en la otra vida, el bosque está entero
	for z: String in Partida.mapas:
		Partida.mapas[z].visto = Partida.mapas[z].visto.replace("2", "1")
	Mundo.crear(Partida.vida)
	Partida.hora = 0.05
	var d := Partida.descanso
	Juego.modo = Juego.Modo.PORTADA
	_poner_zona(&"robleda" if d.is_empty() else StringName(d.zona))
	if d.is_empty():
		_colocar(Juego.zona.entradas[&"inicio"])
	else:
		await _colocar_guardado(Vector3(d.x, d.y + 0.1, d.z))
	_cambiando = false
	_entrar()
	guardar()


# ---- Mientras se juega -------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if Juego.modo != Juego.Modo.JUGANDO:
		return
	# la bestia se despierta si el héroe se acerca demasiado
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		if c is Bestia and c.viva() and not c.despierta() and c.pies().distance_to(Juego.heroe.global_position) < 5.0:
			c.despertar()
	if not Juego.en_mundo or _cambiando:
		return
	_t_segura -= delta
	if _t_segura <= 0.0:
		_t_segura = 0.2
		_apuntar_suelo_seguro()
	var h := Juego.heroe
	if h.vivo and h.global_position.y < maxf(Juego.zona.y_agua, -2.4):
		_al_agua()
	_t_guardar -= delta
	if _t_guardar <= 0.0 and not Juego.en_pelea() and h.vivo:
		_t_guardar = 25.0
		guardar()


## Recuerda el último sitio llano y lejos de los bordes, para volver ahí si se cae al agua o a un hueco.
func _apuntar_suelo_seguro() -> void:
	var h := Juego.heroe
	if not h.is_on_floor() or not h.vivo:
		return
	var p := h.global_position
	for f: Fango in get_tree().get_nodes_in_group(&"fango"):
		if f.contiene(p):
			return
	for d: Vector3 in [Vector3(0.9, 0, 0), Vector3(-0.9, 0, 0), Vector3(0, 0, 0.9), Vector3(0, 0, -0.9)]:
		if absf(Juego.suelo_en(p.x + d.x, p.z + d.z, p.y + 1.2) - p.y) > 0.7:
			return
	_segura = Transform3D(Basis(), p + Vector3.UP * 0.05)


## Un parpadeo a oscuras y se está en otro sitio de la misma zona, sin avisar de nada.
func _cruzar(donde: Transform3D) -> void:
	if _cambiando:
		return
	_cambiando = true
	Juego.modo = Juego.Modo.LEYENDO
	await hud.velo(1.0, 0.22)
	_colocar(donde)
	camara.colocar_en_heroe(false)
	Juego.modo = Juego.Modo.JUGANDO
	_cambiando = false
	await hud.velo(0.0, 0.3)


## El suelo no estaba: todo se oscurece y se despierta más abajo.
func _caer(entrada: StringName) -> void:
	if _cambiando:
		return
	_cambiando = true
	var h := Juego.heroe
	Sonido.tocar("derrumbe", 0.6)
	Efectos.polvo(h.global_position, 14, 0.8, 0.6)
	Juego.modo = Juego.Modo.LEYENDO
	h.set_physics_process(false)
	var baja := create_tween()
	baja.tween_property(h, "global_position:y", h.global_position.y - 3.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await hud.velo(1.0, 0.35)
	baja.kill() # si no, sigue bajando al héroe en el sitio nuevo y lo mete bajo el suelo
	h.set_physics_process(true)
	_colocar(Juego.zona.entradas[entrada])
	camara.colocar_en_heroe()
	Juego.sacudir(0.5)
	Sonido.tocar("impacto", 0.7)
	Efectos.polvo(h.global_position, 16, 0.9, 0.7)
	h.invulnerable = 1.5
	for s: Mentiras.SueloFalso in get_tree().get_nodes_in_group(&"suelos_falsos"):
		s._cae = false
	Juego.modo = Juego.Modo.JUGANDO
	_cambiando = false
	await hud.velo(0.0, 0.7)


func _al_agua() -> void:
	if _cambiando:
		return
	_cambiando = true
	var h := Juego.heroe
	Sonido.tocar("salpicar")
	Efectos.chispas(Vector3(h.global_position.x, h.global_position.y + 0.5, h.global_position.z), 40, Color(0.6, 0.85, 1.0), 7.0)
	Juego.modo = Juego.Modo.LEYENDO
	await hud.velo(1.0, 0.25)
	h.colocar(Juego.zona.vuelta(_segura))
	if h.corazones > 1:
		h.corazones -= 1
		h.corazones_cambiados.emit(h.corazones)
	h.invulnerable = 1.5
	camara.colocar_en_heroe(false)
	Juego.modo = Juego.Modo.JUGANDO
	_cambiando = false
	await hud.velo(0.0, 0.3)


# ---- Sonido de fondo -----------------------------------------------------------------------------------------

var _suena := ""
var _cambio_fondo: Tween


## El sonido de fondo entra y sale despacio al cambiar de zona, de día a noche.
func _sonar_fondo() -> void:
	var cual: String = Juego.zona.sonido_fondo()
	if cual == _suena or Sonido.silencio:
		return
	_suena = cual
	if _cambio_fondo:
		_cambio_fondo.kill()
	_cambio_fondo = create_tween()
	if _fondo.playing:
		_cambio_fondo.tween_property(_fondo, "volume_db", -50.0, 0.8)
	_cambio_fondo.tween_callback(_poner_fondo.bind(cual))
	_cambio_fondo.tween_property(_fondo, "volume_db", -6.0, 1.5)


func _poner_fondo(cual: String) -> void:
	var s: AudioStreamOggVorbis = load("res://sonidos/%s.ogg" % cual)
	s.loop = true
	_fondo.volume_db = -50.0
	if _fondo.stream != s or not _fondo.playing:
		_fondo.stream = s
		_fondo.play()


func _process(_delta: float) -> void:
	if Juego.en_mundo and is_instance_valid(Juego.zona) and Juego.zona is ZonaMapa and Engine.get_process_frames() % 60 == 0:
		_sonar_fondo()
