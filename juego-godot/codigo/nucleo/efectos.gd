extends Node
## Todos los efectos visuales, con volumen: chispas, polvo, estelas, avisos en el suelo, ondas y pedazos.
## Se usa desde cualquier sitio como `Efectos`. Si una zona no está cargada no hace nada.

var _chispa: SphereMesh
var _polvo: QuadMesh
var _grava: Mesh
var _curva_baja: Curve
var _efk := {}                   ## efectos de Effekseer por nombre; vacío si falta su biblioteca
var _m_trozo: Shader = preload("res://sombreadores/superficie.gdshader")


func _ready() -> void:
	_chispa = SphereMesh.new()       # una gota de luz alargada: acaba en punta
	_chispa.radius = 0.024
	_chispa.height = 0.24
	_chispa.radial_segments = 6
	_chispa.rings = 4
	var mc := StandardMaterial3D.new()
	mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mc.vertex_color_use_as_albedo = true
	mc.albedo_color = Color(2.2, 2.2, 2.2)
	_chispa.material = mc
	_polvo = QuadMesh.new()
	var mp := StandardMaterial3D.new()
	mp.albedo_texture = load("res://arte/interfaz/polvo.png")
	mp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mp.particles_anim_h_frames = 2   # cuatro nubecillas distintas
	mp.particles_anim_v_frames = 2
	mp.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mp.billboard_keep_scale = true
	mp.vertex_color_use_as_albedo = true
	mp.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mp.emission_enabled = true
	mp.emission = Color(0.05, 0.04, 0.07)
	_polvo.material = mp
	var g := _piedrecilla()
	var mg := StandardMaterial3D.new()
	mg.vertex_color_use_as_albedo = true
	mg.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	g.surface_set_material(0, mg)
	_grava = g
	_curva_baja = Curve.new()
	_curva_baja.add_point(Vector2(0, 0.35))
	_curva_baja.add_point(Vector2(0.12, 1))
	_curva_baja.add_point(Vector2(1, 0))
	# sin la .dll junto al .exe, el juego sigue con los efectos de siempre; sin pantalla no avanzan y se acumularían
	if ClassDB.class_exists(&"EffekseerEmitter3D") and DisplayServer.get_name() != "headless":
		for n: String in ["golpe", "parada", "curar"]:
			_efk[n] = load("res://efectos/%s/%s.efkefc" % [n, n])


## Una piedra de caras planas, irregular.
func _piedrecilla() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var anillos := []
	for q: Vector2 in [Vector2(0.4, 0.22), Vector2(0.05, 0.5), Vector2(-0.3, 0.32)]:
		var fila := []
		for i in 6:
			var a := i * TAU / 6.0 + r.randf_range(-0.25, 0.25)
			fila.append(Vector3(sin(a) * q.y, q.x, cos(a) * q.y) * r.randf_range(0.82, 1.12))
		anillos.append(fila)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 6:
		var j := (i + 1) % 6
		for t: Array in [[Vector3(0, 0.46, 0), anillos[0][j], anillos[0][i]], [Vector3(0, -0.4, 0), anillos[2][i], anillos[2][j]],
				[anillos[0][i], anillos[0][j], anillos[1][i]], [anillos[0][j], anillos[1][j], anillos[1][i]],
				[anillos[1][i], anillos[1][j], anillos[2][i]], [anillos[1][j], anillos[2][j], anillos[2][i]]]:
			for p: Vector3 in t:
				st.add_vertex(p)
	st.generate_normals()
	return st.commit()


func _mundo() -> Node:
	return Juego.zona if is_instance_valid(Juego.zona) else null


func _rafaga(malla: Mesh, donde: Vector3, cuantas: int, dura: float) -> CPUParticles3D:
	var mundo := _mundo()
	if not mundo or cuantas < 1:
		return null
	var p := CPUParticles3D.new()
	p.mesh = malla
	p.amount = cuantas
	p.lifetime = dura
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime_randomness = 0.5
	p.scale_amount_curve = _curva_baja
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mundo.add_child(p)
	p.global_position = donde
	p.finished.connect(p.queue_free)
	p.emitting = true
	return p


func chispas(donde: Vector3, cuantas: int, color: Color, fuerza := 8.0, hacia := Vector3.UP) -> void:
	var p := _rafaga(_chispa, donde, cuantas, 0.55)
	if not p:
		return
	p.particle_flag_align_y = true
	p.direction = (hacia + Vector3.UP * 0.4).normalized()
	p.spread = 70.0
	p.initial_velocity_min = fuerza * 0.3
	p.initial_velocity_max = fuerza * 1.3
	p.gravity = Vector3(0, -18, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	p.color = color


func polvo(donde: Vector3, cuantas: int, ancho := 0.5, tamano := 0.6, sube := 1.2, color := Color(0.8, 0.72, 0.62)) -> void:
	var p := _rafaga(_polvo, donde + Vector3.UP * 0.2, cuantas, 0.8)
	if not p:
		return
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = ancho * 0.5
	p.angle_min = -35.0
	p.angle_max = 35.0
	p.anim_offset_max = 1.0
	p.direction = Vector3(0, 0.3, 0)
	p.spread = 85.0
	p.initial_velocity_min = ancho
	p.initial_velocity_max = ancho * 3.0
	p.damping_min = 3.0
	p.damping_max = 5.0
	p.gravity = Vector3(0, sube, 0)
	p.scale_amount_min = tamano * 0.6
	p.scale_amount_max = tamano * 1.5
	p.color = color


func grava(donde: Vector3, cuantas: int, fuerza := 5.0, color := Color(0.42, 0.41, 0.42), tamano := 0.14) -> void:
	var p := _rafaga(_grava, donde, cuantas, 0.9)
	if not p:
		return
	p.direction = Vector3.UP
	p.spread = 65.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.initial_velocity_min = fuerza * 0.4
	p.initial_velocity_max = fuerza * 1.4
	p.gravity = Vector3(0, -18, 0)
	p.angle_max = 360.0
	p.scale_amount_min = tamano * 0.5
	p.scale_amount_max = tamano * 1.5
	p.color = color


func destello(donde: Vector3, color: Color, fuerza := 4.0, dura := 0.22, alcance := 9.0) -> void:
	var mundo := _mundo()
	if not mundo:
		return
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = fuerza
	l.omni_range = alcance
	l.light_specular = 0.0
	mundo.add_child(l)
	l.global_position = donde
	var t := l.create_tween()
	t.tween_property(l, "light_energy", 0.0, dura).set_ease(Tween.EASE_OUT)
	t.tween_callback(l.queue_free)


## Efecto hecho con Effekseer (carpeta efectos/). Solo adorna lo que ya ha pasado: nunca avisa de un ataque.
func estallido(nombre: String, donde: Vector3, escala: float, color := Color.WHITE) -> void:
	var mundo := _mundo()
	if not mundo or not _efk.has(nombre) or Calidad.nivel == 0:
		return
	var e: Node3D = ClassDB.instantiate(&"EffekseerEmitter3D")
	e.set(&"effect", _efk[nombre])
	e.set(&"autofree", true)
	e.set(&"color", color)
	mundo.add_child(e)
	e.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * escala), donde)
	e.call(&"play")


func _temporal(malla: Mesh, sombreador: Shader, dura: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = sombreador
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mundo().add_child(m)
	var t := m.create_tween()
	t.tween_method(func(k: float) -> void: m.material_override.set_shader_parameter(&"avance", k), 0.0, 1.0, dura)
	t.tween_callback(m.queue_free)
	return m


## Estela de un golpe. "colores": borde, centro y cola. "garras": cuántos surcos (0, una hoja).
func tajo(donde: Vector3, rumbo: float, op := {}) -> void:
	if not _mundo():
		return
	var r: float = op.get("radio", 1.9)
	var w: float = op.get("ancho", 0.75)
	var a0: float = op.get("desde", -1.5)
	var a1: float = op.get("hasta", 1.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 33:
		for j in 4:
			var u := i / 32.0
			var v := j / 3.0
			var a := lerpf(a0, a1, u)
			var R := r - w * (1.0 - v)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(sin(a) * R, sin(v * PI) * op.get("comba", 0.25), cos(a) * R))
	for i in 32:
		for j in 3:
			var q := i * 4 + j
			for n: int in [q, q + 1, q + 4, q + 1, q + 5, q + 4]:
				st.add_index(n)
	var m := _temporal(st.commit(), preload("res://sombreadores/tajo.gdshader"), op.get("dura", 0.24))
	m.global_position = donde
	m.material_override.set_shader_parameter(&"garras", float(op.get("garras", 0)))
	m.rotation = Vector3(op.get("inclina", 0.0), rumbo, op.get("ladea", 0.0))
	var c: Array = op.get("colores", [])
	if c.size() == 3:
		m.material_override.set_shader_parameter(&"color_a", c[0])
		m.material_override.set_shader_parameter(&"color_b", c[1])
		m.material_override.set_shader_parameter(&"color_c", c[2])


func _alfombra(nx: int, nz: int, punto: Callable) -> ArrayMesh:
	# Rejilla pegada al terreno: sube y baja con escalones y losas.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alturas := PackedFloat32Array()
	for i in nx + 1:
		for j in nz + 1:
			var uv := Vector2(i / float(nx), j / float(nz))
			var p: Vector3 = punto.call(uv)
			p.y = Juego.suelo_en(p.x, p.z, p.y + 3.0) + 0.06
			alturas.append(p.y)
			st.set_uv(uv)
			st.add_vertex(p)
	for i in nx:
		for j in nz:
			var a := i * (nz + 1) + j
			var q := [a, a + 1, a + nz + 1, a + nz + 2]
			var hs := q.map(func(n: int) -> float: return alturas[n])
			if hs.max() - hs.min() > 0.15:
				continue
			for n: int in [q[0], q[1], q[2], q[1], q[3], q[2]]:
				st.add_index(n)
	return st.commit()


func aviso_linea(desde: Vector3, rumbo: float, largo: float, ancho: float, dura: float) -> void:
	if not _mundo():
		return
	var f := Vector3(sin(rumbo), 0, cos(rumbo))
	var l := Vector3(cos(rumbo), 0, -sin(rumbo))
	var malla := _alfombra(48, 3, func(uv: Vector2) -> Vector3: return desde + f * uv.x * largo + l * (uv.y - 0.5) * ancho)
	_temporal(malla, preload("res://sombreadores/aviso.gdshader"), dura).material_override.set_shader_parameter(&"largo", largo)


func aviso_circulo(donde: Vector3, radio: float, dura: float) -> void:
	if not _mundo():
		return
	var malla := _alfombra(20, 20, func(uv: Vector2) -> Vector3: return donde + Vector3(uv.x - 0.5, 0, uv.y - 0.5) * 2.0 * radio)
	_temporal(malla, preload("res://sombreadores/aviso.gdshader"), dura).material_override.set_shader_parameter(&"redondo", true)


## Brasas que va soltando algo que se mueve. Se añade como hija de ese objeto.
func estela_de_brasas() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _grava
	p.amount = 40
	p.lifetime = 0.45
	p.scale_amount_curve = _curva_baja
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	p.spread = 180.0
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, 1.5, 0)
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.3
	p.color = Color(1.0, 0.35, 0.08)
	var m: StandardMaterial3D = _grava.surface_get_material(0).duplicate()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = m
	return p


## Anillo que se abre a ras del aire donde pisa el segundo salto.
func anillo(donde: Vector3, color := Color(1.6, 1.15, 0.5), ancho := 1.5) -> void:
	if not _mundo():
		return
	for i in 2:
		var m := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.40
		t.outer_radius = 0.46
		t.rings = 24
		t.ring_segments = 4
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = color
		t.material = mat
		m.mesh = t
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mundo().add_child(m)
		m.global_position = donde
		m.scale = Vector3.ONE * 0.5
		var tw := m.create_tween().set_parallel()
		tw.tween_property(m, "scale", Vector3(ancho, 0.4, ancho) * (2.2 - i * 0.9), 0.38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.38)
		tw.chain().tween_callback(m.queue_free)


## Copia azul que deja el héroe al esquivar.
func fantasma(malla: Mesh, marco: Transform3D) -> void:
	if not _mundo() or not malla:
		return
	var m := MeshInstance3D.new()
	m.mesh = malla
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.25, 0.6, 1.5, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mundo().add_child(m)
	m.global_transform = marco
	var t := m.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	t.tween_callback(m.queue_free)


## Rompe un dibujo (banco, puesto, farol) en pedazos que llevan su propio trozo de imagen.
func trozos_de_dibujo(origen: Node3D, dibujo: Texture2D, alto: float, desplazar: float, empuje: Vector3) -> void:
	var img := dibujo.get_image()
	if img.is_compressed():
		img.decompress()
	var tam := Vector2(alto * dibujo.get_width() / dibujo.get_height(), alto)
	var n := Vector2i(maxi(2, roundi(tam.x / 0.42)), maxi(3, roundi(tam.y / 0.42)))
	var mat := ShaderMaterial.new()
	mat.shader = _m_trozo
	mat.set_shader_parameter(&"dibujo", dibujo)
	var giro := Basis(Vector3.UP, Juego.giro)
	for i in n.x:
		for j in n.y:
			var u := Vector2(i, j) / Vector2(n)
			var centro := (u + Vector2(0.5, 0.5) / Vector2(n)) * Vector2(img.get_size())
			if img.get_pixel(clampi(int(centro.x), 0, img.get_width() - 1), clampi(int(centro.y), 0, img.get_height() - 1)).a < 0.5:
				continue
			var t := tam / Vector2(n)
			var h := Vector3(t.x, t.y, 0.12) / 2
			var m := Malla.new()
			var u2 := u + Vector2.ONE / Vector2(n)
			var q := u.lerp(u2, 0.45)
			var q2 := u.lerp(u2, 0.55)
			m.cara(Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z), u.x, u2.y, u2.x, u.y)
			m.cara(Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z), u.x, u2.y, u2.x, u.y)
			for s: float in [-1.0, 1.0]:
				m.cara(Vector3(s * h.x, -h.y, s * h.z), Vector3(s * h.x, -h.y, -s * h.z), Vector3(s * h.x, h.y, -s * h.z), Vector3(s * h.x, h.y, s * h.z), q.x, q2.y, q2.x, q.y)
				m.cara(Vector3(-h.x, s * h.y, s * h.z), Vector3(h.x, s * h.y, s * h.z), Vector3(h.x, s * h.y, -s * h.z), Vector3(-h.x, s * h.y, -s * h.z), q.x, q2.y, q2.x, q.y)
			var p := origen.global_position + giro * Vector3((u.x - 0.5 + 0.5 / n.x + desplazar) * tam.x, (1.0 - u.y - 0.5 / n.y) * tam.y + 0.1, 0)
			var v := empuje * Juego.uno_de(0.3, 0.9) + Vector3(Juego.uno_de(-2, 2), Juego.uno_de(1, 4), Juego.uno_de(-2, 2))
			Escombro.de_malla(_mundo(), Transform3D(giro, p), m.terminar(mat), h * 2, 6.0, v)


func tablas(padre: Node, donde: Vector3, cuantas: int, material: Material, empuje: Vector3) -> void:
	for i in cuantas:
		var tam := Vector3(Juego.uno_de(0.35, 0.8), 0.05, Juego.uno_de(0.1, 0.16))
		var m := Malla.new()
		m.caja(-tam / 2, tam / 2, Vector2(1.5, 0.27))
		var giro := Basis.from_euler(Vector3(Juego.uno_de(0, TAU), Juego.uno_de(0, TAU), Juego.uno_de(0, TAU)))
		var p := donde + Vector3(Juego.uno_de(-0.3, 0.3), Juego.uno_de(0, 0.6), Juego.uno_de(-0.3, 0.3))
		var v := empuje * Juego.uno_de(0.3, 1.0) + Vector3(Juego.uno_de(-3, 3), Juego.uno_de(1.5, 5), Juego.uno_de(-3, 3))
		Escombro.de_malla(padre, Transform3D(giro, p), m.terminar(material), tam, 4.0, v)


func corazon(donde: Vector3) -> void:
	var c: Node3D = load("res://escenas/entorno/corazon.tscn").instantiate()
	_mundo().add_child(c)
	c.global_position = donde + Vector3.UP * 0.4


## Onda que corre pegada al suelo. Los muros en pie la paran.
func onda(donde: Vector3, alcance: float, velocidad: float, sube := 99.0, agua := false) -> void:
	if _mundo():
		var o := OndaSuelo.new()
		o.alcance = alcance
		o.velocidad = velocidad
		o.sube = sube
		o.agua = agua
		_mundo().add_child(o)
		o.global_position = donde


func limpiar() -> void:
	Escombro.limpiar()
	for n in get_tree().get_nodes_in_group(&"temporales"):
		n.queue_free()
