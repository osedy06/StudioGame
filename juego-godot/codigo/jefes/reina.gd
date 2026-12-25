class_name Reina
extends Criatura
## La Reina Sin Vida, en su sala de la cripta. La espada la atraviesa. Aviso: aquí se ve cómo se la vence.
##
## Cuatro llamas la sostienen. Hay que apagarlas en el orden en que cada cosa la traicionó (Mundo.actual.orden_reina, que
## cuentan los vecinos). Si se apaga la que no toca, todas vuelven a arder y ella ríe, manda almas y se enfurece.
## Mientras ella las protege arden altas y azules, y rechazan la espada: solo ceden cuando acaba de gastarse en un ataque.
## Cada llama bien apagada le quita algo... y le enseña una maldad nueva.
## Si la atacan mientras flota, cruza al héroe con un dash y contesta por la espalda; justo al salir está entera, y un
## espadazo entonces la deja sin fuerzas para proteger las llamas. Vencida, ese dash es del héroe (habilidad "sombra").

enum Estado { DORMIDA, DESPIERTA, FLOTA, MANOS_AVISO, MANOS, LAMENTO_AVISO, LAMENTO, SE_VA, TAJO_AVISO, TAJO, RABIA, HERIDA, DERROTADA, ESQUIVA }

const SITIOS: Array[Vector3] = [Vector3(-7.6, 0, -4.0), Vector3(7.6, 0, -4.0), Vector3(-7.6, 0, 4.2), Vector3(7.6, 0, 4.2)]
const FRIO := [Vector3(1.0, 1.1, 1.25), Vector3(0.35, 0.55, 0.9), Vector3(0.1, 0.15, 0.4)]
const NOMBRES := {"sol": "el sol", "luna": "la luna", "rosa": "la rosa", "corona": "la corona"}

@export var ajustes: AjustesReina = preload("res://datos/ajustes_reina.tres")

var estado := Estado.DORMIDA
var t := 0.0
var rumbo := 0.0
var cuerpo: CuerpoReina
var hechas: Array[String] = []      ## llamas bien apagadas, en orden
var furia := 0.0
var fallos := 0
var cansada := 0.0                  ## mientras dure, las llamas están sin protección
var pebeteros: Array[Pebetero] = []

var _casa := Transform3D.IDENTITY
var _aviso := 1.0
var _hecho := false
var _marca := false
var _pausa := 1.5
var _serie := 2                     ## ataques que le quedan antes de cansarse
var _humo := 0.0                    ## 0, entera · 1, desvanecida
var _quiere_humo := 0.0
var _meta := Vector3.ZERO           ## adónde flota o dónde va a aparecer
var _deriva := 0.0
var _v := Vector3.ZERO
var _engano := false                ## este tajo es mentira
var _seguido := false
var _persigue := 0                  ## manos que faltan por salir, una tras otra
var _otra := 0.0
var _rumbos: Array[float] = []      ## por dónde va a pasar el lamento
var _dado := false
var _onda := 0
var _ultimos: Array[StringName] = []
var _almas := 8.0
var _espera_dash := 0.0
var _dash_de := Vector3.ZERO
var _dash_a := Vector3.ZERO
var _roce := 0.0
var _lejos_t := 0.0
var _y := 0.0
var _luz: OmniLight3D
var _piel: ShaderMaterial
var _borde: ShaderMaterial


func _ready() -> void:
	nombre = "La Reina Sin Vida"
	vida_maxima = 4.0
	vida = vida_maxima
	radio = 0.8
	alto_brazos = 4.2
	peso_camara = 1.0
	collision_layer = 0
	collision_mask = 0
	cuerpo = load("res://escenas/criaturas/cuerpo_reina.tscn").instantiate()
	add_child(cuerpo)
	_piel = cuerpo.malla.material_override.duplicate()
	_borde = _piel.next_pass.duplicate()
	_piel.shader = load("res://sombreadores/reina_piel.gdshader")
	_borde.shader = load("res://sombreadores/reina_contorno.gdshader")
	_piel.next_pass = _borde
	cuerpo.malla.material_override = _piel
	_luz = OmniLight3D.new() # su propio resplandor: siempre se la distingue de la pared
	_luz.light_color = Color(0.72, 0.86, 1.0)
	_luz.omni_range = 5.0
	_luz.light_specular = 0.0
	_luz.position = Vector3(0.5, 2.5, 1.9)
	add_child(_luz)
	_casa = global_transform
	_y = _casa.origin.y
	for i in 4:
		var p := Pebetero.new()
		p.clase = Mundo.actual.sitio_llamas[i]
		p.golpes = ajustes.golpes_llama
		p.se_aviva = ajustes.se_aviva
		p.top_level = true
		add_child(p)
		p.global_position = _casa.origin + SITIOS[i]
		p.apagada.connect(_se_apaga)
		p.golpeada.connect(_la_provocan)
		pebeteros.append(p)
	reponer.call_deferred()


func reponer() -> void:
	global_transform = _casa
	rumbo = _casa.basis.get_euler().y
	_y = Juego.suelo_en(global_position.x, global_position.z, _casa.origin.y + 1.5)
	for p in pebeteros:
		p.global_position.y = Juego.suelo_en(p.global_position.x, p.global_position.z, _casa.origin.y + 1.5)
		p.encender(true)
	vida = vida_maxima
	hechas.clear()
	furia = 0.0
	fallos = 0
	cansada = 0.0
	_nueva_serie()
	_humo = 0.0
	_quiere_humo = 0.0
	_persigue = 0
	_almas = 8.0
	_espera_dash = 0.0
	_lejos_t = 0.0
	_ultimos.clear()
	_limpiar()
	_meta = global_position
	_ir(Estado.DORMIDA)
	vida_cambiada.emit(1.0)


func _limpiar() -> void:
	if not is_inside_tree():
		return
	for a in get_tree().get_nodes_in_group(&"almas"):
		a.queue_free()
	for m in get_tree().get_nodes_in_group(&"temporales"):
		if m is ManoMuerta:
			m.queue_free()


func despierta() -> bool:
	return estado != Estado.DORMIDA and estado != Estado.DERROTADA


func musica() -> String:
	return "jefe_reina"


func despertar() -> void:
	if estado != Estado.DORMIDA:
		return
	_ir(Estado.DESPIERTA)
	Sonido.tocar("reina_aire")
	despertada.emit()
	if not Juego.paseo:
		Juego.pelea_empezada.emit()


# ---------------------------------------------------------------------------------------------------------
# Las llamas
# ---------------------------------------------------------------------------------------------------------

func _la_provocan(_p: Pebetero) -> void:
	despertar()
	if cansada <= 0.0: # le tocan una llama: acude
		_pausa = minf(_pausa, 0.5)


func _se_apaga(p: Pebetero) -> void:
	if not viva():
		return
	Juego.sacudir(0.25)
	cansada = 0.0
	if p.clase == Mundo.actual.orden_reina[hechas.size()]:
		hechas.append(p.clase)
		vida = vida_maxima - hechas.size()
		vida_cambiada.emit(vida / vida_maxima)
		furia = 0.0
		if vida <= 0.0:
			_rendirse()
		else:
			Sonido.tocar("reina_dolor")
			_ir(Estado.HERIDA)
		return
	fallos += 1
	hechas.clear()
	vida = vida_maxima
	vida_cambiada.emit(1.0)
	furia = ajustes.furia
	_ir(Estado.RABIA)


func _rendirse() -> void:
	_limpiar()
	_persigue = 0
	# el final pasa delante del héroe: deja de estar donde estaba y aparece ante él
	var h := Juego.heroe.global_position
	var d := (_casa.origin - h) * Vector3(1, 0, 1)
	Efectos.polvo(global_position + Vector3.UP * 1.2, 12, 0.8, 0.8, 1.4, Color(0.62, 0.74, 0.82))
	var p := _dentro(h + (d.normalized() if d.length() > 0.5 else Vector3.FORWARD) * 3.0)
	global_position = Vector3(p.x, _y, p.z)
	rumbo = atan2(h.x - p.x, h.z - p.z)
	_v = Vector3.ZERO
	_humo = 1.0
	_ir(Estado.DERROTADA)
	Juego.camara_lenta(1.0)
	Sonido.tocar("reina_fin")
	for i in 5:
		Botin.soltar("cristal" if i < 2 else "esencia", global_position)
	Botin.monedas(Recursos.ajustes.monedas_jefe, global_position)
	derrotada.emit(self)
	Juego.terminar(true)


## La espada pasa a través, como por el humo.
func recibir_espada(_dano: float, desde: Vector3) -> StringName:
	despertar()
	if estado == Estado.ESQUIVA and t > ajustes.esquiva_tiempo: # la han pillado al salir
		_pillada()
		return &"golpe"
	if estado == Estado.FLOTA and cansada <= 0.0 and _espera_dash <= 0.0 and not Juego.paseo:
		_esquivar()
		return &"nada"
	if viva() and _humo < 0.5:
		_roce = 0.45
		Sonido.tocar("reina_va", 0.5)
		Efectos.polvo(global_position + Vector3.UP * 1.5 + (desde - global_position).normalized() * 0.4, 8, 0.5, 0.6, 0.8, Color(0.62, 0.74, 0.82))
	return &"nada"


## Cruza por donde está el héroe y sale por detrás; si ahí hay pared, por un lado.
func _esquivar() -> void:
	var h := Juego.heroe.global_position
	var d := _a(h)
	var a := atan2(d.x, d.z) if d.length() > 0.1 else rumbo
	_dash_de = global_position
	for g: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var p := h + Vector3(sin(a + g), 0, cos(a + g)) * ajustes.esquiva_pasa
		_dash_a = _dentro(p)
		if _dash_a.distance_to(p) < 0.3 and _libre(p):
			break
	_espera_dash = ajustes.esquiva_cada
	_v = Vector3.ZERO
	Sonido.tocar("esquiva")
	Sonido.tocar("reina_va", 0.7)
	_ir(Estado.ESQUIVA)


func _pillada() -> void:
	cansada = ajustes.pillada
	_nueva_serie()
	Sonido.tocar("reina_dolor")
	Efectos.destello(global_position + Vector3.UP * 1.5, Color(0.8, 0.92, 1), 5.0, 0.35)
	_ir(Estado.HERIDA)


func golpe_de_objeto(_dano: float, desde: Vector3, _pesado := true) -> void:
	recibir_espada(0.0, desde)


# ---------------------------------------------------------------------------------------------------------
# Decidir
# ---------------------------------------------------------------------------------------------------------

func _prisa() -> float:
	var k := ajustes.prisa_furia if furia > 0.0 else 1.0 + 0.04 * hechas.size()
	return k if Partida.sabe(&"dash") else k * ajustes.calma


func _ir(nuevo: Estado) -> void:
	estado = nuevo
	t = 0.0
	_hecho = false
	_marca = false
	match nuevo:
		Estado.DORMIDA, Estado.DESPIERTA, Estado.FLOTA: cuerpo.reproducir("reposo")
		Estado.MANOS_AVISO: cuerpo.reproducir("aviso_manos")
		Estado.MANOS: cuerpo.reproducir("manos")
		Estado.LAMENTO_AVISO: cuerpo.reproducir("aviso_lamento")
		Estado.LAMENTO: cuerpo.reproducir("lamento")
		Estado.TAJO_AVISO: cuerpo.reproducir("aviso_tajo")
		Estado.TAJO: cuerpo.reproducir("tajo")
		Estado.ESQUIVA: cuerpo.reproducir("deslizar")
		Estado.RABIA: cuerpo.reproducir("rabia")
		Estado.HERIDA: cuerpo.reproducir("herida")
		Estado.DERROTADA: cuerpo.reproducir("derrota")
	if nuevo != Estado.SE_VA:
		_quiere_humo = 0.0


func _descansar() -> void:
	var A := ajustes
	_serie -= 1
	if _serie > 0:
		_pausa = A.entre * Juego.uno_de(0.6, 1.4) * (0.7 if furia > 0.0 else 1.0)
	else:
		_nueva_serie()
		cansada = A.cansada - A.cansada_por_llama * hechas.size()
		_pausa = (A.pausa - A.pausa_por_llama * hechas.size()) * Juego.uno_de(0.85, 1.2)
	_ir(Estado.FLOTA)


func _nueva_serie() -> void:
	_serie = Juego.azar.randi_range(ajustes.serie_min, ajustes.serie_max + int(hechas.size() >= 2))


func _decidir() -> void:
	var que := _elegir()
	for i in 5: # nunca tres veces seguidas lo mismo
		if _ultimos.count(que) < 2:
			break
		que = _elegir()
	_ultimos.append(que)
	if _ultimos.size() > 2:
		_ultimos.pop_front()
	match que:
		&"tajo":
			_seguido = false
			_desvanecer()
		&"manos":
			_aviso = ajustes.manos_aviso
			Sonido.tocar("reina_llama_manos")
			_ir(Estado.MANOS_AVISO)
		&"lamento":
			_aviso = ajustes.lamento_aviso
			Sonido.tocar("reina_aire")
			_ir(Estado.LAMENTO_AVISO)


func _elegir() -> StringName:
	var r := Juego.azar.randf()
	if hechas.is_empty() and furia <= 0.0: # el lamento lo guarda para cuando empieza a perder
		return &"manos" if r < 0.5 else &"tajo"
	return &"manos" if r < 0.34 else &"tajo" if r < 0.68 else &"lamento"


func _desvanecer() -> void:
	Sonido.tocar("reina_va")
	Efectos.polvo(global_position + Vector3.UP * 1.2, 12, 0.8, 0.8, 1.4, Color(0.62, 0.74, 0.82))
	_ir(Estado.SE_VA)
	_quiere_humo = 1.0
	_engano = not _seguido and (not hechas.is_empty() or furia > 0.0) and Juego.azar.randf() < ajustes.prob_engano


## Sale de la nada cerca del héroe: casi nunca por donde uno espera.
func _aparecer() -> void:
	var h := Juego.heroe
	var a := Juego.uno_de(0, TAU)
	if _seguido: # por la espalda de donde estaba
		a = atan2(global_position.x - h.global_position.x, global_position.z - h.global_position.z) + PI + Juego.uno_de(-0.7, 0.7)
	for i in 8:
		var p := h.global_position + Vector3(sin(a), 0, cos(a)) * ajustes.aparece_a
		if p.distance_to(_dentro(p)) < 0.4 and _libre(p):
			break
		a += 0.8
	var q := _dentro(h.global_position + Vector3(sin(a), 0, cos(a)) * ajustes.aparece_a)
	global_position = Vector3(q.x, _y, q.z)
	_v = Vector3.ZERO
	rumbo = atan2(h.global_position.x - q.x, h.global_position.z - q.z)
	cuerpo.izquierda = Juego.azar.randf() < 0.5
	_aviso = ajustes.tajo_seguido if _seguido else ajustes.tajo_aviso
	_quiere_humo = 0.0
	Sonido.tocar("reina_viene")
	Efectos.polvo(global_position + Vector3.UP * 0.8, 10, 0.8, 0.8, 1.6, Color(0.62, 0.74, 0.82))
	_ir(Estado.TAJO_AVISO)


# ---------------------------------------------------------------------------------------------------------
# Cada cuadro
# ---------------------------------------------------------------------------------------------------------

func _a(p: Vector3) -> Vector3:
	return (p - global_position) * Vector3(1, 0, 1)


func _adelante() -> Vector3:
	return Vector3(sin(rumbo), 0, cos(rumbo))


func _girar_a(p: Vector3, k: float, delta: float) -> void:
	var d := _a(p)
	if d.length() > 0.2:
		rumbo = wrapf(rumbo + clampf(angle_difference(rumbo, atan2(d.x, d.z)), -k * delta, k * delta), -PI, PI)


func _dentro(p: Vector3) -> Vector3:
	var o := _casa.origin
	return Vector3(clampf(p.x, o.x - ajustes.sala.x, o.x + ajustes.sala.x), p.y, clampf(p.z, o.z - ajustes.sala.y, o.z + ajustes.sala.y))


func _libre(p: Vector3) -> bool:
	return pebeteros.all(func(q: Pebetero) -> bool: return Vector2(q.global_position.x - p.x, q.global_position.z - p.z).length() > 1.4)


func _physics_process(delta: float) -> void:
	var h := Juego.heroe
	if not is_instance_valid(h) or not Juego.modo in [Juego.Modo.JUGANDO, Juego.Modo.FIN]:
		return
	t += delta
	furia = maxf(0.0, furia - delta)
	_roce = maxf(0.0, _roce - delta)
	cansada = maxf(0.0, cansada - delta)
	_espera_dash -= delta
	for p in pebeteros:
		p.protegida = cansada <= 0.0
	_pensar(delta)
	if viva() and despierta():
		_pensar_almas(delta)
		var lejos := h.global_position.distance_to(_casa.origin)
		_lejos_t = _lejos_t + delta if lejos > ajustes.se_duerme_a else 0.0
		if _lejos_t > 3.0:
			reponer()
			return
	global_position.y = _y
	rotation.y = rumbo


func _pensar(delta: float) -> void:
	var A := ajustes
	var h := Juego.heroe
	var k := _prisa()
	match estado:
		Estado.DORMIDA:
			var d := h.global_position.distance_to(global_position)
			if fmod(t, 4.2) < delta and t > 0.5 and d < 16.0:
				Sonido.tocar("reina_canta", 0.7, 0.0)
			if d < A.despierta_a and h.vivo and not Juego.paseo:
				despertar()
		Estado.DESPIERTA:
			_girar_a(h.global_position, 2.2, delta)
			if t > 1.2:
				_pausa = 0.4
				_ir(Estado.FLOTA)
		Estado.FLOTA:
			_flotar(delta, k)
			_pausa -= delta * k
			if _pausa <= 0.0 and h.vivo and not Juego.paseo:
				_decidir()
		Estado.MANOS_AVISO:
			_girar_a(h.global_position, 3.0, delta)
			_quedarse(delta)
			if not _marca:
				_marca = true
				_llamar_manos(k)
			if t * k >= _aviso:
				_ir(Estado.MANOS)
		Estado.MANOS:
			if _persigue > 0:
				_otra -= delta * k
				if _otra <= 0.0:
					_otra = A.manos_cada
					_persigue -= 1
					_mano(h.global_position + Vector3(h.velocity.x, 0, h.velocity.z) * 0.32, A.manos_aviso * 0.8 / k)
			if t > 1.0 and _persigue <= 0:
				_descansar()
		Estado.LAMENTO_AVISO:
			var u := t * k / _aviso
			if u < 0.5:
				_girar_a(h.global_position, 4.0, delta)
				if _a(h.global_position).length() < 5.0: # se aparta: de cerca no habría hueco por el que salir
					_mover(-_a(h.global_position).normalized() * 4.5, delta)
			elif not _marca:
				_marca = true
				Sonido.tocar("reina_ya", 0.9, 0.0)
				_rumbos = [rumbo]
				_v = Vector3.ZERO
				if hechas.size() >= 2: # en abanico: el hueco está entre dos gritos
					_rumbos = [rumbo, rumbo - 0.8, rumbo + 0.8]
				for r in _rumbos:
					Efectos.aviso_linea(global_position + Vector3(sin(r), 0, cos(r)) * 0.8, r, _hasta(r), A.lamento_ancho, _aviso * 0.5 / k + 0.2)
			if u >= 1.0:
				_onda = 0
				_dado = false
				Sonido.tocar("reina_lamento")
				_ir(Estado.LAMENTO)
		Estado.LAMENTO:
			_gritar()
			if t > 1.35:
				_descansar()
		Estado.ESQUIVA:
			if t <= A.esquiva_tiempo:
				var p := _dash_de.lerp(_dash_a, smoothstep(0.0, 1.0, t / A.esquiva_tiempo))
				global_position = Vector3(p.x, global_position.y, p.z)
				if fmod(t, 0.05) < delta:
					Efectos.fantasma(cuerpo.malla.mesh, cuerpo.malla.global_transform)
				return
			if not _marca: # entera y de cara: este es el momento
				_marca = true
				rumbo = atan2(_a(h.global_position).x, _a(h.global_position).z)
				cuerpo.reproducir("reposo")
				Sonido.tocar("reina_ya", 0.7, 0.0)
				Efectos.destello(global_position + Vector3.UP * 1.6, Color(0.75, 0.9, 1), 3.5, 0.3)
			if t > A.esquiva_tiempo + A.esquiva_salida:
				_seguido = false
				_engano = false
				_aviso = A.tajo_seguido
				cuerpo.izquierda = Juego.azar.randf() < 0.5
				_ir(Estado.TAJO_AVISO)
		Estado.SE_VA:
			if t > 0.55 / k:
				_aparecer()
		Estado.TAJO_AVISO:
			var u := t * k / _aviso
			if u < 0.6:
				_girar_a(h.global_position, 6.0, delta)
				var l := _a(h.global_position).length()
				if l > 2.0:
					_mover(_a(h.global_position).normalized() * minf(3.2, l - 1.8), delta)
			elif _engano:
				_engano = false
				_seguido = true
				_desvanecer()
				return
			elif not _marca:
				_marca = true
				Sonido.tocar("reina_ya", 0.9, 0.0)
				Efectos.destello(cuerpo.donde("mano_i" if cuerpo.izquierda else "mano_d"), Color(0.7, 0.9, 1), 2.5, 0.25, 4.0)
			if u >= 1.0:
				Sonido.tocar("reina_tajo", 1.3)
				_ir(Estado.TAJO)
		Estado.TAJO:
			if t < 0.18:
				_mover(_adelante() * 6.0, delta)
			if t >= CuerpoReina.PEGA.tajo * 0.6 and not _marca:
				_marca = true
				var s := 1.0 if cuerpo.izquierda else -1.0
				Efectos.tajo(global_position + _adelante() * 0.3 + Vector3.UP * 1.25, rumbo, {"radio": A.tajo_alcance, "ancho": 1.0, "garras": 5, "desde": s * 1.5, "hasta": -s * 1.2, "inclina": 0.12, "ladea": s * 0.3, "dura": 0.28, "comba": 0.35, "colores": FRIO})
			if t >= CuerpoReina.PEGA.tajo and not _hecho:
				_hecho = true
				var d := _a(h.global_position)
				if d.length() < A.tajo_alcance and absf(h.global_position.y - _y) < 1.5 and (absf(angle_difference(rumbo, atan2(d.x, d.z))) < 1.15 or d.length() < 0.9):
					h.recibir_golpe(global_position, 1.0)
			if t > 0.7:
				if furia > 0.0 and not _seguido and h.vivo:
					_seguido = true
					_desvanecer()
				else:
					_descansar()
		Estado.RABIA:
			_quedarse(delta)
			if t > 0.35 and not _hecho:
				_hecho = true
				Sonido.tocar("reina_rie")
				Sonido.tocar("llama_prende")
				Juego.sacudir(0.35)
				for p in pebeteros:
					p.encender()
				for i in 2:
					_soltar_alma(Vector3(1.4 if i else -1.4, 1.8, 0.3))
			if t > 1.7:
				_nueva_serie()
				_pausa = 0.6
				_ir(Estado.FLOTA)
		Estado.HERIDA:
			_quedarse(delta)
			if t > 0.75:
				_nueva_serie()
				_pausa = 0.7
				_ir(Estado.FLOTA)
		Estado.DERROTADA:
			if t > 3.6 and not _marca:
				_marca = true
				Sonido.tocar("victoria")
				_despedirse()
			if t > 4.0:
				_quiere_humo = 1.0
				if Juego.azar.randf() < delta * 16.0 and _humo < 0.95:
					Efectos.polvo(global_position + Vector3(Juego.uno_de(-0.8, 0.8), 0.6, Juego.uno_de(-0.8, 0.8)), 2, 0.4, 0.7, 2.0, Color(0.68, 0.8, 0.88))


func _despedirse() -> void:
	var o: Array = hechas.map(func(c: String) -> String: return NOMBRES[c])
	Juego.conversar(nombre, ["%s, %s, %s... y %s. Así fue." % [o[0][0].to_upper() + o[0].substr(1), o[1], o[2], o[3]],
		"Tantos vinieron a golpearme. Tú viniste a escuchar.", "Ya puedo descansar."], load("res://arte/retratos/reina.png"), _heredar)


## Su dash pasa a quien la venció.
func _heredar() -> void:
	if Partida.habilidades.has("sombra"):
		return
	Partida.aprender(&"sombra")
	Juego.conversar("", ["Algo frío se queda contigo. Al moverte deprisa, ya no apartas a nadie: pasas.",
		"(Tu dash ahora hiere a los monstruos que cruzas y les abre la guardia.)"], null, Callable(), false)


## Ronda por la sala sin acercarse del todo, siempre de cara al héroe.
func _flotar(delta: float, k: float) -> void:
	var h := Juego.heroe
	_deriva -= delta
	if _deriva <= 0.0 or _a(_meta).length() < 0.5:
		_deriva = Juego.uno_de(1.6, 3.0)
		var a := atan2(global_position.x - h.global_position.x, global_position.z - h.global_position.z) + Juego.uno_de(-1.1, 1.1)
		_meta = _dentro(h.global_position + Vector3(sin(a), 0, cos(a)) * Juego.uno_de(4.2, 6.5))
	_girar_a(h.global_position, 2.6, delta)
	var d := _a(_meta)
	_mover(d.normalized() * minf(ajustes.flota * k, d.length() * 1.5), delta)
	var rapido := _v.length() > 1.2 and _v.normalized().dot(_adelante()) > 0.3
	if (cuerpo.movimiento == "deslizar") != rapido and t > 0.3:
		cuerpo.reproducir("deslizar" if rapido else "reposo")


func _mover(v: Vector3, delta: float) -> void:
	_v = _v.lerp(v, 1.0 - exp(-4.0 * delta)) if estado == Estado.FLOTA else v
	var p := _dentro(global_position + _v * delta)
	global_position = Vector3(p.x, global_position.y, p.z)


func _quedarse(delta: float) -> void:
	_v = _v.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	var p := _dentro(global_position + _v * delta)
	global_position = Vector3(p.x, global_position.y, p.z)


## Dos maneras: unas manos que te siguen los pasos, o un cerco con un hueco.
func _llamar_manos(k: float) -> void:
	var h := Juego.heroe
	if Juego.azar.randf() < (0.35 if not hechas.is_empty() or furia > 0.0 else 0.0):
		var hueco := Juego.azar.randi_range(0, 6)
		var a0 := Juego.uno_de(0, TAU)
		for i in 7:
			if i != hueco:
				_mano(h.global_position + Vector3(sin(a0 + i * TAU / 7), 0, cos(a0 + i * TAU / 7)) * 2.5, (ajustes.manos_aviso + 0.1) / k)
		_mano(h.global_position, (ajustes.manos_aviso + 0.55) / k)
		_persigue = 0
	else:
		_mano(h.global_position, ajustes.manos_aviso / k)
		_persigue = 1 + hechas.size() + int(furia > 0.0)
		_otra = 0.0


func _mano(donde: Vector3, espera: float) -> void:
	var p := _dentro(donde)
	for q in pebeteros: # pegarse a una llama no libra de nada: la mano sale al lado
		var d := (p - q.global_position) * Vector3(1, 0, 1)
		if d.length() < 1.45:
			p = q.global_position + (d.normalized() if d.length() > 0.05 else Vector3.BACK) * 1.45
	var m := ManoMuerta.new()
	m.espera = espera
	m.radio = ajustes.manos_radio
	m.position = Vector3(p.x, _y, p.z)
	get_parent().add_child(m)


## Hasta dónde llega el grito: a la pared de la sala.
func _hasta(r: float) -> float:
	var o := _casa.origin
	var s := ajustes.sala + Vector2(1.2, 1.2)
	var x := (o.x + signf(sin(r)) * s.x - global_position.x) / sin(r) if absf(sin(r)) > 0.01 else 99.0
	var z := (o.z + signf(cos(r)) * s.y - global_position.z) / cos(r) if absf(cos(r)) > 0.01 else 99.0
	return clampf(minf(x, z), 2.0, ajustes.lamento_largo)


func _gritar() -> void:
	var u := t - CuerpoReina.PEGA.lamento
	if u < 0.0:
		return
	if not _hecho:
		_hecho = true
		Juego.sacudir(0.45)
		Efectos.destello(cuerpo.donde("cabeza"), Color(0.7, 0.88, 1), 4.0, 0.4)
		Efectos.anillo(cuerpo.donde("cabeza"), Color(0.9, 1.25, 1.6), 1.6)
	# medias lunas de sonido, una detrás de otra
	while _onda < 9 and u > _onda * 0.035:
		for r in _rumbos:
			var lejos := 1.4 + _onda * 1.7
			if lejos < _hasta(r):
				var medio := atan(ajustes.lamento_ancho * 0.5 / lejos)
				Efectos.tajo(global_position + Vector3.UP * 1.1, r, {"radio": lejos, "ancho": 1.1, "desde": -medio, "hasta": medio, "dura": 0.4, "comba": 0.3, "colores": FRIO})
		_onda += 1
	var h := Juego.heroe
	if u < 0.35 and not _dado and absf(h.global_position.y - _y) < 1.5:
		var d := _a(h.global_position)
		for r in _rumbos:
			var f := Vector3(sin(r), 0, cos(r))
			var a := d.dot(f)
			if a > 0.0 and a < minf(_hasta(r), 1.0 + u * 48.0) and absf(d.dot(Vector3(f.z, 0, -f.x))) < ajustes.lamento_ancho * 0.5:
				_dado = h.recibir_golpe(global_position, 1.5, dano_fuerte()) != &"nada"
				break


func _pensar_almas(delta: float) -> void:
	if hechas.is_empty() or estado == Estado.RABIA:
		return
	_almas -= delta
	if _almas <= 0.0 and _humo < 0.3:
		_almas = ajustes.almas_cada
		_soltar_alma(Vector3(0, 2.4, 0.4))


func _soltar_alma(donde: Vector3) -> void:
	if get_tree().get_nodes_in_group(&"almas").size() >= ajustes.almas_tope:
		return
	var a := Alma.new()
	a.velocidad = ajustes.alma_velocidad
	a.position = global_position + Basis(Vector3.UP, rumbo) * donde
	get_parent().add_child(a)


func _exit_tree() -> void:
	_limpiar()


func _process(delta: float) -> void:
	if Juego.modo == Juego.Modo.PAUSA:
		return
	cuerpo.seguir(delta)
	var meta := maxf(_quiere_humo, 0.45 * smoothstep(0.0, 0.3, _roce))
	_humo = move_toward(_humo, meta, delta * (0.42 if estado == Estado.DERROTADA and _quiere_humo > 0.0 else 3.4))
	_piel.set_shader_parameter(&"humo", _humo)
	_borde.set_shader_parameter(&"humo", _humo)
	cuerpo.visible = _humo < 0.99
	_luz.light_energy = 1.5 * (1.0 - _humo)
	_piel.set_shader_parameter(&"aura", Vector3(0.45, 0.05, 0.10) * (0.7 + 0.3 * sin(t * 9.0)) if furia > 0.0 else Vector3(0.05, 0.09, 0.14))
