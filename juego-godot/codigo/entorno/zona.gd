class_name Zona
extends Node3D
## Base de cualquier zona del mundo (plaza, bosque, mina...). Cada zona es una escena propia en escenas/zonas/.

@export var nombre := "Zona"
## Por dónde se puede andar: x, z de la esquina y tamaño, en metros.
@export var limites := Rect2(-14.4, -9.2, 28.8, 20.8)
@export var altura_pared := 12.0


func _enter_tree() -> void:
	Juego.zona = self


func _ready() -> void:
	var m := limites
	var c := m.get_center()
	for q: Array in [[Vector3(m.position.x - 0.5, 0, c.y), Vector3(1, 0, m.size.y + 2)], [Vector3(m.end.x + 0.5, 0, c.y), Vector3(1, 0, m.size.y + 2)],
			[Vector3(c.x, 0, m.position.y - 0.5), Vector3(m.size.x + 2, 0, 1)], [Vector3(c.x, 0, m.end.y + 0.5), Vector3(m.size.x + 2, 0, 1)]]:
		var pared := StaticBody3D.new()
		pared.collision_layer = Capas.LIMITE
		pared.collision_mask = 0
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = q[1] + Vector3.UP * altura_pared
		forma.shape = caja
		pared.add_child(forma)
		pared.position = q[0] + Vector3.UP * altura_pared / 2
		add_child(pared)


## Lleva un punto dentro de los límites, con margen.
func dentro(p: Vector3, margen := 0.0) -> Vector3:
	var m := limites.grow(-margen)
	return Vector3(clampf(p.x, m.position.x, m.end.x), p.y, clampf(p.z, m.position.y, m.end.y))


## Adónde se vuelve tras caer al agua: el último sitio firme, salvo que ya no lo sea.
func vuelta(segura: Transform3D) -> Transform3D:
	return segura


## Qué pieza suena aquí (carpeta musica/). Vacío: ninguna.
func musica() -> String:
	return ""


## A qué suena pisar aquí: tierra, hierba, piedra o barro.
func pisada() -> String:
	return "tierra"


## Deja la zona como al principio: muros, barriles, criaturas, vecinos y héroe.
func reponer() -> void:
	Efectos.limpiar()
	for n in get_tree().get_nodes_in_group(&"reponibles"):
		if is_ancestor_of(n):
			n.reponer()
	for n in find_children("*", "Criatura", true, false):
		n.reponer()
	if Juego.heroe:
		Juego.heroe.reponer()
