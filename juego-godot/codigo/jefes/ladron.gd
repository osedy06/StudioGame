class_name Ladron
extends Criatura
## El Ladrón. Parece un jefe, pero no quiere pelear: habla, encarga y cambia (trato_ladron.gd).
## Aviso: aquí se ve cómo se lo vence.
##
## Si le pegan, atrapa la espada al vuelo y se la queda. Mientras tenga una mano libre, ningún golpe le entra.
## Lo que roba lo usa: con la espada pega, con el escudo se cubre y con el dash se escapa.
## Pero no sabe soltar nada: con las cuatro manos llenas no puede atrapar golpes, y huye. Hay que dejarse robar.
##
## Hablando, reta a un duelo limpio: ahí no roba. Para todo con sus cuatro armas y encadena tres tajos, un salto y un remate,
## el mismo que enseña al perder. Al caer se le clavan las armas en el suelo: ese es el momento. Pararle un golpe justo a
## tiempo también lo abre. En el duelo nadie muere: con el último corazón se acaba.

enum Estado { QUIETO, ASOMA, RONDA, ATRAPA, ROBO_AVISO, FINTA, ROBO, RISA, TAJOS_AVISO, TAJOS, GIRO_AVISO, GIRO, HUYE, QUIEBRO, GUARDA, CAE, DERROTADO, SE_VA, REMATE, CLAVADO }

const MANOS := ["_d", "_i", "2_d", "2_i"]

@export var ajustes: AjustesLadron = preload("res://datos/ajustes_ladron.tres")

var estado := Estado.QUIETO
var t := 0.0
var rumbo := 0.0
var cuerpo: CuerpoLadron
var caidas := 0
var golpes := 0
var duelo := false
var manos: Array = [null, null, null, null] ## lo que lleva en cada mano (un Robado) o nada
var saco: Array[Robado] = []

var _casa := Transform3D.IDENTITY
var _y := 0.0
var _pausa := 1.0
var _hecho := 0
var _marca := false
var _aviso := 1.0
var _vuelta := 1.0                 ## hacia qué lado da vueltas
var _huida := 0.0
var _quiebro := 0.0
var _hacia := Vector3.ZERO
var _lejos_t := 0.0
var _v := Vector3.ZERO
var _encadena := 0
var _asomado := false
var _salto_de := Vector3.ZERO
var _salto_a := Vector3.ZERO
var _suelta := 1.0                 ## lo que tarda en volver a estar en guardia
var _corazones := 0                ## los del héroe al empezar el duelo: al acabar los recupera

static var _retado: Ladron


## Una cosa del héroe en manos ajenas. Al soltarla vuelve volando a su dueño.
class Robado extends Node3D:
	var que := ""
	var vuelve := false
	var _t := 0.0

	static func nuevo(clase: String) -> Robado:
		var r := Robado.new()
		r.que = clase
		r.top_level = true
		return r

	func _ready() -> void:
		add_to_group(&"temporales")
		if que == "espada":
			var m := MeshInstance3D.new()
			m.mesh = Juego.heroe.cuerpo.espada_suelta()
			if Partida.espada != "templada": # la de Bruno trae sus colores
				m.material_override = Juego.heroe.cuerpo.malla.material_override
			add_child(m)
			return
		var f := Figura.new()
		var dibujo: String = {"corazon": "interfaz/corazon", "bloquear": "objetos/escudo", "nombre": "objetos/carta", "cuaderno": "objetos/libro", "dash": "objetos/esencia", "sombra": "objetos/esencia"}[que]
		if not ResourceLoader.exists("res://arte/%s.png" % dibujo):
			dibujo = "objetos/pocion"
		f.dibujo = load("res://arte/%s.png" % dibujo)
		if ResourceLoader.exists("res://arte/%s_relieve.png" % dibujo):
			f.relieve = load("res://arte/%s_relieve.png" % dibujo)
		f.alto = 0.62
		f.brillo = 0.5
		add_child(f)
		f.position.y = -0.3
		if que == "sombra":
			f._malla.material_override.set_shader_parameter(&"color_golpe", Color(0.02, 0.01, 0.05))
			f._malla.material_override.set_shader_parameter(&"golpe", 1.0)
		var l := OmniLight3D.new()
		l.light_color = {"corazon": Color(1, 0.3, 0.35), "dash": Color(0.4, 0.7, 1), "sombra": Color(0.5, 0.3, 0.9)}.get(que, Color(1, 0.85, 0.5))
		l.light_energy = 0.9
		l.omni_range = 2.2
		add_child(l)

	func _process(delta: float) -> void:
		if not vuelve:
			return
		_t += delta
		var d := Juego.heroe.global_position + Vector3.UP * 0.9 - global_position
		global_position += d.normalized() * minf(d.length(), (3.0 + _t * 22.0) * delta) + Vector3.UP * maxf(0.0, 0.5 - _t) * 6.0 * delta
		if d.length() < 0.5 or _t > 1.5:
			Efectos.chispas(global_position, 12, Color(1, 0.85, 0.5), 4.0)
			Sonido.tocar("esquiva_perfecta", 0.6)
			queue_free()


## Se habla con él como con cualquiera, mientras no haya pelea.
class Voz extends Interactivo:
	var de: Ladron

	func disponible(quien: Node3D) -> bool:
		return is_instance_valid(de) and de.estado == Estado.QUIETO and super(quien)

	func usar() -> void:
		TratoLadron.hablar(de)


func _ready() -> void:
	nombre = "El Ladrón"
	vida_maxima = float(ajustes.caidas)
	vida = vida_maxima
	radio = 0.7
	alto_brazos = 3.6
	peso_camara = 1.0
	collision_layer = Capas.CRIATURA
	collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = 0.42
	c.shape.height = 2.3
	c.position.y = 1.15
	add_child(c)
	cuerpo = load("res://escenas/criaturas/cuerpo_ladron.tscn").instantiate()
	add_child(cuerpo)
	var luz := OmniLight3D.new() # que se le vea la sonrisa bajo la capucha
	luz.light_color = Color(1.0, 0.88, 0.7)
	luz.light_energy = 1.1
	luz.omni_range = 4.5
	luz.light_specular = 0.0
	luz.position = Vector3(0.4, 2.2, 1.9)
	add_child(luz)
	var voz := Voz.new()
	voz.de = self
	voz.radio = 3.0
	voz.accion = "Hablar"
	add_child(voz)
	_casa = global_transform
	_y = _casa.origin.y
	Juego.pelea_terminada.connect(func(_v2: bool) -> void: devolver(false))
	reponer.call_deferred()


func _exit_tree() -> void:
	TratoLadron._devuelve()
	devolver(false)


func reponer() -> void:
	devolver(false)
	global_transform = _casa
	_y = Juego.suelo_en(_casa.origin.x, _casa.origin.z, _casa.origin.y + 1.5)
	global_position.y = _y
	rumbo = 0.0
	vida = vida_maxima
	caidas = 0
	golpes = 0
	duelo = false
	if _retado == self:
		_retado = null
	_lejos_t = 0.0
	_ir(Estado.QUIETO)
	vida_cambiada.emit(1.0)


func despierta() -> bool:
	return not estado in [Estado.QUIETO, Estado.ASOMA, Estado.DERROTADO, Estado.SE_VA]


func enfocada() -> bool:
	return despierta() or estado == Estado.ASOMA


func musica() -> String:
	return "jefe_ladron"


func despertar() -> void:
	if not estado in [Estado.QUIETO, Estado.ASOMA] or not viva():
		return
	_asomado = true
	if not duelo:
		Partida.marcar("ladron_pego")
	_pausa = 0.9
	_ir(Estado.RONDA)
	despertada.emit()
	if not Juego.paseo:
		Juego.pelea_empezada.emit()


## Duelo limpio, aceptado hablando.
func retar() -> void:
	if not viva() or despierta():
		return
	duelo = true
	_retado = self
	_corazones = Juego.heroe.corazones
	despertar()


## El golpe que tiraría al héroe en el duelo solo lo acaba.
static func perdona() -> bool:
	if not is_instance_valid(_retado) or not _retado.duelo or not _retado.despierta():
		return false
	_retado._basta.call_deferred()
	return true


func _basta() -> void:
	if not duelo:
		return
	reponer()
	_devolver_corazones()
	Juego.pelea_terminada.emit(false)
	TratoLadron.perdido()


func _devolver_corazones() -> void:
	var h := Juego.heroe
	h.corazones = mini(maxi(h.corazones, _corazones), h.maximo())
	h.corazones_cambiados.emit(h.corazones)


## Pararle un golpe justo a tiempo lo deja abierto, solo en el duelo. El golpe cargado no.
func descolocar(_segundos: float) -> bool:
	if not duelo or Juego.heroe.contra <= 0.0 or not estado in [Estado.TAJOS, Estado.GIRO]:
		return false
	_abrirse.call_deferred(ajustes.abierto)
	return true


func _abrirse(cuanto: float) -> void:
	_v = Vector3.ZERO
	_suelta = cuanto
	_ir(Estado.CLAVADO)
	cuerpo.reproducir("herido")


# ---------------------------------------------------------------------------------------------------------
# Lo robado
# ---------------------------------------------------------------------------------------------------------

func libres() -> int:
	return manos.count(null)


func tiene(que: String) -> bool:
	return manos.any(func(r: Robado) -> bool: return r != null and r.que == que) or saco.any(func(r: Robado) -> bool: return r.que == que)


## Usa lo robado solo mientras lo lleva en la mano.
func en_mano(que: String) -> bool:
	return manos.any(func(r: Robado) -> bool: return r != null and r.que == que)


## Qué se lleva ahora. La espada, la primera si se la ponen delante; si no, acaba cayendo igual.
func _elegir_robo() -> String:
	var hay := []
	for q: String in ["sombra", "nombre", "cuaderno", "bloquear", "dash", "corazon", "espada"]:
		if tiene(q) or (q in ["bloquear", "dash"] and not Partida.sabe(q)) or (q == "corazon" and Juego.heroe.corazones < 2):
			continue
		if q != "espada" or libres() <= 2:
			hay.append(q)
	return hay[Juego.azar.randi() % hay.size()] if not hay.is_empty() else ""


func robar(que: String, prefiere := -1) -> void:
	var m := prefiere if prefiere >= 0 and manos[prefiere] == null else manos.find(null)
	if que == "" or m < 0:
		return
	var r := Robado.nuevo(que)
	add_child(r)
	r.global_position = Juego.heroe.global_position + Vector3.UP
	manos[m] = r
	cuerpo.ocupadas[m] = true
	quitar(que, true)
	Sonido.tocar("ladron_coge")
	Efectos.chispas(r.global_position, 18, Color(1, 0.85, 0.4), 5.0)


## Le quita (o le devuelve) algo al héroe. No se guarda en la partida: si se cierra el juego, todo sigue siendo suyo.
static func quitar(que: String, falta: bool) -> void:
	var h := Juego.heroe
	if not is_instance_valid(h):
		return
	match que:
		"espada": h.sin_espada(falta)
		"sombra": h.cuerpo.sin_sombra(falta)
		"bloquear", "dash":
			if falta:
				Partida.robado[que] = true
			else:
				Partida.robado.erase(que)
		"corazon":
			if falta:
				h.corazones -= 1
				h.corazones_cambiados.emit(h.corazones)
			else:
				h.curar(1)


func devolver(volando := true) -> void:
	for r: Robado in manos + saco:
		if r == null or not is_instance_valid(r):
			continue
		quitar(r.que, false)
		if volando and r.is_inside_tree():
			r.visible = true
			r.vuelve = true
			r.reparent(Juego.zona)
		else:
			r.queue_free()
	manos = [null, null, null, null]
	saco.clear()
	if cuerpo:
		cuerpo.ocupadas = [false, false, false, false]


# ---------------------------------------------------------------------------------------------------------
# Golpes
# ---------------------------------------------------------------------------------------------------------

func recibir_espada(_dano: float, desde: Vector3) -> StringName:
	if estado in [Estado.DERROTADO, Estado.SE_VA, Estado.CAE]:
		return &"nada"
	var sorpresa := not despierta()
	if sorpresa:
		despertar()
	if duelo:
		return _tocado()
	if libres() > 0 and estado != Estado.QUIEBRO:
		_v = Vector3.ZERO
		rumbo = atan2(desde.x - global_position.x, desde.z - global_position.z)
		var m := manos.find(null)
		if not Juego.heroe.desarmado: # la coge por la hoja, como si nada
			robar("espada", m)
			Juego.congelar(0.16)
			Juego.sacudir(0.3)
			_encadena = 0
			cuerpo.izquierda = m % 2 == 1
			_ir(Estado.ATRAPA)
			Sonido.tocar("ladron_rie")
			return &"bloqueo"
		cuerpo.izquierda = m % 2 == 1
		if not estado in [Estado.TAJOS, Estado.GIRO, Estado.ROBO, Estado.TAJOS_AVISO, Estado.GIRO_AVISO]:
			_ir(Estado.ATRAPA)
		return &"bloqueo"
	if estado == Estado.QUIEBRO:
		return &"nada"
	var d := (desde - global_position) * Vector3(1, 0, 1)
	var de_frente := d.normalized().dot(_adelante()) > 0.35
	if en_mano("bloquear") and de_frente and estado != Estado.ATRAPA: # se cubre con lo que te quitó
		return &"bloqueo"
	golpes += 1
	Sonido.tocar("ladron_duele")
	if golpes >= ajustes.golpes:
		_caer()
	else:
		vida_cambiada.emit(maxf(0.0, (vida - float(golpes) / ajustes.golpes) / vida_maxima))
		cuerpo.reproducir("herido")
		_quiebro = maxf(_quiebro, 0.9)
		_v = Vector3.ZERO
	return &"golpe"


## En el duelo: lo para todo con cuatro armas, menos mientras las tiene clavadas.
func _tocado() -> StringName:
	if estado == Estado.REMATE:
		return &"nada"
	if estado != Estado.CLAVADO:
		if estado == Estado.RONDA: # y contesta
			_armar_tajos()
			_aviso = ajustes.tajos_aviso * 0.7
		return &"bloqueo"
	golpes += 1
	Sonido.tocar("ladron_duele")
	if golpes >= ajustes.golpes:
		_caer()
	else:
		vida_cambiada.emit(maxf(0.0, (vida - float(golpes) / ajustes.golpes) / vida_maxima))
	return &"golpe"


func golpe_de_objeto(_dano: float, desde: Vector3, _pesado := true) -> void:
	recibir_espada(0.0, desde)


func _caer() -> void:
	golpes = 0
	caidas += 1
	vida = vida_maxima - caidas
	vida_cambiada.emit(maxf(0.0, vida / vida_maxima))
	_v = Vector3.ZERO
	devolver()
	Sonido.tocar("ladron_cae")
	Juego.congelar(0.1)
	Juego.sacudir(0.35)
	Efectos.chispas(global_position + Vector3.UP * 1.2, 50, Color(1, 0.82, 0.3), 9.0)
	if vida > 0.0:
		_ir(Estado.CAE)
		return
	_ir(Estado.DERROTADO)
	collision_layer = 0
	derrotada.emit(self)


# ---------------------------------------------------------------------------------------------------------
# Decidir
# ---------------------------------------------------------------------------------------------------------

func _prisa() -> float:
	return (1.0 + 0.09 * caidas) * (1.0 if Partida.habilidades.has("dash") else ajustes.calma)


func _ir(nuevo: Estado) -> void:
	estado = nuevo
	t = 0.0
	_hecho = 0
	_marca = false
	match nuevo:
		Estado.QUIETO: cuerpo.reproducir("reposo")
		Estado.ASOMA, Estado.TAJOS_AVISO: cuerpo.reproducir("aviso_tajos")
		Estado.RONDA: cuerpo.reproducir("andar")
		Estado.ATRAPA: cuerpo.reproducir("atrapa")
		Estado.ROBO_AVISO, Estado.FINTA: cuerpo.reproducir("aviso_robo")
		Estado.ROBO: cuerpo.reproducir("robo")
		Estado.RISA: cuerpo.reproducir("risa")
		Estado.TAJOS: cuerpo.reproducir("tajos")
		Estado.GIRO_AVISO: cuerpo.reproducir("aviso_giro")
		Estado.GIRO: cuerpo.reproducir("giro")
		Estado.HUYE, Estado.QUIEBRO: cuerpo.reproducir("correr")
		Estado.GUARDA: cuerpo.reproducir("aviso_tajos")
		Estado.CAE, Estado.DERROTADO: cuerpo.reproducir("derrota")
		Estado.SE_VA: cuerpo.reproducir("risa")
		Estado.REMATE: cuerpo.reproducir("remate")
		Estado.CLAVADO: cuerpo.reproducir("clavado")


func _atacar() -> void:
	_v = Vector3.ZERO
	var lejos := _a(Juego.heroe.global_position).length()
	var x := Juego.azar.randf()
	if duelo:
		if lejos > 3.4 and x < ajustes.prob_salta:
			_rematar()
		elif x > 0.85 and lejos < 3.6:
			_aviso = ajustes.giro_aviso
			Sonido.tocar("ladron_saca")
			_ir(Estado.GIRO_AVISO)
		else:
			_armar_tajos()
		return
	if lejos < 3.6 and x < 0.42:
		_armar_tajos()
	elif lejos < 3.6 and x < 0.62 and libres() >= 2:
		_aviso = ajustes.giro_aviso
		Sonido.tocar("ladron_saca")
		_ir(Estado.GIRO_AVISO)
	else:
		_armar_robo(ajustes.robo_aviso)


func _armar_tajos() -> void:
	_aviso = ajustes.tajos_aviso
	Sonido.tocar("ladron_saca")
	_ir(Estado.TAJOS_AVISO)


## Salta hacia donde está el héroe ahora mismo y cae con las cuatro armas.
func _rematar() -> void:
	var d := _a(Juego.heroe.global_position)
	if d.length() > 0.2:
		rumbo = atan2(d.x, d.z)
	_salto_de = global_position
	_salto_a = _dentro(global_position + d.limit_length(ajustes.remate_largo))
	_salto_a.y = Juego.suelo_en(_salto_a.x, _salto_a.z, _y + 1.5)
	Sonido.tocar("ladron_ya", 0.9, 0.0)
	Sonido.tocar("esquiva", 0.8)
	Efectos.polvo(global_position, 8, 0.8, 0.6)
	Efectos.aviso_circulo(_salto_a, ajustes.remate_radio, ajustes.remate_tiempo)
	_ir(Estado.REMATE)


func _aterrizar() -> void:
	global_position = _salto_a
	Sonido.tocar("impacto", 0.9)
	Sonido.tocar("ladron_tajo", 1.2)
	Juego.sacudir(0.45)
	Efectos.anillo(_salto_a + Vector3.UP * 0.05, Color(1.6, 1.15, 0.5), ajustes.remate_radio)
	Efectos.polvo(_salto_a, 14, 1.2, 0.7)
	Efectos.grava(_salto_a, 12, 5.0)
	_suelta = ajustes.clavado / _prisa()
	_ir(Estado.CLAVADO)
	var h := Juego.heroe
	if _a(h.global_position).length() < ajustes.remate_radio and absf(h.global_position.y - _salto_a.y) < 1.2:
		h.recibir_golpe(global_position, 1.5, dano_fuerte())


func _armar_robo(aviso: float) -> void:
	_aviso = aviso
	cuerpo.izquierda = manos[0] != null and manos[2] != null # roba con el lado que tenga libre
	Sonido.tocar("ladron_dedos")
	_ir(Estado.FINTA if caidas > 0 and Juego.azar.randf() < ajustes.prob_finta else Estado.ROBO_AVISO)


func _seguir_ronda() -> void:
	if libres() == 0:
		golpes = 0
		_huida = ajustes.huida
		_vuelta = 1.0 if Juego.azar.randf() < 0.5 else -1.0
		Sonido.tocar("ladron_rie")
		_ir(Estado.HUYE)
		return
	_pausa = Juego.uno_de(ajustes.pausa_min, ajustes.pausa_max)
	_vuelta = 1.0 if Juego.azar.randf() < 0.5 else -1.0
	_ir(Estado.RONDA)


# ---------------------------------------------------------------------------------------------------------
# Cada cuadro
# ---------------------------------------------------------------------------------------------------------

func _a(p: Vector3) -> Vector3:
	return (p - global_position) * Vector3(1, 0, 1)


func _adelante() -> Vector3:
	return Vector3(sin(rumbo), 0, cos(rumbo))


func _dentro(p: Vector3) -> Vector3:
	var d := (p - _casa.origin) * Vector3(1, 0, 1)
	var k := Vector2(d.x / ajustes.claro.x, d.z / ajustes.claro.y).length()
	return p if k <= 1.0 else Vector3(_casa.origin.x + d.x / k, p.y, _casa.origin.z + d.z / k)


func _girar_a(p: Vector3, k: float, delta: float) -> void:
	var d := _a(p)
	if d.length() > 0.2:
		rumbo = wrapf(rumbo + clampf(angle_difference(rumbo, atan2(d.x, d.z)), -k * delta, k * delta), -PI, PI)


func _mover(v: Vector3, delta: float) -> void:
	_v = v
	var p := _dentro(global_position + v * delta)
	global_position = Vector3(p.x, global_position.y, p.z)


func _physics_process(delta: float) -> void:
	var h := Juego.heroe
	if not is_instance_valid(h) or not Juego.modo in [Juego.Modo.JUGANDO, Juego.Modo.FIN]:
		return
	t += delta
	_quiebro -= delta
	_pensar(delta)
	if despierta():
		_lejos_t = _lejos_t + delta if h.global_position.distance_to(_casa.origin) > ajustes.se_cansa_a else 0.0
		if _lejos_t > 2.0: # no es de los que persiguen: se cansa y lo suelta todo
			devolver()
			reponer()
			for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
				v.reponer()
			return
	if estado != Estado.REMATE:
		global_position.y = lerpf(global_position.y, Juego.suelo_en(global_position.x, global_position.z, _y + 1.5), 0.3)
	rotation.y = rumbo


func _pensar(delta: float) -> void:
	var A := ajustes
	var h := Juego.heroe
	var k := _prisa()
	var d := _a(h.global_position)
	var lejos := d.length()
	match estado:
		Estado.QUIETO:
			if lejos < 7.0:
				_girar_a(h.global_position, 3.0, delta)
			if lejos < A.asoma_a and not _asomado and h.vivo and not Partida.bandera("ladron_visto") and not Juego.paseo:
				_asomado = true
				Sonido.tocar("ladron_saca")
				Juego.sacudir(0.25)
				_ir(Estado.ASOMA)
		Estado.ASOMA: # todo parece indicar que habrá pelea
			_girar_a(h.global_position, 4.0, delta)
			if lejos < A.habla_a and t > 0.6:
				_ir(Estado.QUIETO)
				TratoLadron.hablar(self)
			elif lejos > A.asoma_a + 5.0:
				_asomado = false
				_ir(Estado.QUIETO)
		Estado.RONDA:
			_girar_a(h.global_position, 6.0, delta)
			var lado := Vector3(d.z, 0, -d.x).normalized() * _vuelta
			var quiere := d.normalized() * clampf(lejos - 4.0, -1.0, 1.0) + lado * 0.8
			var antes := global_position
			_mover(quiere.limit_length(1.0) * A.anda * k, delta)
			if global_position.distance_to(antes) < A.anda * delta * 0.3:
				_vuelta = -_vuelta
			cuerpo.velocidad = _v.length()
			_pausa -= delta * k
			if _pausa <= 0.0 and h.vivo and not Juego.paseo:
				_atacar()
		Estado.ATRAPA:
			if t > 0.45:
				if h.vivo and _encadena == 0 and lejos < 3.6 and libres() > 0:
					_encadena = 1
					_armar_tajos()
				else:
					_encadena = 0
					_seguir_ronda()
		Estado.ROBO_AVISO, Estado.FINTA:
			var u := t * k / _aviso
			if u < 0.72:
				_girar_a(h.global_position, 7.0, delta)
			elif estado == Estado.FINTA: # se ríe... y sale de verdad cuando ya te has movido
				if not _marca:
					_marca = true
					cuerpo.reproducir("reposo")
				_girar_a(h.global_position, 6.0, delta)
				if u > 1.25:
					cuerpo.reproducir("aviso_robo")
					estado = Estado.ROBO_AVISO
					t = _aviso * 0.45 / k
					_marca = false
			elif not _marca:
				_marca = true
				Sonido.tocar("ladron_ya", 0.9, 0.0)
				Efectos.destello(cuerpo.donde("cabeza", Vector3(0, 0, 0.3)), Color(1, 0.85, 0.2), 2.5, 0.22, 4.0)
			if u >= 1.0 and estado == Estado.ROBO_AVISO:
				Sonido.tocar("esquiva")
				_hacia = _adelante()
				_ir(Estado.ROBO)
		Estado.ROBO:
			if t < A.robo_dura:
				var paso := A.robo_largo / A.robo_dura
				if lejos < 0.8 and d.dot(_hacia) > 0.0:
					paso = 0.0
				_mover(_hacia * paso, delta)
				if _hecho == 0 and lejos < A.robo_alcance and h.vivo and absf(h.global_position.y - global_position.y) < 1.4:
					_robar_al_paso()
			else:
				_v = Vector3.ZERO
				if _hecho == 1 and t > 0.5:
					_ir(Estado.RISA)
					Sonido.tocar("ladron_rie")
				elif t > 0.95:
					_seguir_ronda()
		Estado.RISA:
			_girar_a(h.global_position, 4.0, delta)
			if t > (0.9 if caidas == 0 else 0.55):
				_seguir_ronda()
		Estado.TAJOS_AVISO:
			var u := t * k / _aviso
			_girar_a(h.global_position, 5.0 if u < 0.8 else 1.0, delta)
			if lejos > 2.0 and u < 0.8:
				_mover(d.normalized() * minf(2.6, lejos - 1.8), delta)
			if u >= 1.0:
				_ir(Estado.TAJOS)
		Estado.TAJOS:
			_tajos(d, delta)
		Estado.GIRO_AVISO:
			var u := t * k / _aviso
			_girar_a(h.global_position, 3.0, delta)
			if u > 0.55 and not _marca:
				_marca = true
				Efectos.aviso_circulo(global_position, A.giro_alcance, _aviso * 0.45 / k + 0.1)
			if u >= 1.0:
				Sonido.tocar("ladron_giro")
				_ir(Estado.GIRO)
		Estado.GIRO:
			if t < 1.0:
				_mover(d.normalized() * 2.4, delta)
				if _hecho < 3 and t > CuerpoLadron.PEGA.giro[_hecho]:
					_hecho += 1
					Sonido.tocar("ladron_tajo", 1.2)
					Efectos.tajo(global_position + Vector3.UP * 1.2, rumbo + t * 9.0, {"radio": A.giro_alcance, "ancho": 0.8, "desde": -3.0, "hasta": 3.0, "inclina": 0.05, "dura": 0.26})
					if lejos < A.giro_alcance and h.recibir_golpe(global_position, 1.0) == &"bloqueo":
						t = maxf(t, 1.0)
			elif t > 1.7: # se marea un poco
				_seguir_ronda()
		Estado.HUYE:
			_huir(d, lejos, delta)
		Estado.QUIEBRO:
			if t < 0.28:
				_mover(_hacia * 12.0, delta)
				if int(t * 30.0) % 2 == 0:
					Efectos.polvo(global_position, 1, 0.3, 0.4, 0.6)
			else:
				_ir(Estado.HUYE)
		Estado.GUARDA:
			_girar_a(h.global_position, 3.0, delta)
			if t > 0.5 and _hecho == 0:
				_hecho = 1
				for m in 4:
					if manos[m] and manos[m].que != "espada":
						var r: Robado = manos[m]
						r.visible = false
						saco.append(r)
						manos[m] = null
						cuerpo.ocupadas[m] = false
						Sonido.tocar("ladron_coge", 0.7)
						break
			if t > 0.9:
				_seguir_ronda()
		Estado.CAE:
			if t > 1.0 and cuerpo.t > 1.4:
				cuerpo.t = 1.4 # de rodillas, sin rendirse
			if t > A.en_el_suelo:
				Sonido.tocar("ladron_rie")
				_seguir_ronda()
		Estado.DERROTADO:
			if t > 2.6 and not _marca:
				_marca = true
				Sonido.tocar("victoria")
				TratoLadron.vencido(self)
		Estado.REMATE:
			var u := minf(1.0, t / A.remate_tiempo)
			global_position = _salto_de.lerp(_salto_a, u) + Vector3.UP * 4.0 * A.remate_alto * u * (1.0 - u)
			if u >= 1.0:
				_aterrizar()
		Estado.CLAVADO:
			if t > _suelta:
				_seguir_ronda()
		Estado.SE_VA:
			if t > 0.9:
				Efectos.polvo(global_position + Vector3.UP, 40, 1.2, 1.0, 1.4, Color(0.25, 0.22, 0.2))
				Sonido.tocar("esquiva", 0.8)
				queue_free()
				set_physics_process(false)


## Quien se cubre a tiempo o esquiva se queda con lo suyo.
func _robar_al_paso() -> void:
	var h := Juego.heroe
	var lado := 1 if cuerpo.izquierda else 0
	if h.esquivando > 0.0:
		_hecho = 2
		h.recibir_golpe(global_position, 0.0)
		return
	if h.bloqueando and h.adelante().dot(-_hacia) > 0.1:
		_hecho = 2
		h.recibir_golpe(global_position, 1.0)
		return
	if h.invulnerable > 0.0:
		return
	_hecho = 1
	var que := _elegir_robo()
	if que == "": # ya no te queda nada que llevarse, salvo el pellejo
		h.recibir_golpe(global_position, 1.0)
		return
	robar(que, lado if manos[lado] == null else lado + 2)
	h.aturdido = 0.25
	h._empujon = _hacia * 6.0
	h.invulnerable = 0.6
	Juego.congelar(0.09)
	Juego.sacudir(0.25)


## Un golpe por cada mano que pueda pegar: las libres sacan un arma, y tu espada también corta. Lo demás solo estorba.
func _tajos(d: Vector3, delta: float) -> void:
	var h := Juego.heroe
	if t < 0.95:
		_girar_a(h.global_position, 2.2, delta)
		if d.length() > 1.5:
			_mover(d.normalized() * 1.9, delta)
	if _hecho < 4 and t >= CuerpoLadron.PEGA.tajos[_hecho]:
		var m := _hecho
		_hecho += 1
		if manos[m] == null or manos[m].que == "espada":
			var s := 1.0 if m % 2 == 1 else -1.0
			Sonido.tocar("ladron_tajo", 1.1)
			Efectos.tajo(global_position + _adelante() * 0.3 + Vector3.UP * (1.3 if m < 2 else 0.95), rumbo, {"radio": ajustes.tajo_alcance, "ancho": 0.6, "desde": s * 1.3, "hasta": -s * 1.1, "inclina": 0.1, "ladea": s * 0.3, "dura": 0.2})
			if d.length() < ajustes.tajo_alcance and absf(h.global_position.y - global_position.y) < 1.5 and absf(angle_difference(rumbo, atan2(d.x, d.z))) < 1.0:
				h.recibir_golpe(global_position, 1.0)
	if duelo and _hecho == 3 and t > CuerpoLadron.PEGA.tajos[2] + 0.14: # uno, dos, tres... y salta
		if caidas > 0 and Juego.azar.randf() < ajustes.duelo_finta:
			_aviso = ajustes.giro_aviso * 0.6
			_ir(Estado.GIRO_AVISO)
		else:
			_rematar()
		return
	if t > 1.35:
		_seguir_ronda()


## Con las manos llenas solo sabe correr. Da vueltas al claro, lejos del héroe.
func _huir(d: Vector3, lejos: float, delta: float) -> void:
	var A := ajustes
	_huida -= delta
	if cuerpo.movimiento == "herido":
		if t < 0.05 or cuerpo.t < 0.5:
			return
		cuerpo.reproducir("correr")
	if _huida <= 0.0 and lejos > 2.0:
		_ir(Estado.GUARDA)
		return
	var c := (global_position - _casa.origin) * Vector3(1, 0, 1)
	var a := atan2(c.z / A.claro.y, c.x / A.claro.x)
	var suyo := (Juego.heroe.global_position - _casa.origin) * Vector3(1, 0, 1)
	var h := atan2(suyo.z / A.claro.y, suyo.x / A.claro.x)
	var hueco := angle_difference(h, a)
	if lejos < 3.5 and signf(hueco) != _vuelta and absf(hueco) < 1.4:
		_vuelta = signf(hueco) if hueco != 0.0 else 1.0
	var meta := _casa.origin + Vector3(cos(a + 0.7 * _vuelta) * A.claro.x * 0.92, 0, sin(a + 0.7 * _vuelta) * A.claro.y * 0.92)
	var v := _a(meta).normalized()
	if en_mano("dash") and _quiebro <= 0.0 and lejos < 2.3: # tu propio dash
		_quiebro = A.quiebro
		_hacia = v
		rumbo = atan2(v.x, v.z)
		Sonido.tocar("esquiva")
		_ir(Estado.QUIEBRO)
		return
	rumbo = lerp_angle(rumbo, atan2(v.x, v.z), 1.0 - exp(-9.0 * delta))
	var rapido := A.huye * (1.0 + 0.035 * caidas) * (1.0 if lejos < 6.0 else 0.55) # si no lo siguen, se confía
	_mover(v * rapido, delta)
	cuerpo.velocidad = _v.length()


func marcharse() -> void:
	_ir(Estado.SE_VA)


func _process(delta: float) -> void:
	if not cuerpo or Juego.modo == Juego.Modo.PAUSA:
		return
	cuerpo.seguir(delta)
	TratoLadron.vigilar(delta)
	for m in 4:
		var r: Robado = manos[m]
		if r == null or not is_instance_valid(r):
			continue
		var p := cuerpo.donde("arma" + MANOS[m])
		if r.que == "espada":
			r.global_transform = cuerpo.mano_como_marco(m)
		else:
			r.global_position = r.global_position.lerp(p + Vector3.UP * 0.12, 1.0 - exp(-22.0 * delta))
