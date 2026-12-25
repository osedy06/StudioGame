class_name Escucha
extends Criatura
## El Que Escucha, el jefe del claro de las campanas. No ve: solo sabe del héroe lo que oye, y ataca al último ruido.
## Caminar hace poco ruido, correr mucho, y quedarse quieto casi nada. Aviso: aquí se ve cómo se le vence.
##
## Dos de las cuatro campanas le duelen: carga contra ellas, se estrella y queda aturdida; solo entonces se le hiere.
## Cada campana que suena y cada caída la ponen más furiosa: más rápida, más terca, menos tiempo en el suelo y peor engañada.
## En el claro hay rocas de distinta altura: salta de una a otra y cae sobre el último ruido. Al dar en el suelo levanta una
## onda que se pasa saltando o desde lo alto de una roca. Las rocas también le cortan la carga, salvo si va a por una campana.
## Las otras dos le abren el hambre. Cuáles son, lo decide Mundo.actual.campanas_buenas en cada vida.

enum Estado { DORMIDA, DESPIERTA, RONDA, ESCUCHA, ZARPA_AVISO, ZARPAZO, GOLPE_AVISO, GOLPE, CARGA_AVISO, CARGA, FRENA, RUGE,
	CHOQUE, ATURDIDA, HERIDA, DESCANSA, DERROTADA, SALTO_AVISO, SALTO, ENCIMA, CAE }

@export var ajustes: AjustesEscucha = preload("res://datos/ajustes_escucha.tres")

var estado := Estado.DORMIDA
var t := 0.0
var rumbo := 0.0
var cuerpo: CuerpoEscucha
var ruido := Vector3.ZERO          ## dónde cree que está el héroe
var hambre := 0.0
var enfadada := false
var furia := 0.0                   ## de 0 a ajustes.furia_maxima
var furia_inicial := 0.0           ## la segunda vez que se la ve, ya viene furiosa

var _casa := Transform3D.IDENTITY
var _aviso := 1.0                  ## duración del aviso en curso
var _hecho := false
var _marca := false
var _piensa := 0.0                 ## lo que falta para lanzarse sobre lo que ha oído
var _oido := false                 ## tiene un ruido pendiente de atender
var _silencio := 0.0               ## tiempo sin oír nada
var _meta := Vector3.ZERO          ## adónde pasea
var _seguidos := 0
var _cadena := 0
var _ultimos: Array[StringName] = []
var _campana: Campana              ## contra la que va a cargar
var _pendiente: Campana            ## sonó mientras no podía atenderla
var _pendiente_t := 0.0
var _vibran := {}
var _ultima_campana: Campana
var _aturde := 3.0
var _recorrido := 0.0
var _tope := 0.0
var _dio := false
var _frenara := false
var _freno := 0.0                  ## velocidad que le queda al frenar
var _firme := 0.0
var _descanso := 0.9
var _busca := -1.0                 ## radio de la onda del rugido; -1, no hay
var _busco := 0.0
var _desconfia := false            ## frenará antes de llegar a la campana
var _desconfio := false
var _rugido_busca := false
var _blanco := 0.0
var _y := 0.0
var _pasos_t := 0.0
var _cerca_t := 0.0
var _lejos_t := 0.0
var _escucho: Heroe
var _piel: ShaderMaterial
var rocas: Array[Node3D] = []      ## a las que se sube; las pone la zona
var _salto_de := Vector3.ZERO
var _salto_a := Vector3.ZERO
var _busca_altura := false         ## al levantarse de una caída, se sube a una roca
var _tras_roca := false            ## subida a una roca, le toca saltar
var _repite := 0                   ## cargas seguidas que le quedan
var _brasas: OmniLight3D


func _ready() -> void:
	nombre = "El Que Escucha"
	vida_maxima = ajustes.vida
	vida = vida_maxima
	radio = 1.05
	alto_brazos = 4.7
	peso_camara = 1.0
	collision_layer = Capas.CRIATURA
	collision_mask = Capas.SOLIDO | Capas.ROMPIBLE | Capas.LIMITE | Capas.ARENA
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var forma := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = 0.75
	cap.height = 1.4
	forma.shape = cap
	forma.position.y = 1.5
	add_child(forma)
	cuerpo = load("res://escenas/criaturas/cuerpo_bestia_sin_ojos.tscn").instantiate()
	add_child(cuerpo)
	_piel = cuerpo.malla.material_override.duplicate()
	cuerpo.malla.material_override = _piel
	_brasas = OmniLight3D.new()
	_brasas.light_color = Color(1.0, 0.22, 0.12)
	_brasas.light_energy = 0.0
	_brasas.omni_range = 5.0
	_brasas.light_specular = 0.0
	_brasas.position.y = 2.2
	add_child(_brasas)
	Juego.campana_sonada.connect(_suena_campana)
	_casa = global_transform
	reponer.call_deferred()


func reponer() -> void:
	global_transform = _casa
	rumbo = _casa.basis.get_euler().y
	_y = Juego.suelo_en(global_position.x, global_position.z, global_position.y + 1.5)
	vida = vida_maxima
	hambre = 0.0
	enfadada = false
	furia = furia_inicial
	_repite = 0
	_tras_roca = false
	_busca_altura = false
	_oido = false
	_silencio = 0.0
	_seguidos = 0
	_ultimos.clear()
	_campana = null
	_pendiente = null
	_ultima_campana = null
	_vibran.clear()
	_firme = 0.0
	_busca = -1.0
	_desconfio = false
	_rugido_busca = false
	_meta = global_position
	collision_layer = Capas.CRIATURA
	_ir(Estado.DORMIDA)
	vida_cambiada.emit(1.0)


func despierta() -> bool:
	return estado != Estado.DORMIDA and estado != Estado.DERROTADA


func musica() -> String:
	return "jefe_escucha"


func despertar() -> void:
	if estado != Estado.DORMIDA:
		return
	_ir(Estado.DESPIERTA)
	despertada.emit()
	if not Juego.paseo:
		Juego.pelea_empezada.emit()


func _enfurecer(cuanto: float) -> void:
	var antes := floori(furia)
	furia = minf(ajustes.furia_maxima, furia + cuanto)
	if floori(furia) > antes: # se nota de golpe: tiembla el claro y le sale vapor
		Sonido.tocar("escucha_ruge", 0.6 + furia * 0.12)
		Juego.sacudir(0.12 + furia * 0.06)
		Efectos.polvo(cuerpo.donde("cabeza"), 8 + int(furia * 4.0), 0.8, 0.9, 1.6, Color(0.95, 0.72, 0.66))


## Solo en el suelo se le puede hacer daño.
func abierta() -> bool:
	return estado == Estado.ATURDIDA or estado == Estado.CHOQUE


# ---------------------------------------------------------------------------------------------------------
# Oír
# ---------------------------------------------------------------------------------------------------------

## Algo ha sonado en un sitio, y se oye desde "alcance" metros.
func oir(donde: Vector3, alcance: float) -> void:
	if not viva() or estado == Estado.DERROTADA:
		return
	var d := (donde - global_position) * Vector3(1, 0, 1)
	if d.length() > alcance * (ajustes.hambre_oye if hambre > 0.0 else 1.0):
		return
	if estado == Estado.DORMIDA:
		ruido = donde
		despertar()
		return
	_silencio = 0.0
	ruido = donde
	if estado in [Estado.RONDA, Estado.ESCUCHA] and not _oido:
		_oido = true
		# nunca tarda lo mismo: a veces se lanza enseguida y a veces se queda quieta, como si no hubiera oído nada
		_piensa = Juego.uno_de(ajustes.piensa_min, ajustes.piensa_max) / _prisa()
		_ir(Estado.ESCUCHA)


func _oir_al_heroe() -> void:
	var h := Juego.heroe
	var v := Vector2(h.velocity.x, h.velocity.z).length()
	var A := ajustes
	var alcance := A.oye_respirar
	if h.esquivando > 0.0:
		alcance = A.oye_dash
	elif v > 0.6 and h.andando() and not h.sigilo: # en sigilo, como si estuviera quieto
		alcance = A.oye_carrera if h.corriendo else A.oye_paso * (0.6 if h.bloqueando else 1.0)
	oir(h.global_position, alcance)


func _espadazo_al_aire() -> void:
	oir(Juego.heroe.global_position, ajustes.oye_espada)


func _suena_campana(clase: String, donde: Vector3) -> void:
	if not is_inside_tree() or not viva() or donde.distance_to(_casa.origin) > 30.0:
		return
	var cual: Campana = null
	for c: Campana in get_tree().get_nodes_in_group(&"campanas"):
		if c.clase == clase and c.global_position.distance_to(donde) < 1.0:
			cual = c
	if not cual or _vibran.get(cual, 0.0) > 0.0:
		return
	if estado == Estado.DORMIDA:
		despertar()
	if abierta() or estado == Estado.DERROTADA:
		return
	_vibran[cual] = ajustes.campana_vibra
	_enfurecer(ajustes.furia_campana)
	_pendiente = cual
	_pendiente_t = 2.5


func _atender_campana() -> void:
	var c := _pendiente
	_pendiente = null
	_oido = false
	ruido = c.global_position
	if not c.clase in Mundo.actual.campanas_buenas:
		hambre = ajustes.hambre
		_silencio = 0.0
		ruido = Juego.heroe.global_position
		_enfurecer(ajustes.furia_campana) # estas la ponen peor que las otras
		Sonido.tocar("escucha_hambre", 1.1)
		_ir(Estado.RUGE)
	elif c == _ultima_campana and furia >= ajustes.furia_escarmienta: # esa ya la conoce: sabe que quien la toca está al lado
		ruido = Juego.heroe.global_position
		_silencio = 0.0
		_repite = 1
		_preparar_carga(ajustes.carga_aviso)
	elif _firme > 0.0:
		Sonido.tocar("escucha_dolor", 0.8)
		_ir(Estado.HERIDA)
	else:
		_campana = c
		hambre = 0.0
		_desconfia = furia >= 1.5 and not _desconfio and Juego.azar.randf() < ajustes.prob_desconfia + (furia - 1.0) * ajustes.furia_desconfia
		_desconfio = _desconfia
		Sonido.tocar("escucha_dolor")
		_preparar_carga(ajustes.campana_aviso)


# ---------------------------------------------------------------------------------------------------------
# Recibir golpes
# ---------------------------------------------------------------------------------------------------------

func recibir_espada(dano: float, desde: Vector3) -> StringName:
	if estado in [Estado.DERROTADA, Estado.DESPIERTA]:
		return &"nada"
	if estado == Estado.DORMIDA:
		despertar()
		return &"nada"
	if not abierta():
		ruido = desde
		if estado in [Estado.RONDA, Estado.ESCUCHA, Estado.DESCANSA, Estado.HERIDA, Estado.FRENA, Estado.ENCIMA]:
			# la oye venir: aparta la espada con el brazo y contesta
			cuerpo.izquierda = Juego.azar.randf() < 0.5
			_cadena = 0
			_preparar_zarpazo(ajustes.zarpazo_seguido)
			return &"bloqueo"
		return &"roce"
	_seguidos += 1
	_herir(dano)
	return &"golpe"


func golpe_de_objeto(dano: float, desde: Vector3, pesado := true) -> void:
	if estado == Estado.DORMIDA:
		despertar()
	elif abierta():
		_herir(dano if pesado else dano * 0.5)
	else:
		oir(desde, 99.0)


func _herir(dano: float) -> void:
	vida = maxf(0.0, vida - dano)
	_blanco = 1.0
	vida_cambiada.emit(vida / vida_maxima)
	enfadada = enfadada or vida < vida_maxima * ajustes.se_enfada_con
	if vida <= 0.0:
		_ir(Estado.DERROTADA)
		collision_layer = 0
		_busca = -1.0
		Juego.camara_lenta(1.1)
		Juego.sacudir(0.5)
		Sonido.tocar("escucha_fin")
		for que: String in ["cristal", "cristal", "cristal", "cristal", "hierro", "hierro", "esencia", "esencia", "esencia", "esencia", "esencia", "esencia"]:
			Botin.soltar(que, global_position)
		Botin.monedas(Recursos.ajustes.monedas_jefe, global_position)
		derrotada.emit(self)
		Juego.terminar(true)


# ---------------------------------------------------------------------------------------------------------
# Decidir
# ---------------------------------------------------------------------------------------------------------

func _prisa() -> float:
	var k := (ajustes.prisa_hambre if hambre > 0.0 else 1.0) + furia * ajustes.furia_prisa
	return k if Partida.sabe(&"dash") else k * lerpf(ajustes.calma, 1.0, furia / ajustes.furia_maxima)


func _ir(nuevo: Estado) -> void:
	estado = nuevo
	t = 0.0
	_hecho = false
	_marca = false
	match nuevo:
		Estado.DORMIDA: cuerpo.reproducir("dormido")
		Estado.RONDA: cuerpo.reproducir("andar")
		Estado.ESCUCHA, Estado.DESCANSA, Estado.FRENA, Estado.DESPIERTA: cuerpo.reproducir("escuchar")
		Estado.ZARPA_AVISO: cuerpo.reproducir("aviso_zarpazo")
		Estado.ZARPAZO: cuerpo.reproducir("zarpazo")
		Estado.GOLPE_AVISO: cuerpo.reproducir("aviso_golpe")
		Estado.GOLPE: cuerpo.reproducir("golpe")
		Estado.CARGA_AVISO: cuerpo.reproducir("aviso_carga")
		Estado.CARGA: cuerpo.reproducir("carga")
		Estado.RUGE: cuerpo.reproducir("rugido")
		Estado.CHOQUE: cuerpo.reproducir("choque")
		Estado.ATURDIDA: cuerpo.reproducir("aturdido")
		Estado.HERIDA: cuerpo.reproducir("herido")
		Estado.DERROTADA: cuerpo.reproducir("derrota")
		Estado.SALTO_AVISO: cuerpo.reproducir("aviso_salto")
		Estado.SALTO: cuerpo.reproducir("salto")
		Estado.ENCIMA: cuerpo.reproducir("escuchar")
		Estado.CAE: cuerpo.reproducir("golpe")


## Se lanza sobre el último ruido.
func _decidir() -> void:
	_oido = false
	var lejos := _a(ruido).length()
	var que := _elegir(lejos)
	for i in 5: # nunca tres veces seguidas lo mismo
		if _ultimos.count(que) < 2:
			break
		que = _elegir(lejos)
	_ultimos.append(que)
	if _ultimos.size() > 2:
		_ultimos.pop_front()
	match que:
		&"zarpazo":
			_cadena = Juego.azar.randi_range(int(furia >= 2.0), (3 if hambre > 0.0 else 2) + int(furia >= 3.0))
			cuerpo.izquierda = Juego.azar.randf() < 0.5
			_preparar_zarpazo(ajustes.zarpazo_aviso)
		&"golpe":
			_aviso = ajustes.golpe_aviso
			Sonido.tocar("escucha_golpe", 1.2)
			_ir(Estado.GOLPE_AVISO)
		&"carga":
			_repite = maxi(0, floori(furia - ajustes.furia_encadena) + 1)
			_preparar_carga(ajustes.carga_aviso)
		&"salto":
			var r := _roca_hacia(ruido) if Juego.azar.randf() < ajustes.prob_roca + furia * 0.08 else null
			_preparar_salto(r.global_position if r else ruido)
		&"nada": # se acerca en silencio a ver qué era
			_meta = ruido
			_ir(Estado.RONDA)


func _elegir(lejos: float) -> StringName:
	var r := Juego.azar.randf()
	if ruido.y - _y > 1.0: # suena encima de una roca: ahí solo llega de un salto
		return &"salto"
	if lejos > 3.4 and not rocas.is_empty() and Juego.azar.randf() < ajustes.prob_salto:
		return &"salto"
	if lejos < 3.4:
		return &"zarpazo" if r < 0.55 else &"golpe" if r < 0.9 else &"carga"
	if lejos < 5.5:
		return &"golpe" if r < 0.3 else &"zarpazo" if r < 0.55 else &"carga"
	return &"carga" if r < 0.82 else &"nada"


func _preparar_zarpazo(aviso: float) -> void:
	_aviso = aviso
	Sonido.tocar("escucha_zarpa", 1.2)
	_ir(Estado.ZARPA_AVISO)


func _preparar_carga(aviso: float) -> void:
	_aviso = aviso
	Sonido.tocar("escucha_carga", 1.2)
	_frenara = _campana == null and _cadena == 0 and Juego.azar.randf() < ajustes.prob_frena
	_ir(Estado.CARGA_AVISO)


## Se agazapa y salta a un sitio. Lo que haya sonado mientras se agacha aún la hace corregir, salvo si va a una roca.
func _preparar_salto(p: Vector3) -> void:
	_aviso = ajustes.salto_aviso
	_tras_roca = _es_roca(p)
	_salto_a = p
	Sonido.tocar("escucha_carga", 0.8)
	_ir(Estado.SALTO_AVISO)


func _es_roca(p: Vector3) -> bool:
	return rocas.any(func(r: Node3D) -> bool: return r.global_position.distance_to(p) < 0.1)


## La roca a su alcance que la deja más cerca de un punto; nunca aquella en la que ya está.
func _roca_hacia(p: Vector3) -> Node3D:
	var mejor: Node3D = null
	var nota := INF
	for r in rocas:
		var d := _a(r.global_position).length()
		var l := ((r.global_position - p) * Vector3(1, 0, 1)).length()
		if d > 1.6 and d < ajustes.salto_largo and l < nota:
			nota = l
			mejor = r
	return mejor


## Dónde cae de verdad: dentro del claro, a su alcance, sin pisar una campana y a la altura del suelo o de la roca.
func _caida(p: Vector3) -> Vector3:
	var d := _a(p)
	var q := _dentro(global_position + d.limit_length(ajustes.salto_largo))
	for c: Campana in get_tree().get_nodes_in_group(&"campanas"):
		var l := (q - c.global_position) * Vector3(1, 0, 1)
		if l.length() < 1.9:
			q += (l.normalized() if l.length() > 0.1 else Vector3.BACK) * (1.9 - l.length())
	q.y = Juego.suelo_en(q.x, q.z, _casa.origin.y + 3.0)
	return q


func _aterrizar() -> void:
	global_position = _salto_a
	_y = _salto_a.y
	var arriba := _y > _casa.origin.y + 0.5
	Sonido.tocar("impacto", 0.7 if arriba else 1.0)
	Juego.sacudir(0.25 if arriba else 0.55)
	Efectos.polvo(global_position, 20, 1.6, 0.9)
	Efectos.grava(global_position, 20, 6.0)
	Juego.destrozar(global_position + Vector3.UP * 0.8, 1.2, Vector3.UP * 3.0)
	_morder(global_position, ajustes.salto_radio, 1.5)
	if arriba:
		_piensa = Juego.uno_de(ajustes.encima_min, ajustes.encima_max) / _prisa()
		_ir(Estado.ENCIMA)
	else:
		Efectos.onda(global_position, ajustes.salto_onda, 8.0, 0.5)
		_ir(Estado.CAE)


func _descansar(tiempo: float) -> void:
	_descanso = tiempo
	_cadena = 0
	_ir(Estado.DESCANSA)


# ---------------------------------------------------------------------------------------------------------
# Cada cuadro
# ---------------------------------------------------------------------------------------------------------

func _a(p: Vector3) -> Vector3:
	return (p - global_position) * Vector3(1, 0, 1)


func _adelante() -> Vector3:
	return Vector3(sin(rumbo), 0, cos(rumbo))


func _girar(hacia: float, k: float, delta: float) -> void:
	rumbo = wrapf(rumbo + clampf(angle_difference(rumbo, hacia), -k * delta, k * delta), -PI, PI)


func _girar_a(p: Vector3, k: float, delta: float) -> void:
	var d := _a(p)
	if d.length() > 0.2:
		_girar(atan2(d.x, d.z), k, delta)


## Punto dentro del claro.
func _dentro(p: Vector3) -> Vector3:
	var d := (p - _casa.origin) * Vector3(1, 0, 1)
	var u := Vector2(d.x / ajustes.claro.x, d.z / ajustes.claro.y)
	if u.length() > 1.0:
		d /= u.length()
	return _casa.origin + d


## Avanza pegada al suelo, sin salir del claro. Devuelve falso si algo la frena; una roca la frena si es más alta que "trepa".
func _avanzar(paso: Vector3, trepa := 0.5) -> bool:
	if paso.length() < 0.0001:
		return true
	var antes := global_position
	var meta := _dentro(antes + paso)
	var c := move_and_collide((meta - antes) * Vector3(1, 0, 1))
	if c:
		move_and_collide(c.get_remainder().slide((c.get_normal() * Vector3(1, 0, 1)).normalized()))
	var s := Juego.suelo_en(global_position.x, global_position.z, _y + 2.5)
	if s - _y > trepa or s < _casa.origin.y - 0.8: # roca, barranco o agua
		global_position = antes
		return false
	return c == null and _a(antes).length() > paso.length() * 0.6


func _morder(donde: Vector3, alcance: float, fuerza: float) -> StringName:
	var h := Juego.heroe
	var d := h.global_position - donde
	if Vector2(d.x, d.z).length() < alcance and absf(h.global_position.y - _y) < 1.5:
		return h.recibir_golpe(global_position, fuerza, dano_fuerte() if fuerza > 1.0 else 1)
	return &"nada"


func _physics_process(delta: float) -> void:
	var h := Juego.heroe
	if not is_instance_valid(h) or not Juego.modo in [Juego.Modo.JUGANDO, Juego.Modo.FIN]:
		return
	t += delta
	hambre = maxf(0.0, hambre - delta)
	_firme = maxf(0.0, _firme - delta)
	for c: Campana in _vibran:
		_vibran[c] -= delta
	if _escucho != h:
		_escucho = h
		h.empieza_golpe.connect(_espadazo_al_aire)
	if viva() and h.vivo and not Juego.paseo:
		_oir_al_heroe()
	_silencio += delta
	_pendiente_t -= delta
	if _pendiente and _pendiente_t < 0.0:
		_pendiente = null
	if _pendiente and estado in [Estado.RONDA, Estado.ESCUCHA, Estado.ZARPA_AVISO, Estado.GOLPE_AVISO, Estado.CARGA_AVISO, Estado.DESCANSA, Estado.FRENA, Estado.HERIDA, Estado.ENCIMA] \
			and not (estado == Estado.CARGA_AVISO and _campana):
		_atender_campana()
	_pensar(delta)
	_buscar(delta)
	if viva() and despierta():
		_apartar()
		var lejos := h.global_position.distance_to(_casa.origin)
		_lejos_t = _lejos_t + delta if lejos > ajustes.se_duerme_a else 0.0
		if _lejos_t > 3.0:
			reponer()
			return
	if estado != Estado.SALTO:
		var s := Juego.suelo_en(global_position.x, global_position.z, _y + 2.5)
		_y = lerpf(_y, s, 1.0 - exp(-14.0 * delta))
	global_position.y = _y
	rotation.y = rumbo
	cuerpo.oye = lerpf(cuerpo.oye, clampf(angle_difference(rumbo, atan2(_a(ruido).x, _a(ruido).z)), -1.6, 1.6), 1.0 - exp(-9.0 * delta))


## El héroe no puede atravesarla.
func _apartar() -> void:
	var h := Juego.heroe
	var d := (h.global_position - global_position) * Vector3(1, 0, 1)
	var l := maxf(0.01, d.length())
	if l < 1.15 and absf(h.global_position.y - _y) < 1.6 and h.esquivando <= 0.0 and not estado in [Estado.CARGA, Estado.SALTO]:
		h.empujar(d / l * (1.15 - l))


func _pensar(delta: float) -> void:
	var A := ajustes
	var k := _prisa()
	cuerpo.velocidad = 0.0
	match estado:
		Estado.DORMIDA:
			if fmod(t, 3.6) < delta and t > 1.0 and global_position.distance_to(Juego.heroe.global_position) < 14.0:
				Sonido.tocar("escucha_respira", 0.5)
		Estado.DESPIERTA:
			_girar_a(ruido, 2.0, delta)
			if t > 0.9:
				Sonido.tocar("escucha_ruge")
				_ir(Estado.RUGE)
		Estado.RONDA:
			_rondar(delta, k)
		Estado.ESCUCHA:
			_girar_a(ruido, A.giro * 0.7, delta)
			if t > _piensa:
				_decidir()
		Estado.ZARPA_AVISO:
			var u := t * k / _aviso
			if u < 0.65:
				_girar_a(ruido, 5.0, delta)
			elif not _marca:
				_marca = true # las campanas del collar se callan de golpe: ahora
				Sonido.tocar("escucha_ya", 0.9, 0.0)
			var l := _a(ruido).length()
			if l > 2.2 and u < 0.9:
				_avanzar(_a(ruido).normalized() * minf(4.0, l - 2.0) * delta * k)
			if u >= 1.0:
				_ir(Estado.ZARPAZO)
				Sonido.tocar("escucha_zarpazo", 1.3)
		Estado.ZARPAZO:
			if t < 0.2:
				_avanzar(_adelante() * 4.0 * delta)
			if t >= CuerpoEscucha.PEGA.zarpazo * 0.6 and not _marca:
				_marca = true
				var s := 1.0 if cuerpo.izquierda else -1.0
				Efectos.tajo(global_position + _adelante() * 0.5 + Vector3.UP * 1.15, rumbo, {"radio": A.zarpazo_alcance, "ancho": 1.0, "garras": 4, "desde": s * 1.5, "hasta": -s * 1.2, "inclina": 0.12, "ladea": s * 0.25,
					"dura": 0.26, "comba": 0.35, "colores": [Vector3(1.0, 0.95, 0.8), Vector3(0.55, 0.42, 0.5), Vector3(0.2, 0.1, 0.18)]})
			if t >= CuerpoEscucha.PEGA.zarpazo and not _hecho:
				_hecho = true
				var d := _a(Juego.heroe.global_position)
				if absf(angle_difference(rumbo, atan2(d.x, d.z))) < 1.2 or d.length() < 1.2:
					if _morder(global_position, A.zarpazo_alcance, 1.0) == &"bloqueo":
						_cadena = 0
				Juego.destrozar(global_position + _adelante() * 1.9 + Vector3.UP, 0.9, _adelante() * 6.0)
			if t > 0.42:
				if _cadena > 0 and _silencio < 0.6 and _a(ruido).length() < 5.0:
					_cadena -= 1
					cuerpo.izquierda = not cuerpo.izquierda
					_preparar_zarpazo(A.zarpazo_seguido)
				elif t > 0.7:
					_descansar(A.descanso / k)
		Estado.GOLPE_AVISO:
			var u := t * k / _aviso
			if u < 0.6:
				_girar_a(ruido, 4.0, delta)
				var l := _a(ruido).length()
				if l > 2.0:
					_avanzar(_a(ruido).normalized() * minf(4.5, l - 1.7) * delta * k)
			elif not _marca:
				_marca = true
				Sonido.tocar("escucha_ya", 0.9, 0.0)
				Efectos.aviso_circulo(_manos(), A.golpe_radio, _aviso * 0.4 / k + 0.12)
			if u >= 1.0:
				_ir(Estado.GOLPE)
		Estado.GOLPE:
			if t >= CuerpoEscucha.PEGA.golpe and not _hecho:
				_hecho = true
				var p := _manos()
				Sonido.tocar("impacto")
				Juego.sacudir(0.55)
				Efectos.polvo(p, 20, 1.6, 0.9)
				Efectos.grava(p, 20, 6.0)
				Efectos.destello(p + Vector3.UP * 0.5, Color(1, 0.8, 0.55), 3.0, 0.25)
				Juego.destrozar(p + Vector3.UP * 0.8, 1.1, Vector3.UP * 3.0)
				_morder(p, A.golpe_radio, 1.5)
				if furia >= 1.0 or enfadada or hambre > 0.0:
					Efectos.onda(p, A.onda_alcance if Partida.sabe(&"dash") else A.onda_corta, 9.0)
			if t > 1.0:
				_descansar(A.descanso * 1.2 / k)
		Estado.CARGA_AVISO:
			var u := t * k / _aviso
			if u < 0.62:
				_girar_a(ruido, 6.5, delta)
			elif not _marca:
				_marca = true
				if not _campana: # contra una campana no apunta al héroe: no hay raya, solo el estruendo
					Efectos.aviso_linea(global_position + _adelante() * 1.2, rumbo, _a(ruido).length() + A.carga_pasa - 1.2, 2.0, _aviso * 0.4 / k + 0.25)
				Sonido.tocar("escucha_ya", 0.9, 0.0)
			if Juego.azar.randf() < delta * 14.0:
				Efectos.polvo(cuerpo.donde("mano_d"), 2, 0.5, 0.5)
			if u >= 1.0:
				_dio = false
				_recorrido = 0.0
				_tope = _a(ruido).length() + A.carga_pasa
				Sonido.tocar("escucha_corre", 1.1)
				_ir(Estado.CARGA)
		Estado.CARGA:
			_cargar(delta, k)
		Estado.FRENA:
			_freno = maxf(0.0, _freno - 26.0 * delta)
			_avanzar(_adelante() * _freno * delta)
			if _freno > 1.0 and Juego.azar.randf() < delta * 30.0:
				Efectos.polvo(global_position + _adelante() * 0.5, 2, 0.6, 0.6)
			if t > 0.6:
				_cadena = 1
				if _silencio < 0.5:
					_preparar_carga(A.carga_aviso * 0.75)
				else:
					_descansar(A.descanso * 0.6 / k)
		Estado.RUGE:
			if t > 0.58 and not _hecho:
				_hecho = true
				Juego.sacudir(0.4)
				Efectos.polvo(cuerpo.donde("cabeza") + _adelante() * 0.8, 10, 1.2, 0.5, 0.3, Color(0.85, 0.81, 0.88) if hambre <= 0.0 else Color(0.75, 0.3, 0.3))
				if _rugido_busca:
					_rugido_busca = false
					_busca = 0.6
			if t > 1.7:
				var r := _roca_hacia(ruido) if _busca_altura else null
				_busca_altura = false
				if r:
					_preparar_salto(r.global_position)
					return
				_piensa = 0.3
				_ir(Estado.RONDA)
		Estado.CHOQUE:
			_avanzar(-_adelante() * maxf(0.0, 2.6 - t * 6.0) * delta)
			if t > 0.6:
				_ir(Estado.ATURDIDA)
		Estado.ATURDIDA:
			if Juego.azar.randf() < delta * 8.0:
				var a := t * 5.0 + Juego.uno_de(0, TAU)
				Efectos.chispas(cuerpo.donde("cabeza") + Vector3(cos(a) * 0.5, 0.6, sin(a) * 0.5), 2, Color(1, 0.8, 0.25), 1.2)
			if t + 0.6 > _aturde or _seguidos >= ajustes.golpes_por_caida:
				_firme = 4.0 - furia * 0.5
				_seguidos = 0
				_enfurecer(ajustes.furia_caida)
				_rugido_busca = furia >= 2.0 # y con el rugido te encuentra
				_meta = _casa.origin
				Sonido.tocar("escucha_ruge", 0.8)
				_busca_altura = true
				_empujon()
				_ir(Estado.RUGE)
		Estado.HERIDA:
			if t > 0.7:
				_ir(Estado.RONDA)
		Estado.DESCANSA:
			_girar_a(ruido, 1.4, delta)
			if t > _descanso:
				_oido = false
				_meta = ruido
				_ir(Estado.RONDA)
		Estado.SALTO_AVISO:
			var u := t * k / _aviso
			if u < 0.7:
				if not _tras_roca:
					_salto_a = ruido
				_girar_a(_salto_a, 6.5, delta)
			elif not _marca:
				_marca = true
				Sonido.tocar("escucha_ya", 0.9, 0.0)
			if u >= 1.0:
				_salto_de = global_position
				_salto_a = _caida(_salto_a)
				Efectos.aviso_circulo(_salto_a, A.salto_radio, A.salto_tiempo)
				Efectos.polvo(global_position, 12, 1.2, 0.8)
				Sonido.tocar("escucha_corre", 0.8)
				_ir(Estado.SALTO)
		Estado.SALTO:
			var u := minf(1.0, t / A.salto_tiempo)
			var p := _salto_de.lerp(_salto_a, u)
			_y = p.y + 4.0 * A.salto_alto * u * (1.0 - u)
			global_position = Vector3(p.x, _y, p.z)
			if u >= 1.0:
				_aterrizar()
		Estado.ENCIMA:
			_girar_a(ruido, A.giro, delta)
			if t > _piensa:
				if _a(ruido).length() < 2.6 and absf(ruido.y - _y) < 1.0:
					_cadena = 0
					_preparar_zarpazo(A.zarpazo_aviso)
				else: # furiosa, a veces pasa por otra roca antes de caer
					var r := _roca_hacia(ruido) if furia >= 1.5 and Juego.azar.randf() < 0.35 else null
					_preparar_salto(r.global_position if r else ruido)
		Estado.CAE:
			if t > 0.95:
				_descansar(A.descanso * 1.2 / k)
		Estado.DERROTADA:
			if t > 2.0 and not _hecho:
				_hecho = true
				Sonido.tocar("impacto", 0.9)
				Sonido.tocar("victoria")
				Juego.sacudir(0.3)
				Efectos.polvo(global_position, 24, 2.0, 0.9)


## Anda por el claro parándose a escuchar. Con hambre va derecha hacia donde cree que está el héroe.
func _rondar(delta: float, k: float) -> void:
	var A := ajustes
	if Juego.paseo or not Juego.heroe.vivo:
		_meta = _casa.origin
	if hambre > 0.0:
		_meta = ruido
	var d := _a(_dentro(_meta))
	if d.length() < 1.3:
		if _silencio > (A.busca_enfadada if enfadada else A.busca_cada) and _busco <= 0.0 and Juego.heroe.vivo:
			_busco = 5.0
			_silencio = 0.0
			_rugido_busca = true
			Sonido.tocar("escucha_ruge")
			_ir(Estado.RUGE)
			return
		cuerpo.oye = sin(t * 2.0) * 1.2
		if cuerpo.movimiento != "escuchar":
			cuerpo.reproducir("escuchar")
			_cerca_t = Juego.uno_de(0.5, 1.6)
		_cerca_t -= delta
		if _cerca_t <= 0.0:
			# cuanto más tiempo sin oír nada, más pasea por el último sitio donde oyó algo
			var a := Juego.uno_de(0, TAU)
			var cerca := ruido if _silencio < 12.0 else _casa.origin
			_meta = _dentro(cerca + Vector3(sin(a), 0, cos(a)) * Juego.uno_de(2.0, 6.0))
		return
	if cuerpo.movimiento != "andar":
		cuerpo.reproducir("andar")
	_girar(atan2(d.x, d.z), A.giro, delta)
	var v := (A.paso_hambre if hambre > 0.0 else A.paso_alerta if _silencio < 4.0 else A.paso) * k
	v *= clampf(_adelante().dot(d.normalized()), 0.15, 1.0)
	cuerpo.velocidad = v
	if not _avanzar(_adelante() * v * delta):
		_cerca_t += delta
		if _cerca_t > 0.3 and d.length() > 2.0 and Juego.suelo_en((global_position + _adelante()).x, (global_position + _adelante()).z, _y + 2.5) - _y > 0.5:
			_cerca_t = 0.0
			_preparar_salto(_dentro(_meta)) # una roca: por encima
			_tras_roca = true # va adonde iba, aunque suene otra cosa
			return
		if _cerca_t > 0.5: # algo le corta el paso
			_cerca_t = 0.0
			_meta = _casa.origin
	_pasos_t += v * delta
	if _pasos_t > 0.9:
		_pasos_t = 0.0
		Sonido.tocar("escucha_paso", 0.7, 0.12)
		Efectos.polvo(cuerpo.donde("pie_d" if cuerpo.fase < 0.5 else "pie_i"), 3, 0.4, 0.4)


func _cargar(delta: float, k: float) -> void:
	var A := ajustes
	var v := A.carga_velocidad * (1.15 if _campana else k) * minf(1.0, 0.35 + t * 3.0)
	cuerpo.velocidad = v
	if _campana:
		_girar_a(_campana.global_position, 7.0, delta)
	_recorrido += v * delta
	var libre := _avanzar(_adelante() * v * delta, 2.0 if _campana else 0.5)
	if Juego.azar.randf() < delta * 30.0:
		Efectos.polvo(global_position, 3, 0.9, 0.8)
	_pasos_t += v * delta
	if _pasos_t > 1.7:
		_pasos_t = 0.0
		Sonido.tocar("pisada_grande", 0.9)
		Juego.sacudir(0.07)
	if not _dio and _morder(global_position + _adelante() * 0.8, A.carga_alcance, 1.5) in [&"golpe", &"bloqueo"]:
		_dio = true
	Juego.destrozar(global_position + _adelante() * 1.3 + Vector3.UP * 1.1, 1.0, _adelante() * 8.0)
	if _campana and _desconfia and _a(_campana.global_position).length() < 4.5:
		_vibran[_campana] = 1.5
		_campana = null
		_freno = v * 0.55
		ruido = Juego.heroe.global_position
		_silencio = 0.0
		_ir(Estado.FRENA)
		return
	# si llega a una campana, se estrella contra ella y la hace sonar, la buscara o no
	for c: Campana in get_tree().get_nodes_in_group(&"campanas"):
		var d := _a(c.global_position)
		if d.length() < 1.75 and (c == _campana or d.normalized().dot(_adelante()) > 0.45):
			_estrellarse(c)
			return
	if _campana:
		if t > 3.0 or (not libre and t > 0.5 and _a(_campana.global_position).length() < 2.6):
			_estrellarse(_campana)
	elif _frenara and _recorrido > _tope * 0.45 and _recorrido > 2.0:
		_frenara = false
		_freno = v * 0.7
		_ir(Estado.FRENA)
	elif _recorrido > _tope or (not libre and t > 0.25):
		_freno = v * 0.5
		if _repite > 0 and not _dio: # furiosa, no se conforma con fallar: se revuelve y carga otra vez
			_repite -= 1
			ruido = Juego.heroe.global_position if _silencio < 1.2 else ruido
			if not rocas.is_empty() and Juego.azar.randf() < ajustes.prob_salto:
				_preparar_salto(ruido)
				return
			_preparar_carga(ajustes.carga_aviso * 0.8)
			return
		_descansar(A.descanso * 1.2 / k)


func _estrellarse(c: Campana) -> void:
	var buena: bool = c.clase in Mundo.actual.campanas_buenas
	var repetida := c == _ultima_campana
	_ultima_campana = c
	_campana = null
	_pendiente = null
	_vibran[c] = ajustes.campana_vibra
	c.sonar()
	_pendiente = null
	Sonido.tocar("impacto")
	Juego.sacudir(0.8)
	Juego.congelar(0.1)
	var p := c.global_position + Vector3.UP * 1.2
	Efectos.polvo(p, 24, 1.8, 1.1, 1.4)
	Efectos.grava(p, 22, 7.0, Color(0.45, 0.32, 0.2), 0.16)
	Efectos.destello(p, Color(1, 0.85, 0.55), 6.0, 0.35)
	_seguidos = 0
	if buena:
		hambre = 0.0
		_aturde = maxf(1.9, (ajustes.aturde_repetida if repetida else ajustes.aturde) - furia * ajustes.furia_aturde)
		_ir(Estado.CHOQUE)
	else: # chocó con una de las que le gustan: no le duele, le abre el hambre
		hambre = ajustes.hambre
		ruido = Juego.heroe.global_position
		Sonido.tocar("escucha_hambre", 1.1)
		_ir(Estado.RUGE)


## Al levantarse aparta al héroe de un empellón, sin hacerle daño.
func _empujon() -> void:
	var h := Juego.heroe
	var d := (h.global_position - global_position) * Vector3(1, 0, 1)
	if d.length() < 3.6:
		h.aturdido = maxf(h.aturdido, 0.32)
		h._empujon = d.normalized() * 13.0
		h.invulnerable = maxf(h.invulnerable, 0.5)
	Efectos.polvo(global_position, 18, 2.2, 0.8)


## El rugido que busca: una onda de sonido cruza el claro y, al tocar al héroe, lo delata aunque no haga ruido.
func _buscar(delta: float) -> void:
	_busco = maxf(0.0, _busco - delta)
	if _busca < 0.0:
		return
	var antes := _busca
	_busca += ajustes.busca_velocidad * delta
	var o := global_position
	if floorf(antes / 0.9) != floorf(_busca / 0.9):
		for i in 14:
			var a := i * TAU / 14 + _busca
			var p := o + Vector3(sin(a), 0, cos(a)) * _busca
			if absf(Juego.suelo_en(p.x, p.z, _y + 1.5) - _y) < 0.6:
				Efectos.polvo(p, 1, 0.2, 0.4, 0.8, Color(0.75, 0.78, 0.95))
	var lejos := _a(Juego.heroe.global_position).length()
	if lejos >= antes and lejos < _busca:
		Efectos.chispas(Juego.heroe.global_position + Vector3.UP, 12, Color(0.6, 0.7, 1), 3.0)
		oir(Juego.heroe.global_position, 99.0)
	if _busca > 17.0:
		_busca = -1.0


func _manos() -> Vector3:
	var p := global_position + _adelante() * 1.75
	p.y = Juego.suelo_en(p.x, p.z, _y + 1.5)
	return p


func _process(delta: float) -> void:
	if Juego.modo == Juego.Modo.PAUSA:
		return
	cuerpo.seguir(delta * (_prisa() if estado in [Estado.ZARPA_AVISO, Estado.GOLPE_AVISO, Estado.CARGA_AVISO] else 1.0))
	_blanco = maxf(0.0, _blanco - delta * 7.0)
	_piel.set_shader_parameter(&"golpe", _blanco * 0.8)
	var quiere := Vector3.ZERO
	if hambre > 0.0:
		quiere = Vector3(0.5, 0.06, 0.05) * (0.7 + 0.3 * sin(t * 9.0))
	elif abierta():
		quiere = Vector3(0.3, 0.24, 0.05)
	elif viva() and despierta():
		quiere = Vector3(0.42, 0.05, 0.02) * (furia / ajustes.furia_maxima) * (0.65 + 0.35 * sin(t * (4.0 + furia * 2.0)))
	var ardor := furia / ajustes.furia_maxima if viva() and despierta() else 0.0
	_piel.set_shader_parameter(&"ardor", ardor * (0.75 + 0.25 * sin(t * (4.0 + furia * 2.0))))
	_brasas.light_energy = lerpf(_brasas.light_energy, ardor * (1.7 + 0.5 * sin(t * (4.0 + furia * 2.0))), 1.0 - exp(-4.0 * delta))
	if furia >= 1.0 and viva() and despierta() and randf() < delta * furia * 3.0:
		Efectos.polvo(cuerpo.donde("cabeza"), 1, 0.35, 0.7, 1.3, Color(0.95, 0.78, 0.74))
	_piel.set_shader_parameter(&"aura", quiere)
