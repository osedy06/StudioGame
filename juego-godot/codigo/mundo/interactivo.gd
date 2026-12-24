class_name Interactivo
extends Node3D
## Algo que se usa con la tecla de hablar: carteles, cofres, hogueras, piedras con mineral...

@export var radio := 1.9
@export var alcance_y := 1.8        ## diferencia de altura desde la que se llega con la mano
@export var accion := "Mirar"


func _enter_tree() -> void:
	add_to_group(&"interactivos")


## ¿Se puede usar ahora mismo desde ahí?
func disponible(quien: Node3D) -> bool:
	var d := quien.global_position - global_position
	return visible and Vector2(d.x, d.z).length() < radio and absf(d.y) < alcance_y


func usar() -> void:
	pass


func dibujar(ruta: String, alto: float, choque := 0.0, brillo := 0.0) -> Figura:
	var f := Figura.new()
	f.dibujo = load("res://arte/%s.png" % ruta)
	f.relieve = load("res://arte/%s_relieve.png" % ruta)
	f.alto = alto
	f.radio_choque = choque
	f.brillo = brillo
	add_child(f)
	return f
