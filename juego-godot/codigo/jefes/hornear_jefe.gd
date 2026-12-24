extends SceneTree
## Convierte lo que deja herramientas/jefes/<jefe>.py en modelos/jefes/<jefe>.tres. Necesita pantalla (o xvfb):
## godot --path juego-godot -s res://codigo/jefes/hornear_jefe.gd -- bestia_sin_ojos


func _init() -> void:
	var nombre := OS.get_cmdline_user_args()[0]
	var base := ProjectSettings.globalize_path("res://herramientas/jefes/salida/") + nombre
	var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	var lee := func(k: String) -> PackedByteArray: return FileAccess.get_file_as_bytes("%s_%s.bin" % [base, k])
	var p: PackedFloat32Array = lee.call("p").to_float32_array()
	var n: PackedFloat32Array = lee.call("n").to_float32_array()
	var b: PackedFloat32Array = lee.call("b").to_float32_array()
	var pieza: PackedFloat32Array = lee.call("z").to_float32_array() if FileAccess.file_exists(base + "_z.bin") else PackedFloat32Array()
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var borde := PackedColorArray()
	for i in b.size():
		puntos.append(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]))
		normales.append(Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]))
		borde.append(Color(b[i], pieza[i] / 255.0 if i < pieza.size() else 0.0, 0)) # pieza: a qué pieza pertenece, en los que se desarman
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = puntos
	a[Mesh.ARRAY_NORMAL] = normales
	a[Mesh.ARRAY_COLOR] = borde
	a[Mesh.ARRAY_CUSTOM0] = p # la posición sin doblar: de ahí sale el color
	a[Mesh.ARRAY_BONES] = lee.call("h").to_int32_array()
	a[Mesh.ARRAY_WEIGHTS] = lee.call("w").to_float32_array()
	a[Mesh.ARRAY_INDEX] = lee.call("i").to_int32_array()
	var carpeta := "res://modelos/jefes/" + nombre
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	malla.custom_aabb = AABB(Vector3(-4, -1.5, -4), Vector3(8, 8, 8))
	ResourceSaver.save(malla, carpeta + "_malla.res", ResourceSaver.FLAG_COMPRESS)
	var piel := Skin.new()
	var padres := PackedInt32Array()
	for i in q.huesos.size():
		var j: Array = q.huesos[i][2]
		piel.add_bind(i, Transform3D(Basis.IDENTITY, -Vector3(j[0], j[1], j[2])))
		piel.set_bind_name(i, q.huesos[i][0])
		padres.append(int(q.huesos[i][1]))
	var datos: PackedByteArray = lee.call("c")
	var t := Vector3i(q.tam[0], q.tam[1], q.tam[2])
	var capas: Array[Image] = []
	for z in t.z:
		capas.append(Image.create_from_data(t.x, t.y, false, Image.FORMAT_RGB8, datos.slice(z * t.x * t.y * 3, (z + 1) * t.x * t.y * 3)))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGB8, t.x, t.y, t.z, false, capas)
	ResourceSaver.save(tex, carpeta + "_color.res", ResourceSaver.FLAG_COMPRESS)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/%s_piel.gdshader" % (nombre if nombre in ["caballero", "ladron"] else "heroe"))
	mat.set_shader_parameter(&"color_cubos", load(carpeta + "_color.res"))
	mat.set_shader_parameter(&"origen", Vector3(q.origen[0], q.origen[1], q.origen[2]))
	mat.set_shader_parameter(&"pixel", q.pixel)
	mat.next_pass = ShaderMaterial.new()
	mat.next_pass.shader = load("res://sombreadores/jefe_contorno.gdshader")
	var m := ModeloJefe.new()
	m.malla = load(carpeta + "_malla.res")
	m.piel = piel
	m.padres = padres
	m.material = mat
	ResourceSaver.save(m, carpeta + ".tres")
	print("%s: %d puntos, %d huesos, color %s" % [nombre, puntos.size(), padres.size(), t])
	quit()
