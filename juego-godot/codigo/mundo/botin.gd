class_name Botin
extends Node3D
## Lo que suelta una criatura: salta, espera un momento y vuela hacia el héroe cuando está cerca.

var clase := "esencia"
var valor := 1
var _t := 0.0
var _vel := Vector3.ZERO


## Unas pocas piezas que entre todas suman "cuantas".
static func monedas(cuantas: int, donde: Vector3) -> void:
	var piezas := mini(cuantas, 6)
	for i in piezas:
		soltar("moneda", donde, cuantas / piezas + (1 if i < cuantas % piezas else 0))


static func soltar(que: String, donde: Vector3, vale := 1) -> void:
	if not is_instance_valid(Juego.zona):
		return
	var b := Botin.new()
	b.clase = que
	b.valor = vale
	Juego.zona.add_child(b)
	b.global_position = donde + Vector3.UP * 0.4
	b._vel = Vector3(Juego.uno_de(-1.6, 1.6), 4.0, Juego.uno_de(-1.6, 1.6))


func _ready() -> void:
	add_to_group(&"temporales")
	var f := Figura.new()
	f.dibujo = load("res://arte/objetos/%s.png" % clase)
	f.relieve = load("res://arte/objetos/%s_relieve.png" % clase)
	f.alto = 0.34 if clase == "moneda" else 0.55
	add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.8, 1.0) if not clase in ["hierro", "madera", "moneda"] else Color(1, 0.8, 0.6)
	l.light_energy = 0.8
	l.omni_range = 2.6
	l.position.y = 0.4
	add_child(l)


func _physics_process(delta: float) -> void:
	_t += delta
	var h := Juego.heroe
	if not is_instance_valid(h) or not h.vivo:
		return
	var d := h.global_position + Vector3.UP * 0.6 - global_position
	if _t > 0.55 and d.length() < 3.6 and Recursos.hueco(clase) > 0:
		global_position += d.normalized() * minf(d.length(), (4.0 + _t * 5.0) * delta)
		if d.length() < 0.6:
			Cosas.dar(clase, valor, global_position)
			queue_free()
		return
	_vel.y -= 16.0 * delta
	global_position += _vel * delta
	var y := Juego.suelo_en(global_position.x, global_position.z, global_position.y + 1.5) + 0.12
	if global_position.y < y:
		global_position.y = y
		_vel = Vector3.ZERO
