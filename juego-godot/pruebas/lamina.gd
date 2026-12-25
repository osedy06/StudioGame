extends Node3D
## Un modelo en las mismas vistas que su lámina, para compararlos. Uso (con pantalla o xvfb):
## godot --path juego-godot res://pruebas/lamina.tscn -- <salida.png> <modelo.tres> <alto en metros> [giro en grados ...]
## INCLINA=0.61 mira desde arriba, como la cámara del juego (en radianes).
## Vale para modelos/heroe.res y heroina.res, modelos/jefes/<nombre>.tres y para modelos/vecinos/<nombre>.res, y para un codigo/.../cuerpo_<nombre>.gd que cargue su modelo. Sin giros: frente, lado, espalda y tres cuartos.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.set_default_clear_color(Color(0.83, 0.83, 0.82))
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.9, -0.5, 0)
	luz.light_energy = 0.9
	add_child(luz)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color.WHITE
	amb.environment.ambient_light_energy = 0.75
	add_child(amb)
	var alto := float(a[2])
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 500) * int(OS.get_environment("GRANDE") if OS.has_environment("GRANDE") else "1")
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = alto * 1.08
	var baja := float(OS.get_environment("INCLINA")) if OS.has_environment("INCLINA") else 0.0
	cam.position = Vector3(0, alto * 0.45, 0) + Vector3(0, sin(baja), cos(baja)) * 8.0
	cam.rotation.x = -baja
	cam.far = 90
	add_child(cam)
	var giros: Array = a.slice(3) if a.size() > 3 else ["0", "90", "180", "35"]
	var ancho := cam.size * get_viewport().get_visible_rect().size.aspect() / giros.size()
	for i in giros.size():
		if a[1].ends_with(".gd") or "/vecinos/" in a[1] or a[1].get_file().begins_with("hero"): # el cuerpo entero, con sus movimientos
			var c: Node3D = _heroe(a[1]) if a[1].get_file().begins_with("hero") else CuerpoVecino.nuevo(a[1].get_file().get_basename()) if "/vecinos/" in a[1] else load(a[1]).new()
			c.position.x = (i - (giros.size() - 1) / 2.0) * ancho
			c.rotation.y = deg_to_rad(float(giros[i]))
			add_child(c)
			for k in 90:
				c.seguir(1.0 / 60.0)
			if a[1].get_file().begins_with("hero") and OS.has_environment("TRAJE"):
				Partida.traje = OS.get_environment("TRAJE")
				Trajes.vestir(c)
			continue
		var r := load(a[1])
		var m := MeshInstance3D.new()
		m.mesh = r.malla if r is ModeloJefe else r
		m.material_override = r.material if r is ModeloJefe else load(a[1].get_basename() + ".tres")
		m.position.x = (i - (giros.size() - 1) / 2.0) * ancho
		m.rotation.y = deg_to_rad(float(giros[i]))
		add_child(m)
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()


## TRAJE=viaje|montero|luto|guarda le pone esa ropa; sin él, sale con los colores de la lámina.
func _heroe(ruta: String) -> CuerpoHeroe:
	var c: CuerpoHeroe = load("res://escenas/personajes/cuerpo_heroe.tscn").instantiate()
	Aspecto.dar_cuerpo(c, {"cuerpo": "mujer" if "heroina" in ruta else "hombre"})
	return c
