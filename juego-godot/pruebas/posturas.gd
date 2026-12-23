extends Node3D
## Enseña al héroe solo, en varias posturas, para revisar el modelo. Uso:
## godot --path juego-godot res://pruebas/posturas.tscn -- salida.png

const LISTA := ["frente", "lado", "espalda", "tres", "andar", "correr", "levanta1", "levanta2", "bloqueo", "dash", "dolor", "tendido"]


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.42, 0.44, 0.5))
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
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.6
	cam.position = Vector3(0, 2.2, 12)
	add_child(cam)
	cam.look_at(Vector3(0, 0.2, 0))
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cuerpos := []
	for i in LISTA.size():
		var h: Heroe = load("res://escenas/personajes/heroe.tscn").instantiate()
		h.process_mode = PROCESS_MODE_DISABLED
		add_child(h)
		h.position = Vector3(-4.1 + (i % 6) * 1.65, 0.75 if i < 6 else -1.75, 0)
		var c: CuerpoHeroe = h.cuerpo
		c.rotation.y = {"frente": 0.0, "lado": PI / 2, "espalda": PI, "tres": 0.6}.get(LISTA[i], 0.9)
		c.fase = 0.08
		var p := c._quieto()
		match LISTA[i]:
			"andar": p = c._marcha(0.0)
			"correr": p = c._marcha(1.0)
			"levanta1": p = c._levantarse(0.3)
			"levanta2": p = c._levantarse(0.6)
			"golpe0": p = c._ataque(0, 0.4)
			"golpe2": p = c._ataque(2, 0.1)
			"bloqueo": p = c._guardia(p, 0.0)
			"dash": p = c._impulso(0.5)
			"dolor": p = c._dolor(0.0)
			"tendido": p = c._tendido(1.0)
		c.pose = p
		c._doblar(0.0, h)
		cuerpos.append(c)
	for k in 40:
		for c in cuerpos:
			c.capa._process(1.0 / 30.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
