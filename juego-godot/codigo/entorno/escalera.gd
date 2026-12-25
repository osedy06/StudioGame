@tool
class_name Escalera
extends Node3D
## Escalera de piedra. El nodo se pone al pie de la escalera; sube hacia -Z (hacia el fondo).

const SOBRE := 0.012  ## lo que asoma cada peldaño: si queda a ras del terreno, parpadean

@export var ancho := 6.0: set = _poner_ancho
@export var alto := 2.4: set = _poner_alto
@export var escalones := 9: set = _poner_escalones
@export var huella := 0.52: set = _poner_huella
@export var material_lado: Material
@export var material_arriba: Material


func _ready() -> void:
	rehacer()


func rehacer() -> void:
	if not is_node_ready():
		return
	for n in get_children(true):
		if n is Bloque:
			n.queue_free()
	var sube := alto / escalones
	for i in escalones:
		var fondo := (escalones - i) * huella
		var b := Bloque.new()
		b.tamano = Vector3(ancho, sube + (SOBRE if i == 0 else 0.0), fondo) # justo hasta el de abajo: si se montan, los dos cantos parpadean
		b.tile_lado = Vector2(2.818, 0.4318)
		b.material_lado = material_lado
		b.material_arriba = material_arriba
		b.position = Vector3(0, (i + 1) * sube + SOBRE, -escalones * huella + fondo / 2)
		add_child(b, false, Node.INTERNAL_MODE_BACK)


func _poner_ancho(v: float) -> void:
	ancho = v
	rehacer()


func _poner_alto(v: float) -> void:
	alto = v
	rehacer()


func _poner_escalones(v: int) -> void:
	escalones = maxi(1, v)
	rehacer()


func _poner_huella(v: float) -> void:
	huella = v
	rehacer()
