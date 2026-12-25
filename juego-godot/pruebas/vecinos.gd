extends Node3D
## Los siete vecinos en fila, de frente, de lado, de espaldas o andando. Uso: xvfb-run -a godot --path . res://pruebas/vecinos.tscn -- <imagen.png> [giro] [velocidad] [caras]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.9, 0.5, 0)
	luz.light_energy = 1.5
	luz.shadow_enabled = true
	add_child(luz)
	var aire := WorldEnvironment.new()
	aire.environment = Environment.new()
	aire.environment.background_mode = Environment.BG_COLOR
	aire.environment.background_color = Color("5b7a4a")
	aire.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire.environment.ambient_light_color = Color(0.7, 0.72, 0.85)
	aire.environment.ambient_light_energy = 0.7
	add_child(aire)
	var suelo := MeshInstance3D.new()
	suelo.mesh = PlaneMesh.new()
	suelo.mesh.size = Vector2(30, 10)
	add_child(suelo)
	var cuerpos := []
	var i := 0
	for q: String in CuerpoVecino.MANERAS:
		var c := CuerpoVecino.nuevo(q)
		c.position.x = (i - 4.5) * 1.3
		c.rotation.y = float(a[1]) if a.size() > 1 else 0.0
		c.velocidad = float(a[2]) if a.size() > 2 else 0.0
		add_child(c)
		cuerpos.append(c)
		i += 1
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 4.2, 15.5), Vector3(0, 0.95, 0))
	if a.size() > 3: # las cabezas de cerca, en dos filas
		for n in cuerpos.size():
			cuerpos[n].position = Vector3((n % 7 - 3) * 0.62, -cuerpos[n]._j[2].y + (0.0 if n < 7 else -0.62), 0.0 if n < 7 else 0.5)
		suelo.visible = false
		cam.fov = 20
		cam.look_at_from_position(Vector3(0, 0.3, 7.6), Vector3(0, -0.22, 0))
	for n in 60:
		for c: CuerpoVecino in cuerpos:
			c.seguir(1.0 / 60.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
