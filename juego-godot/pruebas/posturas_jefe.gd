extends Node3D
## Enseña a un jefe solo, en varios momentos, para revisar el modelo. Uso:
## godot --path juego-godot res://pruebas/posturas_jefe.tscn -- <jefe> <salida.png> <movimiento:segundo:giro> ...


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.42, 0.44, 0.5))
	var a := OS.get_cmdline_user_args()
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.8, 0.6, 0)
	luz.light_energy = 1.7
	add_child(luz)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.6, 0.62, 0.8)
	amb.environment.ambient_light_energy = 0.7
	add_child(amb)
	var lista := a.slice(2)
	var por_fila := mini(3, lista.size())
	var filas := ceili(lista.size() / float(por_fila))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = maxf(filas * 4.75, por_fila * 4.0 / 16.0 * 9.0)
	cam.position = Vector3(0, 0.0 if OS.has_environment("NIVEL") else 6.0, 20) # NIVEL=1: a la altura de los ojos, como la lámina
	add_child(cam)
	cam.look_at(Vector3.ZERO)
	for i in lista.size():
		var q := lista[i].split(":")
		var c: CuerpoJefe = load("res://escenas/criaturas/cuerpo_%s.tscn" % a[0]).instantiate()
		add_child(c)
		c.position = Vector3((i % por_fila - (por_fila - 1) / 2.0) * 4.3, ((filas - 1) / 2.0 - i / por_fila) * 4.75 - 1.9, 0)
		c.rotation.y = float(q[2])
		c.velocidad = 9.0 if q[0] == "carga" else 2.0
		for k in 30:
			c.seguir(1.0 / 60.0)
		c.reproducir(q[0])
		if q[0] in ["zarpazo", "golpe"]:
			c.reproducir("aviso_" + q[0])
			for k in 60:
				c.seguir(1.0 / 60.0)
			c.reproducir(q[0])
		for k in int(float(q[1]) * 60):
			c.seguir(1.0 / 60.0)
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
