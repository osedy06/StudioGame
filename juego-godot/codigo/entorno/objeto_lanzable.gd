class_name ObjetoLanzable
extends RigidBody3D
## Barril o caja. Un espadazo lo manda volando: si le da a la criatura, le rompe la guardia.

@export var aguanta_vuelo := true   ## barril: sale despedido; caja: se abre al primer golpe
@export var guarda_corazon := false
@export var material_tabla: Material
@export var tablas := 9

var roto := false
var lanzado_por: Node3D
var _inicio: Transform3D
var _pasada := Vector3.ZERO
var _vuela := 0.0              ## tiempo desde que salió despedido


func _ready() -> void:
	_inicio = global_transform
	collision_layer = Capas.OBJETOS
	collision_mask = Capas.SUELO | Capas.SOLIDO | Capas.ROMPIBLE | Capas.HEROE | Capas.CRIATURA | Capas.ESCOMBROS | Capas.LIMITE | Capas.OBJETOS
	contact_monitor = true
	max_contacts_reported = 4
	add_to_group(&"reponibles")
	add_to_group(&"lanzables")


func _physics_process(delta: float) -> void:
	if roto:
		return
	_vuela += delta
	if lanzado_por or _pasada.length() > 7.0:
		for c in get_colliding_bodies():
			if c == lanzado_por or _vuela < 0.15 and not c is Criatura: # al despegar aún roza el suelo
				continue
			if c is Criatura and lanzado_por is Heroe:
				c.golpe_de_objeto(2.0, global_position)
			if _pasada.length() > 5.0:
				if c.has_method(&"romper_en"):
					c.romper_en(global_position, 0.75, _pasada * 0.4)
				_romper(_pasada * 0.3)
				return
		if _pasada.length() < 1.5:
			lanzado_por = null
	_pasada = linear_velocity


func lanzar(quien: Node3D, velocidad: Vector3) -> void:
	if not aguanta_vuelo:
		_romper(velocidad * 0.35)
		return
	lanzado_por = quien
	_vuela = 0.0
	linear_velocity = velocidad
	_pasada = velocidad
	angular_velocity = Vector3.UP.cross(velocidad.normalized()) * 11.0
	Sonido.tocar("madera", 0.6)


func romper_en(_punto: Vector3, _radio: float, empuje: Vector3) -> int:
	if roto:
		return 0
	_romper(empuje * 0.6)
	return 1


func _romper(empuje: Vector3) -> void:
	roto = true
	lanzado_por = null
	visible = false
	set_deferred(&"freeze", true)
	collision_layer = 0
	collision_mask = 0
	Efectos.tablas(get_parent(), global_position + Vector3.UP * 0.1, tablas, material_tabla, empuje)
	Efectos.polvo(global_position, 6, 0.5, 0.6)
	Sonido.tocar("madera")
	if guarda_corazon:
		Efectos.corazon(global_position)


func reponer() -> void:
	roto = false
	visible = true
	lanzado_por = null
	_pasada = Vector3.ZERO
	_vuela = 0.0
	# Se coloca quieto y congelado, y se suelta después: si no, la física cree que ha llegado volando.
	freeze = true
	global_transform = _inicio
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_layer = Capas.OBJETOS
	collision_mask = Capas.SUELO | Capas.SOLIDO | Capas.ROMPIBLE | Capas.HEROE | Capas.CRIATURA | Capas.ESCOMBROS | Capas.LIMITE | Capas.OBJETOS
	_soltar.call_deferred()


func _soltar() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not roto:
		linear_velocity = Vector3.ZERO
		freeze = false
