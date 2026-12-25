extends Node3D
## Una casa sola, vista desde ocho lados: así se ve si le falta alguna pared.
## Uso: xvfb-run -a godot --path . res://pruebas/ver_casa.tscn -- <cabana|taberna|casa_abandonada> <salida.jpg> [estado] [altura en grados]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Partida.ruta = "user://partida_casa.json"
	Partida.nueva("Prueba", 0)
	var casa: Edificio = load("res://escenas/entorno/%s.tscn" % a[0]).instantiate()
	casa.id = &""
	if a.size() > 2:
		casa.estado = int(a[2]) as Edificio.Estado
	add_child(casa)
	var suelo := MeshInstance3D.new()
	suelo.mesh = PlaneMesh.new()
	suelo.mesh.size = Vector2(60, 60)
	suelo.material_override = StandardMaterial3D.new()
	suelo.material_override.albedo_color = Color("4f7a3a")
	add_child(suelo)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 0.6, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("ff00ff") # si se ve rosa a través de la casa, falta una pared
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.6
	add_child(e)
	var c := Camera3D.new()
	c.fov = 30
	add_child(c)
	c.make_current()
	var hoja := Image.create(480 * 4, 420 * 2, false, Image.FORMAT_RGB8)
	get_window().size = Vector2i(480, 420)
	for i in 8:
		var g := deg_to_rad(float(a[3]) if a.size() > 3 else 42.0)
		var d := Vector3(sin(TAU * i / 8.0) * cos(g), sin(g), cos(TAU * i / 8.0) * cos(g))
		c.look_at_from_position(Vector3(0.5, 2.5, -1) + d * 25.0, Vector3(0.5, 2.5, -1))
		for n in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var f := get_viewport().get_texture().get_image()
		f.convert(Image.FORMAT_RGB8)
		hoja.blit_rect(f, Rect2i(0, 0, 480, 420), Vector2i(i % 4 * 480, i / 4 * 420))
	hoja.save_jpg(a[1], 0.9)
	OS.kill(OS.get_process_id())
