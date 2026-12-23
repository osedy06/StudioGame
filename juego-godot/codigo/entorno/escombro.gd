class_name Escombro
extends RigidBody3D
## Un trozo suelto con peso y choques. Puede ser un ladrillo o un pedazo grande de muro que se parte al caer.
## Si alguien lo lanza (la bestia o la espada del héroe), hace daño al primero que toque.

const MAXIMO := 140
const DENSIDAD := 1600.0

static var activos: Array[Escombro] = []

var lanzado_por: Node3D
var piezas: Array = []        ## ladrillos que lo forman, para poder partirlo: [AABB, fila]
var material: Material
var vida := 0.0
var _pasada := Vector3.ZERO   ## velocidad antes del choque
var _ya_golpeo := false


static func ladrillo(muro: EstructuraRompible, grupo: Array, velocidad: Vector3) -> Escombro:
	var lista := []
	for s: Vector3i in grupo:
		lista.append([muro.caja(s.x, s.y, s.z), s.y])
	return de_piezas(muro.get_parent(), muro.global_transform, lista, muro.material, velocidad)


static func de_piezas(padre: Node, marco: Transform3D, lista: Array, mat: Material, velocidad: Vector3) -> Escombro:
	var centro := Vector3.ZERO
	var volumen := 0.0
	for p: Array in lista:
		var v: float = p[0].size.x * p[0].size.y * p[0].size.z
		centro += p[0].get_center() * v
		volumen += v
	centro /= volumen
	var e := Escombro.new()
	e.piezas = []
	e.material = mat
	var m := Malla.new()
	var suelta := lista.size() == 1
	for p: Array in lista:
		var c: AABB = p[0]
		if suelta:
			c = c.grow(-0.018)
		e.piezas.append([AABB(c.position - centro, c.size), p[1]])
		EstructuraRompible.ladrillo_en_malla(m, c, p[1], centro)
		var forma := CollisionShape3D.new()
		var cubo := BoxShape3D.new()
		cubo.size = c.size
		forma.shape = cubo
		forma.position = c.get_center() - centro
		e.add_child(forma)
	var dibujo := MeshInstance3D.new()
	dibujo.mesh = m.terminar(mat)
	e.add_child(dibujo)
	e._preparar(padre, marco * Transform3D(Basis.IDENTITY, centro), volumen * DENSIDAD, velocidad)
	return e


## Trozo hecho con cualquier malla y caja (tablas, pedazos de dibujo, piedra que lanza la bestia).
static func de_malla(padre: Node, marco: Transform3D, malla: Mesh, tamano: Vector3, peso: float, velocidad: Vector3, mat: Material = null) -> Escombro:
	var e := Escombro.new()
	var dibujo := MeshInstance3D.new()
	dibujo.mesh = malla
	if mat:
		dibujo.material_override = mat
	e.add_child(dibujo)
	var forma := CollisionShape3D.new()
	var cubo := BoxShape3D.new()
	cubo.size = tamano
	forma.shape = cubo
	e.add_child(forma)
	e._preparar(padre, marco, peso, velocidad)
	return e


func _preparar(padre: Node, marco: Transform3D, peso: float, velocidad: Vector3) -> void:
	mass = maxf(1.0, peso)
	collision_layer = Capas.ESCOMBROS
	collision_mask = Capas.SUELO | Capas.SOLIDO | Capas.ROMPIBLE | Capas.HEROE | Capas.CRIATURA | Capas.ESCOMBROS | Capas.LIMITE | Capas.OBJETOS
	contact_monitor = true
	max_contacts_reported = 4
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.85
	physics_material_override.bounce = 0.12
	padre.add_child(self)
	global_transform = marco
	linear_velocity = velocidad
	var giro := 7.0 if piezas.size() < 4 else 1.0
	angular_velocity = Vector3(Juego.uno_de(-1, 1), Juego.uno_de(-1, 1), Juego.uno_de(-1, 1)) * giro
	if piezas.size() >= 4 and velocidad.length() > 0.5: # un pedazo grande vuelca hacia donde lo empujan
		angular_velocity = Vector3.UP.cross(velocidad.normalized()) * 1.6
	activos.append(self)
	while activos.size() > MAXIMO:
		var viejo: Escombro = activos.pop_front()
		if is_instance_valid(viejo):
			viejo.desaparecer()


func _physics_process(delta: float) -> void:
	vida += delta
	if global_position.y < -8.0:
		queue_free()
		return
	if _pasada.length() > 3.0 or lanzado_por:
		for cuerpo in get_colliding_bodies():
			_choca(cuerpo)
			if is_queued_for_deletion():
				return
	_pasada = linear_velocity
	if vida > 1.5 and sleeping:
		set_physics_process(false)


func _choca(cuerpo: Node) -> void:
	var fuerza := _pasada.length()
	var grande := piezas.size() >= 4
	if not _ya_golpeo and cuerpo != lanzado_por:
		if cuerpo is Criatura and (grande and fuerza > 2.5 or lanzado_por is Heroe):
			_ya_golpeo = true
			var pesado := mass > 150.0 # un ladrillo suelto molesta; una piedra o un trozo de muro tumba
			cuerpo.golpe_de_objeto(clampf(mass / 260.0, 1.5, 4.0) if pesado else 0.4, global_position, pesado)
			partir()
			return
		if cuerpo is Heroe and (grande and fuerza > 3.5 or lanzado_por is Criatura):
			_ya_golpeo = true
			cuerpo.recibir_golpe(global_position, 1.5)
			partir()
			return
	if fuerza > 4.0 and (grande or lanzado_por):
		partir()
	elif fuerza > 3.0 and mass > 15.0 and vida > 0.1:
		Sonido.tocar("piedra", clampf(fuerza / 14.0, 0.15, 0.7), 0.25)
		if fuerza > 6.0:
			Efectos.polvo(global_position, 2, 0.2, 0.35)
	if lanzado_por and not cuerpo is Escombro:
		if fuerza > 6.0 and cuerpo.has_method(&"romper_en"):
			cuerpo.romper_en(global_position, 0.7, _pasada * 0.4)
		lanzado_por = null
		_apagar()


## Un pedazo grande se rompe en ladrillos sueltos.
func partir() -> void:
	if is_queued_for_deletion():
		return
	Efectos.polvo(global_position, 8 + piezas.size() / 2, 0.8, 0.9)
	Efectos.grava(global_position, 10, 4.0)
	Sonido.tocar("derrumbe", 0.7 if piezas.size() >= 4 else 0.3)
	Juego.sacudir(minf(0.3, piezas.size() * 0.02))
	lanzado_por = null
	_apagar()
	if piezas.size() < 2:
		return
	for p: Array in piezas:
		var v := _pasada * 0.5 + Vector3(Juego.uno_de(-2, 2), Juego.uno_de(0, 2.5), Juego.uno_de(-2, 2))
		Escombro.de_piezas(get_parent(), global_transform, [p], material, v)
	quitar()


## La espada del héroe (o la garra) lo manda volando.
func lanzar(quien: Node3D, velocidad: Vector3) -> void:
	set_physics_process(true)
	sleeping = false
	lanzado_por = quien
	_ya_golpeo = false
	vida = 0.0
	linear_velocity = velocidad
	_pasada = velocidad


func desaparecer() -> void:
	var t := create_tween()
	collision_layer = 0
	for n in get_children():
		if n is MeshInstance3D:
			t.parallel().tween_property(n, "scale", Vector3.ONE * 0.01, 0.4)
	t.tween_callback(quitar)


func quitar() -> void:
	activos.erase(self)
	queue_free()


func _exit_tree() -> void:
	activos.erase(self)


static func limpiar() -> void:
	for e: Escombro in activos.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	activos.clear()


## Piedra que la bestia va a lanzar: brasas, luz y estela para seguirla con la vista en el aire.
func encender() -> void:
	var luz := OmniLight3D.new()
	luz.light_color = Color(1, 0.4, 0.12)
	luz.light_energy = 3.0
	luz.omni_range = 5.0
	luz.light_specular = 0.0
	add_child(luz)
	add_child(Efectos.estela_de_brasas())


## Al rojo: está a punto de salir.
func al_rojo() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.6, 0.45, 0.1, 0.6)
	for n in get_children():
		if n is MeshInstance3D:
			n.material_overlay = m


func _apagar() -> void:
	for n in get_children():
		if n is MeshInstance3D:
			n.material_overlay = null
		if n is OmniLight3D or n is CPUParticles3D:
			n.queue_free()
