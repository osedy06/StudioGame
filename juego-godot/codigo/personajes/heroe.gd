class_name Heroe
extends CharacterBody3D
## El héroe: lo que se puede hacer con él. Cómo se ve y se mueve su cuerpo está en cuerpo_heroe.gd.
## Saltar y bloquear se sabe desde el principio; el dash y el segundo salto se aprenden explorando (Partida.sabe).

signal corazones_cambiados(quedan: int)
signal empieza_golpe
signal caido
signal bloqueado
signal atravesado(quien: Criatura)
signal rematado                    ## cae el remate en salto

@export var ajustes: AjustesHeroe

var corazones := 6
var rumbo := PI                 ## hacia dónde mira (0 = hacia la cámara)
var vivo := true
var control := {}               ## las pruebas automáticas mandan aquí; vacío = teclado o mando

var corriendo := false
var bloqueando := false
var sigilo := false             ## agachado y despacio: se le oye y se le nota menos
var guardia := 1.0              ## aguante del bloqueo; a cero, se abre
var intento := 0.0              ## quiere cubrirse pero le han quitado el gesto: levanta la espada y no aguanta
var parando := 0.0              ## acaba de parar un golpe con la espada
var desarmado := false          ## alguien tiene su espada: pega con los puños
var derribado := 0.0            ## segundos en el suelo tras un golpe fuerte
var esquivando := 0.0
var aturdido := 0.0
var invulnerable := 0.0
var frena := 1.0                ## lo pone el barro en cada paso: 1 es andar normal
var hundido := 0.0              ## 0 a 1, lo que se lo ha tragado el barro
var aguanta := 1.0              ## lo que le queda de paso ligero
var _sobre := false             ## corre sobre el agua
var _onda := 0.0
var faena: Faena                ## talar y picar
var voltereta := -1.0           ## 0 a 1 durante el segundo salto; -1 si no
var _aire := 0.0                ## segundos desde que dejó de pisar
var _saltos := 0                ## los que ha gastado desde que dejó de pisar
var _dash_aire := false         ## en el aire solo hay un dash
var _sube := false              ## sigue apretando el salto
var _quiere_salto := 0.0
var _cae := 0.0                 ## acaba de tocar tierra: dobla las rodillas
var _sombra: MeshInstance3D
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
var _moviendo := false
var _y_visible := 0.0
var _inicio: Transform3D
var _t := 0.0
var _bloquea_desde := 0.0
var _tocada := &""              ## última dirección pulsada, y cuándo
var _tocada_en := 0.0
var _peleando := 0.0            ## segundos que faltan para enfundar la espada
var _pedia_bloqueo := false
var agotado := false            ## se quedó sin aguante: no se cubre hasta recuperar un poco
var contra := 0.0               ## segundos que quedan para devolver el golpe
var carga := 0.0                ## 0 a 1: el golpe cargado; a 1 está listo
var _aprieta := 0.0             ## segundos con el ataque pulsado
var _rematable := 0.0           ## segundos que quedan para saltar y rematar
var _salto_de_remate := false   ## ha saltado tras el tercer golpe: atacar en el aire remata
var _rematando := -1.0          ## segundos desde que empezó el remate; -1 si no
var _va_a := Vector3.ZERO       ## hacia dónde vuela en el remate
var _cruzados := {}             ## a quién ha cruzado con el dash, y cuándo
var _eco := -1.0                ## lo que falta para que el reflejo repita el remate
var _eco_en := Transform3D.IDENTITY
var _enfrente: Criatura         ## a quién mira mientras se cubre

@onready var cuerpo: CuerpoHeroe = $Cuerpo
@onready var _piel: ShaderMaterial = cuerpo.malla.material_override
@onready var _tela: ShaderMaterial = cuerpo.capa.piel


func _ready() -> void:
	Juego.heroe = self
	faena = Faena.new()
	faena.heroe = self
	add_child(faena)
	cuerpo.equipar()
	collision_layer = Capas.HEROE
	collision_mask = Capas.SUELO | Capas.SOLIDO | Capas.ROMPIBLE | Capas.LIMITE | Capas.OBJETOS
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50)
	_inicio = global_transform
	corazones = maximo()
	_y_visible = global_position.y
	_poner_sombra()


## Lo lleva a otro sitio (al cambiar de zona, al despertar o al caer al agua). Desde aquí empieza de nuevo.
func colocar(donde: Transform3D) -> void:
	_inicio = donde
	global_transform = donde
	velocity = Vector3.ZERO
	esquivando = 0.0
	derribado = 0.0
	hundido = 0.0
	aguanta = 1.0
	_sobre = false
	_saltos = 0
	voltereta = -1.0
	_golpe = {}
	_y_visible = global_position.y
	cuerpo.capa.recolocar()


func reponer() -> void:
	global_transform = _inicio
	velocity = Vector3.ZERO
	corazones = maximo()
	vivo = true
	rumbo = PI
	_golpe = {}
	esquivando = 0.0
	aturdido = 0.0
	invulnerable = 0.0
	derribado = 0.0
	hundido = 0.0
	aguanta = 1.0
	bloqueando = false
	_peleando = 0.0
	agotado = false
	contra = 0.0
	carga = 0.0
	_aprieta = 0.0
	_rematando = -1.0
	_salto_de_remate = false
	_rematable = 0.0
	_eco = -1.0
	cuerpo.enfundar(true, true)
	if desarmado:
		sin_espada(false)
	guardia = 1.0
	_empujon = Vector3.ZERO
	_y_visible = global_position.y
	corazones_cambiados.emit(corazones)


## ¿Va sin peso? Corriendo, el barro no lo agarra y el agua lo sostiene.
func ligero() -> bool:
	return Partida.sabe(&"ligero") and corriendo and aguanta > 0.0 and Vector2(velocity.x, velocity.z).length() > 3.0


## Corre sobre el agua mientras no se pare y le quede aguante. Las ondas crecen cuando se acaba.
func _pisar_agua(plano: Vector3, delta: float) -> bool:
	var z := Juego.zona as ZonaMapa
	var anda := Partida.sabe(&"agua") # no se cansa, ni tiene que correr
	if not z or not (anda or Partida.sabe(&"ligero")):
		return false
	if is_on_floor():
		if hundido <= 0.0:
			aguanta = minf(1.0, aguanta + delta / ajustes.ligero_vuelve)
		return false
	var y := z.agua_en(global_position.x, global_position.z)
	if y < -90.0 or not vivo or (not anda and (not corriendo or plano.length() < 3.0)) or global_position.y > y + 0.06 or global_position.y < y - 0.3:
		return false
	if anda:
		if velocity.y > 0.5: # está saltando
			return false
		_aire = 0.0
		_saltos = 0
		_dash_aire = false
	else:
		aguanta -= delta / ajustes.ligero_tiempo
		if aguanta <= 0.0:
			return false
	global_position.y = move_toward(global_position.y, y + 0.02, delta * 4.0)
	velocity.y = 0.0
	_onda -= delta
	if _onda <= 0.0 and (not anda or plano.length() > 0.5):
		_onda = 0.24 if corriendo else 0.4
		Sonido.tocar("salpicar", 0.25 + 0.35 * (1.0 - aguanta))
		Efectos.chispas(global_position, 5 + int(14.0 * (1.0 - aguanta)), Color(0.6, 0.85, 0.95), 2.5 + 2.5 * (1.0 - aguanta))
	return true


func sin_espada(falta: bool) -> void:
	desarmado = falta
	cuerpo.sin_espada(falta)


func andando() -> bool:
	return _moviendo


## Al cubrirse puede retroceder sin dar la espalda.
func andar_atras() -> bool:
	return bloqueando and Vector3(velocity.x, 0, velocity.z).dot(adelante()) < -0.1


func en_el_aire() -> bool:
	return _aire > 0.07 and not _sobre


func cayendo() -> float:
	return clampf(_cae / 0.16, 0.0, 1.0)


## Punto del golpe, de 0 a 1; -1 si no está atacando.
func golpe_k() -> float:
	return -1.0 if _golpe.is_empty() else clampf(_golpe.t / ajustes.golpe_tiempo, 0, 1)


func combo() -> int:
	return _combo


## El pie toca el suelo.
func pisa(donde: Vector3) -> void:
	if sigilo:
		Sonido.tocar("paso", 0.06)
		return
	Sonido.tocar("paso", 0.5 if corriendo else 0.3)
	Efectos.polvo(donde, 2 if corriendo else 1, 0.15, 0.3 if corriendo else 0.2, 0.6)


func maximo() -> int:
	return ajustes.corazones + Partida.corazones_extra


func adelante() -> Vector3:
	return Vector3(sin(rumbo), 0, cos(rumbo))


func _leer() -> Dictionary:
	if not control.is_empty():
		var c := control.duplicate()
		control.golpe = false
		control.esquiva = false
		control.salta = false
		return c.merged({"corre": true, "bloquea": false, "salta": false, "sube": true, "carga": false})
	if Juego.modo != Juego.Modo.JUGANDO:
		_tocada = &""
		return {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": false, "bloquea": false, "salta": false, "sube": false, "carga": false}
	var toca := not Juego.recien_vuelto()
	return {"mueve": Input.get_vector("izquierda", "derecha", "arriba", "abajo"),
		"golpe": toca and Input.is_action_just_pressed("atacar"), "esquiva": (toca and Input.is_action_just_pressed("esquivar")) or _doble_toque(),
		"corre": Input.is_action_pressed("correr"), "bloquea": Input.is_action_pressed("bloquear"), "carga": Input.is_action_pressed("atacar"),
		"sigilo": Input.is_action_pressed("sigilo"),
		"salta": toca and Input.is_action_just_pressed("saltar"), "sube": Input.is_action_pressed("saltar")}


## Pulsar dos veces seguidas la misma dirección es un dash hacia ella. La palanca del mando no cuenta: para eso tiene su botón.
func _doble_toque() -> bool:
	for d: StringName in [&"izquierda", &"derecha", &"arriba", &"abajo"]:
		if Input.is_action_just_pressed(d) and Input.get_action_strength(d) > 0.95:
			var doble := d == _tocada and _t - _tocada_en < ajustes.doble_toque
			_tocada = &"" if doble else d
			_tocada_en = _t
			if doble:
				return true
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	invulnerable -= delta
	_espera_esquiva -= delta
	aturdido -= delta
	_encadena -= delta
	var orden := _leer()
	var mueve: Vector2 = orden.mueve.limit_length(1.0)
	derribado -= delta
	parando -= delta
	intento -= delta
	contra -= delta
	_rematable -= delta
	_seguir_eco(delta)
	if not vivo:
		mueve = Vector2.ZERO
	var quiere := Basis(Vector3.UP, Juego.giro) * Vector3(mueve.x, 0, mueve.y)
	faena.avanzar(delta, mueve.length() > 0.2 or orden.golpe or orden.esquiva or orden.bloquea or orden.salta)
	var ocupado := faena.activa() or esquivando > 0.0 or aturdido > 0.0 or derribado > 0.0 or not vivo or _rematando >= 0.0
	_quiere_esquiva = 0.18 if orden.esquiva else _quiere_esquiva - delta
	_quiere_salto = 0.13 if orden.salta else _quiere_salto - delta
	_sube = _sube and orden.sube
	_quiere_golpe = 0.2 if orden.golpe else _quiere_golpe - delta
	var cubre: bool = orden.bloquea and not ocupado and _golpe.is_empty() and not agotado and Partida.sabe(&"bloquear")
	if orden.bloquea and not _pedia_bloqueo and not ocupado and _golpe.is_empty() and not Partida.sabe(&"bloquear"):
		intento = 0.4
		Sonido.tocar("bloqueo", 0.25)
	if orden.bloquea and not _pedia_bloqueo: # solo cuenta como a tiempo si acaba de pulsar
		_bloquea_desde = _t
		if cubre:
			_gastar(ajustes.guardia_alzar)
	_pedia_bloqueo = orden.bloquea
	bloqueando = cubre
	_llevar_espada(delta)
	if bloqueando:
		_gastar(delta * ajustes.guardia_por_segundo)
	elif carga <= 0.0:
		guardia = minf(1.0, guardia + delta * ajustes.guardia_vuelve)
		agotado = agotado and guardia < ajustes.guardia_minima
	_cargar(delta, orden.carga and not ocupado and not bloqueando)
	sigilo = orden.get("sigilo", false) and not bloqueando and not ocupado and _golpe.is_empty()
	corriendo = orden.corre and not bloqueando and not sigilo and carga <= 0.0
	if _quiere_esquiva > 0.0 and Partida.sabe(&"dash") and not ocupado and _espera_esquiva <= 0.0 and not (_dash_aire and not is_on_floor()):
		_esquivar(quiere)
	elif _quiere_salto > 0.0 and not ocupado and (_golpe.is_empty() or _rematable > 0.0) and _puede_saltar():
		_salto_de_remate = _rematable > 0.0 and _saltos == 0 and _aire <= ajustes.salto_perdon
		_golpe = {}
		_saltar()
	elif _quiere_golpe > 0.0 and not ocupado and _salto_de_remate and _aire > 0.05:
		_rematar(atan2(quiere.x, quiere.z) if quiere.length() > 0.1 else rumbo)
	elif _quiere_golpe > 0.0 and not ocupado and (_golpe.is_empty() or _golpe.t > ajustes.golpe_tiempo * 0.8):
		_quiere_golpe = 0.0
		_atacar(atan2(quiere.x, quiere.z) if quiere.length() > 0.1 else rumbo)

	var plano := quiere * (ajustes.velocidad_correr * Trajes.paso() if corriendo else ajustes.velocidad_bloqueo if bloqueando or carga > 0.0 else ajustes.velocidad_sigilo if sigilo else ajustes.velocidad)
	_moviendo = quiere.length() > 0.1 and not ocupado and _golpe.is_empty()
	if esquivando > 0.0:
		esquivando -= delta
		if Partida.sabe(&"sombra"):
			_atravesar()
		plano = adelante() * ajustes.esquiva_velocidad * (0.45 + 0.55 * esquivando / ajustes.esquiva_tiempo)
		_fantasma -= delta
		if _fantasma <= 0.0:
			_fantasma = 0.045
			Efectos.fantasma(cuerpo.foto(), cuerpo.global_transform)
	elif _rematando >= 0.0:
		_rematando += delta
		plano = _va_a
		if Remate.tiene("reina_cripta"):
			invulnerable = maxf(invulnerable, 0.12)
			_fantasma -= delta
			if _fantasma <= 0.0:
				_fantasma = 0.06
				Efectos.fantasma(cuerpo.foto(), cuerpo.global_transform)
	elif not _golpe.is_empty():
		_golpe.t += delta
		plano = adelante() * (ajustes.golpe_avance if _golpe.t < 0.16 else 0.5)
		if _golpe.t > ajustes.golpe_momento and not _golpe.hecho:
			_golpe.hecho = true
			_dar_golpe()
		if not _golpe.is_empty() and _golpe.t > ajustes.golpe_tiempo:
			_golpe = {}
			_encadena = ajustes.golpe_encadenar
	elif _moviendo or bloqueando:
		var hacia := atan2(quiere.x, quiere.z) if _moviendo else rumbo
		_enfrente = _quien_ataca() if bloqueando else null
		if _enfrente:
			var d := _enfrente.global_position - global_position
			hacia = atan2(d.x, d.z)
		rumbo = lerp_angle(rumbo, hacia, 1.0 - exp(-ajustes.giro * delta))
	if faena.activa():
		plano = faena.paso()
	if aturdido > 0.0:
		plano = _empujon * aturdido * 3.0
	elif derribado > 0.0:
		plano = Vector3.ZERO
	plano *= frena
	frena = 1.0
	_mover(plano, delta)


## La espada va en la funda y sale al atacar, cubrirse o recibir un golpe (al momento), o si hay una criatura despierta cerca (sin prisa).
func _llevar_espada(delta: float) -> void:
	_peleando -= delta
	var ya := bloqueando or carga > 0.0 or intento > 0.0 or not _golpe.is_empty() or aturdido > 0.0 or derribado > 0.0
	if ya or _amenaza():
		_peleando = ajustes.guardar_tras
	if ya and cuerpo.enfundada:
		cuerpo.enfundar(false, true)
		if not desarmado:
			Sonido.tocar("desenvaina", 0.6)
	cuerpo.escudo.visible = Partida.tiene_escudo() and Partida.sabe(&"bloquear")
	if not ya and not faena.activa() and vivo:
		cuerpo.enfundar(_peleando <= 0.0)


## A quién mirar al cubrirse: primero quien está atacando; si nadie, la criatura despierta más cercana.
func _quien_ataca() -> Criatura:
	var mejor: Criatura
	var gana := INF
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		if not c.viva() or not c.encarar():
			continue
		var lejos := c.global_position.distance_to(global_position)
		if lejos > ajustes.encara_a and c.peso_camara < 1.0:
			continue
		var cuenta := lejos - (100.0 if c.atacando() else 0.0) - (1.0 if c == _enfrente else 0.0)
		if cuenta < gana:
			gana = cuenta
			mejor = c
	return mejor


## Gasta aguante. Al acabarse baja la guardia hasta recuperar un poco.
func _gastar(cuanto: float) -> void:
	if Partida.tiempo < Partida.ciudad.get("infusion", -1.0): # la de la herborista
		cuanto *= 0.5
	guardia = maxf(0.0, guardia - cuanto)
	if guardia <= 0.0 and not agotado:
		agotado = true
		bloqueando = false
		Sonido.tocar("bloqueo", 0.35)


## Golpe cargado: con la espada templada, mantener el ataque y soltarlo cuando la hoja se enciende.
func _cargar(delta: float, aprieta: bool) -> void:
	if aprieta and Partida.espada == "templada" and not desarmado and not agotado:
		_aprieta += delta
		if _golpe.is_empty() and _aprieta > ajustes.golpe_tiempo:
			var antes := carga
			carga = minf(1.0, carga + delta / ajustes.carga_tiempo)
			if carga >= 1.0 and antes < 1.0:
				Sonido.tocar("espada_lista", 0.8)
				Efectos.destello(cuerpo.punta_espada(), Color(0.45, 0.85, 1), 4.0, 0.3)
				Efectos.chispas(cuerpo.punta_espada(), 16, Color(0.5, 0.85, 1), 3.5)
		return
	if carga >= 1.0 and not aprieta and Juego.modo == Juego.Modo.JUGANDO and aturdido <= 0.0 and derribado <= 0.0 and vivo and esquivando <= 0.0 and not bloqueando:
		_gastar(ajustes.carga_guardia)
		_atacar(rumbo, true)
	carga = 0.0
	_aprieta = 0.0


func _amenaza() -> bool:
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		if c.viva() and c.despierta() and c.global_position.distance_to(global_position) < ajustes.alerta:
			return true
	return false


func _mover(plano: Vector3, delta: float) -> void:
	velocity = Vector3(plano.x, velocity.y, plano.z)
	var en_suelo := is_on_floor()
	if en_suelo and velocity.y <= 0.0:
		_aire = 0.0
		_saltos = 0
		_dash_aire = false
		_salto_de_remate = false
	else:
		_aire += delta
	if velocity.y > 0.0 and _saltos > 0 and not _sube and _rematando < 0.0: # tecla suelta: salto corto
		velocity.y = minf(velocity.y, ajustes.salto * ajustes.salto_corto)
	velocity.y = maxf(velocity.y, 0.0) if en_suelo and velocity.y <= 0.0 else velocity.y - ajustes.gravedad * delta * (ajustes.remate_peso if _rematando >= 0.0 else 1.0)
	if esquivando > 0.0 and not en_suelo:
		velocity.y = 0.0 # el dash no pierde altura: cruza huecos
		_dash_aire = true
	_sobre = _pisar_agua(plano, delta)
	if (en_suelo or _sobre) and plano.length() > 0.1:
		_subir_escalon(plano, delta)
	var caida := velocity.y
	move_and_slide()
	if is_on_floor() and not en_suelo and caida < -4.0:
		_cae = 0.16
		Efectos.polvo(global_position, 9 if caida < -7.5 else 5, 0.7, 0.55 if caida < -7.5 else 0.4)
		Sonido.tocar("cae", 1.0 if caida < -7.5 else 0.6)
	if _rematando >= 0.0:
		if aturdido > 0.0 or derribado > 0.0 or not vivo or _rematando > 1.5 or _sobre:
			_rematando = -1.0
		elif is_on_floor() and _rematando > 0.05:
			_caer_rematando()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is RigidBody3D:
			o.apply_central_impulse(-c.get_normal() * Vector3(1, 0, 1) * o.mass * 0.12)
	if global_position.y < -6.0:
		global_transform = _inicio


## En el barro no hay de dónde impulsarse; sobre el agua, solo si se sabe andar por ella.
func _puede_saltar() -> bool:
	if hundido > 0.12 or (_sobre and not Partida.sabe(&"agua")):
		return false
	if _saltos == 0 and _aire <= ajustes.salto_perdon:
		return true
	return _saltos < 2 and _aire > 0.05 and Partida.sabe(&"doble")


func _saltar() -> void:
	_quiere_salto = 0.0
	_sube = true
	var segundo := _aire > ajustes.salto_perdon or _saltos > 0
	_saltos = 2 if segundo else 1
	velocity.y = ajustes.salto_doble if segundo else ajustes.salto
	if segundo: # el aire suena y lo empuja
		voltereta = 0.0
		Sonido.tocar("salto_doble")
		Efectos.anillo(global_position + Vector3.UP * 0.05)
		Efectos.chispas(global_position, 14, Color(1.0, 0.8, 0.45), 3.5)
	else:
		Sonido.tocar("salto")
		Efectos.polvo(global_position, 5, 0.4, 0.4)


## En el aire, una mancha en el suelo dice dónde va a caer: bajo tierra no hay sol que la haga.
func _poner_sombra() -> void:
	_sombra = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(0.95, 0.95)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.7, 0.95])
	g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0)])
	m.albedo_texture = g
	q.material = m
	_sombra.mesh = q
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra.top_level = true
	_sombra.visible = false
	add_child(_sombra)


func _mover_sombra() -> void:
	_sombra.visible = _aire > 0.06 and vivo and cuerpo.visible
	if not _sombra.visible:
		return
	var y := Juego.suelo_en(global_position.x, global_position.z, global_position.y + 0.3, Capas.SUELO | Capas.SOLIDO | Capas.ROMPIBLE)
	var alto := global_position.y - y
	_sombra.visible = alto < 6.0
	_sombra.global_position = Vector3(global_position.x, y + 0.04, global_position.z)
	_sombra.scale = Vector3.ONE * clampf(1.0 - alto * 0.12, 0.5, 1.0)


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


func _esquivar(quiere: Vector3) -> void:
	_quiere_esquiva = 0.0
	_golpe = {}
	esquivando = ajustes.esquiva_tiempo
	_espera_esquiva = ajustes.esquiva_espera
	if quiere.length() > 0.1:
		rumbo = atan2(quiere.x, quiere.z)
	invulnerable = maxf(invulnerable, ajustes.esquiva_invulnerable)
	_perfecta = false
	_fantasma = 0.0
	Sonido.tocar("esquiva")
	Efectos.polvo(global_position, 7, 0.5, 0.5)


func _atacar(hacia: float, cargado := false) -> void:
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
	if contra > 0.0 and is_instance_valid(_enfrente) and _enfrente.viva(): # el contragolpe va derecho a quien pegó
		var d := _enfrente.global_position - global_position
		hacia = atan2(d.x, d.z)
	rumbo = hacia
	_combo = (_combo + 1) % 3 if _encadena > 0.0 or not _golpe.is_empty() else 0
	if cargado:
		_combo = 2
	_golpe = {"t": 0.0, "hecho": false, "cargado": cargado, "contra": contra > 0.0}
	contra = 0.0
	Sonido.tocar("esquiva" if desarmado else "espada_templada" if Partida.espada == "templada" else "espada", 0.5 if desarmado else 1.0)
	empieza_golpe.emit()


## Con el dash de la Reina, cruzar a un monstruo lo hiere y le abre la guardia. A los jefes no les hace nada.
func _atravesar() -> void:
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		if not c is Bicho or not c.viva() or not c.despierta() or _t - _cruzados.get(c.get_instance_id(), -9.0) < ajustes.sombra_cada:
			continue
		var d := c.global_position - global_position
		if Vector2(d.x, d.z).length() > c.radio + 0.5 or absf(d.y) > 1.2:
			continue
		_cruzados[c.get_instance_id()] = _t
		if not c.descolocar(ajustes.sombra_abre):
			continue
		var donde := c.global_position + Vector3.UP * 0.9
		Efectos.chispas(donde, 24, Color(0.6, 0.75, 1), 7.0, adelante())
		Efectos.destello(donde, Color(0.5, 0.7, 1), 3.5, 0.25)
		Sonido.tocar("golpe", 0.7)
		(c as Bicho).herir(ajustes.sombra_dano * _filo(), global_position)
		atravesado.emit(c)


## Remate en salto: gira en el aire, va hacia quien tenga delante y cae con todo el peso.
func _rematar(hacia: float) -> void:
	_quiere_golpe = 0.0
	_salto_de_remate = false
	_rematando = 0.0
	var alcance := ajustes.remate_lejos_reina if Remate.tiene("reina_cripta") else ajustes.remate_lejos
	var tope := ajustes.remate_rapidez_reina if Remate.tiene("reina_cripta") else ajustes.remate_rapidez
	var cerca := alcance + 0.01
	rumbo = hacia
	velocity.y = ajustes.remate_impulso
	_va_a = adelante() * 1.5
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		var d := (c.global_position - global_position) * Vector3(1, 0, 1)
		var hueco := d.length() - c.radio
		if c.viva() and hueco < cerca and absf(c.global_position.y - global_position.y) < 2.0 and absf(angle_difference(hacia, atan2(d.x, d.z))) < 1.3:
			cerca = hueco
			rumbo = atan2(d.x, d.z)
			_va_a = d.normalized() * clampf((hueco - 0.7) / 0.4, 0.0, tope) # se queda a un paso, no encima
	voltereta = 0.0
	_fantasma = 0.0
	Sonido.tocar("espada_templada" if Partida.espada == "templada" else "espada", 1.1)
	Efectos.chispas(global_position + Vector3.UP, 12, Color(1.0, 0.8, 0.45), 4.0)


func _caer_rematando() -> void:
	_rematando = -1.0
	_combo = 2
	_encadena = 0.0
	_rematable = 0.0
	_golpe = {"t": ajustes.golpe_momento, "hecho": true, "cargado": true, "remate": true, "contra": false}
	empieza_golpe.emit()
	_dar_golpe()
	var p := global_position + adelante()
	Sonido.tocar("cae", 1.0)
	Efectos.polvo(p, 12, 0.9, 0.6)
	var ola := Remate.tiene("caminante_pantano")
	if ola or Remate.tiene("bestia_claro"):
		_temblor(p, ajustes.remate_onda * (ajustes.remate_onda_agua if ola else 1.0), ajustes.remate_onda_dano)
	if Remate.tiene("caballero_mina"):
		_eco = ajustes.remate_eco
		_eco_en = global_transform
		_eco_en.basis = Basis(Vector3.UP, rumbo)
	rematado.emit()


## El reflejo da el mismo tajo del revés, un paso más adelante.
func _golpe_del_espejo(centro: Vector3, op: Dictionary) -> void:
	var marco := cuerpo.global_transform
	marco.origin += adelante() * 0.9
	Efectos.fantasma(cuerpo.foto(), marco)
	Efectos.tajo(centro + adelante() * 0.5, rumbo, op.merged({"radio": 3.0, "ancho": 1.2, "desde": -op.desde, "hasta": -op.hasta, "ladea": -op.ladea, "dura": 0.36,
		"colores": [Vector3(1.3, 1.5, 1.7), Vector3(0.5, 0.8, 1.2), Vector3(0.1, 0.2, 0.6)]}, true))
	Sonido.tocar("caballero_tajo", 0.7)
	Juego.sacudir(0.3)


## Hiere a todos los que pisan cerca, los tenga delante o no.
func _temblor(p: Vector3, radio: float, dano: float) -> void:
	Efectos.anillo(p + Vector3.UP * 0.05, Color(1.6, 1.15, 0.5), radio)
	Efectos.grava(p, 10, 5.0)
	Juego.sacudir(0.45)
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		var d := (c.pies() - p) * Vector3(1, 0, 1)
		if c.viva() and d.length() - c.radio < radio and absf(c.pies().y - p.y) < 1.2:
			c.recibir_espada(dano * _filo(), p)


## El reflejo repite el remate donde cayó.
func _seguir_eco(delta: float) -> void:
	if _eco < 0.0:
		return
	_eco -= delta
	if _eco >= 0.0:
		return
	var p := _eco_en.origin + _eco_en.basis.z
	Efectos.fantasma(cuerpo.foto(), _eco_en)
	Efectos.tajo(_eco_en.origin + Vector3.UP * 0.95, _eco_en.basis.get_euler().y, {"radio": 2.9, "ancho": 1.3, "dura": 0.35, "ladea": 0.75,
		"colores": [Vector3(1.3, 1.5, 1.7), Vector3(0.5, 0.8, 1.2), Vector3(0.1, 0.2, 0.6)]})
	Efectos.destello(p + Vector3.UP, Color(0.7, 0.9, 1), 4.0, 0.3)
	Sonido.tocar("parada", 0.6)
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		var d := (c.pies() - p) * Vector3(1, 0, 1)
		if c.viva() and d.length() - c.radio < 1.9 and absf(c.pies().y - p.y) < 1.7:
			c.recibir_espada(ajustes.remate_eco_dano * _filo(), _eco_en.origin)


func _filo() -> float:
	return 1.6 if Partida.espada == "templada" else 1.0


func _dar_golpe() -> void:
	var f := adelante()
	if desarmado: # con los puños: corto y sin filo
		Efectos.polvo(global_position + f * 0.8 + Vector3.UP * 1.1, 3, 0.2, 0.3, 0.5)
		for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
			_golpear_criatura(c, f, false)
		return
	var grande := _combo == 2
	if grande and not _golpe.cargado and Partida.sabe(&"remate"):
		_rematable = ajustes.remate_ventana
	var lado := -1.0 if _combo == 1 else 1.0
	var centro := global_position + f * 0.25 + Vector3.UP * 0.95
	var op := {"radio": 2.5 if grande else 2.1, "ancho": 1.05 if grande else 0.8, "desde": -1.7 * lado, "hasta": 1.7 * lado,
		"inclina": 0.1, "ladea": lado * (0.75 if grande else 0.32), "dura": 0.3 if grande else 0.24}
	if grande:
		op.colores = [Vector3(1.5, 1.4, 1.0), Vector3(1.35, 0.6, 0.1), Vector3(0.8, 0.15, 0.03)]
	if Partida.espada == "templada": # el cristal deja su color en el aire
		op.colores = [Vector3(1.2, 1.5, 1.6), Vector3(0.2, 0.95, 1.4), Vector3(0.05, 0.25, 0.9)]
	if _golpe.cargado:
		op.radio = 3.1
		op.ancho = 1.5
		op.dura = 0.4
		Efectos.anillo(global_position + f * 1.2 + Vector3.UP * 0.05)
		Juego.sacudir(0.35)
	Efectos.tajo(centro, rumbo, op)
	if _golpe.get("contra", false) and Partida.sabe(&"espejo"):
		_golpe_del_espejo(centro, op)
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
	if lejos - c.radio > ajustes.golpe_alcance * (0.62 if desarmado else 1.0) or n.dot(f) < ajustes.golpe_arco or absf(c.pies().y - global_position.y) > 1.7:
		return
	var donde := Vector3(c.global_position.x, c.global_position.y + 0.1, c.global_position.z) - n * minf(1.4, c.radio)
	var dano := (0.5 if desarmado else 1.6 if grande else 1.0) * _filo()
	var cargado: bool = _golpe.get("cargado", false)
	if cargado:
		dano *= (ajustes.remate_dano if _golpe.get("remate", false) else ajustes.carga_dano) / 1.6
	if _golpe.get("contra", false):
		dano *= ajustes.contra_dano_espejo if Partida.sabe(&"espejo") else ajustes.contra_dano
	var r := c.recibir_espada(dano, global_position)
	if cargado and r == &"bloqueo" and c.descolocar(ajustes.carga_aturde): # le abre la guardia en vez de rebotar
		r = &"roce"
		Efectos.destello(donde, Color(0.6, 0.9, 1), 5.0, 0.3)
		Juego.sacudir(0.3)
	match r:
		&"bloqueo":
			Sonido.tocar("parada", 0.9, 0.04)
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
			Sonido.tocar("golpe_duro" if c.dura() else "golpe")
			Efectos.chispas(donde, 44 if grande else 26, Color(1, 0.5, 0.12), 10.0, -n)
			Efectos.grava(donde, 7 if grande else 4, 4.5, Color(0.6, 0.25, 0.22), 0.1)
			Efectos.destello(donde, Color(1, 0.65, 0.35), 5.0 if grande else 3.5)
			if grande:
				Efectos.estallido("golpe", donde, 0.16, Color(1.0, 0.75, 0.45, 0.8))
			Juego.congelar(0.11 if grande else 0.07)
			Juego.sacudir(0.38 if grande else 0.2)
			Juego.acercar = 0.07 if grande else 0.03


## Para el golpe con la espada. Los golpes fuertes gastan toda la guardia.
func _parar_golpe(desde: Vector3, fuerza: float) -> StringName:
	var a_tiempo := _t - _bloquea_desde < ajustes.bloqueo_perfecto + (ajustes.bloqueo_puno if Partida.bandera("puno") else 0.0)
	if not a_tiempo:
		_gastar(1.0 if fuerza > 1.0 else ajustes.guardia_por_golpe * Trajes.guardia() * (ajustes.guardia_escudo if Partida.tiene_escudo() else 1.0))
	else:
		guardia = minf(1.0, guardia + ajustes.guardia_perfecta)
		_abrir_contra(desde)
	var d := ((global_position - desde) * Vector3(1, 0, 1)).normalized()
	var donde := global_position + Vector3.UP * 1.1 - d * 0.6
	invulnerable = 0.3
	parando = 0.24 if guardia > 0.0 else 0.0
	Efectos.chispas(donde, 40 if a_tiempo else 22, Color(1, 0.85, 0.5) if a_tiempo else Color(0.6, 0.8, 1), 9.0, d)
	Efectos.destello(donde, Color(1, 0.85, 0.5) if a_tiempo else Color(0.6, 0.8, 1), 5.0, 0.25)
	if a_tiempo:
		Efectos.estallido("parada", donde, 0.12, Color(1.0, 0.85, 0.5, 0.7))
	Sonido.tocar("parada", 1.2, 0.04)
	Juego.congelar(0.08)
	Juego.sacudir(0.3)
	if guardia <= 0.0: # se le abre la guardia
		bloqueando = false
		aturdido = ajustes.aturdido * 2.0
		_empujon = d * 7.0
	elif not a_tiempo:
		aturdido = 0.08
		_empujon = d * 30.0
	bloqueado.emit()
	return &"bloqueo"


## Paró justo a tiempo: quien pegó queda vendido un momento.
func _abrir_contra(desde: Vector3) -> void:
	contra = ajustes.contra_tiempo
	Juego.camara_lenta(0.22)
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		var d := (c.pies() - desde) * Vector3(1, 0, 1)
		if c.viva() and d.length() < maxf(1.0, c.radio) and c.global_position.distance_to(global_position) < 5.0:
			_enfrente = c
			if c.descolocar(ajustes.contra_tiempo) and c is Bicho and Trofeos.tiene("esquirla"):
				Efectos.chispas(c.global_position + Vector3.UP, 26, Color(0.7, 0.9, 1.0), 8.0)
				c.herir.call_deferred(ajustes.esquirla_dano, global_position) # cuando haya acabado de encajar el rechazo
			return


## Devuelve &"golpe", &"bloqueo", &"esquiva" (perfecta) o &"nada". "dano" son los corazones que quita.
func recibir_golpe(desde: Vector3, fuerza := 1.0, dano := 1) -> StringName:
	if not vivo or Juego.paseo or Juego.modo == Juego.Modo.FIN:
		return &"nada"
	if bloqueando and invulnerable <= 0.0 and adelante().dot(((desde - global_position) * Vector3(1, 0, 1)).normalized()) > 0.1:
		return _parar_golpe(desde, fuerza)
	if esquivando > 0.0 or invulnerable > 0.0:
		if esquivando > 0.0 and not _perfecta:
			_perfecta = true
			invulnerable = maxf(invulnerable, 0.45)
			Juego.camara_lenta(0.45)
			Sonido.tocar("esquiva_perfecta")
			Efectos.chispas(global_position + Vector3.UP, 20, Color(0.4, 0.7, 1), 5.0)
			Efectos.destello(global_position + Vector3.UP * 1.6, Color(0.5, 0.72, 1), 3.0, 0.4)
		return &"esquiva"
	corazones = maxi(0, corazones - dano)
	if corazones == 0 and (Patio.perdona() or Ladron.perdona()):
		corazones = 1
	if corazones == 0 and Juego.en_mundo and Trofeos.salva():
		corazones = 1
		Sonido.tocar("reina_va")
		Efectos.destello(global_position + Vector3.UP * 1.4, Color(1.0, 0.8, 0.45), 7.0, 0.8)
		Efectos.chispas(global_position + Vector3.UP, 40, Color(1.0, 0.75, 0.35), 5.0)
	invulnerable = ajustes.invulnerable_tras_golpe
	_rojo = 0.35
	aturdido = ajustes.aturdido
	_golpe = {}
	var d := (global_position - desde) * Vector3(1, 0, 1)
	_empujon = d.normalized() * (15.0 if fuerza > 1.0 else 10.0)
	if fuerza > 1.0:
		velocity.y = 4.0
		derribado = ajustes.derribo
		invulnerable += ajustes.derribo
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
	Efectos.estallido("curar", global_position + Vector3.UP * 0.9, 0.6)
	return true


func empujar(d: Vector3) -> void:
	move_and_collide(d * Vector3(1, 0, 1))


func _process(delta: float) -> void:
	_y_visible = lerpf(_y_visible, global_position.y, 1.0 - exp(-22.0 * delta)) if absf(_y_visible - global_position.y) < 0.6 else global_position.y
	cuerpo.global_position = Vector3(global_position.x, _y_visible - hundido * 1.15, global_position.z)
	var gira := lerp_angle(cuerpo.rotation.y, rumbo, 1.0 - exp(-28.0 * delta))
	cuerpo.rotation = Vector3(0, gira, 0)
	if voltereta >= 0.0:
		voltereta += delta / 0.42
		if voltereta >= 1.0 or is_on_floor():
			voltereta = -1.0
	_cae -= delta
	cuerpo.aspecto()
	cuerpo.animar(delta, self)
	_mover_sombra()
	_rojo = maxf(0.0, _rojo - delta)
	_piel.set_shader_parameter(&"golpe", _rojo * 2.5)
	_tela.set_shader_parameter(&"golpe", _rojo * 2.5)
	cuerpo.visible = not (invulnerable > 0.0 and esquivando <= 0.0 and derribado <= 0.0 and _rematando < 0.0 and vivo and corazones < maximo() and int(_t * 14.0) % 2 == 1)
	cuerpo.capa.visible = cuerpo.visible and cuerpo.con_capa
	$Luz.global_position = global_position + Basis(Vector3.UP, Juego.giro) * Vector3(0, 1.7, 1.2)
