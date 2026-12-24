extends Node
## Hace los retratos de las conversaciones con los modelos de los vecinos. Uso: xvfb-run -a godot --path . res://pruebas/retratos.tscn


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://arte/retratos"))
	var v := SubViewport.new()
	v.size = Vector2i(420, 440)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.6, 0.7, 0)
	luz.light_energy = 1.05
	v.add_child(luz)
	var aire := WorldEnvironment.new()
	aire.environment = Environment.new()
	aire.environment.background_mode = Environment.BG_COLOR
	aire.environment.background_color = Color(0, 0, 0, 0)
	aire.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire.environment.ambient_light_color = Color(0.75, 0.75, 0.88)
	aire.environment.ambient_light_energy = 0.75
	v.add_child(aire)
	var cam := Camera3D.new()
	cam.fov = 20
	v.add_child(cam)
	for q: String in CuerpoVecino.MANERAS:
		var c := CuerpoVecino.nuevo(q)
		c.rotation.y = 0.28
		c.mira = 0.1
		v.add_child(c)
		for i in 60:
			c.seguir(1.0 / 60.0)
		var alto: float = c._j[2].y
		cam.look_at_from_position(Vector3(0, alto + 0.15, 2.75), Vector3(0, alto - 0.03, 0))
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("res://arte/retratos/%s.png" % q)
		if q == "fermin": # cuerpo entero, para su reflejo en el agua
			c.mira = 0.0
			cam.look_at_from_position(Vector3(0, 0.9, 6.0), Vector3(0, 0.9, 0))
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := v.get_texture().get_image()
			var r := img.get_used_rect()
			img = img.get_region(r)
			img.resize(int(96.0 * r.size.x / r.size.y), 96, Image.INTERPOLATE_NEAREST)
			img.save_png("res://arte/vecinos/fermin_reflejo.png")
		c.free()
	get_tree().quit()
