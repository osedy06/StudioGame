class_name Muneco
extends Criatura
## Muñeco de práctica: aguanta todo, se balancea y enseña lo que hace cada golpe y lo que suma la serie.

signal tocado(dano: float)

const OLVIDA := 1.6                ## segundos sin tocarlo hasta que la cuenta vuelve a cero
const CIFRA := 10.0                ## se enseña en decenas: un golpe normal es 10

var _cuerpo := MeshInstance3D.new()
var _cuenta := Label3D.new()
var _suma := 0.0
var _golpes := 0
var _t := 9.0
var _vaiven := Vector3.ZERO
var _blanco := 0.0


func _ready() -> void:
	nombre = "Muñeco"
	radio = 0.4
	vida_maxima = 1.0
	vida = 1.0
	collision_layer = Capas.CRIATURA | Capas.SOLIDO # clavado al suelo: no se le atraviesa
	collision_mask = 0
	var f := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.35
	c.height = 1.6
	f.shape = c
	f.position.y = 0.8
	add_child(f)
	_cuerpo.mesh = Muebles.malla("muneco")
	add_child(_cuerpo)
	_rotulo(_cuenta, 56)
	_cuenta.position.y = 2.35
	add_child(_cuenta)


func _rotulo(l: Label3D, cuerpo: int) -> void:
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = cuerpo
	l.outline_size = 14
	l.pixel_size = 0.006
	l.modulate = Color(1, 0.88, 0.55)
	l.outline_modulate = Color(0.12, 0.07, 0.08)


func dura() -> bool:
	return false


func recibir_espada(dano: float, desde: Vector3) -> StringName:
	if _t > OLVIDA:
		_suma = 0.0
		_golpes = 0
	_t = 0.0
	_suma += dano
	_golpes += 1
	_blanco = 0.14
	_vaiven = ((global_position - desde) * Vector3(1, 0, 1)).normalized() * minf(0.5, 0.16 + dano * 0.06)
	_cuenta.text = "%d\n%s" % [roundi(_suma * CIFRA), "1 golpe" if _golpes == 1 else "%d golpes" % _golpes]
	_salta(roundi(dano * CIFRA), dano)
	tocado.emit(dano)
	return &"golpe"


func golpe_de_objeto(dano: float, desde: Vector3, _pesado := true) -> void:
	_vaiven = ((global_position - desde) * Vector3(1, 0, 1)).normalized() * minf(0.4, 0.1 + dano * 0.05)
	_t = 0.0 # se mece, pero en la cuenta solo entra la espada


## La cifra de este golpe, que sube y se va.
func _salta(n: int, dano: float) -> void:
	var l := Label3D.new()
	_rotulo(l, 40 + mini(40, int(dano * 8.0)))
	l.text = str(n)
	l.modulate = Color(1, 1, 1)
	add_child(l)
	l.position = Vector3(0.75 if _golpes % 2 else -0.75, 1.5, 0)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", 2.4, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


func _process(delta: float) -> void:
	_t += delta
	_blanco = maxf(0.0, _blanco - delta)
	_cuerpo.set_instance_shader_parameter(&"golpe", _blanco * 5.0)
	_cuenta.visible = _t < OLVIDA + 1.5 and _golpes > 0
	var k := exp(-3.5 * _t) * cos(_t * 13.0)
	_cuerpo.rotation = Vector3(_vaiven.z, 0, -_vaiven.x) * k
