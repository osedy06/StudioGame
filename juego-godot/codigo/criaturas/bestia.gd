class_name Bestia
extends Criatura
## La bestia de la plaza. No tiene animaciones grabadas: cada garra busca dónde pisar y el cuerpo se acomoda.
## Cómo pelea: de frente se cubre o salta y contesta. Está abierta después de sus propios ataques, por la
## espalda, cuando se estrella contra la piedra o cuando le lanzan algo pesado.

enum Estado { DORMIDA, DESPIERTA, RONDA, ACERCA, CUBIERTA, ESQUIVO, ZARPA_AVISO, ZARPAZO, PISA_AVISO, EMBISTE_AVISO, EMBISTE,
	SALTA_AVISO, AIRE, CAE, PIEDRA_AVISO, ATURDIDA, DESCANSA, DERROTADA, TENDIDA }

@export var ajustes: AjustesBestia
@export var piel: ShaderMaterial
@export var malla_mano: Mesh
@export var malla_placa: Mesh

var estado := Estado.DORMIDA
var t := 0.0                       ## tiempo en el estado actual
var rumbo := 0.0
var enfadada := false
var contraataca := false           ## el próximo zarpazo avisa menos
var patas: Array[BestiaPata] = []
var destino := Vector3.ZERO        ## adónde salta

var _p := Vector3.ZERO             ## sitio en el plano; la altura va aparte
var _alto := 0.0
var _vel := Vector3.ZERO
var _cabeceo := 0.0
var _ladeo := 0.0
var _agacha := 1.0
var _alza := 0.0
var _boca := 0.0
var _mira := 0.0
var _mira_y := 0.0
var _vaiven := 0.0
var _giro_vel := 0.0
var _hecho := false
var _piensa := 1.0
var _lado := 0
var _rodea := 1.0
var _segundo := false
var _bloqueado := false
var _ultima_defensa := Estado.RONDA
var _seguidos := 0
var _descanso := 1.0
var _aturde := 2.8
var _despues := Estado.ESQUIVO
var _origen := Vector3.ZERO
var _alto_0 := 0.0
var _aire := 0.0
var _salto_h := 1.0
var _recorrido := 0.0
var _embiste_rumbo := 0.0
var _aviso := 0.85
var _dio := false
var _marca := false
var _piedra: Escombro
var _finta := false                ## este zarpazo es mentira: la garra no se enciende y pegarle de frente sí le duele
var _retiene := 0.0                ## tiempo extra que se guarda la piedra
var _zarpazos := 0                 ## los que ya ha enseñado en esta pelea
var _ultimos: Array[StringName] = []
var _encadenado := false
var _carta := false                ## en esta pelea guarda una última sorpresa
var _carta_lista := false
var _destello := 0.0
var _firme := 0.0                  ## mientras dure, un objeto no la vuelve a aturdir
var _reloj := 0.0
var _inicio: Transform3D
var _aura := Vector3.ZERO
var _ojos := Vector3.ONE
var _escucha: Heroe

@onready var _cuerpo: MeshInstance3D = $Cuerpo
@onready var _cabeza: Node3D = $Cabeza
@onready var _mandibula: Node3D = $Cabeza/Mandibula
@onready var _ojo: StandardMaterial3D = $Cabeza/OjoI.material_override


func _ready() -> void:
	_inicio = global_transform
	collision_layer = Capas.CRIATURA
	collision_mask = Capas.SOLIDO | Capas.ROMPIBLE | Capas.LIMITE
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var B := ajustes.talla
	radio = 1.45 * B
	$Cuerpo.scale = Vector3.ONE * B
	$Cabeza.scale = Vector3.ONE * B * 1.18
	var caderas := [Vector3(0.6, 0.22, 0.82), Vector3(0.52, -0.02, -0.1), Vector3(0.42, 0.02, -1.1)]
	var hogares := [Vector3(1.15, 0, 1.75), Vector3(1.75, 0, -0.05), Vector3(1.25, 0, -1.85)]
	var huesos := [Vector2(1.35, 1.45), Vector2(1.25, 1.35), Vector2(1.2, 1.35)]
	for k in 3:
		for s: float in [-1.0, 1.0]:
			var q := BestiaPata.new()
			q.indice = k * 2 + (1 if s > 0 else 0)
			q.lado = s
			q.grupo = [0, 1, 1, 0, 0, 1][q.indice]
			q.delantera = k == 0
			q.talla = B
			q.cadera = caderas[k] * Vector3(s, 1, 1) * B
			q.hogar = hogares[k] * Vector3(s, 1, 1) * B
			q.hueso_a = huesos[k].x * B
			q.hueso_b = huesos[k].y * B
			add_child(q)
			q.montar(piel, {"mano": malla_mano, "placa": malla_placa})
			patas.append(q)
	reponer.call_deferred()


func reponer() -> void:
	vida = vida_maxima
	estado = Estado.DORMIDA
	t = 0.0
	rumbo = _inicio.basis.get_euler().y
	_p = _inicio.origin
	_vel = Vector3.ZERO
	_agacha = 1.0
	_alza = 0.0
	_cabeceo = 0.0
	_ladeo = 0.0
	_aire = 0.0
	_seguidos = 0
	_firme = 0.0
	_segundo = false
	_zarpazos = 0
	_ultimos.clear()
	_encadenado = false
	_carta_lista = false
	_carta = Juego.azar.randf() < ajustes.prob_carta
	enfadada = false
	contraataca = false
	_piensa = 1.2
	_ultima_defensa = Estado.RONDA
	_soltar_piedra()
	_alto = _suelo(_p.x, _p.z) + 0.8
	_brazos(Vector3.INF, Vector3.INF)
	for q in patas:
		q.avance = 1.0
		q.peso_mando = 0.0
		q.en_aire = false
		q.pie = _apoyo(q)
		q.rumbo = rumbo
	vida_cambiada.emit(1.0)


func despierta() -> bool:
	return estado != Estado.DORMIDA and estado != Estado.DERROTADA


## Tendida se calla también la música, como si ya hubiera acabado.
func musica() -> String:
	return "" if estado == Estado.TENDIDA else "bestia"


func despertar() -> void:
	if estado == Estado.DORMIDA:
		_ir(Estado.DESPIERTA)
		Sonido.tocar("grunido")
		despertada.emit()
		if not Juego.paseo:
			Juego.pelea_empezada.emit()


func pies() -> Vector3:
	return Vector3(_p.x, _alto - 1.4 * ajustes.talla, _p.z)


func abierta() -> bool:
	return estado == Estado.DESCANSA or estado == Estado.ATURDIDA


## Con el golpe parado justo a tiempo pierde el pie y descansa antes de seguir.
func descolocar(segundos: float) -> bool:
	if Juego.heroe.contra <= 0.0 or not estado in [Estado.ZARPAZO, Estado.EMBISTE]:
		return false # un golpe cargado no le abre la coraza
	_descansar(segundos + 0.35)
	return true


func _adelante() -> Vector3:
	return Vector3(sin(rumbo), 0, cos(rumbo))


func _al_mundo(l: Vector3) -> Vector3:
	return Vector3(_p.x, 0, _p.z) + Basis(Vector3.UP, rumbo) * Vector3(l.x, 0, l.z)


func _suelo(x: float, z: float) -> float:
	return Juego.suelo_en(x, z, _alto + 3.5, Capas.SUELO)


func _ir(nuevo: Estado) -> void:
	estado = nuevo
	t = 0.0
	_hecho = false
	_marca = false
	_finta = false
	_retiene = 0.0
	if nuevo != Estado.ZARPAZO:
		for q in patas:
			q.encender(false)
	if not nuevo in [Estado.ZARPA_AVISO, Estado.ZARPAZO, Estado.PISA_AVISO, Estado.CUBIERTA, Estado.PIEDRA_AVISO]:
		_brazos(Vector3.INF, Vector3.INF)
	if nuevo != Estado.PIEDRA_AVISO:
		_soltar_piedra()


## El instante en que un ataque va en serio: la garra o la piedra se enciende y suena una nota.
## Las fintas nunca lo hacen; esa es la pista para quien mira.
func _va_en_serio(donde: Vector3) -> void:
	_marca = true
	Sonido.tocar("aviso_ya", 1.0, 0.0)
	Efectos.destello(donde, Color(1, 0.4, 0.1), 7.0, 0.3)
	Efectos.chispas(donde, 16, Color(1, 0.5, 0.12), 5.0)


func _preparar_zarpazo() -> void:
	_ir(Estado.ZARPA_AVISO)
	_finta = _zarpazos >= ajustes.finta_desde and Juego.azar.randf() < ajustes.prob_finta
	_zarpazos += 1


## Amagó: cambia a otra cosa.
func _tras_la_finta() -> void:
	var r := Juego.azar.randf()
	_encadenado = true
	if r < 0.4:
		var d := (Juego.heroe.global_position - _p) * Vector3(1, 0, 1)
		var lado := Vector3(d.z, 0, -d.x).normalized() * (3.6 if _lado else -3.6)
		Sonido.tocar("esquiva")
		_brincar(Juego.heroe.global_position + lado, 0.42, 1.2, Estado.ZARPA_AVISO)
	elif r < 0.75:
		_ir(Estado.PISA_AVISO)
	else:
		_preparar_embestida(0.75)


func _brazos(izq: Vector3, der: Vector3) -> void:
	if patas.is_empty():
		return
	patas[0].mando = izq * ajustes.talla if izq != Vector3.INF else izq
	patas[1].mando = der * ajustes.talla if der != Vector3.INF else der


# ---------------------------------------------------------------------------------------------------------
# Recibir golpes
# ---------------------------------------------------------------------------------------------------------

## El héroe acaba de empezar un golpe: si lo ve venir, se cubre o salta a un lado.
func _ve_golpe() -> void:
	if Juego.paseo or not estado in [Estado.RONDA, Estado.ACERCA]:
		return
	var d := Juego.heroe.global_position - _p
	var lejos := maxf(0.01, Vector2(d.x, d.z).length())
	if lejos > ajustes.defiende_a or absf(Juego.heroe.global_position.y - pies().y) > 2.0 or _adelante().dot(Vector3(d.x, 0, d.z) / lejos) < 0.1:
		return
	var prob := 0.3 if _ultima_defensa == Estado.CUBIERTA else 0.8 if _ultima_defensa == Estado.ESQUIVO else ajustes.prob_bloqueo
	if Juego.azar.randf() < prob:
		_ultima_defensa = Estado.CUBIERTA
		_ir(Estado.CUBIERTA)
		Sonido.tocar("grunido")
	else:
		_ultima_defensa = Estado.ESQUIVO
		var a := atan2(-d.x, -d.z) + (0.85 if Juego.azar.randf() < 0.5 else -0.85)
		Sonido.tocar("esquiva")
		_brincar(_p + Vector3(sin(a), 0, cos(a)) * ajustes.salto_atras, 0.36, 0.7, Estado.ESQUIVO)


func recibir_espada(dano: float, desde: Vector3) -> StringName:
	if estado in [Estado.DERROTADA, Estado.DESPIERTA, Estado.AIRE]:
		return &"nada"
	if estado == Estado.DORMIDA:
		despertar()
		return &"nada"
	var d := (desde - _p) * Vector3(1, 0, 1)
	var n := d.normalized()
	if not abierta() and _adelante().dot(n) > -0.15 and estado in [Estado.CUBIERTA, Estado.RONDA, Estado.ACERCA]:
		if estado != Estado.CUBIERTA:
			_ir(Estado.CUBIERTA)
		_bloqueado = true
		t = minf(t, 0.3)
		return &"bloqueo"
	if estado == Estado.TENDIDA:
		var por_detras := _adelante().dot(n) < 0.1
		_herir(dano)
		if vida > 0.0:
			if por_detras:
				_aturdir(ajustes.choque_aturde)
			else:
				_se_levanta(true)
		return &"golpe"
	if not abierta() and not _finta and _adelante().dot(n) > -0.15: # preparando un ataque, de frente: la coraza se lleva casi todo
		_herir(dano * ajustes.coraza)
		return &"roce"
	_seguidos += 1
	_p -= n * 0.18
	_herir(dano)
	if vida > 0.0 and abierta() and _seguidos >= ajustes.golpes_seguidos + (1 if estado == Estado.ATURDIDA else 0):
		_seguidos = 0
		Sonido.tocar("grunido")
		_brincar(_p - n * 4.5, 0.42, 1.0, Estado.ESQUIVO)
	return &"golpe"


func golpe_de_objeto(dano: float, desde: Vector3, pesado := true) -> void:
	if estado == Estado.DORMIDA:
		despertar()
	if not viva() or estado == Estado.DESPIERTA:
		return
	var donde := global_position + (desde - global_position).limit_length(1.3)
	if not pesado:
		Efectos.chispas(donde, 8, Color(0.9, 0.8, 0.7), 5.0)
		Sonido.tocar("piedra", 0.6)
		_herir(dano)
		return
	Efectos.chispas(donde, 34, Color(1, 0.7, 0.3), 9.0)
	Efectos.destello(donde, Color(1, 0.75, 0.4), 6.0, 0.3)
	Juego.congelar(0.1)
	Juego.sacudir(0.5)
	Sonido.tocar("impacto")
	_herir(dano)
	if vida > 0.0 and estado != Estado.AIRE and _firme <= 0.0:
		_firme = ajustes.objeto_firme
		_aturdir(maxf(ajustes.objeto_aturde, ajustes.choque_aturde - t if estado == Estado.ATURDIDA else 0.0))


func _herir(dano: float) -> void:
	vida = maxf(0.0, vida - dano)
	_destello = 0.8
	_boca = 1.0
	piel.set_shader_parameter(&"grietas", 1.0 - vida / vida_maxima)
	for q in patas:
		q.ajustar(&"grietas", 1.0 - vida / vida_maxima)
	vida_cambiada.emit(vida / vida_maxima)
	if not enfadada and vida < vida_maxima * ajustes.se_enfada_con:
		enfadada = true
	if _carta and vida > 0.0 and vida < vida_maxima * ajustes.carta_con:
		_carta = false
		_carta_lista = true
	if vida <= 0.0 and estado != Estado.DERROTADA:
		_ir(Estado.DERROTADA)
		Juego.camara_lenta(1.1)
		Juego.sacudir(0.6)
		Sonido.tocar("rugido")
		derrotada.emit(self)
		Juego.terminar(true)


func _aturdir(tiempo: float) -> void:
	_aturde = tiempo
	_encadenado = false
	_seguidos = 0
	_ir(Estado.ATURDIDA)


# ---------------------------------------------------------------------------------------------------------
# Pensar y atacar
# ---------------------------------------------------------------------------------------------------------

func _decidir(lejos: float) -> void:
	_lado = Juego.azar.randi_range(0, 1)
	contraataca = false
	_encadenado = false
	var que := _elegir(lejos)
	for i in 4: # nunca tres veces seguidas lo mismo
		if _ultimos.count(que) < 2:
			break
		que = _elegir(lejos)
	_ultimos.append(que)
	if _ultimos.size() > 2:
		_ultimos.pop_front()
	match que:
		&"embestida": _preparar_embestida(ajustes.embestida_aviso)
		&"piedra": _ir(Estado.PIEDRA_AVISO)
		&"salto": _ir(Estado.SALTA_AVISO)
		&"zarpazo": _preparar_zarpazo()
		&"pisoton": _ir(Estado.PISA_AVISO)
		&"acerca": _ir(Estado.ACERCA)


func _elegir(lejos: float) -> StringName:
	var r := Juego.azar.randf()
	if _tapado() and lejos < 12.0 and r < 0.75: # el héroe está detrás de un muro: va a por el muro
		return &"embestida"
	if enfadada and lejos > 5.0 and r < 0.35:
		return &"piedra"
	if lejos > 6.2:
		return &"embestida" if r < 0.72 else &"salto"
	if lejos < 4.2:
		return &"zarpazo" if r < 0.55 else &"pisoton" if r < 0.85 else &"salto"
	return &"acerca" if r < 0.42 else &"embestida" if r < 0.78 else &"salto"


## La última sorpresa: se desploma como si hubiera caído, pero respira y abre un ojo de vez en cuando.
func _tenderse() -> void:
	_carta_lista = false
	_firme = 0.0
	_ir(Estado.TENDIDA)
	Sonido.tocar("impacto", 0.8)
	Juego.sacudir(0.35)
	Efectos.polvo(pies(), 18, 2.2, 0.8)


func _se_levanta(ataca: bool) -> void:
	_rugir()
	if ataca:
		_lado = Juego.azar.randi_range(0, 1)
		_ir(Estado.ZARPA_AVISO)
	else:
		_piensa = 0.6
		_ir(Estado.RONDA)


func _tapado() -> bool:
	var a := global_position
	var b := Juego.heroe.global_position + Vector3.UP * 0.8
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, Capas.ROMPIBLE)).is_empty()


func _preparar_embestida(aviso: float) -> void:
	_aviso = aviso
	_ir(Estado.EMBISTE_AVISO)
	Sonido.tocar("aviso")


func _brincar(adonde: Vector3, aire: float, altura: float, despues: Estado) -> void:
	_origen = _p
	destino = adonde
	if Juego.zona:
		destino = Juego.zona.dentro(destino, 1.2)
	# no aterriza dentro de una casa
	var consulta := PhysicsShapeQueryParameters3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 1.5
	consulta.shape = bola
	consulta.collision_mask = Capas.SOLIDO
	for i in 8:
		consulta.transform.origin = destino + Vector3.UP * (_suelo(destino.x, destino.z) - destino.y + 1.8)
		if get_world_3d().direct_space_state.intersect_shape(consulta, 1).is_empty():
			break
		destino = destino.lerp(_origen, 0.2)
	_alto_0 = _alto
	_aire = aire
	_salto_h = altura
	_despues = despues
	_ir(Estado.AIRE)
	Efectos.polvo(pies(), 9, 1.4, 0.8)


func _morder(donde: Vector3, alcance: float, alto: float, fuerza := 1.0) -> bool:
	var d := Juego.heroe.global_position - donde
	if Vector2(d.x, d.z).length() < alcance and absf(d.y) < alto:
		return Juego.heroe.recibir_golpe(donde, fuerza) != &"nada"
	return false


func _rugir() -> void:
	Sonido.tocar("rugido")
	Juego.sacudir(0.45)
	var p := global_position + _adelante() * 2.6
	Efectos.polvo(p, 26, 2.6, 0.7, 0.4, Color(0.85, 0.81, 0.88))
	for e: Escombro in Escombro.activos:
		if e.global_position.distance_to(p) < 6.0:
			e.apply_central_impulse((e.global_position - global_position).normalized() * e.mass * 4.0)


func _estrellarse(donde: Vector3) -> void:
	Sonido.tocar("derrumbe")
	Sonido.tocar("impacto")
	Juego.sacudir(0.8)
	Juego.congelar(0.1)
	Efectos.grava(donde, 30, 7.0, Color(0.5, 0.48, 0.47), 0.3)
	Efectos.polvo(donde, 26, 2.0, 1.3, 1.6)
	Efectos.destello(donde + Vector3.UP * 0.6, Color(1, 0.82, 0.56), 6.0, 0.35)
	_vel *= -0.35
	_herir(ajustes.choque_dano)
	if vida > 0.0:
		_aturdir(ajustes.choque_aturde)


func _coger_piedra() -> void:
	var mejor: Escombro = null
	var d_mejor := 4.5
	for e: Escombro in Escombro.activos:
		var d := e.global_position.distance_to(pies())
		if e.mass > 60.0 and e.piezas.size() == 1 and d < d_mejor and e.lanzado_por == null:
			d_mejor = d
			mejor = e
	if mejor:
		mejor.quitar()
	# La arranca del suelo (o la recoge) y la levanta con las dos garras.
	var m := Malla.new()
	EstructuraRompible.ladrillo_en_malla(m, AABB(Vector3(-0.5, -0.42, -0.45), Vector3(1.0, 0.84, 0.9)), 2, Vector3.ZERO)
	_piedra = Escombro.de_malla(get_parent(), global_transform, m.terminar(load("res://materiales/muro.tres")), Vector3(1.0, 0.84, 0.9), 420.0, Vector3.ZERO)
	_piedra.freeze = true
	_piedra.collision_layer = 0
	_piedra.collision_mask = 0
	_piedra.encender()
	Efectos.grava(pies() + _adelante() * 2.0, 14, 5.0)
	Efectos.polvo(pies() + _adelante() * 2.0, 8, 0.8, 0.7)
	Sonido.tocar("piedra")


func _soltar_piedra() -> void:
	if is_instance_valid(_piedra):
		_piedra.freeze = false
		_piedra.collision_layer = Capas.ESCOMBROS
		_piedra.collision_mask = Capas.SUELO | Capas.SOLIDO | Capas.ROMPIBLE | Capas.HEROE | Capas.ESCOMBROS | Capas.LIMITE | Capas.OBJETOS | Capas.CRIATURA
	_piedra = null


func _lanzar_piedra() -> void:
	if not is_instance_valid(_piedra):
		return
	var p := _piedra
	var meta := Juego.heroe.global_position + Vector3.UP * 0.7
	var d := meta - p.global_position
	var tiempo := maxf(0.25, Vector2(d.x, d.z).length() / ajustes.piedra_velocidad)
	d += Vector3(Juego.heroe.velocity.x, 0, Juego.heroe.velocity.z) * tiempo * 0.5
	_soltar_piedra()
	p.lanzar(self, Vector3(d.x / tiempo, d.y / tiempo + 14.0 * tiempo * 0.5, d.z / tiempo))
	p.add_collision_exception_with(self)
	get_tree().create_timer(0.35).timeout.connect(_piedra_ya_choca.bind(weakref(p)))


func _piedra_ya_choca(ref: WeakRef) -> void:
	var p := ref.get_ref() as Escombro
	if p:
		p.remove_collision_exception_with(self)


func _physics_process(delta: float) -> void:
	_reloj += delta
	_firme -= delta
	t += delta
	var h := Juego.heroe
	if not h:
		return
	if _escucha != h:
		_escucha = h
		h.empieza_golpe.connect(_ve_golpe)
	var A := ajustes
	var B := A.talla
	var k := A.prisa_enfadada if enfadada else 1.0
	if not Partida.sabe(&"dash"):
		k *= A.calma
	var d := h.global_position - _p
	var lejos := maxf(0.01, Vector2(d.x, d.z).length())
	var a_heroe := atan2(d.x, d.z)
	var quiere := Vector3.ZERO
	var agacha := 0.0
	var alza := 0.0
	var boca := 0.0
	var mirar := true
	_aura = Vector3.ZERO
	_ojos = Vector3(1.5, 0.85, 0.15)
	_giro_vel = 0.0
	_destello = maxf(0.0, _destello - delta * 7.0)
	var rojo := Vector3(1.6, 0.2, 0.08)

	if _carta_lista and estado in [Estado.RONDA, Estado.DESCANSA, Estado.ATURDIDA] and t > 0.2:
		_tenderse()

	match estado:
		Estado.TENDIDA:
			mirar = false
			_mira = 0.45
			_mira_y = 0.5
			boca = 0.55
			agacha = minf(t * 2.5, 1.0) * (1.4 + sin(_reloj * 3.2) * 0.09) # sigue respirando
			var guino := t > 1.0 and fmod(t, 1.6) < 0.22
			_ojos = Vector3(1.4, 0.9, 0.15) if guino else Vector3(0.12, 0.06, 0.03)
			if fmod(t, 1.96) < delta and t > 0.8:
				Efectos.polvo(_cabeza.global_position + Vector3.DOWN * 0.4 + _adelante() * 0.8, 3, 0.3, 0.35)
				Sonido.tocar("grunido", 0.25)
			if t > 1.1 and lejos < 3.3 and _adelante().dot(Vector3(d.x, 0, d.z) / lejos) > 0.1:
				_se_levanta(true)
			elif t > A.carta_espera:
				_se_levanta(false)
		Estado.DORMIDA:
			agacha = 1.0
			mirar = false
			_ojos = Vector3(0.1, 0.05, 0.05)
		Estado.DESPIERTA:
			agacha = clampf(1.0 - t * 1.4, 0, 1)
			_girar(a_heroe, 2.0, delta)
			if t > 0.9:
				if not _hecho:
					_hecho = true
					_rugir()
				alza = 0.55
				boca = 1.0
			if t > 1.9:
				_ir(Estado.RONDA)
		Estado.RONDA:
			_girar(a_heroe, A.giro, delta)
			if Juego.paseo or not h.vivo:
				if lejos > 4.2:
					quiere = _rumbo_a(rumbo, A.trote * clampf((lejos - 3.6) / 2.0, 0, 1))
				elif lejos < 2.6:
					quiere = _rumbo_a(a_heroe + PI, 2.0)
			else:
				if Juego.azar.randf() < delta * 0.5:
					_rodea = -_rodea
				if lejos > A.distancia + 3.0:
					quiere = _rumbo_a(a_heroe, A.trote * k)
				else:
					quiere = _rumbo_a(a_heroe + PI / 2 * _rodea, A.paso * k) + _rumbo_a(a_heroe, clampf((lejos - A.distancia) * 0.8, -1, 1) * A.paso)
				if lejos < 9.5:
					_piensa -= delta * k
				if _piensa < 0.0:
					_decidir(lejos)
		Estado.ACERCA:
			_girar(a_heroe, A.giro * 1.4, delta)
			quiere = _rumbo_a(a_heroe, A.trote * 1.25 * k)
			if lejos < 3.1 * B:
				contraataca = false
				if Juego.azar.randf() < 0.62:
					_preparar_zarpazo()
				else:
					_ir(Estado.PISA_AVISO)
			elif t > 2.2:
				_piensa = 0.3
				_ir(Estado.RONDA)
		Estado.CUBIERTA:
			agacha = 0.35
			boca = 0.15
			_aura = Vector3(0.35, 0.75, 1.5)
			_ojos = Vector3(0.4, 1.1, 1.6)
			_girar(a_heroe, 5.0, delta)
			_brazos(Vector3(0.28, 0.38, 1.95), Vector3(-0.28, 0.1, 1.98))
			if _bloqueado and t > 0.26:
				_bloqueado = false
				contraataca = true
				_lado = Juego.azar.randi_range(0, 1)
				_ir(Estado.ZARPA_AVISO)
			elif t > A.bloqueo_tiempo:
				_piensa = 0.25
				_ir(Estado.RONDA)
		Estado.ESQUIVO:
			_girar(a_heroe, 7.0, delta)
			agacha = 0.4
			if t > 0.16:
				if Juego.azar.randf() < 0.6:
					_preparar_embestida(0.72)
				else:
					_ir(Estado.SALTA_AVISO)
		Estado.ZARPA_AVISO:
			var w := (A.zarpazo_contra if contraataca else A.zarpazo_aviso) / k
			var u := clampf(t / w, 0, 1)
			var s := 1.0 if _lado else -1.0
			if not _hecho:
				_hecho = true
				Sonido.tocar("aviso_zarpa", 1.4, 0.03)
			if u < 0.65:
				_girar(a_heroe, 4.5, delta)
			elif _finta:
				_tras_la_finta()
			elif not _marca:
				_va_en_serio(patas[1 if _lado else 0].garra())
				patas[1 if _lado else 0].encender(true)
			if lejos > 2.6 * B:
				quiere = _rumbo_a(a_heroe, 4.2)
			_aura = Vector3(1.5, 0.2, 0.05) * (0.0 if _finta else u)
			if not _finta:
				_ojos = rojo
			boca = u * 0.7
			alza = 0.4 * u
			var e := smoothstep(0.0, 0.65, u) # la garra sube pronto y se queda arriba, tensa
			var arriba := Vector3(s * lerpf(1.1, 1.9, e), lerpf(-0.4, 1.8, e) + sin(_reloj * 45.0) * 0.05 * e, lerpf(1.5, 0.3, e))
			_brazos(arriba if s < 0 else Vector3.INF, arriba if s > 0 else Vector3.INF)
			if t >= w and estado == Estado.ZARPA_AVISO:
				_ir(Estado.ZARPAZO)
				Sonido.tocar("bestia_zarpazo", 1.3)
				var f := _adelante()
				Efectos.tajo(global_position + f * 0.7 + Vector3.DOWN * 0.25, rumbo, {"radio": 3.5 * B, "ancho": 1.35, "garras": 4, "desde": s * 1.7, "hasta": -s * 1.3,
					"inclina": 0.12, "ladea": s * 0.2, "dura": 0.3, "comba": 0.4, "colores": [Vector3(1.4, 1.0, 0.4), Vector3(1.25, 0.2, 0.04), Vector3(0.5, 0.03, 0.05)]})
				Efectos.destello(global_position + f * 2.4, Color(1, 0.42, 0.19), 3.5, 0.3)
		Estado.ZARPAZO:
			var u := clampf(t / A.zarpazo_dura, 0, 1)
			var s := 1.0 if _lado else -1.0
			var a := lerpf(1.7, -1.2, smoothstep(0.0, 1.0, u)) * s
			var garra := Vector3(sin(a) * 2.2, lerpf(0.7, -0.85, u), 0.5 + cos(a) * 1.9)
			_brazos(garra if s < 0 else Vector3.INF, garra if s > 0 else Vector3.INF)
			quiere = _rumbo_a(rumbo, 5.0 * (1.0 - u))
			boca = 0.8
			if u > 0.3 and not _hecho:
				_hecho = true
				if lejos < A.zarpazo_alcance * B * 0.92 and absf(angle_difference(rumbo, a_heroe)) < 1.15 and absf(h.global_position.y - pies().y) < 1.5:
					h.recibir_golpe(_p)
				# la garra barre lo que pille: muros, cajas, piedras sueltas
				var f := _adelante()
				var de_lado := Vector3(f.z, 0, -f.x) * -s
				var roto := Juego.destrozar(pies() + f * 2.7 + Vector3.UP * 1.2, 1.15, f * 3.0 + de_lado * 7.0)
				if roto > 0:
					Sonido.tocar("derrumbe", 0.7)
					Juego.sacudir(0.35)
			if t > A.zarpazo_dura + 0.12:
				if (enfadada or Juego.azar.randf() < 0.4) and not _segundo:
					_segundo = true
					contraataca = true
					_lado = 1 - _lado
					_ir(Estado.ZARPA_AVISO)
				else:
					_segundo = false
					_descansar(A.zarpazo_descanso)
		Estado.PISA_AVISO:
			var w := A.pisoton_aviso / k
			var u := clampf(t / w, 0, 1)
			if not _hecho:
				_hecho = true
				Sonido.tocar("aviso_pisoton", 1.3, 0.03)
			if u < 0.6:
				_girar(a_heroe, 3.5, delta)
			elif not _marca:
				_marca = true
				Efectos.aviso_circulo(pies() + _adelante() * 2.5, 2.2, w * 0.4 + 0.05)
			var e := smoothstep(0.0, 1.0, u)
			alza = e * 1.05
			boca = u
			_aura = Vector3(1.6, 0.25, 0.05) * u
			_ojos = rojo
			_brazos(Vector3(-0.8, 1.7 * e, 1.35), Vector3(0.8, 1.7 * e, 1.35))
			if t >= w:
				_alza = 0.1
				_cabeceo = 0.22
				var p := pies() + _adelante() * 2.5
				p.y = _suelo(p.x, p.z)
				if enfadada and lejos > 3.0 and Juego.azar.randf() < A.prob_encadena_piedra:
					_encadenado = true
					_ir(Estado.PIEDRA_AVISO)
				else:
					_descansar(A.pisoton_descanso)
				_impacto(p)
				_morder(p, 2.2, 1.4)
				Efectos.onda(p, A.onda_alcance if Partida.sabe(&"dash") else A.onda_corta, A.onda_velocidad)
		Estado.EMBISTE_AVISO:
			var w := _aviso / k
			var u := clampf(t / w, 0, 1)
			agacha = 0.7
			alza = -0.12
			boca = 0.4
			_aura = Vector3(1.5, 0.22, 0.05) * u
			_ojos = rojo
			if u < 0.62:
				_girar(a_heroe, 5.0, delta)
			elif not _hecho:
				_hecho = true
				_embiste_rumbo = rumbo
				Efectos.aviso_linea(pies() + _adelante() * 1.5, rumbo, A.embestida_distancia * 0.8, 2.6, w * 0.38 + 0.25)
			quiere = _rumbo_a(rumbo + PI, 1.6 * (1.0 - u))
			if Juego.azar.randf() < delta * 16:
				Efectos.polvo(patas[Juego.azar.randi_range(0, 3)].pie, 2, 0.6, 0.6)
			if t >= w:
				_recorrido = 0.0
				_dio = false
				_embiste_rumbo = rumbo
				_ir(Estado.EMBISTE)
				Sonido.tocar("rugido", 0.8)
		Estado.EMBISTE:
			quiere = _rumbo_a(_embiste_rumbo, A.embestida_velocidad * k)
			_vel = quiere
			agacha = 0.4
			boca = 1.0
			mirar = false
			_aura = Vector3(0.9, 0.12, 0.03)
			_ojos = rojo
			_recorrido += A.embestida_velocidad * k * delta
			if Juego.azar.randf() < delta * 30:
				Efectos.polvo(pies(), 3, 1.2, 0.9)
			var f := Vector3(sin(_embiste_rumbo), 0, cos(_embiste_rumbo))
			var morro := pies() + f * 1.5
			if not _dio and _morder(morro, 1.75, 1.6, 1.5):
				_dio = true
			var n := Juego.destrozar(morro + f * 0.6 + Vector3.UP * 1.25, 1.25, f * 9.0)
			if n >= 5: # un muro o un pilar la frena; una caja o un banco no
				Juego.destrozar(morro + f * 1.25 + Vector3.UP * 1.1, 1.2, f * 9.0) # lo atraviesa: lo de arriba se queda sin apoyo
				_estrellarse(morro + f * 0.8 + Vector3.UP * 1.2)
			elif n > 0:
				Juego.sacudir(0.25)
			if estado == Estado.EMBISTE and _recorrido > A.embestida_distancia:
				if enfadada and not _encadenado and Juego.azar.randf() < A.prob_segunda_carga:
					_encadenado = true
					Efectos.polvo(pies(), 14, 1.6, 0.9)
					_preparar_embestida(0.8)
				else:
					_descansar(A.embestida_descanso)
		Estado.ATURDIDA:
			agacha = 0.85
			boca = 0.5 + 0.2 * sin(_reloj * 9.0)
			mirar = false
			_mira = sin(_reloj * 5.0) * 0.5
			_mira_y = 0.35
			_ojos = Vector3(0.4, 0.3, 0.1)
			_aura = Vector3(0.5, 0.38, 0.05)
			if Juego.azar.randf() < delta * 9.0:
				var a := _reloj * 5.0 + Juego.uno_de(0, TAU)
				Efectos.chispas(global_position + _adelante() * 2.0 + Vector3(cos(a) * 0.7, 1.1, sin(a) * 0.7), 2, Color(1, 0.8, 0.25), 1.2)
			if t > _aturde:
				_piensa = 0.5
				_seguidos = 0
				_ir(Estado.RONDA)
		Estado.SALTA_AVISO:
			var w := A.salto_aviso / k
			var u := clampf(t / w, 0, 1)
			_girar(a_heroe, 6.0, delta)
			agacha = smoothstep(0.0, 1.0, u)
			_aura = Vector3(1.4, 0.22, 0.05) * u
			_ojos = rojo
			if not _hecho:
				_hecho = true
				Sonido.tocar("aviso")
			if t >= w:
				Sonido.tocar("grunido")
				_brincar(h.global_position + Vector3(h.velocity.x, 0, h.velocity.z) * 0.28, A.salto_aire / minf(k, 1.0), 3.1, Estado.CAE)
				Efectos.aviso_circulo(Vector3(destino.x, h.global_position.y, destino.z), A.salto_alcance, A.salto_aire / minf(k, 1.0))
		Estado.CAE:
			var p := Vector3(_p.x, _suelo(_p.x, _p.z), _p.z)
			_impacto(p)
			_morder(p, A.salto_alcance, 1.4, 1.5)
			_descansar(A.salto_descanso)
		Estado.PIEDRA_AVISO:
			var w := A.piedra_aviso / k + _retiene
			var u := clampf(t / w, 0, 1)
			_girar(a_heroe, 5.0, delta)
			if not _hecho:
				_hecho = true
				_retiene = A.retiene if Juego.azar.randf() < A.prob_retener else 0.0
				_coger_piedra()
				Sonido.tocar("aviso_piedra", 1.5, 0.03)
			if not _marca and _retiene + A.piedra_aviso / k - t < 0.3 and is_instance_valid(_piedra):
				_va_en_serio(_piedra.global_position)
				_piedra.al_rojo()
			var e := smoothstep(0.0, 0.7, minf(1.0, t / (A.piedra_aviso / k)))
			alza = 0.85 * e
			boca = u
			_aura = Vector3(1.5, 0.22, 0.05) * u
			_ojos = rojo
			_brazos(Vector3(-0.42, lerpf(-0.9, 1.55, e), lerpf(2.0, 1.0, e)), Vector3(0.42, lerpf(-0.9, 1.55, e), lerpf(2.0, 1.0, e)))
			if t >= w:
				_lanzar_piedra()
				Sonido.tocar("espada", 1.4)
				Sonido.tocar("grunido")
				_alza = 0.0
				_descansar(A.zarpazo_descanso)
		Estado.DESCANSA:
			agacha = 0.55
			boca = 0.35 + 0.2 * sin(_reloj * 8.0)
			_ojos = Vector3(1, 0.7, 0.25)
			if t > 0.15:
				_aura = Vector3(0.42, 0.32, 0.05)
			if t > _descanso / k:
				_piensa = Juego.uno_de(A.piensa_min, A.piensa_max) / k
				_seguidos = 0
				_ir(Estado.RONDA)
		Estado.DERROTADA:
			agacha = lerpf(0.0, 1.45, clampf(t * 1.5, 0, 1))
			mirar = false
			_mira = 0.5
			_mira_y = 0.5
			boca = 0.7
			_ojos = Vector3(0.2, 0.08, 0.03)
			if t > 0.5 and not _hecho:
				_hecho = true
				Sonido.tocar("impacto")
				Sonido.tocar("victoria")
				Juego.sacudir(0.35)
				Efectos.polvo(pies(), 24, 2.4, 1.0)
		Estado.AIRE:
			var u := clampf(t / _aire, 0, 1)
			_p.x = lerpf(_origen.x, destino.x, u)
			_p.z = lerpf(_origen.z, destino.z, u)
			_alto = lerpf(_alto_0, _suelo(destino.x, destino.z) + 1.2 * B, u) + sin(u * PI) * _salto_h
			_cabeceo = lerpf(-0.45, 0.35, u)
			_girar(a_heroe, 5.0, delta)
			boca = 0.8
			if _despues == Estado.CAE:
				_aura = Vector3(1.2, 0.18, 0.04)
			if u >= 1.0:
				_ir(_despues)
				if estado == Estado.ESQUIVO:
					Sonido.tocar("pisada_grande")
					Efectos.polvo(pies(), 8, 1.4, 0.7)
					Juego.sacudir(0.08)

	if estado != Estado.AIRE:
		_moverse(quiere, delta)
		if estado != Estado.EMBISTE and estado != Estado.DERROTADA and lejos < 1.5 * B and absf(h.global_position.y - pies().y) < 1.6 and h.esquivando <= 0.0:
			h.empujar(Vector3(d.x, 0, d.z) / lejos * (1.5 * B - lejos))
	_agacha = _suave(_agacha, agacha, 6.0 if estado == Estado.DERROTADA else 10.0, delta)
	_alza = _suave(_alza, alza, 13.0, delta)
	_boca = _suave(_boca, boca, 12.0, delta)
	if mirar:
		_mira = _suave(_mira, clampf(angle_difference(rumbo, a_heroe), -0.9, 0.9), 8.0, delta)
		_mira_y = _suave(_mira_y, clampf(atan2(_alto - h.global_position.y - 0.9, lejos), -0.2, 0.6), 8.0, delta)
	_andar(delta)
	_acomodar(delta)


func _suave(a: float, b: float, k: float, delta: float) -> float:
	return lerpf(a, b, 1.0 - exp(-k * delta))


func _rumbo_a(r: float, v: float) -> Vector3:
	return Vector3(sin(r), 0, cos(r)) * v


func _girar(hacia: float, k: float, delta: float) -> void:
	var g := clampf(angle_difference(rumbo, hacia), -k * delta, k * delta)
	rumbo = wrapf(rumbo + g, -PI, PI)
	_giro_vel = g / delta


func _descansar(tiempo: float) -> void:
	_descanso = tiempo * (ajustes.descanso_encadenado if _encadenado else 1.0)
	_encadenado = false
	_ir(Estado.DESCANSA)


func _impacto(p: Vector3) -> void:
	Sonido.tocar("impacto")
	Juego.sacudir(0.55)
	Juego.congelar(0.06)
	Juego.acercar = 0.05
	Efectos.polvo(p, 26, 2.2, 1.1, 1.6)
	Efectos.grava(p, 22, 6.0, Color(0.5, 0.47, 0.44), 0.28)
	Efectos.chispas(p + Vector3.UP * 0.3, 26, Color(1, 0.5, 0.15), 9.0)
	Efectos.destello(p + Vector3.UP * 1.4, Color(1, 0.5, 0.25), 7.0, 0.4)
	Juego.destrozar(p + Vector3.UP * 0.8, 2.0, Vector3.UP * 3.0)


## Camina por encima de escalones y restos. Solo la paran las casas, los muros en pie y el borde de la zona.
func _moverse(quiere: Vector3, delta: float) -> void:
	_vel = _vel.lerp(quiere, 1.0 - exp(-(30.0 if estado == Estado.EMBISTE else 7.0) * delta))
	var sube := _suelo(_p.x + _vel.x * 0.3, _p.z + _vel.z * 0.3) - pies().y
	var avance := _vel * delta * clampf(1.0 - absf(sube) * 0.22, 0.45, 1.0)
	if avance.length() < 0.0001:
		return
	global_position = Vector3(_p.x, _alto, _p.z)
	for i in 3:
		var c := move_and_collide(avance)
		if not c:
			break
		var o := c.get_collider()
		if estado == Estado.EMBISTE and o is CollisionObject3D and _vel.normalized().dot(-c.get_normal()) > 0.45:
			if o.collision_layer & (Capas.SOLIDO | Capas.ROMPIBLE):
				_estrellarse(c.get_position())
			else:
				_descansar(ajustes.embestida_descanso)
			break
		var normal := (c.get_normal() * Vector3(1, 0, 1)).normalized()
		avance = (c.get_remainder() * Vector3(1, 0, 1)).slide(normal)
		_vel = _vel.slide(normal)
	_p = Vector3(global_position.x, 0, global_position.z)


# ---------------------------------------------------------------------------------------------------------
# Patas y cuerpo
# ---------------------------------------------------------------------------------------------------------

## Mira alrededor del sitio deseado y elige uno donde la garra entera quepa plana, lejos de los bordes.
func _apoyo(q: BestiaPata) -> Vector3:
	var o := _al_mundo(q.hogar) + _vel * 0.17
	var mejor := 1e9
	var sitio := o
	var s := 0.19 * ajustes.talla
	var f := _adelante() * s
	var l := Vector3(f.z, 0, -f.x)
	var capas := Capas.SUELO | Capas.ROMPIBLE
	for i in 9:
		var r := 0.0 if i == 0 else 0.3 if i <= 4 else 0.51
		var a := i * PI / 2 + (PI / 4 if i > 4 else 0.0)
		var p := o + Vector3(cos(a), 0, sin(a)) * r
		var y := Juego.suelo_en(p.x, p.z, _alto + 1.0, capas)
		var c := r * 0.7 + maxf(0.0, absf(y - _alto) - 2.6 * ajustes.talla) * 4.0
		if c >= mejor:
			continue
		for e: Vector3 in [f, -f, l, -l]:
			c += absf(Juego.suelo_en(p.x + e.x, p.z + e.z, _alto + 1.0, capas) - y) * 1.3
		if c < mejor:
			mejor = c
			sitio = Vector3(p.x, y, p.z)
		if i == 0 and c < 0.05:
			break
	return sitio


func _andar(delta: float) -> void:
	var B := ajustes.talla
	var rapidez := Vector2(_vel.x, _vel.z).length()
	var prisa := clampf(rapidez / 5.0, 0, 2.4)
	var moviendo := [0, 0]
	for q in patas:
		if q.avance < 1.0:
			moviendo[q.grupo] += 1
	for q in patas:
		q.peso_mando = clampf(q.peso_mando + (delta * 11.0 if q.mando != Vector3.INF else -delta * 7.0), 0, 1)
		if estado == Estado.AIRE:
			var a := _al_mundo(q.hogar).lerp(_p, 0.3)
			a.y = _alto - 1.15 * B
			q.pie = q.pie.lerp(a, 1.0 - exp(-14.0 * delta))
			q.avance = 1.0
			q.en_aire = true
			continue
		if q.en_aire:
			q.en_aire = false
			q.pie = _apoyo(q)
			q.rumbo = rumbo
			Efectos.polvo(q.pie, 3, 0.5, 0.55)
			continue
		if q.mando != Vector3.INF:
			var a := _al_mundo(q.hogar)
			q.pie = Vector3(a.x, _suelo(a.x, a.z), a.z)
			q.avance = 1.0
			continue
		if q.avance < 1.0:
			q.avance = minf(1.0, q.avance + delta / q.dura)
			var u := smoothstep(0.0, 1.0, q.avance)
			var base := lerpf(q.desde.y, q.hasta.y, minf(1.0, u * 2.2) if q.hasta.y > q.desde.y else maxf(0.0, u * 2.2 - 1.2))
			q.pie = q.desde.lerp(q.hasta, u)
			q.pie.y = base + sin(q.avance * PI) * q.sube
			q.rumbo = lerp_angle(q.rumbo, rumbo, minf(1.0, delta * 12.0))
			if q.avance >= 1.0:
				q.pie = q.hasta
				Sonido.tocar("pisada_grande", 0.7 if q.delantera else 0.4)
				if rapidez > 3.0 or q.delantera:
					Efectos.polvo(q.pie, 3 if rapidez > 8.0 else 1, 0.35, 0.42)
				if rapidez > 8.0:
					Juego.sacudir(0.06)
			continue
		var h := _al_mundo(q.hogar) + _vel * 0.17
		var d := Vector2(h.x - q.pie.x, h.z - q.pie.z).length()
		var limite := 0.62 * B * (1.0 + prisa * 0.35)
		if (d > limite and moviendo[1 - q.grupo] == 0) or d > limite * 2.1:
			q.desde = q.pie
			q.hasta = _apoyo(q)
			q.avance = 0.0
			q.dura = 0.2 / (1.0 + prisa * 0.55)
			q.sube = 0.5 * (1.0 - prisa * 0.12) + absf(q.hasta.y - q.desde.y) * 0.15
			moviendo[q.grupo] += 1


func _acomodar(delta: float) -> void:
	var B := ajustes.talla
	if estado != Estado.AIRE:
		var delante := 0.0
		var detras := 0.0
		var izq := 0.0
		var der := 0.0
		var suma := 0.0
		var n := 0
		for q in patas:
			if q.mando != Vector3.INF:
				continue
			var y := lerpf(q.desde.y, q.hasta.y, q.avance) if q.avance < 1.0 else q.pie.y
			suma += y
			n += 1
			if q.indice < 2: delante += y / 2
			elif q.indice > 3: detras += y / 2
			if q.indice % 2: der += y / 3
			else: izq += y / 3
		var bajo := _suelo(_p.x, _p.z)
		var apoyada := patas[0].mando == Vector3.INF and patas[1].mando == Vector3.INF
		var meta := maxf(suma / n if n else bajo, bajo - 0.3) + lerpf(1.42, 0.72, _agacha) * B + sin(_reloj * 2.2) * 0.035 + _alza * 0.35
		_alto = _suave(_alto, meta, 9.0, delta)
		_cabeceo = _suave(_cabeceo, (clampf(atan2(detras - delante, 3.3 * B), -0.55, 0.55) if apoyada else 0.0) - _alza * 0.75, 9.0, delta)
		_ladeo = _suave(_ladeo, clampf(atan2(der - izq, 2.9 * B), -0.4, 0.4) if apoyada else 0.0, 8.0, delta)
	global_position = Vector3(_p.x, _alto, _p.z)
	rotation = Vector3(_cabeceo, rumbo, _ladeo)
	_vaiven = _suave(_vaiven, clampf(_giro_vel, -2, 2) * 0.22, 6.0, delta)
	if is_instance_valid(_piedra) and _piedra.freeze and patas[0].mando != Vector3.INF:
		var centro := (patas[0].mando + patas[1].mando) / 2 + Vector3(0, 0.25, 0.15)
		_piedra.global_transform = Transform3D(global_transform.basis, global_transform * centro)


func _process(_delta: float) -> void:
	var B := ajustes.talla
	var curva := _vaiven + sin(_reloj * 7.0) * 0.035 * minf(1.0, Vector2(_vel.x, _vel.z).length() / 3.0)
	var contorno: ShaderMaterial = _cuerpo.material_override.next_pass
	for m: ShaderMaterial in [_cuerpo.material_override, contorno]:
		m.set_shader_parameter(&"curva", curva)
		m.set_shader_parameter(&"respira", 1.0 + sin(_reloj * 2.2) * 0.02)
		m.set_shader_parameter(&"cola", _reloj)
	_cabeza.position = Vector3(sin(curva * 0.8) * 0.8, 0.1, 1.62) * B
	_cabeza.rotation = Vector3(_mira_y - _cabeceo * 0.8 - _boca * 0.22, _mira + curva, sin(_reloj * 1.3) * 0.06)
	_mandibula.rotation.x = 0.08 + _boca * 0.75
	_ojo.albedo_color = Color(_ojos.x, _ojos.y, _ojos.z)
	for q in patas:
		q.resolver(global_transform, rumbo)
	for m: Variant in [_cuerpo.material_override, piel]:
		m.set_shader_parameter(&"aura", _aura)
		m.set_shader_parameter(&"destello", _destello)
	_cuerpo.material_override.set_shader_parameter(&"grietas", 1.0 - vida / vida_maxima)
	piel.set_shader_parameter(&"grietas", 1.0 - vida / vida_maxima)
	for q in patas:
		q.ajustar(&"aura", _aura)
		q.ajustar(&"destello", _destello)
		q.ajustar(&"grietas", 1.0 - vida / vida_maxima)
