class_name Susurro
extends Node3D
## Alguien que solo se deja notar una vez en cada territorio: se acerca por la espalda, cuenta la historia de un objeto del que
## nadie habla y se deshace. Lo que dice queda en el cuaderno.

const CERCA := 6.5
var id := ""
var paginas: PackedStringArray = []
var _s: Sprite3D
var _t := 0.0


static func nuevo(quien: String, que: PackedStringArray) -> Susurro:
	var s := Susurro.new()
	s.id = "susurro_" + quien
	s.paginas = que
	return s


func _ready() -> void:
	if Partida.bandera(id):
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	if _s:
		_s.position.y = 1.15 + sin(_t * 1.9) * 0.08
		_s.rotation.z = sin(_t * 1.3) * 0.04
		return
	var h := Juego.heroe
	if Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h) or not h.vivo or h.global_position.distance_to(global_position) > CERCA:
		return
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		if c.despierta() and c.global_position.distance_to(h.global_position) < 14.0:
			return
	_venir(h)


func _venir(h: Heroe) -> void:
	Partida.marcar(id)
	_s = Sprite3D.new()
	_s.texture = load("res://arte/vecinos/capa.png")
	_s.pixel_size = 1.9 / _s.texture.get_height()
	_s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_s.modulate = Color(0.9, 1.15, 1.6, 0.0)
	add_child(_s)
	var detras := -h.adelante() * Vector3(1, 0, 1)
	var lado := detras.rotated(Vector3.UP, 0.7).normalized()
	global_position = h.global_position + lado * 4.0
	Sonido.tocar("reina_aire", 0.45)
	var t := create_tween().set_parallel()
	t.tween_property(_s, "modulate:a", 0.75, 0.9)
	t.tween_method(func(k: float) -> void:
		if is_instance_valid(h):
			global_position = h.global_position + lado * lerpf(4.0, 1.15, k), 0.0, 1.0, 1.5).set_trans(Tween.TRANS_SINE)
	t.chain().tween_callback(_hablar)


func _hablar() -> void:
	if Juego.modo != Juego.Modo.JUGANDO: # justo ahora hay otra cosa abierta: espera
		get_tree().create_timer(0.5).timeout.connect(_hablar)
		return
	Juego.conversar("Un susurro a tu espalda", paginas, null, _irse)


func _irse() -> void:
	Efectos.polvo(global_position + Vector3.UP, 20, 0.6, 0.6, 2.0, Color(0.5, 0.65, 0.9))
	var t := create_tween()
	t.tween_property(_s, "modulate:a", 0.0, 0.7)
	t.tween_callback(queue_free)
