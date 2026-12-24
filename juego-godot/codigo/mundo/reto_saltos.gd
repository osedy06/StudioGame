class_name RetoSaltos
extends Node3D
## El Paso del Vértigo: un reto opcional de saltos sobre un foso de la mina, con rocas que caen.
## Se pasa con el salto de siempre. Caerse o recibir una pedrada quita un corazón, nunca el último: con uno solo se vuelve
## a la entrada. En cada descanso hay una cuerda para dejarlo. El nodo va en el origen de la zona: las medidas son del mundo.

const SITIO := Rect2(57, 55, 41, 7)              ## el foso y el saliente del final
const ENTRADA := Vector3(55.6, 4.2, 58.5)
const CORTE := 3.4                               ## segundos entre roca y roca en el mismo sitio

var descansos: Array[Dictionary] = []            ## {caja, punto}: donde no cae nada y desde donde se repite
var pasos: Array[Node3D] = []                    ## lo que se pisa, en orden, para la prueba automática
var rocas: Array[Roca] = []
var caidas := 0
var _zona: ZonaCueva
var _desde := ENTRADA
var _perdona := 0.0
var _vuelve := false


static func nuevo(z: ZonaCueva) -> RetoSaltos:
	var r := RetoSaltos.new()
	r._zona = z
	return r


func _ready() -> void:
	_descanso(Rect2(53, 55, 4, 7), ENTRADA, false)
	var a := _pilar(59.9, 4.2, 58.5, 1.8, 1.8)
	var b := _pilar(63.6, 4.5, 57.4, 1.6, 1.6)
	var c := _pilar(67.2, 4.5, 59.3, 1.6, 1.6)
	pasos.append_array([a, b, c, _pilar(71.3, 4.2, 58.5, 2.6, 3.0)])
	_descanso(Rect2(70, 57, 2.6, 3), Vector3(71.0, 4.2, 58.5))
	var t: Array[Tabla] = []
	for p: Vector3 in [Vector3(75.4, 4.2, 57.6), Vector3(78.6, 4.5, 59.2), Vector3(81.8, 4.8, 57.8)]:
		var tabla := Tabla.new()
		tabla.position = p
		add_child(tabla)
		t.append(tabla)
	pasos.append_array(t)
	pasos.append(_pilar(85.5, 4.6, 58.5, 2.2, 2.6))
	_descanso(Rect2(84.4, 57.2, 2.2, 2.6), Vector3(85.2, 4.6, 58.5))
	var m := Montacargas.new()
	m.position = Vector3(90.5, 4.6, 58.5)
	add_child(m)
	pasos.append(m)
	_descanso(Rect2(95, 55, 3, 7), Vector3(96.0, 4.8, 58.5))
	add_child(Picador.new())
	_roca(b, 0.0)
	_roca(c, 1.5)
	_roca(t[1], 0.8)
	_roca(m, 0.0, 0.7)


func dentro(p: Vector3) -> bool:
	return SITIO.has_point(Vector2(p.x, p.z))


func _descanso(caja: Rect2, p: Vector3, con_cuerda := true) -> void:
	descansos.append({"caja": caja, "punto": p})
	if con_cuerda:
		var c := Cuerda.new()
		c.position = Vector3(caja.position.x + 0.45, p.y, p.z - 0.9)
		add_child(c)


## Columna de roca que sube del foso, llana por arriba.
func _pilar(x: float, y: float, z: float, ancho: float, fondo: float) -> Node3D:
	var b := _zona.bloque(x, y, z, Vector3(ancho, y + 0.2, fondo), "borde", "losa", 0.22)
	b.material_lado = _zona.piezas.piedra()
	var r := Rocalla.new()
	add_child(r)
	var az := RandomNumberGenerator.new()
	az.seed = hash(Vector2(x, z))
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12)
		d /= maxf(absf(d.x), absf(d.y))
		var g := az.randf_range(0.3, 0.45)
		var alto := y - az.randf_range(0.5, 1.3)
		r.poner(Rocalla.SALIENTE, Vector3(x + d.x * (ancho / 2 - 0.16), 0, z + d.y * (fondo / 2 - 0.16)), Vector3(g, alto / 2.05, g), az.randf() * TAU, Color(0.8, 0.78, 0.86))
	r.terminar()
	return b


func _roca(sobre: Node3D, fase: float, aparta := 0.0) -> void:
	var r := Roca.new()
	r.sobre = sobre
	r.t = fase
	r.aparta = aparta
	r.reto = self
	add_child(r)
	rocas.append(r)


func _physics_process(delta: float) -> void:
	var h := Juego.heroe
	if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h) or not h.vivo:
		return
	_vuelve = false
	_perdona -= delta
	var p := h.global_position
	if h.is_on_floor():
		for d in descansos:
			if d.caja.has_point(Vector2(p.x, p.z)) and absf(p.y - d.punto.y) < 0.5:
				_desde = d.punto
	if dentro(p) and p.y < AjustesReto.leer().fondo:
		caidas += 1
		Sonido.tocar("suelo_cede", 0.7)
		if _perdona <= 0.0:
			_quitar_corazon(h)
		_volver(_desde)


## Quita un corazón. El último no: entonces toca empezar desde la entrada.
func _quitar_corazon(h: Heroe) -> void:
	if h.corazones > 1:
		h.corazones -= 1
		h.corazones_cambiados.emit(h.corazones)
		Sonido.tocar("dano", 0.7)
	else:
		_sin_fuerzas()


func _sin_fuerzas() -> void:
	_desde = ENTRADA
	Juego.decir("Sin fuerzas. Vuelves a la entrada.", 3.0)


func _volver(donde: Vector3) -> void:
	if _vuelve:
		return
	_vuelve = true
	Juego.heroe.invulnerable = 1.2
	Juego.cruzar.emit(Transform3D(Basis(), donde + Vector3.UP * 0.05))


func pedrada(h: Heroe) -> void:
	if h.corazones <= 1 and h.invulnerable <= 0.0 and h.esquivando <= 0.0: # no mata: lo devuelve a la entrada
		Sonido.tocar("dano")
		_sin_fuerzas()
		_volver(ENTRADA)
	elif h.recibir_golpe(h.global_position) == &"golpe": # viene de arriba: no lo empuja al foso
		_perdona = AjustesReto.leer().perdona


## Roca que se suelta del techo siempre al mismo ritmo. Antes caen polvo y grava, y su sombra crece donde va a dar.
class Roca extends Node3D:
	var sobre: Node3D
	var aparta := 0.0            ## metros a un lado; cambia de lado en cada caída
	var reto: RetoSaltos
	var t := 0.0
	var _sombra := MeshInstance3D.new()
	var _piedra := Node3D.new()
	var _avisada := false
	var _lado := 1.0

	func _ready() -> void:
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * AjustesReto.leer().roca_radio * 2.0
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0.0, 0.78, 0.86, 1.0])
		g.gradient.colors = PackedColorArray([Color(0.03, 0, 0, 0.85), Color(0.03, 0, 0, 0.75), Color(1.0, 0.35, 0.1, 0.9), Color(1.0, 0.35, 0.1, 0)])
		m.albedo_texture = g
		q.material = m
		_sombra.mesh = q
		_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sombra.visible = false
		add_child(_sombra)
		var r := Rocalla.new()
		r.poner(Rocalla.PIEDRA, Vector3(0, -0.3, 0), Vector3(0.6, 0.75, 0.6), 0.7)
		r.terminar()
		_piedra.add_child(r)
		_piedra.visible = false
		add_child(_piedra)

	## Segundos que faltan para que dé.
	func falta() -> float:
		var a := AjustesReto.leer()
		return fposmod(CORTE - a.roca_avisa - a.roca_tarda - t, CORTE) + a.roca_avisa + a.roca_tarda if t < CORTE - a.roca_avisa - a.roca_tarda else CORTE - t

	func _physics_process(delta: float) -> void:
		var h := Juego.heroe
		if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h):
			return
		if not reto.dentro(h.global_position) and not _avisada and h.global_position.distance_to(sobre.global_position) > 14.0:
			return
		var a := AjustesReto.leer()
		t += delta
		var queda := CORTE - t
		var donde := sobre.global_position + Vector3(0, 0, aparta * _lado)
		var cerca := clampf(1.3 - h.global_position.distance_to(donde) / 11.0, 0.0, 1.0)
		if queda > a.roca_avisa + a.roca_tarda:
			return
		if not _avisada:
			_avisada = true
			Efectos.grava(donde + Vector3.UP * 4.5, 7, 1.5)
			Efectos.polvo(donde + Vector3.UP * 4.2, 8, 0.5, 0.45, -2.5)
			if cerca > 0.0:
				Sonido.tocar("suelo_cruje", cerca)
		var k := 1.0 - queda / (a.roca_avisa + a.roca_tarda)
		_sombra.visible = sobre.visible
		_sombra.global_position = donde + Vector3.UP * 0.07
		_sombra.scale = Vector3.ONE * lerpf(0.3, 1.0, minf(1.0, k * 1.25))
		if queda < a.roca_tarda:
			var c := 1.0 - queda / a.roca_tarda
			_piedra.visible = true
			_piedra.global_position = donde + Vector3.UP * (a.roca_alto * (1.0 - c * c) + 0.4)
			_piedra.rotation = Vector3(c * 2.0, c, 0)
		if queda > 0.0:
			return
		t = 0.0
		_avisada = false
		_lado = -_lado
		_sombra.visible = false
		_piedra.visible = false
		Efectos.grava(donde + Vector3.UP * 0.2, 16, 5.0)
		Efectos.polvo(donde, 10, 0.8, 0.6)
		if cerca > 0.0:
			Sonido.tocar("impacto", cerca * 0.7)
			Juego.sacudir(cerca * 0.2)
		var d := h.global_position - donde
		if h.vivo and Vector2(d.x, d.z).length() < a.roca_radio and d.y > -1.2 and d.y < 2.2:
			reto.pedrada(h)


## Tablas viejas: crujen al pisarlas, tiemblan y caen. Al rato vuelve a haber otras.
class Tabla extends AnimatableBody3D:
	const LADO := 1.6
	var _t := -1.0
	var _dibujo := MeshInstance3D.new()
	var _forma := CollisionShape3D.new()

	func _ready() -> void:
		collision_layer = Capas.SUELO
		collision_mask = 0
		var m := Malla.new()
		var n := 4
		for i in n:
			var x := -LADO / 2 + i * LADO / n
			m.caja(Vector3(x + 0.02, -0.14, -LADO / 2), Vector3(x + LADO / n - 0.02, 0, LADO / 2), Vector2(1.5, 0.27))
		for z: float in [-0.5, 0.5]:
			m.caja(Vector3(-LADO / 2 - 0.08, -0.28, z - 0.09), Vector3(LADO / 2 + 0.08, -0.14, z + 0.09), Vector2(1.5, 0.27))
		for z: float in [-0.5, 0.5]: # cuerdas hasta el techo
			for x: float in [-LADO / 2, LADO / 2]:
				m.caja(Vector3(x - 0.025, -0.2, z - 0.025), Vector3(x + 0.025, 9.0, z + 0.025), Vector2(1.5, 0.27))
		_dibujo.mesh = m.terminar(load("res://materiales/tabla.tres"))
		add_child(_dibujo)
		var b := BoxShape3D.new()
		b.size = Vector3(LADO, 0.28, LADO)
		_forma.shape = b
		_forma.position.y = -0.14
		add_child(_forma)

	func firme() -> bool:
		return _t < 0.0

	func _physics_process(delta: float) -> void:
		var h := Juego.heroe
		if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h):
			return
		var a := AjustesReto.leer()
		if _t < 0.0:
			var d := h.global_position - global_position
			if h.is_on_floor() and absf(d.y) < 0.3 and maxf(absf(d.x), absf(d.z)) < LADO / 2 + 0.3:
				_t = 0.0
				Sonido.tocar("suelo_cruje")
				Efectos.polvo(global_position + Vector3.DOWN * 0.4, 6, 0.6, 0.4)
			return
		_t += delta
		if _t < a.tabla_aguanta:
			_dibujo.position = Vector3(sin(_t * 70.0), 0, cos(_t * 57.0)) * 0.05 * (_t / a.tabla_aguanta)
		elif _t < a.tabla_aguanta + a.tabla_vuelve:
			if not _forma.disabled:
				_forma.disabled = true
				Sonido.tocar("suelo_cede")
			var c := _t - a.tabla_aguanta
			_dibujo.position.y = -9.0 * c * c
			visible = c < 0.8
		else:
			_t = -1.0
			_forma.disabled = false
			_dibujo.position = Vector3.ZERO
			visible = true
			Efectos.polvo(global_position, 6, 0.7, 0.4)


## Plataforma colgada que va y viene. Es honda: cuando cae una roca en una mitad, la otra queda libre.
class Montacargas extends AnimatableBody3D:
	const TAM := Vector3(1.7, 0.3, 3.4)
	const RECORRE := 1.6
	var _t := 0.0
	var _x := 0.0

	func _ready() -> void:
		_x = position.x
		collision_layer = Capas.SUELO
		collision_mask = 0
		var m := Malla.new()
		m.caja(Vector3(-TAM.x / 2, -TAM.y, -TAM.z / 2), Vector3(TAM.x / 2, 0, TAM.z / 2), Vector2(1.5, 0.27))
		for z: float in [-TAM.z / 2 + 0.06, TAM.z / 2 - 0.06]:
			for x: float in [-TAM.x / 2 + 0.06, TAM.x / 2 - 0.06]:
				m.caja(Vector3(x - 0.035, 0, z - 0.035), Vector3(x + 0.035, 9.0, z + 0.035), Vector2(1.5, 0.27))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
		add_child(mi)
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = TAM
		c.shape = b
		c.position.y = -TAM.y / 2
		add_child(c)

	func _physics_process(delta: float) -> void:
		if Juego.modo != Juego.Modo.JUGANDO:
			return
		_t += delta
		position.x = _x - cos(_t * TAU / AjustesReto.leer().vaiven) * RECORRE


## Cuerda que cuelga en cada descanso: con ella se deja el reto cuando se quiera.
class Cuerda extends Interactivo:
	func _ready() -> void:
		accion = "Volver a la entrada"
		radio = 1.3
		var m := Malla.new()
		m.caja(Vector3(-0.04, 0.5, -0.04), Vector3(0.04, 9.0, 0.04), Vector2(1.5, 0.27))
		for y: float in [0.5, 1.2, 1.9]:
			m.caja(Vector3(-0.1, y, -0.1), Vector3(0.1, y + 0.16, 0.1), Vector2(1.5, 0.27))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
		add_child(mi)

	func usar() -> void:
		Sonido.tocar("paso")
		Juego.cruzar.emit(Transform3D(Basis(), ENTRADA + Vector3.UP * 0.05))


## Alguien pica al otro lado: tres golpes de vez en cuando, más fuertes cuanto más cerca. Calla para siempre cuando el héroe
## llega a la entrada. Así se encuentra el sitio; no se le explica a nadie. Es un ruido suelto, no un fondo.
class Picador extends Node:
	const CADA := 9.0
	const SE_OYE := 34.0
	var _t := 5.0
	var _dados := 0

	func _process(delta: float) -> void:
		if Partida.bandera("reto_visto"):
			queue_free()
			return
		if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(Juego.heroe) or Juego.en_pelea():
			return
		_t -= delta
		if _t > 0.0:
			return
		var k := 1.0 - Juego.heroe.global_position.distance_to(ENTRADA) / SE_OYE
		_dados = (_dados + 1) % 3
		_t = 0.62 if _dados else CADA
		if k <= 0.0:
			return
		Sonido.tocar("pico", 0.12 + k * k * 0.75, 0.03)
		Efectos.polvo(Vector3(55, 7.4, 50.5), 3, 0.5, 0.35, -2.0)


## Letrero de la entrada. Al verlo de cerca, el sitio queda marcado en el mapa.
class Senal extends Cosas.Letrero:
	func _process(_delta: float) -> void:
		if Partida.bandera("reto_visto"):
			set_process(false)
		elif Juego.modo == Juego.Modo.JUGANDO and is_instance_valid(Juego.heroe) and Juego.heroe.global_position.distance_to(global_position) < 6.0:
			Partida.marcar("reto_visto")
			Sonido.tocar("pagina")
			Juego.decir("El Paso del Vértigo, apuntado en el mapa", 3.0)
