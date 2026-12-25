class_name Zarza
extends Node3D
## Zarzas que cierran un camino. Cada vida crecen en otro sitio.

var ancho := 4.0


func _ready() -> void:
	var az := RandomNumberGenerator.new()
	az.seed = hash(position)
	for i in int(ancho * 3.0):
		var f := Figura.new()
		f.dibujo = load("res://arte/objetos/arbusto.png")
		f.relieve = load("res://arte/objetos/arbusto_relieve.png")
		f.alto = az.randf_range(1.5, 2.3)
		f.viento = 0.2
		f.rotation.y = -rotation.y # el dibujo mira a la cámara aunque la zarza cruce de lado
		add_child(f)
		f.position = Vector3((i + 0.5) / 3.0 - ancho / 2, -0.05, az.randf_range(-0.7, 0.7))
		f._malla.material_override.set_shader_parameter(&"color_golpe", Color(0.55, 0.05, 0.22))
		f._malla.material_override.set_shader_parameter(&"golpe", 0.5) # rojizas: que no se confundan con las matas del bosque
	var m := Malla.new() # una vara con púas a los lados; se repite inclinada de mil maneras
	m.caja(Vector3(-0.05, -0.2, -0.05), Vector3(0.05, 2.3, 0.05), Vector2(1.5, 0.27))
	for i in 7:
		var y := 0.25 + i * 0.3
		var lado := 1.0 if i % 2 else -1.0
		m.caja(Vector3(minf(0.0, lado * 0.17), y, -0.025), Vector3(maxf(0.0, lado * 0.17), y + 0.05, 0.025), Vector2(1.5, 0.27))
	var espino: ShaderMaterial = load("res://materiales/tabla.tres").duplicate()
	espino.set_shader_parameter(&"tinte", Color(0.5, 0.2, 0.26))
	var vara := m.terminar(espino)
	for i in int(ancho * 5.0):
		var mi := MeshInstance3D.new()
		mi.mesh = vara
		var lado := 1.0 if i % 2 else -1.0
		mi.position = Vector3(az.randf_range(-ancho / 2, ancho / 2), 0.0, lado * az.randf_range(0.4, 1.0))
		mi.rotation = Vector3(lado * az.randf_range(-0.35, 0.1), az.randf_range(-0.6, 0.6), az.randf_range(-1.0, 1.0))
		add_child(mi)
	var s := StaticBody3D.new()
	s.collision_layer = Capas.SOLIDO
	s.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(ancho, 4, 1.4)
	c.shape = b
	c.position.y = 2
	s.add_child(c)
	add_child(s)
	var mirar := Mirar.new()
	mirar.ancho = ancho
	add_child(mirar)


## Lo que dice el héroe al mirarlas, a todo lo largo y por los dos lados.
class Mirar extends Interactivo:
	var ancho := 4.0

	func disponible(quien: Node3D) -> bool:
		var d := to_local(quien.global_position)
		return is_visible_in_tree() and absf(d.x) < ancho / 2 and absf(d.z) < 2.0 and absf(d.y) < alcance_y

	func usar() -> void:
		Juego.conversar("Zarzas", ["Espinas largas como dedos. La espada no les hace nada.", "El camino sigue detrás. Tendrás que buscar otro para llegar."])
