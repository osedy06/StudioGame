@tool
class_name Bloque
extends StaticBody3D
## Un bloque de terreno: plataforma, terraza, losa o pretil. Cambia "tamano" en el Inspector y se rehace solo.
## El punto del nodo es el centro de la cara de ARRIBA: su altura es la altura a la que se pisa.

@export var tamano := Vector3(2, 1, 2): set = _poner_tamano
@export var material_lado: Material: set = _poner_lado
@export var tile_lado := Vector2(2.818, 1.523): set = _poner_tile
@export var material_arriba: Material: set = _poner_arriba
@export var tile_arriba := Vector2(2.818, 0.4545)
## Remate de piedra clara alrededor del borde de arriba (0 = sin remate).
@export var remate := 0.0: set = _poner_remate
@export var material_remate: Material

var _malla: MeshInstance3D
var _forma: CollisionShape3D


func _ready() -> void:
	collision_layer = Capas.SUELO
	collision_mask = 0
	_malla = MeshInstance3D.new()
	add_child(_malla, false, Node.INTERNAL_MODE_BACK)
	_forma = CollisionShape3D.new()
	add_child(_forma, false, Node.INTERNAL_MODE_BACK)
	rehacer()


func rehacer() -> void:
	if not _malla:
		return
	var p0 := Vector3(-tamano.x / 2, -tamano.y, -tamano.z / 2)
	var p1 := Vector3(tamano.x / 2, 0, tamano.z / 2)
	var lado := Malla.new()
	lado.paredes(p0, p1, tile_lado)
	var m := lado.terminar(material_lado)
	var arriba := Malla.new()
	arriba.tapa(p0, p1, 0.0, tile_arriba)
	arriba.terminar(material_arriba, m)
	if remate > 0.0:
		var borde := Malla.new()
		var o := Vector3(0.08, 0, 0.08)
		borde.paredes(Vector3(p0.x, -remate, p0.z) - o, Vector3(p1.x, 0.03, p1.z) + o, Vector2(2.818, 0.4318))
		borde.terminar(material_remate if material_remate else material_lado, m)
		var cinta := Malla.new()
		var a := minf(0.42, tamano.z / 2)
		cinta.tapa(Vector3(p0.x - 0.08, 0, p1.z - a), Vector3(p1.x + 0.08, 0, p1.z + 0.08), 0.03, Vector2(2.818, 0.4545))
		cinta.tapa(Vector3(p0.x - 0.08, 0, p0.z - 0.08), Vector3(p1.x + 0.08, 0, p0.z + a), 0.03, Vector2(2.818, 0.4545))
		cinta.terminar(material_remate if material_remate else material_lado, m)
	_malla.mesh = m
	var caja := BoxShape3D.new()
	caja.size = tamano
	_forma.shape = caja
	_forma.position = Vector3(0, -tamano.y / 2, 0)


func _poner_tamano(v: Vector3) -> void:
	tamano = v.max(Vector3.ONE * 0.05)
	rehacer()


func _poner_lado(v: Material) -> void:
	material_lado = v
	rehacer()


func _poner_tile(v: Vector2) -> void:
	tile_lado = v
	rehacer()


func _poner_arriba(v: Material) -> void:
	material_arriba = v
	rehacer()


func _poner_remate(v: float) -> void:
	remate = v
	rehacer()
