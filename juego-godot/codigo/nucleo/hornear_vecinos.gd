extends SceneTree
## Convierte lo que dejan herramientas/modelar_vecinos.py y esculpir_vecino.py en modelos/vecinos/<nombre>.res, _piel.res, _color.res y .tres.
## El héroe y la heroína van a modelos/ y comparten piel y materiales/heroe.tres. Uso:
## xvfb-run -a godot --path . -s res://codigo/nucleo/hornear_vecinos.gd      (sin pantalla no se guarda el color)


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://modelos/vecinos"))
	for f in DirAccess.get_files_at("res://herramientas"):
		if f.begins_with("vecino_") and f.ends_with(".json"):
			_hornear(f.trim_prefix("vecino_").trim_suffix(".json"))
	quit()


func _hornear(nombre: String) -> void:
	var raiz := ProjectSettings.globalize_path("res://herramientas/vecino_") + nombre
	var es_heroe := nombre in ["heroe", "heroina"]
	var sale := "res://modelos/" + ("" if es_heroe else "vecinos/") + nombre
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
	if q.has("uv"): # esculpido sobre su lámina (esculpir_vecino.py): diez números por punto
		var s0 := PackedFloat32Array()
		var s1 := PackedFloat32Array()
		var linea := PackedVector2Array()
		for i in range(0, q.uv.size(), 10):
			s0.append_array(q.uv.slice(i, i + 4))
			s1.append_array(q.uv.slice(i + 4, i + 8))
			linea.append(Vector2(q.uv[i + 8], q.uv[i + 9]))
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
		if es_heroe: # la espada, en su propia superficie: el juego la quita y la pone
			var todo: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			a[Mesh.ARRAY_INDEX] = todo.slice(0, q.corte)
			lejos.add_surface(Mesh.PRIMITIVE_TRIANGLES, _solo_lo_usado(a), [], {}, null, "", formato)
			a[Mesh.ARRAY_INDEX] = todo.slice(q.corte)
			a = _solo_lo_usado(a)
		lejos.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", formato)
		lejos.generate_lods(60.0, 25.0, [])
		m = lejos.get_mesh()
		print("  de lejos: ", range(lejos.get_surface_lod_count(0)).map(func(i: int) -> int: return lejos.get_surface_lod_indices(0, i).size() / 3))
	else:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, formato)
	m.custom_aabb = AABB(Vector3(-1.6, -0.8, -1.6), Vector3(3.2, 3.6, 3.2))
	ResourceSaver.save(m, sale + ".res", ResourceSaver.FLAG_COMPRESS)
	if es_heroe:
		_ligera(m, sale)
	if nombre == "heroina":
		return
	var piel := Skin.new()
	for i in q.huesos.size():
		var j: Array = q.huesos[i][2]
		piel.add_bind(i, Transform3D(Basis.IDENTITY, -Vector3(j[0], j[1], j[2])))
		piel.set_bind_name(i, q.huesos[i][0])
	ResourceSaver.save(piel, sale + "_piel.res")
	if q.has("uv"):
		var tinta := ShaderMaterial.new()
		tinta.shader = load("res://sombreadores/%s_lamina.gdshader" % ("heroe" if es_heroe else "vecino"))
		tinta.set_shader_parameter(&"lamina", load("res://arte/%s/%s_lamina.png" % ["heroe" if es_heroe else "vecinos", nombre]))
		tinta.next_pass = ShaderMaterial.new()
		tinta.next_pass.shader = load("res://sombreadores/%s.gdshader" % ("heroe_linea" if es_heroe else "vecino_contorno"))
		if es_heroe:
			tinta.set_shader_parameter(&"zonas", load("res://arte/heroe/heroe_zonas.png"))
			tinta.next_pass.next_pass = ShaderMaterial.new()
			tinta.next_pass.next_pass.shader = load("res://sombreadores/heroe_silueta.gdshader")
		ResourceSaver.save(tinta, "res://materiales/heroe.tres" if es_heroe else sale + ".tres")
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


## La silueta para la estela del dash: pocos puntos, porque se copia en pleno movimiento. Con la espada aparte, como la entera.
func _ligera(m: ArrayMesh, sale: String) -> void:
	var o := ArrayMesh.new()
	for s in m.get_surface_count():
		var fina := ImporterMesh.from_mesh(m)
		fina.generate_lods(60.0, 25.0, [])
		var a := m.surface_get_arrays(s)
		var caras := PackedInt32Array()
		for k in fina.get_surface_lod_count(s):
			caras = fina.get_surface_lod_indices(s, k)
			if caras.size() < (24000 if s == 0 else 4500):
				break
		var nuevo := {}
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = PackedVector3Array()
		b[Mesh.ARRAY_BONES] = PackedInt32Array()
		b[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array()
		for k in caras.size():
			var v := caras[k]
			if not nuevo.has(v):
				nuevo[v] = nuevo.size()
				b[Mesh.ARRAY_VERTEX].append(a[Mesh.ARRAY_VERTEX][v])
				b[Mesh.ARRAY_BONES].append_array(a[Mesh.ARRAY_BONES].slice(v * 4, v * 4 + 4))
				b[Mesh.ARRAY_WEIGHTS].append_array(a[Mesh.ARRAY_WEIGHTS].slice(v * 4, v * 4 + 4))
			caras[k] = nuevo[v]
		b[Mesh.ARRAY_INDEX] = caras
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		print("  ligera: ", caras.size() / 3)
	ResourceSaver.save(o, sale + "_ligera.res", ResourceSaver.FLAG_COMPRESS)


## La misma superficie sin los puntos que sus caras no tocan.
func _solo_lo_usado(a: Array) -> Array:
	var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var de := i[0]
	var hasta := i[0]
	for k in i:
		de = mini(de, k)
		hasta = maxi(hasta, k)
	var o := a.duplicate()
	for q: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		var por: int = a[q].size() / a[Mesh.ARRAY_VERTEX].size()
		o[q] = a[q].slice(de * por, (hasta + 1) * por)
	for k in i.size():
		i[k] -= de
	o[Mesh.ARRAY_INDEX] = i
	return o
