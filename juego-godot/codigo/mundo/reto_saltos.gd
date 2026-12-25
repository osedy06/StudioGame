class_name RetoSaltos
extends Node3D
## El Paso del Vértigo: la prueba del Caballero del Espejo. Saltos sobre un foso, con rocas, troncos y tablas que ceden; al otro
## lado está el farol. Se pasa con el salto de siempre: aquí el dash y el segundo salto no valen, y así cuesta igual a todos.
## Caerse o recibir un golpe quita un corazón, nunca el último: con uno solo se vuelve a la entrada. Solo hay un descanso, a la
## mitad, con una cuerda para dejarlo. El nodo va en el origen de la zona: las medidas son del mundo.

const SITIO := Rect2(57, 55, 41, 7)              ## el foso y el saliente del final
const SIN_AIRE := Rect2(53, 52, 45, 10)          ## donde no valen el dash ni el segundo salto
const ENTRADA := Vector3(55.6, 4.2, 58.5)

var descansos: Array[Dictionary] = []            ## {caja, punto}: donde no cae nada y desde donde se repite
var pasos: Array[Node3D] = []                    ## lo que se pisa, en orden, para la prueba automática
var rocas: Array[Roca] = []
var troncos: Array[Tronco] = []
var caidas := 0
var _zona: ZonaCueva
var _desde := ENTRADA
var _perdona := 0.0
var _vuelve := false
var _quitado: Array[String] = []


static func nuevo(z: ZonaCueva) -> RetoSaltos:
	var r := RetoSaltos.new()
	r._zona = z
	return r


func _ready() -> void:
	_descanso(Rect2(53, 55, 4, 7), ENTRADA, false)
	add_child(Picador.new())
	var p1 := _pilar(59.9, 4.2, 58.5, 1.0, 1.1)
	pasos.append_array([p1, _tabla(63.4, 4.5, 57.7), _tabla(66.8, 4.8, 59.0)])
	var p4 := _pilar(70.4, 4.5, 58.0, 1.0, 1.1)
	pasos.append_array([p4, _pilar(74.3, 4.5, 58.5, 1.8, 2.4)])
	_descanso(Rect2(73.4, 57.3, 1.8, 2.4), Vector3(74.2, 4.5, 58.5))
	var m := _montacargas(Vector3(78.6, 4.5, 58.5), Vector3(1.1, 0, 0), Vector3(1.2, 0.3, 3.2), AjustesReto.leer().vaiven)
	var alza := _montacargas(Vector3(86.45, 5.2, 58.3), Vector3(0, 0.9, 0), Vector3(1.1, 0.3, 1.3), AjustesReto.leer().sube_y_baja)
	var p9 := _pilar(89.9, 5.8, 58.8, 1.0, 1.1)
	pasos.append_array([m, _tabla(83.2, 4.8, 57.8), alza, p9, _tabla(93.2, 5.5, 58.0)])
	_descanso(Rect2(96, 55, 2, 7), Vector3(96.6, 4.8, 58.5))
	_roca(p1, 0.0)
	_roca(p4, 1.1)
	_roca(m, 0.4, 0.75)
	_roca(p9, 1.7)
	_tronco(2, 65.1, 5.7, 0.0)
	_tronco(4, 72.15, 5.4, 0.7)
	_tronco(6, 81.5, 5.6, 1.3)
	_tronco(8, 88.2, 6.6, 0.4)
	_tronco(10, 94.85, 6.2, 1.0)


func _tabla(x: float, y: float, z: float) -> Tabla:
	var t := Tabla.new()
	t.position = Vector3(x, y, z)
	add_child(t)
	return t


func _montacargas(p: Vector3, va: Vector3, tam: Vector3, tarda: float) -> Montacargas:
	var m := Montacargas.new()
	m.position = p
	m.va = va
	m.tam = tam
	m.tarda = tarda
	add_child(m)
	return m


## Tronco que barre el hueco de antes del paso "antes_de".
func _tronco(antes_de: int, x: float, y: float, fase: float) -> void:
	var t := Tronco.new()
	t.reto = self
	t.antes_de = antes_de
	t.t = fase
	t.position = Vector3(x, y, 58.3)
	add_child(t)
	troncos.append(t)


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
	_sin_ayudas(SIN_AIRE.has_point(Vector2(p.x, p.z)))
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


## Dentro, solo el salto de siempre. Al salir vuelve todo.
func _sin_ayudas(si: bool) -> void:
	if si and _quitado.is_empty():
		for q: String in ["dash", "doble"]:
			if Partida.sabe(StringName(q)):
				Partida.robado[q] = true
				_quitado.append(q)
		if not _quitado.is_empty():
			Juego.decir("El aire de aquí no sostiene a nadie. Solo te queda tu salto.", 4.0)
	elif not si and not _quitado.is_empty():
		_devolver()


func _devolver() -> void:
	for q in _quitado:
		Partida.robado.erase(q)
	_quitado.clear()


func _exit_tree() -> void:
	_devolver()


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


func golpe(h: Heroe, desde: Vector3) -> void:
	if h.corazones <= 1 and h.invulnerable <= 0.0 and h.esquivando <= 0.0: # no mata: lo devuelve a la entrada
		Sonido.tocar("dano")
		_sin_fuerzas()
		_volver(ENTRADA)
	elif h.recibir_golpe(desde) == &"golpe": # lo que viene justo de arriba no empuja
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
		return AjustesReto.leer().roca_cada - t

	func _physics_process(delta: float) -> void:
		var h := Juego.heroe
		if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h):
			return
		if not reto.dentro(h.global_position) and not _avisada and h.global_position.distance_to(sobre.global_position) > 14.0:
			return
		var a := AjustesReto.leer()
		t += delta
		var queda := a.roca_cada - t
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
			reto.golpe(h, h.global_position)


## Tablas viejas: crujen al pisarlas, tiemblan y caen. Al rato vuelve a haber otras.
class Tabla extends AnimatableBody3D:
	const LADO := 1.0
	var _t := -1.0
	var _dibujo := MeshInstance3D.new()
	var _forma := CollisionShape3D.new()

	func _ready() -> void:
		collision_layer = Capas.SUELO
		collision_mask = 0
		var m := Malla.new()
		var n := 3
		for i in n:
			var x := -LADO / 2 + i * LADO / n
			m.caja(Vector3(x + 0.02, -0.14, -LADO / 2), Vector3(x + LADO / n - 0.02, 0, LADO / 2), Vector2(1.5, 0.27))
		for z: float in [-0.32, 0.32]:
			m.caja(Vector3(-LADO / 2 - 0.08, -0.28, z - 0.09), Vector3(LADO / 2 + 0.08, -0.14, z + 0.09), Vector2(1.5, 0.27))
		for z: float in [-0.32, 0.32]: # cuerdas hasta el techo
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


## Plataforma colgada que va y viene, de lado o de arriba abajo. La ancha es honda: cuando cae una roca en una mitad, la otra
## queda libre.
class Montacargas extends AnimatableBody3D:
	var tam := Vector3(1.4, 0.3, 3.2)
	var va := Vector3.RIGHT          ## cuánto se aparta de su sitio a cada lado
	var tarda := 4.0
	var _t := 0.0
	var _casa := Vector3.ZERO

	func _ready() -> void:
		_casa = position
		collision_layer = Capas.SUELO
		collision_mask = 0
		var m := Malla.new()
		m.caja(Vector3(-tam.x / 2, -tam.y, -tam.z / 2), Vector3(tam.x / 2, 0, tam.z / 2), Vector2(1.5, 0.27))
		for z: float in [-tam.z / 2 + 0.06, tam.z / 2 - 0.06]:
			for x: float in [-tam.x / 2 + 0.06, tam.x / 2 - 0.06]:
				m.caja(Vector3(x - 0.035, 0, z - 0.035), Vector3(x + 0.035, 9.0, z + 0.035), Vector2(1.5, 0.27))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
		add_child(mi)
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = tam
		c.shape = b
		c.position.y = -tam.y / 2
		add_child(c)

	## Dónde estará dentro de tantos segundos.
	func sitio(dentro_de := 0.0) -> Vector3:
		return _casa - va * cos((_t + dentro_de) * TAU / tarda)

	func _physics_process(delta: float) -> void:
		if Juego.modo != Juego.Modo.JUGANDO:
			return
		_t += delta
		position = sitio()


## Tronco colgado que barre un hueco de lado a lado, siempre al mismo compás. Su sombra corre por debajo.
class Tronco extends Node3D:
	const LARGO := 5.5
	const ABRE := 0.42               ## radianes a cada lado
	var reto: RetoSaltos
	var antes_de := 0
	var t := 0.0
	var _brazo := Node3D.new()
	var _paso := false

	func _ready() -> void:
		_brazo.position.y = LARGO
		add_child(_brazo)
		var m := Malla.new()
		m.caja(Vector3(-0.4, -LARGO - 0.38, -0.55), Vector3(0.4, -LARGO + 0.38, 0.55), Vector2(1.5, 0.27))
		for x: float in [-0.28, 0.28]:
			m.caja(Vector3(x - 0.03, -LARGO + 0.38, -0.03), Vector3(x + 0.03, 4.0, 0.03), Vector2(1.5, 0.27))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
		_brazo.add_child(mi)
		var h := Malla.new() # aros de hierro, para que se distinga de lo que se pisa
		for z: float in [-0.42, 0.42]:
			h.caja(Vector3(-0.44, -LARGO - 0.42, z - 0.07), Vector3(0.44, -LARGO + 0.42, z + 0.07), Vector2.ONE)
		var aro := MeshInstance3D.new()
		aro.mesh = h.terminar(Piezas.brillante(Color(0.75, 0.2, 0.08), 0.5))
		_brazo.add_child(aro)

	func _angulo(dentro_de := 0.0) -> float:
		return ABRE * sin((t + dentro_de) * TAU / AjustesReto.leer().tronco_periodo)

	## Dónde estará el centro del tronco dentro de tantos segundos.
	func sitio(dentro_de := 0.0) -> Vector3:
		var a := _angulo(dentro_de)
		return global_position + Vector3(0, LARGO * (1.0 - cos(a)), -LARGO * sin(a))

	func _physics_process(delta: float) -> void:
		var h := Juego.heroe
		if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h):
			return
		t += delta
		_brazo.rotation.x = _angulo()
		var p := sitio()
		var medio := absf(p.z - global_position.z) < 0.7
		if medio and not _paso:
			Sonido.en("espada", p, 0.35, 12.0, 0.2)
		_paso = medio
		var d := h.global_position + Vector3.UP * 0.8 - p
		if h.vivo and absf(d.x) < 0.7 and Vector2(d.y * 0.8, d.z).length() < AjustesReto.leer().tronco_radio:
			reto.golpe(h, p)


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
