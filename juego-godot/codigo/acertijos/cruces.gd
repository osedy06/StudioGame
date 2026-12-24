class_name Cruces
extends Node3D
## Un cruce que se repite. Tres salidas llevan otra vez a él: solo una avanza. El aire entra por una boca y se va por otra;
## la buena es por donde entra, porque el aire viene de fuera. Los cuencos encendidos dicen cuánto se lleva andado.
## El nodo va en el centro del cruce. Aviso: aquí se ve la solución.

signal acabado

var medio := Vector2(8, 7)            ## del centro a las paredes
var fondo := 5.0                      ## cuánto hay que meterse en una boca para cruzar
var paso := 0
var _d := []
var _cuencos: Array[Piezas.Cuenco] = []
var _entra: CPUParticles3D
var _sale: CPUParticles3D
var _espera := 0.0


func _ready() -> void:
	_d = Enigmas.cruces(Partida.vida)
	for i in _d.size() - 1:
		var c := Piezas.Cuenco.new()
		c.position = Vector3((-1 if i % 2 == 0 else 1) * (medio.x - 1.3), 0, (-1 if i < 2 else 1) * (medio.y - 1.3))
		add_child(c)
		_cuencos.append(c)
	_entra = _aire()
	_sale = _aire()
	_poner()


func _aire() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.85, 0.92, 1.0)
	q.material = m
	p.mesh = q
	p.amount = 46
	p.gravity = Vector3.ZERO
	p.spread = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.y = 1.0
	add_child(p)
	return p


func boca(d: Vector2i, mas := 0.0) -> Vector3:
	return Vector3(d.x * (medio.x + mas), 0, d.y * (medio.y + mas))


func _poner() -> void:
	for i in _cuencos.size():
		_cuencos[i].poner(i < paso)
	var v := AjustesAcertijos.leer().viento
	for q: Array in [[_entra, _d[paso][0], -1.0], [_sale, _d[paso][1], 1.0]]:
		var p: CPUParticles3D = q[0]
		var d := Vector3(q[1].x, 0, q[1].y)
		var largo := boca(q[1], 3.0).length()
		p.position = (boca(q[1], 3.0) if q[2] < 0.0 else Vector3.ZERO) + Vector3.UP
		p.direction = d * q[2]
		p.emission_box_extents = Vector3(1.4, 0.7, 1.4)
		p.initial_velocity_min = v * 0.8
		p.initial_velocity_max = v * 1.2
		p.lifetime = largo / v
		p.preprocess = p.lifetime
		p.restart()


## ¿En qué boca está metido? Cero si en ninguna.
func _en_boca(q: Vector3) -> Vector2i:
	for d in Enigmas.SALIDAS:
		var lejos := q.x * d.x + q.z * d.y
		var lado := absf(q.x * d.y) + absf(q.z * d.x)
		var dentro := lejos - (absf(d.x) * medio.x + absf(d.y) * medio.y)
		if lado < 2.5 and dentro > fondo and dentro < fondo + 4.0:
			return d
	return Vector2i.ZERO


func _physics_process(delta: float) -> void:
	_espera -= delta
	var h := Juego.heroe
	if not is_instance_valid(h) or Juego.modo != Juego.Modo.JUGANDO or _espera > 0.0:
		return
	var q := to_local(h.global_position)
	if paso > 0 and q.z > medio.y + 4.0 and absf(q.x) < 3.0: # se ha marchado por donde vino
		paso = 0
		_poner()
	var d := _en_boca(q)
	if d == Vector2i.ZERO:
		return
	_espera = 1.0
	if d != _d[paso][0]:
		paso = 0
		_cruzar(Enigmas.S)
		return
	if paso + 1 >= _d.size():
		paso = 0
		Piezas.resolver("cruces")
		acabado.emit()
		get_tree().create_timer(0.6).timeout.connect(_poner)
		return
	paso += 1
	_cruzar(-d)


## Todo se oscurece un momento y se aparece por la boca contraria.
func _cruzar(por: Vector2i) -> void:
	var hacia := -por
	Juego.cruzar.emit(Transform3D(Basis(Vector3.UP, atan2(hacia.x, hacia.y)), to_global(boca(por, -0.5 if por == Enigmas.S else 1.0)) + Vector3.UP * 0.05))
	get_tree().create_timer(0.25).timeout.connect(_poner)
