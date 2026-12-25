extends SceneTree
## Convierte lo que deja herramientas/modelar_heroe.py en modelos/heroe.res, su piel y su textura de cubos. Uso:
## xvfb-run godot --path juego-godot -s res://codigo/nucleo/hornear_heroe.gd [-- mujer]
## El material y la piel son los mismos para los dos cuerpos: con "mujer" solo salen su malla y sus texturas (ver aspecto.gd).


func _init() -> void:
	var mujer := OS.get_cmdline_user_args().has("mujer")
	var cual := "heroina" if mujer else "heroe"
	var raiz := ProjectSettings.globalize_path("res://herramientas/")
	var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raiz + cual + "_piezas.json"))
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var reposo := PackedFloat32Array()
	for i in range(0, q.p.size(), 3):
		p.append(Vector3(q.p[i], q.p[i + 1], q.p[i + 2]))
		n.append(Vector3(q.n[i], q.n[i + 1], q.n[i + 2]))
		reposo.append_array([q.p[i], q.p[i + 1], q.p[i + 2]])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_CUSTOM0] = reposo # la posición sin doblar: de ahí sale el color
	a[Mesh.ARRAY_BONES] = PackedInt32Array(q.h)
	a[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(q.w)
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(q.i)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = AABB(Vector3(-1.6, -0.8, -1.6), Vector3(3.2, 3.6, 3.2))
	ResourceSaver.save(m, "res://modelos/%s.res" % cual, ResourceSaver.FLAG_COMPRESS)
	var t := Vector3i(q.tam[0], q.tam[1], q.tam[2])
	_textura(raiz, cual, "color", t)
	_textura(raiz, cual, "zonas", t)
	print("%s: %d puntos, %d huesos, color %s" % [cual, p.size(), q.huesos.size(), t])
	if mujer:
		quit()
		return
	var piel := Skin.new()
	for i in q.huesos.size():
		var j: Array = q.huesos[i][2]
		piel.add_bind(i, Transform3D(Basis.IDENTITY, -Vector3(j[0], j[1], j[2])))
		piel.set_bind_name(i, q.huesos[i][0])
	ResourceSaver.save(piel, "res://modelos/heroe_piel.res")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/heroe_piel.gdshader")
	mat.set_shader_parameter(&"color_cubos", load("res://modelos/heroe_color.res"))
	mat.set_shader_parameter(&"zonas", load("res://modelos/heroe_zonas.res"))
	mat.set_shader_parameter(&"origen", Vector3(q.origen[0], q.origen[1], q.origen[2]))
	mat.set_shader_parameter(&"pixel", q.pixel)
	mat.next_pass = ShaderMaterial.new()
	mat.next_pass.shader = load("res://sombreadores/heroe_contorno.gdshader")
	mat.next_pass.next_pass = ShaderMaterial.new()
	mat.next_pass.next_pass.shader = load("res://sombreadores/heroe_silueta.gdshader")
	ResourceSaver.save(mat, "res://materiales/heroe.tres")
	quit()


func _textura(raiz: String, cual: String, que: String, t: Vector3i) -> void:
	var datos := FileAccess.get_file_as_bytes(raiz + "%s_%s.bin" % [cual, que])
	var capas: Array[Image] = []
	for z in t.z:
		capas.append(Image.create_from_data(t.x, t.y, false, Image.FORMAT_RGB8, datos.slice(z * t.x * t.y * 3, (z + 1) * t.x * t.y * 3)))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGB8, t.x, t.y, t.z, false, capas)
	ResourceSaver.save(tex, "res://modelos/%s_%s.res" % [cual, que], ResourceSaver.FLAG_COMPRESS)
