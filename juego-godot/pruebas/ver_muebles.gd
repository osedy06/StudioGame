extends Node3D
## Todos los objetos de Muebles en fila, vistos por delante y por detrás. -- <salida.jpg>


func _ready() -> void:
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.9, 0.6, 0)
	luz.shadow_enabled = true
	luz.light_energy = 1.3
	add_child(luz)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("5a6f55")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("9aa4c0")
	e.environment.ambient_light_energy = 0.7
	add_child(e)
	var i := 0
	for lado in 2:
		for n: String in Muebles.TALLAS:
			var m := MeshInstance3D.new()
			m.mesh = Muebles.malla(n)
			m.position = Vector3((i % 9) * 3.1 - 12.4, 0, (i / 9) * 5.2 - 8.0)
			m.rotation.y = 0.45 + lado * PI
			add_child(m)
			i += 1
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 17.5
	c.position = Vector3(0, 22, 24)
	add_child(c)
	c.look_at(Vector3(0, 0.6, 0))
	for k in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.9)
	get_tree().quit()
