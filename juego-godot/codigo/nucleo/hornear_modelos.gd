extends SceneTree
## Convierte herramientas/bestia_piezas.json en las mallas de modelos/. Uso:
## godot --headless --path juego-godot -s res://codigo/nucleo/hornear_modelos.gd


func _init() -> void:
	var ruta := ProjectSettings.globalize_path("res://herramientas/bestia_piezas.json")
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	for nombre: String in datos:
		var q: Dictionary = datos[nombre]
		var p := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		for i in range(0, q.p.size(), 3):
			p.append(Vector3(q.p[i], q.p[i + 1], q.p[i + 2]))
			n.append(Vector3(q.n[i], q.n[i + 1], q.n[i + 2]))
		for i in range(0, q.c.size(), 2):
			c.append(Color(q.c[i], q.c[i + 1], 0))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = PackedInt32Array(q.i)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.custom_aabb = m.get_aabb().grow(0.6)
		ResourceSaver.save(m, "res://modelos/bestia_%s.res" % nombre)
		print(nombre, " ", p.size())
	quit()
