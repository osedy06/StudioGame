class_name Plazoleta
extends Node3D
## El adorno de una plaza redonda: cercos de piedra en el suelo, radios y cuatro arriates curvos en las diagonales.
## Los caminos entran por los cuatro lados. El punto del nodo es el centro, a ras de suelo.

const TROZOS := 72                       ## caras de cada cerco
const ALTO_ARRIATE := 0.42

var radio := 11.0
var arriate := Vector2(7.7, 9.1)         ## radio de dentro y de fuera de los arriates
var abre := deg_to_rad(21.0)             ## lo que ocupa cada arriate a cada lado de su diagonal


func _ready() -> void:
	var m := ArrayMesh.new()
	var borde := Malla.new()
	for c: Vector2 in [Vector2(radio - 0.55, radio), Vector2(5.6, 6.0), Vector2(1.9, 2.4)]:
		_cerco(borde, c.x, c.y, 0.0, TAU, 0.05)
	for i in 8:
		_radio(borde, i * TAU / 8 + TAU / 16, 2.4, 5.6)
	borde.terminar(load("res://materiales/borde.tres"), m)
	var muro := Malla.new()
	var remate := Malla.new()
	for i in 4:
		var medio := (i + 0.5) * PI / 2
		var a := medio - abre
		var b := medio + abre
		_cerco(muro, arriate.x, arriate.y, a, b, ALTO_ARRIATE - 0.02, true)
		_cerco(remate, arriate.x - 0.05, arriate.x + 0.22, a, b, ALTO_ARRIATE)
		_cerco(remate, arriate.y - 0.22, arriate.y + 0.05, a, b, ALTO_ARRIATE)
		_choque(a, b)
	muro.terminar(load("res://materiales/muro.tres"), m)
	remate.terminar(load("res://materiales/borde.tres"), m)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	add_child(mi)


## Dónde plantar en los arriates: puntos en metros respecto al centro, a la altura de la tierra.
func huecos(paso := 0.62) -> Array[Vector3]:
	var r: Array[Vector3] = []
	var medio := (arriate.x + arriate.y) / 2
	var cuantos := int(abre * 2 * medio / paso)
	for i in 4:
		for k in cuantos:
			var g := (i + 0.5) * PI / 2 - abre + (k + 0.5) * abre * 2 / cuantos
			r.append(Vector3(sin(g) * medio, ALTO_ARRIATE - 0.06, cos(g) * medio))
	return r


static func _p(g: float, r: float, y: float) -> Vector3:
	return Vector3(sin(g) * r, y, cos(g) * r)


## Un trozo de anillo: la tapa y sus dos cantos; con "cierra", también los extremos.
func _cerco(m: Malla, dentro: float, fuera: float, de: float, a: float, alto: float, cierra := false) -> void:
	var n := maxi(1, int(TROZOS * (a - de) / TAU))
	for i in n:
		var g := lerpf(de, a, i / float(n))
		var h := lerpf(de, a, (i + 1) / float(n))
		var u := g * fuera / 2.818
		var v := h * fuera / 2.818
		m.cara(_p(g, fuera, alto), _p(h, fuera, alto), _p(h, dentro, alto), _p(g, dentro, alto), u, 1, v, 0)
		m.cara(_p(g, fuera, 0), _p(h, fuera, 0), _p(h, fuera, alto), _p(g, fuera, alto), u, alto / 1.5, v, 0)
		m.cara(_p(h, dentro, 0), _p(g, dentro, 0), _p(g, dentro, alto), _p(h, dentro, alto), v, alto / 1.5, u, 0)
	if cierra:
		var t := (fuera - dentro) / 2.818
		m.cara(_p(de, dentro, 0), _p(de, fuera, 0), _p(de, fuera, alto), _p(de, dentro, alto), 0, alto / 1.5, t, 0)
		m.cara(_p(a, fuera, 0), _p(a, dentro, 0), _p(a, dentro, alto), _p(a, fuera, alto), 0, alto / 1.5, t, 0)


func _radio(m: Malla, g: float, de: float, a: float) -> void:
	var l := Vector3(cos(g), 0, -sin(g)) * 0.14
	var p := _p(g, de, 0.045)
	var q := _p(g, a, 0.045)
	m.cara(q - l, q + l, p + l, p - l, 0, 1, 0.1, 0)


func _choque(de: float, a: float) -> void:
	var s := StaticBody3D.new()
	s.collision_layer = Capas.SOLIDO
	s.collision_mask = 0
	var trozos := 5
	var medio := (arriate.x + arriate.y) / 2
	for i in trozos:
		var g := lerpf(de, a, (i + 0.5) / trozos)
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3((a - de) / trozos * medio * 1.05, 1.0, arriate.y - arriate.x)
		f.shape = b
		f.position = _p(g, medio, 0.5)
		f.rotation.y = g
		s.add_child(f)
	add_child(s)
