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
		f._malla.material_override.set_shader_parameter(&"golpe", 0.22)
	var m := Malla.new()
	for i in int(ancho * 5.0): # espinas gruesas que se cruzan
		var x := az.randf_range(-ancho / 2, ancho / 2)
		var z := az.randf_range(-0.8, 0.9)
		var y := az.randf_range(0.2, 1.5)
		m.caja(Vector3(x - az.randf_range(0.3, 0.8), y, z - 0.05), Vector3(x + az.randf_range(0.3, 0.8), y + 0.09, z + 0.05), Vector2(1.5, 0.27))
		m.caja(Vector3(x - 0.05, 0, z - 0.05), Vector3(x + 0.05, y, z + 0.05), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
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
