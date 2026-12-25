class_name PiezasMina
extends RefCounted
## Lo que hay en una mina y en su entrada: puntales, vías, vagonetas, candiles y trastos. Se usa con la zona donde van.

var zona: ZonaMapa


func _init(z: ZonaMapa) -> void:
	zona = z


## Entibado de madera: dos postes y una viga.
func entibado(x: float, z: float, ancho: float, alto := 3.4) -> void:
	var m := Malla.new()
	for l: float in [-1.0, 1.0]:
		m.caja(Vector3(l * ancho / 2 - 0.16, 0, -0.16), Vector3(l * ancho / 2 + 0.16, alto, 0.16), Vector2(1.5, 0.27))
	m.caja(Vector3(-ancho / 2 - 0.35, alto - 0.1, -0.2), Vector3(ancho / 2 + 0.35, alto + 0.24, 0.2), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	zona.anadir(mi, x, z)
	var s := StaticBody3D.new()
	s.collision_layer = Capas.SOLIDO
	s.collision_mask = 0
	for l: float in [-1.0, 1.0]:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.34, 3, 0.34)
		c.shape = b
		c.position = Vector3(l * ancho / 2, 1.5, 0)
		s.add_child(c)
	zona.anadir(s, x, z)


## Dos puntales y su viga contra la pared del fondo, sin tapar el paso.
func entibado_de_pared(x: float, z: float, ancho: float) -> void:
	entibado(x, z, ancho, 3.2)


## Vía de vagoneta: traviesas y dos raíles, de z0 a z1.
func via(x: float, z0: float, z1: float) -> void:
	var m := Malla.new()
	for i in int((z1 - z0) / 0.7) + 1:
		m.caja(Vector3(-0.75, 0, z0 + i * 0.7), Vector3(0.75, 0.05, z0 + i * 0.7 + 0.22), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	mi.position = Vector3(x, zona.suelo(x, z0), 0)
	zona.add_child(mi)
	var r := MeshInstance3D.new()
	var malla := Malla.new()
	for l: float in [-0.5, 0.5]:
		malla.caja(Vector3(l - 0.04, 0.05, z0), Vector3(l + 0.04, 0.13, z1), Vector2.ONE)
	var hierro := StandardMaterial3D.new()
	hierro.albedo_color = Color(0.42, 0.36, 0.36)
	hierro.roughness = 0.6
	r.mesh = malla.terminar(hierro)
	r.position = mi.position
	zona.add_child(r)


func _hierro() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.31, 0.33)
	m.roughness = 0.6
	return m


## Vagoneta de tablas con cantoneras de hierro. "carga": 0 vacía, 1 mineral, 2 cristal. "vuelca" la deja tumbada.
func vagoneta(x: float, z: float, giro: float, carga := 1, vuelca := 0.0) -> void:
	var todo := Node3D.new()
	var tablas := Malla.new()
	var hierros := Malla.new()
	const L := 0.95   # media eslora
	const A := 0.58   # media manga
	const T := Vector2(1.5, 0.27)
	tablas.caja(Vector3(-A, 0.34, -L), Vector3(A, 0.42, L), T)
	for l: float in [-1.0, 1.0]:
		tablas.caja(Vector3(l * A - 0.05, 0.42, -L), Vector3(l * A + 0.05, 1.05, L), T)
		tablas.caja(Vector3(-A, 0.42, l * L - 0.05), Vector3(A, 1.05, l * L + 0.05), T)
		for k: float in [-1.0, 1.0]:
			hierros.caja(Vector3(l * A - 0.09, 0.32, k * L - 0.09), Vector3(l * A + 0.09, 1.1, k * L + 0.09), Vector2.ONE)
			for i in 8: # ruedas
				var a := TAU * i / 8.0
				var c := Vector3(l * 0.5, 0.24, k * 0.55) + Vector3(0, sin(a), cos(a)) * 0.15
				hierros.caja(c - Vector3(0.05, 0.075, 0.075), c + Vector3(0.05, 0.075, 0.075), Vector2.ONE)
		hierros.caja(Vector3(l * A - 0.07, 1.03, -L - 0.07), Vector3(l * A + 0.07, 1.1, L + 0.07), Vector2.ONE)
		hierros.caja(Vector3(-A, 1.03, l * L - 0.07), Vector3(A, 1.1, l * L + 0.07), Vector2.ONE)
	for q: Array in [[tablas, load("res://materiales/tabla.tres")], [hierros, _hierro()]]:
		var mi := MeshInstance3D.new()
		mi.mesh = q[0].terminar(q[1])
		todo.add_child(mi)
	if carga == 2:
		for p: Vector3 in [Vector3(-0.2, 0.7, 0.3), Vector3(0.2, 0.75, -0.3)]:
			var f := Figura.new()
			f.dibujo = load("res://arte/objetos/cristal.png")
			f.relieve = load("res://arte/objetos/cristal_relieve.png")
			f.alto = 0.8
			f.brillo = 0.5
			f.position = p
			f.rotation.y = -giro
			todo.add_child(f)
	elif carga == 1:
		var r := Rocalla.new()
		for i in 11:
			var a := i * 2.4
			r.poner(Rocalla.PIEDRA, Vector3(cos(a) * 0.32, 0.72 + 0.16 * (1.0 - i / 11.0), sin(a) * 0.68 * (0.4 + i % 3 * 0.3)), Vector3.ONE * (0.2 + 0.05 * (i % 3)), a, Color(0.95, 0.8, 0.75) if i % 4 else Color(1.3, 0.85, 0.6))
		todo.add_child(r)
		r.terminar()
	zona.anadir(todo, x, z, 0.1 if vuelca == 0.0 else 0.5, giro)
	todo.rotation.z = vuelca
	var s := StaticBody3D.new()
	s.collision_layer = Capas.SOLIDO
	s.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.4, 2.4, 2.1)
	c.shape = b
	c.position.y = 1.2
	s.add_child(c)
	zona.anadir(s, x, z, 0.0, giro)


## Farol colgado de una viga: la jaula de hierro y su luz. "alto" es donde cuelga.
func candil(x: float, z: float, alto := 3.3, con_luz := true) -> void:
	var m := Malla.new()
	m.caja(Vector3(-0.02, -0.5, -0.02), Vector3(0.02, 0, 0.02), Vector2.ONE)
	m.caja(Vector3(-0.15, -0.58, -0.15), Vector3(0.15, -0.5, 0.15), Vector2.ONE)
	m.caja(Vector3(-0.15, -0.98, -0.15), Vector3(0.15, -0.92, 0.15), Vector2.ONE)
	for a: float in [-0.13, 0.13]:
		for c: float in [-0.13, 0.13]:
			m.caja(Vector3(a - 0.02, -0.95, c - 0.02), Vector3(a + 0.02, -0.55, c + 0.02), Vector2.ONE)
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(_hierro())
	zona.anadir(mi, x, z, alto)
	var llama := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.16, 0.26, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(2.0, 1.1, 0.4)
	caja.material = mat
	llama.mesh = caja
	llama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zona.anadir(llama, x, z, alto - 0.76)
	if con_luz:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.32)
		l.light_energy = 1.9
		l.omni_range = 7.5
		l.light_specular = 0.0
		zona.anadir(l, x, z + 0.2, alto - 0.8)


## Tablones, picos rotos y cuerda: lo que dejaron al irse.
func trastos(x: float, z: float, semilla: int) -> void:
	var az := RandomNumberGenerator.new()
	az.seed = semilla
	var m := Malla.new()
	for i in 5:
		var y := 0.03 + i * 0.05
		var largo := az.randf_range(0.6, 1.1)
		var dx := az.randf_range(-0.2, 0.2)
		var dz := az.randf_range(-0.25, 0.25)
		if i % 2:
			m.caja(Vector3(dx - largo, y, dz - 0.09), Vector3(dx + largo, y + 0.06, dz + 0.09), Vector2(1.5, 0.27))
		else:
			m.caja(Vector3(dx - 0.09, y, dz - largo * 0.6), Vector3(dx + 0.09, y + 0.06, dz + largo * 0.6), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	zona.anadir(mi, x, z, 0.0, az.randf_range(-0.5, 0.5))


static func piedra() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/superficie.gdshader")
	m.set_shader_parameter(&"dibujo", load("res://arte/suelo/roca.png"))
	m.set_shader_parameter(&"relieve", load("res://arte/suelo/roca_relieve.png"))
	m.set_shader_parameter(&"tinte", Color(0.92, 0.84, 0.84))
	return m


## Boca de mina en una pared de roca que mira hacia la cámara. (x, z) es el umbral; el hueco (6 m) ya está excavado hacia el fondo.
## Techo de roca, dos marcos de madera, candiles y una oscuridad que se cierra poco a poco.
func boca(x: float, z: float) -> void:
	var y := zona.suelo(x, z)
	var az := RandomNumberGenerator.new()
	az.seed = hash(Vector2(x, z))
	# el techo: una losa de roca que tapa el pasillo por arriba
	var techo := Malla.new()
	techo.caja(Vector3(-4.2, 3.9, -7.0), Vector3(4.2, 5.6, -0.5), Vector2(5.12, 5.12))
	var mt := MeshInstance3D.new()
	mt.mesh = techo.terminar(piedra())
	zona.anadir(mt, x, z)
	var r := Rocalla.new()
	zona.add_child(r)
	var tono := func() -> Color: return Color(1.0, 0.9, 0.9) * az.randf_range(0.8, 1.05)
	# jambas: peñascos altos a cada lado, cada vez más bajos hacia fuera
	for l: float in [-1.0, 1.0]:
		for q: Array in [[3.35, 0.1, 5.6, 0.9], [4.3, -0.2, 6.4, 1.15], [5.5, -0.3, 5.2, 1.1], [6.6, -0.2, 3.9, 1.0], [7.6, 0.0, 2.4, 0.9], [3.5, 0.75, 2.0, 0.55], [4.7, 0.85, 1.5, 0.7]]:
			r.poner(Rocalla.SALIENTE, Vector3(x + l * q[0], y - 0.15, z + q[1]), Vector3(q[3], q[2] / 2.0, q[3]) * az.randf_range(0.94, 1.08), az.randf() * TAU, tono.call())
		for i in 4:
			var g := az.randf_range(0.25, 0.55)
			r.poner(Rocalla.PIEDRA, Vector3(x + l * (3.4 + i * 1.1), y - 0.05, z + 1.4 + az.randf_range(-0.2, 0.5)), Vector3(g, g * 0.8, g), az.randf() * TAU, tono.call())
	# dintel: bloques que cuelgan sobre la entrada
	for i in 9:
		var k := i / 8.0 * 2.0 - 1.0
		var g := az.randf_range(0.75, 1.1)
		r.poner(Rocalla.PIEDRA, Vector3(x + k * 4.0, y + 4.15 + (1.0 - k * k) * 0.35 + az.randf_range(-0.1, 0.15), z - 0.55 + az.randf_range(-0.1, 0.25)), Vector3(g, g * 0.85, g * 0.9), az.randf() * TAU, tono.call())
	for i in 12:
		var g := az.randf_range(0.6, 1.3)
		r.poner(Rocalla.PIEDRA, Vector3(x + az.randf_range(-4.6, 4.6), y + 5.3, z - 1.4 - az.randf() * 5.0), Vector3(g, g * 0.7, g), az.randf() * TAU, tono.call())
	r.terminar()
	# la oscuridad: velos negros uno detrás de otro
	for i in 6:
		var velo := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(6.6, 5.0)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.disable_fog = true
		mat.albedo_color = Color(0.012, 0.01, 0.026, [0.25, 0.32, 0.42, 0.55, 0.8, 1.0][i])
		q.material = mat
		velo.mesh = q
		velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zona.anadir(velo, x, z - 0.9 - i * 0.85, 2.4)
	entibado(x, z + 0.55, 5.0, 3.5)
	entibado(x, z - 1.6, 4.8, 3.4)
	candil(x - 1.7, z + 0.6, 3.45)
	candil(x + 1.7, z + 0.6, 3.45, false)


## Viste un muro rompible de peñascos caídos. Al primer golpe se vienen abajo y queda lo de detrás.
func derrumbe(m: EstructuraRompible) -> void:
	var az := RandomNumberGenerator.new()
	az.seed = m.semilla
	var r := Rocalla.new()
	var ancho := m.celdas.x * m.ladrillo.x
	var alto := m.celdas.y * m.ladrillo.y
	for i in 46:
		var x := az.randf_range(-0.5, 0.5) * ancho
		var tope := alto * (1.0 - 0.5 * absf(x / ancho + 0.1)) * 0.86
		var h := az.randf() * tope
		var g := az.randf_range(0.34, 0.68) * (1.0 - 0.25 * h / alto)
		r.poner(Rocalla.PIEDRA, Vector3(x, h - 0.1, 0.62 * (1.0 - h / alto) + az.randf_range(-0.1, 0.25)), Vector3(g, g * 0.85, g), az.randf() * TAU, Color(1.0, 0.92, 0.9) * az.randf_range(0.85, 1.15), Vector2(az.randf_range(-0.4, 0.4), az.randf_range(-0.4, 0.4)))
	m.add_child(r)
	r.terminar()
	m.golpeada.connect(func(_n: float) -> void:
		if not r.visible:
			return
		r.visible = false
		Sonido.tocar("derrumbe", 0.6)
		for i in 7:
			var p := m.global_position + Vector3((i / 6.0 - 0.5) * ancho, 0.4 + 0.5 * (i % 3), 0.7)
			Efectos.grava(p, 7, 3.5, Color(0.36, 0.32, 0.36), 0.24)
			Efectos.polvo(p, 4, 0.6, 0.7))
