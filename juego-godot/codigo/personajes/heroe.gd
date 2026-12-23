class_name Heroe
extends CharacterBody3D
## El héroe: el dibujo de Edu de pie en el mundo 3D, con altura, sombra y luz de verdad.

signal corazones_cambiados(quedan: int)
signal empieza_golpe
signal caido

const DIRECCIONES := ["frente", "izquierda", "derecha", "espalda"]

@export var ajustes: AjustesHeroe

var corazones := 6
var rumbo := PI                 ## hacia dónde mira (0 = hacia la cámara)
var vivo := true
var control := {}               ## las pruebas automáticas mandan aquí; vacío = teclado o mando

var esquivando := 0.0
var aturdido := 0.0
var invulnerable := 0.0
var _dir := 3
var _paso := 0.0
var _ultimo_paso := 0
var _golpe := {}                ## vacío si no está atacando
var _combo := 0
var _encadena := 0.0
var _espera_esquiva := 0.0
var _quiere_golpe := 0.0
var _quiere_esquiva := 0.0
var _perfecta := false
var _fantasma := 0.0
var _empujon := Vector3.ZERO
var _rojo := 0.0
var _muerto := 0.0
var _moviendo := false
var _y_visible := 0.0
var _inicio: Transform3D
var _t := 0.0
var _cuadros := {}
var _cuadro := ""

@onready var _dibujo: MeshInstance3D = $Dibujo
@onready var _silueta: MeshInstance3D = $Silueta


func _ready() -> void:
	Juego.heroe = self
	collision_layer = Capas.HEROE
	collision_mask = Capas.SUELO | Capas.SOLIDO | Capas.ROMPIBLE | Capas.LIMITE | Capas.OBJETOS
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50)
	_inicio = global_transform
	corazones = maximo()
	_cargar_cuadros()
	_poner_cuadro("quieto")
	_y_visible = global_position.y


func _cargar_cuadros() -> void:
	var nombres := ["quieto"]
	for d: String in DIRECCIONES:
		for i in 4:
			nombres.append("andar_%s_%d" % [d, i])
			nombres.append("ataque_%s_%d" % [d, i])
	for n: String in nombres:
		var t: Texture2D = load("res://arte/heroe/%s.png" % n)
		# En los ataques la espada descentra el dibujo: el centro son los pies.
		var centro := 0.5
		if n.begins_with("ataque"):
			var img := t.get_image()
			var suma := 0.0
			var cuantos := 0
			for y in range(int(img.get_height() * 0.82), img.get_height()):
				for x in img.get_width():
					if img.get_pixel(x, y).a > 0.5:
						suma += x
						cuantos += 1
			centro = suma / maxi(1, cuantos) / img.get_width()
		_cuadros[n] = {"dibujo": t, "relieve": load("res://arte/heroe/%s_relieve.png" % n), "tam": t.get_size(), "centro": centro}


func _poner_cuadro(n: String) -> void:
	if n == _cuadro:
		return
	_cuadro = n
	_dibujo.material_override.set_shader_parameter(&"dibujo", _cuadros[n].dibujo)
	_dibujo.material_override.set_shader_parameter(&"relieve", _cuadros[n].relieve)
	_silueta.material_override.set_shader_parameter(&"dibujo", _cuadros[n].dibujo)


## Lo lleva a otro sitio (al cambiar de zona, al despertar o al caer al agua). Desde aquí empieza de nuevo.
func colocar(donde: Transform3D) -> void:
	_inicio = donde
	global_transform = donde
	velocity = Vector3.ZERO
	esquivando = 0.0
	_golpe = {}
	_y_visible = global_position.y


func reponer() -> void:
	global_transform = _inicio
	velocity = Vector3.ZERO
	corazones = maximo()
	vivo = true
	rumbo = PI
	_dir = 3
	_golpe = {}
	esquivando = 0.0
	aturdido = 0.0
	invulnerable = 0.0
	_muerto = 0.0
	_empujon = Vector3.ZERO
	_y_visible = global_position.y
	corazones_cambiados.emit(corazones)


func maximo() -> int:
	return ajustes.corazones + Partida.corazones_extra


func adelante() -> Vector3:
	return Vector3(sin(rumbo), 0, cos(rumbo))


func _leer() -> Dictionary:
	if not control.is_empty():
		var c := control.duplicate()
		control.golpe = false
		control.esquiva = false
		return c
	if Juego.modo != Juego.Modo.JUGANDO:
		return {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	return {"mueve": Input.get_vector("izquierda", "derecha", "arriba", "abajo"),
		"golpe": Input.is_action_just_pressed("atacar"), "esquiva": Input.is_action_just_pressed("esquivar")}


func _physics_process(delta: float) -> void:
	_t += delta
	invulnerable -= delta
	_espera_esquiva -= delta
	aturdido -= delta
	_encadena -= delta
	var orden := _leer()
	var mueve: Vector2 = orden.mueve.limit_length(1.0)
	if not vivo:
		_muerto += delta
		mueve = Vector2.ZERO
	var quiere := Basis(Vector3.UP, Juego.giro) * Vector3(mueve.x, 0, mueve.y)
	var ocupado := esquivando > 0.0 or aturdido > 0.0 or not vivo
	_quiere_esquiva = 0.18 if orden.esquiva else _quiere_esquiva - delta
	_quiere_golpe = 0.2 if orden.golpe else _quiere_golpe - delta
	if _quiere_esquiva > 0.0 and Partida.sabe(&"dash") and not ocupado and _espera_esquiva <= 0.0:
		_esquivar(quiere)
	elif _quiere_golpe > 0.0 and not ocupado and (_golpe.is_empty() or _golpe.t > ajustes.golpe_tiempo * 0.8):
		_quiere_golpe = 0.0
		_atacar(atan2(quiere.x, quiere.z) if quiere.length() > 0.1 else rumbo)

	var plano := quiere * ajustes.velocidad
	_moviendo = quiere.length() > 0.1 and not ocupado and _golpe.is_empty()
	if esquivando > 0.0:
		esquivando -= delta
		plano = adelante() * ajustes.esquiva_velocidad * (0.45 + 0.55 * esquivando / ajustes.esquiva_tiempo)
		_fantasma -= delta
		if _fantasma <= 0.0:
			_fantasma = 0.045
			Efectos.fantasma(_dibujo.mesh, _marco_fantasma(), _cuadros[_cuadro].dibujo)
	elif not _golpe.is_empty():
		_golpe.t += delta
		plano = adelante() * (ajustes.golpe_avance if _golpe.t < 0.16 else 0.5)
		if _golpe.t > ajustes.golpe_momento and not _golpe.hecho:
			_golpe.hecho = true
			_dar_golpe()
		if not _golpe.is_empty() and _golpe.t > ajustes.golpe_tiempo:
			_golpe = {}
			_encadena = ajustes.golpe_encadenar
	elif _moviendo:
		rumbo = atan2(quiere.x, quiere.z)
		_dir = _direccion(rumbo)
		_paso += delta * ajustes.velocidad * 1.75 * quiere.length()
		if int(_paso / 2.0) != _ultimo_paso:
			_ultimo_paso = int(_paso / 2.0)
			Sonido.tocar("paso", 0.35)
			Efectos.polvo(global_position, 1, 0.15, 0.28, 0.6)
	if aturdido > 0.0:
		plano = _empujon * aturdido * 3.0
	_mover(plano, delta)


func _mover(plano: Vector3, delta: float) -> void:
	velocity = Vector3(plano.x, velocity.y, plano.z)
	var en_suelo := is_on_floor()
	velocity.y = maxf(velocity.y, 0.0) if en_suelo and velocity.y <= 0.0 else velocity.y - ajustes.gravedad * delta
	if en_suelo and plano.length() > 0.1:
		_subir_escalon(plano, delta)
	var caida := velocity.y
	move_and_slide()
	if is_on_floor() and not en_suelo and caida < -6.0:
		Efectos.polvo(global_position, 9, 0.7, 0.55)
		Sonido.tocar("paso", 1.0)
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is RigidBody3D:
			o.apply_central_impulse(-c.get_normal() * Vector3(1, 0, 1) * o.mass * 0.12)
	if global_position.y < -6.0:
		global_transform = _inicio


func _subir_escalon(plano: Vector3, delta: float) -> void:
	var paso := plano * delta + plano.normalized() * 0.04
	if not test_move(global_transform, paso):
		return
	var arriba := Vector3.UP * ajustes.escalon
	if test_move(global_transform, arriba):
		return
	var alto := global_transform.translated(arriba)
	var avance := plano.normalized() * (0.12 + plano.length() * delta)
	if test_move(alto, avance):
		return
	var choque := KinematicCollision3D.new()
	if test_move(alto.translated(avance), -arriba, choque) and choque.get_normal().y > 0.7:
		var sube := ajustes.escalon - choque.get_travel().length()
		if sube > 0.02:
			global_position += Vector3.UP * (sube + 0.01) + plano.normalized() * 0.05


func _direccion(r: float) -> int:
	var a := angle_difference(Juego.giro, r)
	var s := sin(a)
	var c := cos(a)
	if absf(s) > absf(c) * 0.9:
		return 2 if s > 0.0 else 1
	return 0 if c > 0.0 else 3


func _esquivar(quiere: Vector3) -> void:
	_quiere_esquiva = 0.0
	_golpe = {}
	esquivando = ajustes.esquiva_tiempo
	_espera_esquiva = ajustes.esquiva_espera
	if quiere.length() > 0.1:
		rumbo = atan2(quiere.x, quiere.z)
	_dir = _direccion(rumbo)
	invulnerable = maxf(invulnerable, ajustes.esquiva_invulnerable)
	_perfecta = false
	_fantasma = 0.0
	Sonido.tocar("esquiva")
	Efectos.polvo(global_position, 7, 0.5, 0.5)


func _atacar(hacia: float) -> void:
	# Ayuda suave de puntería: solo si la criatura ya está cerca y casi de frente.
	var cerca := 3.8
	var apunta := hacia
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		var d := c.global_position - global_position
		var lejos := Vector2(d.x, d.z).length()
		if c.viva() and lejos < cerca and absf(d.y) < 2.0 and absf(angle_difference(hacia, atan2(d.x, d.z))) < 1.0:
			cerca = lejos
			apunta = atan2(d.x, d.z)
	hacia = apunta
	rumbo = hacia
	_dir = _direccion(rumbo)
	_combo = (_combo + 1) % 3 if _encadena > 0.0 or not _golpe.is_empty() else 0
	_golpe = {"t": 0.0, "hecho": false}
	Sonido.tocar("espada")
	empieza_golpe.emit()


func _dar_golpe() -> void:
	var f := adelante()
	var grande := _combo == 2
	var lado := -1.0 if _combo == 1 else 1.0
	var centro := global_position + f * 0.25 + Vector3.UP * 0.95
	var op := {"radio": 2.5 if grande else 2.1, "ancho": 1.05 if grande else 0.8, "desde": -1.7 * lado, "hasta": 1.7 * lado,
		"inclina": 0.1, "ladea": lado * (0.75 if grande else 0.32), "dura": 0.3 if grande else 0.24}
	if grande:
		op.colores = [Vector3(1.5, 1.4, 1.0), Vector3(1.35, 0.6, 0.1), Vector3(0.8, 0.15, 0.03)]
	Efectos.tajo(centro, rumbo, op)
	Efectos.destello(centro + f, Color(1, 0.78, 0.44) if grande else Color(0.5, 0.75, 1), 2.0 if grande else 1.2)
	_lanzar_objetos(centro + f * 0.9)
	if grande: # el tercer golpe arranca ladrillos
		_golpear_piedra(centro + f * 1.1, f)
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		_golpear_criatura(c, f, grande)


## Barriles, cajas y piedras sueltas salen volando hacia la criatura si está más o menos delante.
func _lanzar_objetos(punto: Vector3) -> void:
	var consulta := PhysicsShapeQueryParameters3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 1.15
	consulta.shape = bola
	consulta.transform.origin = punto
	consulta.collision_mask = Capas.OBJETOS | Capas.ESCOMBROS
	var lanzados := 0
	for toque in get_world_3d().direct_space_state.intersect_shape(consulta, 24):
		var o: Object = toque.collider
		if not o.has_method(&"lanzar") or lanzados >= 5:
			continue
		var devuelve: bool = o.lanzado_por is Criatura
		var hacia := adelante()
		var sube := 3.2
		if is_instance_valid(Juego.criatura) and Juego.criatura.viva():
			var d: Vector3 = Juego.criatura.global_position - o.global_position
			var lejos := Vector2(d.x, d.z).length()
			if lejos < 14.0 and absf(angle_difference(rumbo, atan2(d.x, d.z))) < (1.4 if devuelve else 0.75):
				hacia = Vector3(d.x, 0, d.z).normalized()
				var tiempo := lejos / ajustes.lanzar_velocidad
				sube = d.y / maxf(0.05, tiempo) + 14.0 * tiempo * 0.5
		o.lanzar(self, hacia * ajustes.lanzar_velocidad + Vector3.UP * clampf(sube, 0.5, 9.0))
		lanzados += 1
		if devuelve:
			Juego.congelar(0.1)
			Juego.sacudir(0.35)
			Efectos.chispas(o.global_position, 30, Color(1, 0.8, 0.4), 9.0, hacia)
			Sonido.tocar("bloqueo")


func _golpear_piedra(punto: Vector3, f: Vector3) -> void:
	if Juego.destrozar(punto, 0.42, f * 5.0) > 0:
		Efectos.chispas(punto, 14, Color(1, 0.75, 0.35), 6.0, -f)
		Efectos.polvo(punto, 5, 0.3, 0.4)
		Sonido.tocar("piedra", 0.8)
		Juego.sacudir(0.12)


func _golpear_criatura(c: Criatura, f: Vector3, grande: bool) -> void:
	if not is_instance_valid(c) or not c.viva():
		return
	var d := c.global_position - global_position
	var lejos := maxf(0.01, Vector2(d.x, d.z).length())
	var n := Vector3(d.x, 0, d.z) / lejos
	if lejos - c.radio > ajustes.golpe_alcance or n.dot(f) < ajustes.golpe_arco or absf(c.pies().y - global_position.y) > 1.7:
		return
	var donde := Vector3(c.global_position.x, c.global_position.y + 0.1, c.global_position.z) - n * minf(1.4, c.radio)
	var dano := (1.6 if grande else 1.0) * (1.6 if Partida.espada == "templada" else 1.0)
	match c.recibir_espada(dano, global_position):
		&"bloqueo":
			Sonido.tocar("bloqueo")
			Efectos.chispas(donde, 34, Color(0.5, 0.75, 1), 11.0, -n)
			Efectos.destello(donde, Color(0.6, 0.8, 1), 5.0, 0.25)
			Juego.congelar(0.07)
			Juego.sacudir(0.22)
			aturdido = 0.28
			_empujon = -n * 11.0
			_golpe = {}
		&"roce":
			Sonido.tocar("bloqueo", 0.5)
			Efectos.chispas(donde, 10, Color(0.75, 0.7, 0.65), 6.0, -n)
			Juego.congelar(0.03)
		&"golpe":
			Sonido.tocar("golpe")
			Efectos.chispas(donde, 44 if grande else 26, Color(1, 0.5, 0.12), 10.0, -n)
			Efectos.grava(donde, 7 if grande else 4, 4.5, Color(0.6, 0.25, 0.22), 0.1)
			Efectos.destello(donde, Color(1, 0.65, 0.35), 5.0 if grande else 3.5)
			Juego.congelar(0.11 if grande else 0.07)
			Juego.sacudir(0.38 if grande else 0.2)
			Juego.acercar = 0.07 if grande else 0.03


## Devuelve &"golpe", &"esquiva" (perfecta) o &"nada".
func recibir_golpe(desde: Vector3, fuerza := 1.0) -> StringName:
	if not vivo or Juego.paseo or Juego.modo == Juego.Modo.FIN:
		return &"nada"
	if esquivando > 0.0 or invulnerable > 0.0:
		if esquivando > 0.0 and not _perfecta:
			_perfecta = true
			invulnerable = maxf(invulnerable, 0.45)
			Juego.camara_lenta(0.45)
			Sonido.tocar("esquiva_perfecta")
			Efectos.chispas(global_position + Vector3.UP, 20, Color(0.4, 0.7, 1), 5.0)
			Efectos.destello(global_position + Vector3.UP * 1.6, Color(0.5, 0.72, 1), 3.0, 0.4)
		return &"esquiva"
	corazones -= 1
	invulnerable = ajustes.invulnerable_tras_golpe
	_rojo = 0.35
	aturdido = ajustes.aturdido
	_golpe = {}
	var d := (global_position - desde) * Vector3(1, 0, 1)
	_empujon = d.normalized() * (15.0 if fuerza > 1.0 else 10.0)
	if fuerza > 1.0:
		velocity.y = 6.0
	Sonido.tocar("dano")
	Juego.congelar(0.09)
	Juego.sacudir(0.5)
	Efectos.chispas(global_position + Vector3.UP, 24, Color(1, 0.15, 0.1), 8.0)
	corazones_cambiados.emit(corazones)
	if corazones <= 0:
		vivo = false
		Juego.camara_lenta(0.9)
		caido.emit()
		Juego.terminar(false)
	return &"golpe"


func curar(cuanto: int) -> bool:
	if corazones >= maximo() or not vivo:
		return false
	corazones = mini(maximo(), corazones + cuanto)
	corazones_cambiados.emit(corazones)
	return true


func empujar(d: Vector3) -> void:
	move_and_collide(d * Vector3(1, 0, 1))


func _marco_fantasma() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, Juego.giro) * _dibujo.basis, _dibujo.global_position)


func _process(delta: float) -> void:
	var gira := 0.0
	var estira := 1.0
	var sube := 0.0
	var d: String = DIRECCIONES[_dir]
	if not _golpe.is_empty():
		var k: float = _golpe.t / ajustes.golpe_tiempo
		_poner_cuadro("ataque_%s_%d" % [d, 0 if k < 0.2 else 1 if k < 0.42 else 2 if k < 0.78 else 3])
	elif _moviendo:
		_poner_cuadro("andar_%s_%d" % [d, int(_paso) % 4])
		sube = absf(sin(_paso * 1.57)) * 0.04
	else:
		_poner_cuadro("quieto" if _dir == 0 else "andar_%s_%d" % [d, 0 if _dir == 3 else 1])
		estira = 1.0 + sin(_t * 3.0) * 0.008
	var c: Dictionary = _cuadros[_cuadro]
	var metros := ajustes.altura / 92.0
	var tam := Vector2(c.tam.x * metros, c.tam.y * metros * 1.12)
	var medio := tam.y / 2
	if esquivando > 0.0:
		var k := 1.0 - esquivando / ajustes.esquiva_tiempo
		gira = -(-1.0 if _dir == 1 else 1.0) * k * TAU
		sube = sin(k * PI) * 0.35 + medio * (1.0 - cos(gira))
		estira = 0.82
	elif not vivo:
		gira = clampf(_muerto * 4.0, 0.0, 1.5)
		sube = 0.12
	elif aturdido > 0.0:
		gira = 0.2 * (-1.0 if _empujon.x > 0.0 else 1.0)
	_y_visible = lerpf(_y_visible, global_position.y, 1.0 - exp(-22.0 * delta)) if absf(_y_visible - global_position.y) < 0.6 else global_position.y
	var de_lado := (0.5 - float(c.centro)) * tam.x
	var plano: QuadMesh = _dibujo.mesh
	plano.size = tam
	plano.center_offset = Vector3(0, medio, 0)
	for m: MeshInstance3D in [_dibujo, _silueta]:
		m.basis = Basis(Vector3.BACK, gira) * Basis.from_scale(Vector3(1, estira, 1))
		var ox := de_lado + (sin(gira) * medio if esquivando > 0.0 else 0.0)
		m.global_position = Vector3(global_position.x, _y_visible + sube - 0.03, global_position.z) + Basis(Vector3.UP, Juego.giro) * Vector3(ox, 0, 0)
	_rojo = maxf(0.0, _rojo - delta)
	_dibujo.material_override.set_shader_parameter(&"golpe", _rojo * 2.5)
	_dibujo.visible = not (invulnerable > 0.0 and esquivando <= 0.0 and vivo and int(_t * 14.0) % 2 == 1)
	$Luz.global_position = global_position + Basis(Vector3.UP, Juego.giro) * Vector3(0, 1.7, 1.2)
