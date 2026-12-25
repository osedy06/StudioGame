extends SceneTree
## Convierte lo que deja herramientas/modelar_vecinos.py en modelos/vecinos/<nombre>.res, _piel.res, _color.res y .tres. Uso:
## xvfb-run -a godot --path . -s res://codigo/nucleo/hornear_vecinos.gd      (sin pantalla no se guarda el color)


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://modelos/vecinos"))
	for f in DirAccess.get_files_at("res://herramientas"):
		if f.begins_with("vecino_") and f.ends_with(".json"):
			_hornear(f.trim_prefix("vecino_").trim_suffix(".json"))
	quit()


func _hornear(nombre: String) -> void:
	var raiz := ProjectSettings.globalize_path("res://herramientas/vecino_") + nombre
	var sale := "res://modelos/vecinos/" + nombre
	var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raiz + ".json"))
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var reposo := PackedFloat32Array(q.p)
	for i in range(0, q.p.size(), 3):
		p.append(Vector3(q.p[i], q.p[i + 1], q.p[i + 2]))
		n.append(Vector3(q.n[i], q.n[i + 1], q.n[i + 2]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	var formato := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if q.has("uv"): # esculpido sobre su lámina (esculpir_vecino.py): nueve números por punto
		var s0 := PackedFloat32Array()
		var s1 := PackedFloat32Array()
		var linea := PackedVector2Array()
		for i in range(0, q.uv.size(), 9):
			s0.append_array(q.uv.slice(i, i + 4))
			s1.append_array(q.uv.slice(i + 4, i + 8))
			linea.append(Vector2(q.uv[i + 8], 0))
		a[Mesh.ARRAY_CUSTOM0] = s0
		a[Mesh.ARRAY_CUSTOM1] = s1
		a[Mesh.ARRAY_TEX_UV2] = linea
		formato = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	else:
		a[Mesh.ARRAY_CUSTOM0] = reposo # la posición sin doblar: de ahí sale el color
	a[Mesh.ARRAY_BONES] = PackedInt32Array(q.h)
	a[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(q.w)
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(q.i)
	var m := ArrayMesh.new()
	if q.has("uv"): # malla fina: con versiones más ligeras para cuando está lejos
		var lejos := ImporterMesh.new()
		lejos.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", formato)
		lejos.generate_lods(60.0, 25.0, [])
		m = lejos.get_mesh()
		print("  de lejos: ", range(lejos.get_surface_lod_count(0)).map(func(i: int) -> int: return lejos.get_surface_lod_indices(0, i).size() / 3))
	else:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, formato)
	m.custom_aabb = AABB(Vector3(-1.6, -0.8, -1.6), Vector3(3.2, 3.6, 3.2))
	ResourceSaver.save(m, sale + ".res", ResourceSaver.FLAG_COMPRESS)
	var piel := Skin.new()
	for i in q.huesos.size():
		var j: Array = q.huesos[i][2]
		piel.add_bind(i, Transform3D(Basis.IDENTITY, -Vector3(j[0], j[1], j[2])))
		piel.set_bind_name(i, q.huesos[i][0])
	ResourceSaver.save(piel, sale + "_piel.res")
	if q.has("uv"):
		var tinta := ShaderMaterial.new()
		tinta.shader = load("res://sombreadores/vecino_lamina.gdshader")
		tinta.set_shader_parameter(&"lamina", load("res://arte/vecinos/%s_lamina.png" % nombre))
		tinta.next_pass = ShaderMaterial.new()
		tinta.next_pass.shader = load("res://sombreadores/vecino_contorno.gdshader")
		ResourceSaver.save(tinta, sale + ".tres")
		print("%s: %d puntos, con su lámina" % [nombre, p.size()])
		return
	var datos := FileAccess.get_file_as_bytes(raiz + ".bin")
	var t := Vector3i(q.tam[0], q.tam[1], q.tam[2])
	var capas: Array[Image] = []
	for z in t.z:
		capas.append(Image.create_from_data(t.x, t.y, false, Image.FORMAT_RGB8, datos.slice(z * t.x * t.y * 3, (z + 1) * t.x * t.y * 3)))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGB8, t.x, t.y, t.z, false, capas)
	ResourceSaver.save(tex, sale + "_color.res", ResourceSaver.FLAG_COMPRESS)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/heroe_piel.gdshader")
	mat.set_shader_parameter(&"color_cubos", load(sale + "_color.res"))
	mat.set_shader_parameter(&"origen", Vector3(q.origen[0], q.origen[1], q.origen[2]))
	mat.set_shader_parameter(&"pixel", q.pixel)
	mat.next_pass = ShaderMaterial.new()
	mat.next_pass.shader = load("res://sombreadores/heroe_contorno.gdshader")
	ResourceSaver.save(mat, sale + ".tres")
	print("%s: %d puntos, color %s" % [nombre, p.size(), t])
