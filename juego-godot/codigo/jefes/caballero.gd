class_name Caballero
extends Criatura
## El Caballero del Espejo, en su sala de la mina. Su armadura no se rompe. Aviso: aquí se ve cómo se lo vence.
##
## Es un reflejo: se coloca donde estaría el héroe al otro lado de la sala. Hay suelo flojo que solo se ve con el farol
## (Mundo.actual.grietas_espejo): hay que ponerse en el sitio justo para que él, copiando, lo pise; o lograr que una
## estocada acabe encima. Pero lo que el farol alumbra, él también lo ve, y lo rodea: hay que mirar, recordar y apagarlo.
## Al héroe también se lo traga el suelo. Cada caída cambia las reglas del reflejo:
## al principio, de frente · después, girado del todo · al final, con retraso.
## A la tercera caída el espejo se apaga y el suelo deja de ceder. Ya no copia a nadie: pelea. Solo le entra el contragolpe,
## devuelto justo después de parar a tiempo uno suyo. Vencido, ese golpe es del héroe (habilidad "espejo").

enum Estado { DORMIDO, COPIA, REPLICA, ALZA, ESTOCADA_AVISO, DUDA, ESTOCADA, TAJO_AVISO, TAJO, VUELVE, CAE, LEVANTA, DERROTADO, DUELO, ABIERTO, HERIDO }

const FRIO := [Vector3(1.0, 1.15, 1.25), Vector3(0.35, 0.72, 1.0), Vector3(0.08, 0.2, 0.42)]

@export var ajustes: AjustesCaballero = preload("res://datos/ajustes_caballero.tres")

var estado := Estado.DORMIDO
var t := 0.0
var rumbo := 0.0
var cuerpo: CuerpoCaballero
var caidas := 0
var grietas: Array[Grieta] = []
var ultima := false                 ## ya no copia: el duelo del final
var heridas := 0                    ## contragolpes que lleva en el duelo

var _casa := Transform3D.IDENTITY
var _y := 0.0
var _hundido := 0.0                 ## lo que ha bajado en el agujero
var _hoyo := false
var _pausa := 3.0
var _quieto := 0.0
var _hecho := false
var _marca := false
var _aviso := 1.0
var _engano := false
var _serie := 1                     ## ataques casi seguidos antes de volver a copiar con calma
var _otra := 0                      ## ataques seguidos que le faltan
var _largo := 6.0
var _v := Vector3.ZERO
var _pasado: Array[Array] = []      ## [segundo, lugar, rumbo] del héroe, para copiarlo con retraso
var _reloj := 0.0
var _su_golpe := {}
var _fase := 0.0
var _estela := 0.0
var _lejos_t := 0.0
var _brillo := 0.0
var _giro_espejo := 0.0
var _costura := MeshInstance3D.new()
var _fuerza_costura := 0.0


func _ready() -> void:
	nombre = "El Caballero del Espejo"
	vida_maxima = ajustes.caidas + 1.0
	vida = vida_maxima
	radio = 0.75
	alto_brazos = 3.8
	peso_camara = 1.0
	collision_layer = Capas.CRIATURA
	collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = 0.42
	c.shape.height = 2.3
	c.position.y = 1.15
	add_child(c)
	cuerpo = load("res://escenas/criaturas/cuerpo_caballero.tscn").instantiate()
	add_child(cuerpo)
	var luz := OmniLight3D.new() # el resplandor de sus grietas: siempre se lo distingue de la pared
	luz.light_color = Color(0.70, 0.86, 1.0)
	luz.light_energy = 1.0
	luz.omni_range = 4.5
	luz.light_specular = 0.0
	luz.position = Vector3(0.4, 1.9, 1.8)
	add_child(luz)
	_casa = global_transform
	_y = _casa.origin.y
	for p in Mundo.actual.grietas_espejo:
		var g := Grieta.new()
		g.radio = ajustes.grieta_radio
		g.top_level = true
		g.position = Vector3(_casa.origin.x + p.x, _y + 0.05, _casa.origin.z + p.y)
		add_child(g)
		grietas.append(g)
	_costura.top_level = true
	_costura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_costura.mesh = PlaneMesh.new()
	_costura.mesh.size = Vector2(20.0, 1.2)
	_costura.material_override = ShaderMaterial.new()
	_costura.material_override.shader = load("res://sombreadores/costura.gdshader")
	add_child(_costura)
	reponer.call_deferred()


func reponer() -> void:
	global_transform = _casa
	_y = Juego.suelo_en(global_position.x, global_position.z, _casa.origin.y + 1.5)
	var fondo := _casa.origin + Vector3(0, 0, -ajustes.sala.y + 0.6) # espera al otro lado, de cara a la puerta
	global_position = Vector3(fondo.x, _y, fondo.z)
	_costura.global_position = Vector3(_casa.origin.x, _y + 0.055, _casa.origin.z)
	rumbo = 0.0
	for g in grietas:
		g.global_position.y = _y + 0.05
		g.visible = true
		g.arreglar()
	vida = vida_maxima
	caidas = 0
	ultima = false
	heridas = 0
	_hundido = 0.0
	_hoyo = false
	_giro_espejo = 0.0
	_lejos_t = 0.0
	_otra = 0
	_serie = 1
	_pasado.clear()
	_ir(Estado.DORMIDO)
	vida_cambiada.emit(1.0)


func despierta() -> bool:
	return estado != Estado.DORMIDO and estado != Estado.DERROTADO


func dura() -> bool:
	return true


func musica() -> String:
	return "jefe_caballero"


func despertar() -> void:
	if estado != Estado.DORMIDO:
		return
	_pausa = 2.6
	_brillo = 1.0
	Sonido.tocar("caballero_alza")
	_ir(Estado.VUELVE)
	despertada.emit()
	if not Juego.paseo:
		Juego.pelea_empezada.emit()


## La espada rebota siempre... y él responde. En el duelo, abierto por una parada a tiempo, el contragolpe sí le entra.
func recibir_espada(_dano: float, _desde: Vector3) -> StringName:
	if estado in [Estado.HERIDO, Estado.DERROTADO]:
		return &"nada"
	if estado == Estado.ABIERTO and Juego.heroe._golpe.get("contra", false):
		_herir()
		return &"golpe"
	despertar()
	Sonido.tocar("caballero_rebota")
	_brillo = 1.0
	if estado in [Estado.COPIA, Estado.REPLICA, Estado.VUELVE, Estado.DUELO]:
		_otra = 0
		_armar_tajo(ajustes.tajo_respuesta)
	return &"bloqueo"


## Solo en el duelo, y solo parándole el golpe a tiempo: el golpe cargado no lo abre.
func descolocar(_segundos: float) -> bool:
	if not ultima or Juego.heroe.contra <= 0.0 or not estado in [Estado.TAJO, Estado.ESTOCADA]:
		return false
	_otra = 0
	_v = Vector3.ZERO
	_brillo = 1.2
	_ir.call_deferred(Estado.ABIERTO) # cuando acabe de dar el golpe
	return true


func _herir() -> void:
	heridas += 1
	vida = 0.0 if heridas >= ajustes.ultima_golpes else 1.0 - float(heridas) / ajustes.ultima_golpes
	vida_cambiada.emit(vida / vida_maxima)
	_brillo = 1.8
	Sonido.tocar("caballero_cae", 0.8)
	Efectos.chispas(global_position + Vector3.UP * 1.3, 50, Color(0.6, 0.88, 1), 9.0)
	Efectos.destello(global_position + Vector3.UP * 1.3, Color(0.6, 0.88, 1), 5.0, 0.35)
	if vida <= 0.0:
		_rendirse()
	else:
		_ir(Estado.HERIDO)


func golpe_de_objeto(_dano: float, desde: Vector3, _pesado := true) -> void:
	recibir_espada(0.0, desde)


# ---------------------------------------------------------------------------------------------------------
# El reflejo
# ---------------------------------------------------------------------------------------------------------

func _recordar() -> void:
	var h := Juego.heroe
	_pasado.append([_reloj, h.global_position, h.rumbo])
	while _pasado.size() > 2 and _pasado[1][0] < _reloj - ajustes.retraso:
		_pasado.pop_front()


## Dónde le toca estar y hacia dónde mirar: [lugar, rumbo].
func reflejo() -> Array:
	var h := Juego.heroe
	var p := h.global_position
	var r := h.rumbo
	if caidas >= 2 and not _pasado.is_empty():
		p = _pasado[0][1]
		r = _pasado[0][2]
	var o := _casa.origin
	if caidas == 1:
		return [_dentro(Vector3(2.0 * o.x - p.x, _y, 2.0 * o.z - p.z)), r + PI]
	return [_dentro(Vector3(p.x, _y, 2.0 * o.z - p.z)), PI - r]


## Si una grieta está alumbrada, él la ve igual que el héroe: se queda en el borde.
func _la_ve(g: Grieta) -> bool:
	return not g.rota and Farol.alumbra(g.global_position) > 0.3


func _esquivar_grietas(p: Vector3) -> Vector3:
	for g in grietas:
		var d := (p - g.global_position) * Vector3(1, 0, 1)
		var r := ajustes.grieta_radio * 1.35
		if d.length() < r and _la_ve(g):
			if d.length() < 0.3:
				d = (global_position - g.global_position) * Vector3(1, 0, 1)
			p = g.global_position + (d.normalized() if d.length() > 0.05 else Vector3.BACK) * r
	return _dentro(p)


func _copiar(delta: float) -> void:
	var h := Juego.heroe
	var q := reflejo()
	var d := _a(_esquivar_grietas(q[0]))
	var v := (d * 9.0).limit_length(ajustes.sigue + (5.0 if h.esquivando > 0.0 else 0.0))
	if _a(h.global_position).length() < 1.0 and v.dot(_a(h.global_position)) > 0.0: # no se le echa encima
		v = v.slide(_a(h.global_position).normalized())
	_mover(v, delta)
	rumbo = lerp_angle(rumbo, q[1], 1.0 - exp(-14.0 * delta))
	var va := Vector2(_v.x, _v.z).length()
	cuerpo.velocidad = va
	var quiere := "guardia" if h.bloqueando else "imita" if va < 0.5 else "correr" if va > 4.2 else "andar"
	if cuerpo.movimiento != quiere:
		cuerpo.reproducir(quiere)
	if h._golpe and not is_same(h._golpe, _su_golpe): # también copia el espadazo
		_su_golpe = h._golpe
		cuerpo.izquierda = h.combo() % 2 == 0
		Sonido.tocar("espada", 0.5)
		_ir(Estado.REPLICA)


# ---------------------------------------------------------------------------------------------------------
# Decidir
# ---------------------------------------------------------------------------------------------------------

func _prisa() -> float:
	return (1.0 + 0.05 * caidas) * (1.0 if Partida.sabe(&"dash") else ajustes.calma)


func _ir(nuevo: Estado) -> void:
	if ultima and nuevo in [Estado.VUELVE, Estado.COPIA]: # ya no tiene a quién copiar
		nuevo = Estado.DUELO
		_pausa = Juego.uno_de(ajustes.ultima_pausa_min, ajustes.ultima_pausa_max)
	estado = nuevo
	t = 0.0
	_hecho = false
	_marca = false
	match nuevo:
		Estado.DORMIDO: cuerpo.reproducir("reposo")
		Estado.COPIA, Estado.DUDA: cuerpo.reproducir("imita")
		Estado.REPLICA, Estado.TAJO: cuerpo.reproducir("tajo")
		Estado.ESTOCADA_AVISO: cuerpo.reproducir("aviso_estocada")
		Estado.ESTOCADA: cuerpo.reproducir("estocada")
		Estado.TAJO_AVISO: cuerpo.reproducir("aviso_tajo")
		Estado.VUELVE: cuerpo.reproducir("andar")
		Estado.CAE: cuerpo.reproducir("choque")
		Estado.LEVANTA: cuerpo.reproducir("levanta")
		Estado.DERROTADO: cuerpo.reproducir("derrota")
		Estado.DUELO: cuerpo.reproducir("andar")
		Estado.ABIERTO: cuerpo.reproducir("aturdido")
		Estado.HERIDO: cuerpo.reproducir("herido")


func _atacar() -> void:
	_v = Vector3.ZERO
	if ultima:
		if _a(Juego.heroe.global_position).length() < ajustes.tajo_desde + 0.6 and Juego.azar.randf() < 0.75:
			_otra = Juego.azar.randi_range(0, 2)
			cuerpo.izquierda = Juego.azar.randf() < 0.4
			_armar_tajo(Juego.uno_de(ajustes.ultima_aviso_min, ajustes.ultima_aviso_max))
		else:
			_otra = 0
			_engano = Juego.azar.randf() < ajustes.ultima_engano
			_armar_estocada(ajustes.estocada_aviso)
		return
	if _a(Juego.heroe.global_position).length() < ajustes.tajo_desde and Juego.azar.randf() < 0.7:
		_otra = Juego.azar.randi_range(0, 1 + int(caidas >= 1))
		cuerpo.izquierda = Juego.azar.randf() < 0.4
		_armar_tajo(ajustes.tajo_aviso)
	else:
		_otra = int(caidas >= 2 and Juego.azar.randf() < 0.6)
		_engano = caidas >= 1 and Juego.azar.randf() < ajustes.prob_engano
		_armar_estocada(ajustes.estocada_aviso)


func _armar_tajo(aviso: float) -> void:
	_v = Vector3.ZERO
	_aviso = aviso
	Sonido.tocar("caballero_alza", 0.7)
	_ir(Estado.TAJO_AVISO)


func _armar_estocada(aviso: float) -> void:
	_aviso = aviso
	Sonido.tocar("caballero_tiembla")
	_ir(Estado.ESTOCADA_AVISO)


func _acabar_ataque() -> void:
	_serie -= 1
	_pausa = 0.35 if _serie > 0 else Juego.uno_de(ajustes.pausa_min, ajustes.pausa_max)
	_quieto = 0.0
	_ir(Estado.VUELVE)


# ---------------------------------------------------------------------------------------------------------
# Cada cuadro
# ---------------------------------------------------------------------------------------------------------

func _a(p: Vector3) -> Vector3:
	return (p - global_position) * Vector3(1, 0, 1)


func _adelante() -> Vector3:
	return Vector3(sin(rumbo), 0, cos(rumbo))


func _dentro(p: Vector3) -> Vector3:
	var o := _casa.origin
	return Vector3(clampf(p.x, o.x - ajustes.sala.x, o.x + ajustes.sala.x), p.y, clampf(p.z, o.z - ajustes.sala.y, o.z + ajustes.sala.y))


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
	_reloj += delta
	_recordar()
	_pensar(delta)
	if despierta():
		_mirar_suelo(delta)
		var lejos := h.global_position.distance_to(_casa.origin)
		_lejos_t = _lejos_t + delta if lejos > ajustes.se_duerme_a else 0.0
		if _lejos_t > 3.0:
			reponer()
			return
	_hundido = move_toward(_hundido, 0.42 if _hoyo else 0.0, delta * (3.2 if _hoyo else 1.0))
	global_position.y = _y - _hundido
	rotation.y = rumbo


func _pensar(delta: float) -> void:
	var A := ajustes
	var h := Juego.heroe
	var k := _prisa()
	_quieto = 0.0 if h.velocity.length() > 0.4 else _quieto + delta
	match estado:
		Estado.DORMIDO:
			if h.global_position.distance_to(_casa.origin) < A.despierta_a and h.global_position.z < _casa.origin.z + 6.4 and h.vivo and not Juego.paseo:
				despertar()
		Estado.COPIA:
			_copiar(delta)
			_pausa -= delta * k * (2.2 if _quieto > A.quieto or _a(h.global_position).length() < 2.4 else 1.0)
			if _pausa <= 0.0 and h.vivo and not Juego.paseo and estado == Estado.COPIA:
				_atacar()
		Estado.REPLICA:
			_pausa -= delta
			if t > 0.45:
				_ir(Estado.COPIA)
		Estado.ESTOCADA_AVISO:
			var u := t * k / _aviso
			if u < 0.62:
				_girar_a(h.global_position, 7.0, delta)
				_mover(-_adelante() * 0.9, delta)
			elif _engano: # se queda en nada... por ahora
				_engano = false
				_ir(Estado.DUDA)
			elif not _marca:
				_marca = true
				_v = Vector3.ZERO
				_largo = clampf(_a(h.global_position).length() + A.estocada_pasa, 4.0, A.estocada_largo)
				_largo = minf(_largo, _hasta_la_pared())
				for i in 8: # no se clava donde ve que el suelo cede
					var fin := global_position + _adelante() * _largo
					if _largo < 3.0 or not grietas.any(func(g: Grieta) -> bool: return _la_ve(g) and g.pisa(fin, 1.1)):
						break
					_largo -= 0.4
				Sonido.tocar("caballero_ya", 0.9, 0.0)
				Efectos.destello(cuerpo.donde("espada", Vector3(0, 0, 1.4)), Color(0.6, 0.9, 1), 3.0, 0.25, 4.0)
				Efectos.aviso_linea(global_position + _adelante() * 0.8 + Vector3.UP * _hundido, rumbo, _largo + 0.6, 1.3, _aviso * 0.38 / k + 0.1)
			if u >= 1.0 and estado == Estado.ESTOCADA_AVISO:
				Sonido.tocar("caballero_estocada")
				_estela = 0.0
				_ir(Estado.ESTOCADA)
		Estado.DUDA:
			_girar_a(h.global_position, 5.0, delta)
			if t > 0.55 / k:
				_armar_estocada(A.estocada_seguida)
				t = 0.12
		Estado.ESTOCADA:
			if t < A.estocada_dura:
				_mover(_adelante() * _largo / A.estocada_dura, delta)
				_estela -= delta
				if _estela <= 0.0:
					_estela = 0.05
					Efectos.tajo(global_position + Vector3.UP * 1.2 - _adelante() * 0.8, rumbo, {"radio": 1.8, "ancho": 0.5, "desde": -0.35, "hasta": 0.35, "dura": 0.26, "comba": 0.2, "colores": FRIO})
					Efectos.polvo(global_position, 3, 0.3, 0.5, 0.7)
				var d := _a(h.global_position)
				if not _hecho and absf(h.global_position.y - _y) < 1.5 and d.dot(_adelante()) > -0.4 and d.dot(_adelante()) < 1.9 and absf(d.dot(Vector3(cos(rumbo), 0, -sin(rumbo)))) < 0.75:
					_hecho = true
					if h.recibir_golpe(global_position - _adelante() * (0.0 if ultima else 1.0), 1.5, dano_fuerte()) == &"bloqueo" and ultima:
						_largo = 0.0 # se queda delante, no pasa de largo
			else:
				_v = Vector3.ZERO
				if t > (0.62 if _otra > 0 else 1.0):
					if _otra > 0 and h.vivo:
						_otra -= 1
						_armar_estocada(A.estocada_seguida)
					else:
						_acabar_ataque()
		Estado.TAJO_AVISO:
			var u := t * k / _aviso
			if u < 0.65:
				_girar_a(h.global_position, 6.0, delta)
				var l := _a(h.global_position).length()
				if l > 2.1:
					_mover(_a(h.global_position).normalized() * minf(3.0, l - 1.9), delta)
			elif not _marca:
				_marca = true
				Sonido.tocar("caballero_ya", 0.8, 0.0)
				Efectos.destello(cuerpo.donde("espada", Vector3(0, 0, 1.0)), Color(0.6, 0.9, 1), 2.5, 0.22, 4.0)
			if u >= 1.0:
				Sonido.tocar("caballero_tajo", 1.2)
				_ir(Estado.TAJO)
		Estado.TAJO:
			if t < 0.18:
				_mover(_adelante() * 5.0, delta)
			if t >= CuerpoCaballero.PEGA.tajo * 0.6 and not _marca:
				_marca = true
				var s := 1.0 if cuerpo.izquierda else -1.0
				Efectos.tajo(global_position + _adelante() * 0.3 + Vector3.UP * 1.15, rumbo, {"radio": A.tajo_alcance, "ancho": 0.9, "desde": s * 1.4, "hasta": -s * 1.2, "inclina": 0.1, "ladea": s * 0.3, "dura": 0.26, "comba": 0.3, "colores": FRIO})
			if t >= CuerpoCaballero.PEGA.tajo and not _hecho:
				_hecho = true
				var d := _a(h.global_position)
				if d.length() < A.tajo_alcance and absf(h.global_position.y - _y) < 1.5 and (absf(angle_difference(rumbo, atan2(d.x, d.z))) < 1.1 or d.length() < 0.9):
					h.recibir_golpe(global_position, 1.0)
			if t > 0.42 and _otra > 0 and h.vivo:
				_otra -= 1
				cuerpo.izquierda = not cuerpo.izquierda
				_armar_tajo(A.tajo_aviso * 0.72 if not ultima else Juego.uno_de(A.ultima_aviso_min, A.ultima_aviso_max) * 0.8)
			elif t > 0.85:
				_acabar_ataque()
		Estado.VUELVE:
			var q := reflejo()
			var d := _a(q[0])
			rumbo = lerp_angle(rumbo, q[1] if d.length() < 1.2 else atan2(d.x, d.z), 1.0 - exp(-8.0 * delta))
			_mover((d * 5.0).limit_length(A.vuelve + t * 1.5), delta)
			cuerpo.velocidad = _v.length()
			if d.length() < 0.5 and t > 0.3:
				_brillo = 0.8
				_ir(Estado.COPIA)
		Estado.DUELO:
			_girar_a(h.global_position, 7.0, delta)
			var d := _a(h.global_position)
			var lado := Vector3(d.z, 0, -d.x).normalized() * (1.0 if int(_reloj / 3.0) % 2 == 0 else -1.0)
			_mover((d.normalized() * clampf(d.length() - 2.5, -0.6, 1.0) + lado * 0.45).limit_length(1.0) * A.ultima_paso * k, delta)
			cuerpo.velocidad = _v.length()
			_pausa -= delta * k
			if _pausa <= 0.0 and h.vivo and not Juego.paseo:
				_atacar()
		Estado.ABIERTO:
			if t > A.ultima_abierto:
				_ir(Estado.DUELO)
		Estado.HERIDO:
			_mover(-_adelante() * maxf(0.0, 3.0 - t * 8.0), delta)
			if t > 0.9:
				_ir(Estado.DUELO)
		Estado.CAE:
			_v = Vector3.ZERO
			if t > 0.6 and cuerpo.movimiento != "aturdido":
				cuerpo.reproducir("aturdido")
			if t > A.en_el_suelo:
				_hoyo = false
				_ir(Estado.LEVANTA)
		Estado.LEVANTA:
			if t > 1.1:
				_pausa = 0.4 # se levanta furioso
				_serie = ajustes.serie + caidas
				_quieto = 0.0
				_pasado.clear()
				_ir(Estado.VUELVE)
		Estado.DERROTADO:
			if t > CuerpoCaballero.CAE and not _hecho:
				_hecho = true
				Sonido.tocar("armadura_desarma")
				Juego.sacudir(0.3)
			if t > 4.4 and not _marca:
				_marca = true
				Sonido.tocar("victoria")
				Juego.conversar(nombre, ["Mi reflejo... por fin... roto.", "(Dentro de la armadura no hay nadie. Entre los pedazos solo queda la espada, clavada en el suelo.)"], load("res://arte/retratos/caballero.png"), _heredar)


## Su reflejo pasa a quien lo venció.
func _heredar() -> void:
	if Partida.habilidades.has("espejo"):
		return
	Partida.aprender(&"espejo")
	Juego.conversar("", ["En la hoja clavada te ves a ti. Cuando apartas la mirada, el de la hoja tarda un poco más.",
		"(Tu contragolpe ahora es mucho más fuerte: tu reflejo golpea contigo.)"], null, Callable(), false)


## Hasta dónde puede lanzarse sin salirse de la sala.
func _hasta_la_pared() -> float:
	var l := 0.0
	while l < ajustes.estocada_largo:
		var p := global_position + _adelante() * (l + 0.25)
		if p.distance_to(_dentro(p)) > 0.02:
			break
		l += 0.25
	return maxf(l, 0.5)


# ---------------------------------------------------------------------------------------------------------
# El suelo flojo
# ---------------------------------------------------------------------------------------------------------

func _mirar_suelo(delta: float) -> void:
	if ultima:
		return
	var h := Juego.heroe
	# él cede al copiar sin pensar, o al clavar el pie tras una estocada; cuando vuelve a su sitio mira dónde pisa
	var pesa := estado in [Estado.COPIA, Estado.REPLICA] or (estado == Estado.ESTOCADA and t > ajustes.estocada_dura)
	for g in grietas:
		if g.rota:
			continue
		var el := pesa and g.pisa(global_position)
		var yo := h.vivo and h.esquivando <= 0.0 and h.derribado <= 0.0 and h.is_on_floor() and g.pisa(h.global_position, 0.85)
		if (el or yo) and g.peso <= 0.0:
			Sonido.tocar("suelo_cruje")
		g.peso = g.peso + delta if el or yo else maxf(0.0, g.peso - delta)
		if el and g.peso > ajustes.grieta_aguanta:
			_caer_en(g)
			return
		if yo and g.peso > ajustes.grieta_heroe:
			g.ceder()
			h.invulnerable = minf(h.invulnerable, 0.0)
			h.recibir_golpe(g.global_position, 1.5)
			_reparar()


func _caer_en(g: Grieta) -> void:
	g.ceder()
	caidas += 1
	vida = vida_maxima - caidas
	vida_cambiada.emit(maxf(0.0, vida / vida_maxima))
	_brillo = 1.6
	_otra = 0
	_v = Vector3.ZERO
	global_position = Vector3(g.global_position.x, global_position.y, g.global_position.z)
	Sonido.tocar("caballero_cae")
	Juego.congelar(0.1)
	Efectos.chispas(global_position + Vector3.UP * 0.8, 40, Color(0.6, 0.88, 1), 9.0)
	Efectos.destello(global_position + Vector3.UP * 1.2, Color(0.6, 0.88, 1), 5.0, 0.4)
	_hoyo = true
	if caidas >= ajustes.caidas: # se acabó el espejo
		ultima = true
		for q in grietas:
			q.visible = q == g
	_ir(Estado.CAE)
	if not ultima:
		_reparar()


## Siempre tiene que quedar suelo flojo de sobra al fondo.
func _reparar() -> void:
	var o := _casa.origin.z
	var quedan := grietas.filter(func(g: Grieta) -> bool: return not g.rota and g.global_position.z < o)
	if quedan.size() >= ajustes.caidas - caidas:
		return
	for g in grietas:
		if g.rota and g.global_position.z < o and _a(g.global_position).length() > 2.0 and Juego.heroe.global_position.distance_to(g.global_position) > 2.0:
			g.arreglar()


func _rendirse() -> void:
	_ir(Estado.DERROTADO)
	Juego.camara_lenta(1.0)
	collision_layer = 0
	for i in 6:
		Botin.soltar("hierro" if i < 4 else "cristal", global_position)
	Botin.monedas(Recursos.ajustes.monedas_jefe, global_position)
	derrotada.emit(self)
	Juego.terminar(true)


func _process(delta: float) -> void:
	if Juego.modo == Juego.Modo.PAUSA:
		return
	var antes := cuerpo.fase
	cuerpo.seguir(delta)
	if cuerpo.movimiento in ["andar", "correr"] and floorf(antes * 2.0) != floorf(cuerpo.fase * 2.0):
		Sonido.tocar("caballero_paso", 0.55 if cuerpo.movimiento == "correr" else 0.4)
	_brillo = move_toward(_brillo, 0.0, delta * 1.6)
	var luz: float = cuerpo.pose[CuerpoCaballero.LUZ].x
	cuerpo._piel.set_shader_parameter(&"grietas", luz * (1.0 + 0.25 * caidas) + _brillo * minf(luz, 1.0))
	# el hilo del espejo: quieto al principio, dando vueltas cuando el reflejo se gira, doble cuando va con retraso
	_fuerza_costura = move_toward(_fuerza_costura, 1.0 if despierta() and not ultima else 0.0, delta)
	_giro_espejo = _giro_espejo + delta * 0.5 if caidas == 1 else lerp_angle(_giro_espejo, 0.0, 1.0 - exp(-3.0 * delta))
	_costura.rotation.y = _giro_espejo
	_costura.visible = _fuerza_costura > 0.0
	_costura.scale.x = lerpf(1.0, 0.68, absf(sin(_giro_espejo))) # no se sale de la sala al girar
	_costura.material_override.set_shader_parameter(&"fuerza", _fuerza_costura * (0.35 + 0.5 * Farol.fuerza))
	_costura.material_override.set_shader_parameter(&"doble", 1.0 if caidas >= 2 else 0.0)
