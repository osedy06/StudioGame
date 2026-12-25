class_name Caminante
extends Criatura
## El Que Camina: el islote del pantano que cada día está en otro sitio. Aviso: aquí se ve cómo se lo vence.
##
## Anda por encima del agua; el héroe, de hoja en hoja. No es malo: le duelen los tres arpones que le clavaron en el lomo.
## Da picotazos: cuando se le queda el pico atascado en la hoja, le entra la espada; poco después la hoja se hunde. Pisa fuerte y
## levanta olas, que se saltan. Cuando no puede más se echa, y entonces se le sube al lomo y se le arranca un arpón. Cada arpón
## le enseña algo: con uno menos da dos picotazos y se hunde para salir debajo del héroe; con dos, manda las olas seguidas.
## Con el flotador de vidrio se le ve brillar bajo el agua. Sin arpones se queda tranquilo, y enseña a andar por el agua.

enum Estado { DORMIDO, TIEMBLA, BAJA, BUCEA, SALE_AVISO, SALE, RONDA, PICO_AVISO, PICO, CLAVADO, OLA_AVISO, OLA, SE_ECHA, TUMBADO, CALMADO }

const AGUA := -0.35
const ZONA := Rect2(94, 70.6, 17, 14)    ## por donde anda su centro
const ECHADO := Rect2(95.5, 74.2, 12, 0.4) ## donde se echa: cerca de las hojas, y sin taparlas
const ARPONES: Array[Vector3] = [Vector3(1.5, 0, 0.9), Vector3(-1.4, 0, 1.0), Vector3(0.4, 0, -0.3)]

@export var ajustes: AjustesCaminante = preload("res://datos/ajustes_caminante.tres")

var estado := Estado.DORMIDO
var t := 0.0
var rumbo := 0.0
var centro := Vector3.ZERO               ## donde está el cuerpo; global_position es lo que se puede golpear
var cuerpo := CuerpoCaminante.new()
var sacados := 0
var golpes := 0.0
var en_paz := false                      ## ya vencido otro día: solo es un islote

var _casa := Vector3.ZERO
var _arpones: Array[Arpon] = []
var _blanco := Vector3.ZERO
var _aviso := 1.0
var _marca := false
var _hecho := false
var _doble := false
var _olas := 0
var _pausa := 1.0
var _deriva := 0.0
var _angulo := PI
var _extra := 0.0
var _ultimos: Array[StringName] = []
var _lejos_t := 0.0
var _burbuja := 0.0
var _luz := OmniLight3D.new()


func _ready() -> void:
	nombre = "El Que Camina"
	vida_maxima = 3.0
	vida = vida_maxima
	radio = 0.0
	alto_brazos = 5.4
	peso_camara = 0.9
	collision_layer = 0
	collision_mask = 0
	_casa = Vector3(global_position.x, AGUA, global_position.z)
	cuerpo.top_level = true
	add_child(cuerpo)
	for i in 3:
		var a := Arpon.new()
		a.jefe = self
		a.position = ARPONES[i] + Vector3.UP * CuerpoCaminante.altura(ARPONES[i].x, ARPONES[i].z)
		a.rotation = Vector3(0.35 - i * 0.3, i * 2.0, 0.3)
		cuerpo.lomo.add_child(a)
		_arpones.append(a)
	_luz.light_color = Color(0.4, 1.0, 0.85)
	_luz.omni_range = 5.0
	_luz.light_energy = 3.0
	_luz.top_level = true
	_luz.visible = false
	add_child(_luz)
	reponer()


func reponer() -> void:
	centro = _casa
	rumbo = 0.0
	sacados = 3 if en_paz else 0
	golpes = 0.0
	vida = 0.0 if en_paz else vida_maxima
	for a in _arpones:
		a.visible = not en_paz
	for h: Hoja in get_tree().get_nodes_in_group(&"hojas"):
		h.subir()
	_ultimos.clear()
	_lejos_t = 0.0
	_luz.visible = false
	_ir(Estado.CALMADO if en_paz else Estado.DORMIDO)
	_colocar()
	cuerpo.plantar()
	vida_cambiada.emit(vida / vida_maxima)


func despierta() -> bool:
	return estado != Estado.DORMIDO and estado != Estado.CALMADO


func musica() -> String:
	return "jefe_reina"


func encarar() -> bool:
	return estado in [Estado.PICO_AVISO, Estado.PICO, Estado.CLAVADO]


func atacando() -> bool:
	return estado == Estado.PICO


## Los golpes van a la cabeza, y solo cuando la tiene al alcance.
func pies() -> Vector3:
	return global_position


func despertar() -> void:
	if estado != Estado.DORMIDO:
		return
	Sonido.tocar("rugido", 0.7)
	Juego.sacudir(0.5)
	_ir(Estado.TIEMBLA)
	despertada.emit()
	if not Juego.paseo:
		Juego.pelea_empezada.emit()


# ---- Lo que le hacen ------------------------------------------------------------------------------------

func recibir_espada(dano: float, _desde: Vector3) -> StringName:
	if estado != Estado.CLAVADO:
		return &"nada"
	golpes += dano
	Sonido.tocar("escucha_dolor", 0.45)
	_contar_vida()
	if golpes >= ajustes.golpes:
		golpes = 0.0
		Sonido.tocar("escucha_dolor")
		Juego.sacudir(0.3)
		_soltar_hoja()
		_ir(Estado.SE_ECHA)
	return &"golpe"


func golpe_de_objeto(dano: float, desde: Vector3, _pesado := true) -> void:
	recibir_espada(dano, desde)


## Pararle el pico a tiempo lo deja atascado más rato.
func descolocar(segundos: float) -> bool:
	if not estado in [Estado.PICO, Estado.CLAVADO]:
		return false
	_doble = false
	_extra = maxf(_extra, segundos * 0.6)
	return true


func _contar_vida() -> void:
	vida = maxf(0.05, 3.0 - sacados - 0.8 * golpes / ajustes.golpes)
	vida_cambiada.emit(vida / vida_maxima)


## Le quitan un arpón. Dormido, el primer tirón solo lo despierta.
func tirar(a: Arpon) -> void:
	if estado == Estado.DORMIDO:
		Juego.decir("No sale. Y el suelo se acaba de quejar.", 4.0)
		despertar()
		return
	if estado != Estado.TUMBADO:
		return
	a.visible = false
	sacados += 1
	golpes = 0.0
	Juego.heroe.curar(1)
	Sonido.tocar("suelo_cede")
	Efectos.chispas(a.global_position + Vector3.UP * 0.4, 30, Color(0.7, 0.9, 0.8), 6.0)
	Juego.sacudir(0.4)
	if sacados < 3:
		_contar_vida()
		Sonido.tocar("escucha_dolor")
		_ir(Estado.TIEMBLA)
		return
	vida = 0.0
	vida_cambiada.emit(0.0)
	_ir(Estado.CALMADO)
	Juego.camara_lenta(0.8)
	for h: Hoja in get_tree().get_nodes_in_group(&"hojas"):
		h.subir()
	for i in 6:
		Botin.soltar("cristal" if i < 2 else "esencia", a.global_position)
	Botin.monedas(Recursos.ajustes.monedas_jefe, a.global_position)
	derrotada.emit(self)
	Juego.terminar(true)


func _heredar() -> void:
	Juego.conversar("", ["El islote respira hondo. Debajo de tus botas, el agua se pone dura como un camino.",
		"(Ahora andas por el agua: despacio, deprisa o parado. El barro sigue siendo barro.)"], null, Callable(), false)


# ---- Decidir --------------------------------------------------------------------------------------------

func _prisa() -> float:
	return (1.0 + ajustes.prisa_por_arpon * sacados) * (1.0 if Partida.sabe(&"dash") else ajustes.calma)


func _ir(nuevo: Estado) -> void:
	estado = nuevo
	t = 0.0
	_marca = false
	_hecho = false


func _decidir() -> void:
	var lejos := _a(Juego.heroe.global_position).length()
	var que := _elegir(lejos)
	for i in 6:
		if _ultimos.count(que) < 2:
			break
		que = _elegir(lejos)
	_ultimos.append(que)
	if _ultimos.size() > 2:
		_ultimos.pop_front()
	match que:
		&"pico":
			_doble = sacados > 0 and Juego.azar.randf() < ajustes.prob_doble
			_aviso = ajustes.pico_aviso
			_extra = 0.0
			Sonido.tocar("escucha_carga", 0.5)
			_ir(Estado.PICO_AVISO)
		&"ola":
			_olas = 1 + (1 + int(Juego.azar.randf() < 0.5) if sacados > 1 else 0)
			_aviso = ajustes.ola_aviso
			Sonido.tocar("aviso_pisoton", 0.8)
			_ir(Estado.OLA_AVISO)
		&"hunde":
			_ir(Estado.BAJA)


func _elegir(lejos: float) -> StringName:
	var r := Juego.azar.randf()
	if sacados > 0 and r < 0.2:
		return &"hunde"
	if lejos > ajustes.pico_alcance:
		return &"ola"
	return &"pico" if r < 0.75 else &"ola"


# ---- Cada cuadro ----------------------------------------------------------------------------------------

func _a(p: Vector3) -> Vector3:
	return (p - centro) * Vector3(1, 0, 1)


func _adelante() -> Vector3:
	return Vector3(sin(rumbo), 0, cos(rumbo))


func _girar_a(p: Vector3, k: float, delta: float) -> void:
	var d := _a(p)
	if d.length() > 0.5:
		rumbo = wrapf(rumbo + clampf(angle_difference(rumbo, atan2(d.x, d.z)), -k * delta, k * delta), -PI, PI)


func _llevar(a: Vector3, paso: float, delta: float, caja := ZONA) -> bool:
	a.x = clampf(a.x, caja.position.x, caja.end.x)
	a.z = clampf(a.z, caja.position.y, caja.end.y)
	var d := _a(a)
	centro += d.limit_length(paso * delta)
	return d.length() < 0.15


func _hoja_en(p: Vector3) -> Hoja:
	for h: Hoja in get_tree().get_nodes_in_group(&"hojas"):
		if h.firme() and h.debajo(p):
			return h
	return null


func _soltar_hoja() -> void:
	var h := _hoja_en(_blanco)
	if h:
		h.hundir(ajustes.hoja_cruje, ajustes.hoja_vuelve)


func _physics_process(delta: float) -> void:
	var h := Juego.heroe
	if not is_instance_valid(h) or not Juego.modo in [Juego.Modo.JUGANDO, Juego.Modo.FIN]:
		return
	t += delta
	_pensar(delta, h)
	if despierta():
		_lejos_t = _lejos_t + delta if _a(h.global_position).length() > ajustes.se_duerme_a else 0.0
		if _lejos_t > 3.0:
			reponer()
			return
	_colocar()


func _pensar(delta: float, h: Heroe) -> void:
	var A := ajustes
	var k := _prisa()
	match estado:
		Estado.DORMIDO:
			if t > 4.5 and h.global_position.distance_to(centro) < 14.0:
				t = 0.0
				Sonido.en("escucha_respira", centro, 0.35)
		Estado.TIEMBLA: # aún se está a tiempo de saltar
			if fmod(t, 0.3) < delta:
				Sonido.en("suelo_cruje", centro, 0.5)
			if t > A.tiembla:
				_ir(Estado.BAJA)
		Estado.BAJA:
			if not _marca:
				_marca = true
				Sonido.en("salpicar", centro, 1.0)
				_salpicar(centro, 40, 5.0)
			if t > A.baja:
				_ir(Estado.BUCEA)
		Estado.BUCEA:
			_llevar(h.global_position, A.bucea_paso * k, delta, ZONA.grow_individual(3, 0, 0, 4))
			_burbujear(delta, 0.16, 1.2)
			if t > A.bucea / k:
				_ir(Estado.SALE_AVISO)
		Estado.SALE_AVISO:
			if not _marca:
				_marca = true
				Efectos.aviso_circulo(Vector3(centro.x, -0.1, centro.z), A.sale_radio, A.sale_aviso / k)
				Sonido.tocar("madre_burbujea", 0.9)
			_burbujear(delta, 0.04, A.sale_radio)
			if t * k > A.sale_aviso:
				_salir(h)
				_ir(Estado.SALE)
		Estado.SALE:
			_girar_a(h.global_position, 3.0, delta)
			if t > 1.0:
				_pausa = A.pausa
				_deriva = 0.0
				_ir(Estado.RONDA)
		Estado.RONDA:
			_rondar(delta, k, h)
			_pausa -= delta * k
			if _pausa <= 0.0 and h.vivo and not Juego.paseo:
				_decidir()
		Estado.PICO_AVISO:
			var u := t * k / _aviso
			if u < 0.55:
				_girar_a(h.global_position, 4.0, delta)
				_blanco = h.global_position + Vector3(h.velocity.x, 0, h.velocity.z) * 0.15
				_blanco = centro + _a(_blanco).limit_length(A.pico_alcance)
				_blanco.y = maxf(-0.2, Juego.suelo_en(_blanco.x, _blanco.z, h.global_position.y + 0.6))
			elif not _marca:
				_marca = true
				Sonido.tocar("escucha_ya", 0.8, 0.0)
				Efectos.aviso_circulo(_blanco, A.pico_radio, _aviso * 0.45 / k)
			if u >= 1.0:
				_ir(Estado.PICO)
		Estado.PICO:
			if t > 0.1 and not _hecho:
				_hecho = true
				Sonido.tocar("impacto", 0.8)
				Juego.sacudir(0.3)
				_salpicar(_blanco, 14, 4.0)
				var d := h.global_position - _blanco
				if Vector2(d.x, d.z).length() < A.pico_radio and absf(d.y) < 1.5:
					h.recibir_golpe(centro, 1.5, dano_fuerte())
			if t > 0.22:
				if _doble: # el primero no se atasca: viene otro
					_doble = false
					if t > 0.4:
						_aviso = A.pico_segundo
						_ir(Estado.PICO_AVISO)
					else:
						_doble = true
				else:
					_ir(Estado.CLAVADO)
		Estado.CLAVADO:
			if t > A.clavado - A.clavado_menos * sacados + _extra:
				_soltar_hoja()
				_descansar()
		Estado.OLA_AVISO:
			_girar_a(h.global_position, 2.5, delta)
			if t * k > _aviso:
				Sonido.tocar("pisada_grande")
				Juego.sacudir(0.45)
				_salpicar(centro + _adelante() * 2.0, 34, 6.0)
				Efectos.onda(Vector3(centro.x, -0.2, centro.z), A.ola_alcance, A.ola_rapidez, A.ola_sube, true)
				_olas -= 1
				_ir(Estado.OLA)
		Estado.OLA:
			if _olas > 0:
				_aviso = A.ola_cada
				if t > 0.2:
					_ir(Estado.OLA_AVISO)
			elif t > 0.8:
				_descansar()
		Estado.SE_ECHA:
			var llega := _llevar(h.global_position, 5.5, delta, ECHADO)
			for q: Hoja in get_tree().get_nodes_in_group(&"hojas"):
				q.subir()
			if (llega and t > 0.6) or t > 5.0:
				Sonido.tocar("derrumbe", 0.6)
				_salpicar(centro, 40, 6.0)
				Juego.sacudir(0.4)
				_ir(Estado.TUMBADO)
		Estado.TUMBADO:
			if t > A.tumbado:
				golpes = A.golpes * (1.0 - A.recupera)
				_contar_vida()
				_ir(Estado.TIEMBLA)
		Estado.CALMADO:
			if not en_paz and t > 2.6 and not _marca:
				_marca = true
				Sonido.tocar("victoria")
				var ya := Partida.habilidades.has("agua")
				if not ya: # antes de hablar: aunque se cierre el diálogo a medias, ya se sabe
					Partida.aprender(&"agua")
				Juego.conversar(nombre, ["Tres hierros con el sello de la capital. Los clavaron para que no se moviera de aquí.",
					"No grita. Baja la cabeza hasta el agua, y por primera vez en muchos años la mira sin prisa."], null, Callable() if ya else _heredar, false)


func _descansar() -> void:
	_pausa = ajustes.pausa * Juego.uno_de(0.7, 1.3)
	_ir(Estado.RONDA)


## Se queda por el otro lado del agua, de cara al héroe.
func _rondar(delta: float, k: float, h: Heroe) -> void:
	_deriva -= delta
	if _deriva <= 0.0:
		_deriva = Juego.uno_de(1.8, 3.2)
		_angulo = PI + Juego.uno_de(-1.0, 1.0)
	_llevar(h.global_position + Vector3(sin(_angulo), 0, cos(_angulo)) * ajustes.separa, ajustes.paso * k, delta)
	_girar_a(h.global_position, 2.2, delta)


## Sale del agua de golpe: lo que hubiera encima vuela o se hunde.
func _salir(h: Heroe) -> void:
	Sonido.tocar("rugido", 0.8)
	Sonido.tocar("salpicar", 1.2)
	Juego.sacudir(0.6)
	_salpicar(centro, 70, 9.0)
	for q: Hoja in get_tree().get_nodes_in_group(&"hojas"):
		if q.firme() and q.debajo(centro, 0.9):
			q.hundir(0.35, ajustes.hoja_vuelve)
	if _a(h.global_position).length() < ajustes.sale_radio and h.global_position.y < 2.0:
		h.recibir_golpe(centro, 1.5, dano_fuerte())


func _salpicar(p: Vector3, cuantas: int, fuerza: float) -> void:
	Efectos.chispas(Vector3(p.x, AGUA + 0.2, p.z), cuantas, Color(0.55, 0.8, 0.75), fuerza)


func _burbujear(delta: float, cada: float, ancho: float) -> void:
	_burbuja -= delta
	if _burbuja <= 0.0:
		_burbuja = cada
		_salpicar(centro + Vector3(Juego.uno_de(-ancho, ancho), 0, Juego.uno_de(-ancho, ancho)) * 0.7, 3, 2.4)


# ---- El cuerpo ------------------------------------------------------------------------------------------

## Dice al cuerpo cómo ponerse, y deja global_position donde se le puede dar.
func _colocar() -> void:
	var h := Juego.heroe
	var c := cuerpo
	var frente := _adelante()
	cuerpo.global_position = Vector3(centro.x, 0, centro.z)
	cuerpo.rotation.y = rumbo
	c.duerme = estado in [Estado.DORMIDO, Estado.CALMADO]
	c.tiembla = 1.0 if estado == Estado.TIEMBLA else 0.0
	c.hunde = 1.0 if estado in [Estado.BAJA, Estado.BUCEA, Estado.SALE_AVISO] else 0.0
	c.alza = 0.0 if c.duerme or estado in [Estado.TIEMBLA, Estado.BAJA, Estado.TUMBADO] else 1.0
	c.ladea = 0.0
	c.baja_pico = 0.0
	c.rapidez = 5.0
	var alto := centro + frente * 5.0 + Vector3.UP * 5.0
	match estado:
		Estado.DORMIDO, Estado.CALMADO, Estado.TIEMBLA, Estado.TUMBADO: # la cabeza, tendida en el agua a un lado
			c.cabeza = centro + frente.rotated(Vector3.UP, 0.75) * 5.6 + Vector3.UP * (0.0 if estado == Estado.DORMIDO else 0.35)
			if estado == Estado.DORMIDO:
				c.cabeza.y = -1.4
		Estado.BAJA, Estado.BUCEA, Estado.SALE_AVISO:
			c.cabeza = centro + frente * 4.5 + Vector3.DOWN * 3.0
		Estado.PICO_AVISO:
			c.cabeza = centro + frente * 2.6 + Vector3.UP * 5.6
			c.baja_pico = 0.45
			c.rapidez = 8.0
		Estado.PICO, Estado.CLAVADO:
			c.cabeza = _blanco + Vector3.DOWN * 0.12
			if estado == Estado.CLAVADO: # tira para sacarlo
				c.cabeza += Vector3(sin(t * 21.0), 0, cos(t * 17.0)) * 0.05
			c.baja_pico = 0.75
			c.rapidez = 30.0
		Estado.OLA_AVISO:
			c.ladea = 0.42
			c.cabeza = alto + Vector3.UP * 0.8
		Estado.OLA:
			c.ladea = -0.12
			c.cabeza = centro + frente * 5.6 + Vector3.UP * 2.6
			c.rapidez = 10.0
		Estado.SE_ECHA:
			c.cabeza = centro + frente * 5.0 + Vector3.UP * (2.6 + sin(t * 7.0) * 0.8)
		_:
			c.cabeza = alto + Vector3(sin(t * 1.3) * 0.4, sin(t * 2.1) * 0.25, 0)
	c.forma.disabled = c.alza > 0.5 or c.hunde > 0.5 and t > 0.5
	if estado == Estado.CLAVADO:
		global_position = Vector3(_blanco.x, _blanco.y, _blanco.z)
		radio = 0.7
	else:
		global_position = Vector3(centro.x, -0.2, centro.z)
		radio = 0.0
	_luz.visible = estado in [Estado.BUCEA, Estado.SALE_AVISO] and Partida.bandera("hallazgo_ojo")
	_luz.global_position = Vector3(centro.x, 0.8, centro.z)


func _process(delta: float) -> void:
	if Juego.modo != Juego.Modo.PAUSA:
		cuerpo.seguir(delta)


## Hierro oxidado, clavado en el lomo.
class Arpon extends Interactivo:
	var jefe: Caminante

	func _ready() -> void:
		accion = "Tirar del arpón"
		radio = 1.3
		for q: Array in [[0.045, 0.045, 1.5, 0.6, Color(0.36, 0.2, 0.13)], [0.09, 0.05, 0.12, 1.34, Color(0.5, 0.27, 0.16)], [0.1, 0.1, 0.16, 0.95, Color(0.66, 0.16, 0.12)]]:
			var c := CylinderMesh.new()
			c.top_radius = q[0]
			c.bottom_radius = q[1]
			c.height = q[2]
			c.radial_segments = 6
			var m := MeshInstance3D.new()
			m.mesh = c
			m.position.y = q[3]
			m.material_override = CuerpoCaminante._mate(q[4])
			add_child(m)

	func disponible(quien: Node3D) -> bool:
		return super(quien) and jefe.estado in [Caminante.Estado.DORMIDO, Caminante.Estado.TUMBADO]

	func usar() -> void:
		jefe.tirar(self)
