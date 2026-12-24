extends Node
## Hace el retrato del Ladrón para las conversaciones. Uso: xvfb-run -a godot --path . res://pruebas/retrato_ladron.tscn


func _ready() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(420, 440)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.35, 0.5, 0)
	luz.light_energy = 1.3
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
	var c: CuerpoLadron = load("res://escenas/criaturas/cuerpo_ladron.tscn").instantiate()
	c.rotation.y = 0.3
	v.add_child(c)
	c.reproducir("reposo")
	for i in 12:
		c.seguir(1.0 / 30.0)
	var cara := c.donde("cabeza")
	cam.look_at_from_position(cara + Vector3(0, 0.0, 3.9), cara + Vector3(0, 0.0, 0))
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png("res://arte/retratos/ladron.png")
	get_tree().quit()
