extends Node
## Enseña todos los efectos de los ataques en una sola imagen, en el claro del bosque. Uso:
## godot --path . res://pruebas/ver_efectos.tscn -- <salida.png> [avance de 0 a 1] [hora]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var k := float(a[1]) if a.size() > 1 else 0.45
	get_viewport().disable_3d = true
	Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_efectos.json"
	Partida.nueva("Prueba", 3)
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	await _pasos(3)
	Partida.hora = float(a[2]) if a.size() > 2 else 0.5
	e._poner_zona(&"robleda")
	Juego.modo = Juego.Modo.LEYENDO
	for c in e.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	for c: Node3D in get_tree().get_nodes_in_group(&"criaturas") + Juego.zona.find_children("*", "Vecino", true, false):
		c.visible = false
	Juego.heroe.visible = false
	var o: Vector3 = Juego.zona.entradas[&"inicio"].origin
	var c := Camera3D.new()
	add_child(c)
	c.fov = 34
	c.global_position = o + Vector3(0, 9.5, 15.0)
	c.look_at(o + Vector3(0, 0.4, 0.8))
	c.make_current()
	await _pasos(20)
	var acero := [Vector3(1.0, 1.15, 1.25), Vector3(0.35, 0.72, 1.0), Vector3(0.08, 0.2, 0.42)]
	var fila := [["héroe", {}], ["ladrón", {"radio": 2.0, "ancho": 0.6}], ["caballero", {"ancho": 0.9, "colores": acero}],
		["bestia", {"radio": 2.3, "ancho": 1.35, "garras": 4, "colores": [Vector3(1.4, 1.0, 0.4), Vector3(1.25, 0.2, 0.04), Vector3(0.5, 0.03, 0.05)]}],
		["ciega", {"radio": 2.2, "ancho": 1.0, "garras": 4, "colores": [Vector3(1.0, 0.95, 0.8), Vector3(0.55, 0.42, 0.5), Vector3(0.2, 0.1, 0.18)]}],
		["reina", {"radio": 2.2, "ancho": 1.0, "garras": 5, "colores": [Vector3(1.0, 1.1, 1.25), Vector3(0.35, 0.55, 0.9), Vector3(0.1, 0.15, 0.4)]}]]
	for i in fila.size():
		var op: Dictionary = fila[i][1]
		op.dura = 1000.0
		Efectos.tajo(o + Vector3(-6.2 + i * 2.5, 1.0, -2.6 + (i % 2) * 0.6), 0.0, op)
	Efectos.aviso_circulo(o + Vector3(-5, 0, 2.2), 1.7, 1000.0)
	Efectos.aviso_linea(o + Vector3(-3.0, 0, 3.9), PI / 2, 5.0, 1.4, 1000.0)
	Efectos.onda(o + Vector3(4.6, 0.1, 2.4), 3.5, 7.0)
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.7)
	q.material = ShaderMaterial.new()
	q.material.shader = load("res://sombreadores/fuego.gdshader")
	for i in 2:
		var f := MeshInstance3D.new()
		f.mesh = q if i == 0 else q.duplicate(true)
		f.mesh.material.set_shader_parameter(&"frio", float(i))
		Juego.zona.add_child(f)
		f.global_position = o + Vector3(-1.6 + i * 1.3, 0.9, 0.9)
	await _pasos(2)
	for m in Juego.zona.find_children("*", "MeshInstance3D", true, false):
		if m.material_override is ShaderMaterial and m.material_override.get_shader_parameter(&"avance") != null:
			for t in get_tree().get_processed_tweens():
				t.pause()
			m.material_override.set_shader_parameter(&"avance", k)
	Efectos.polvo(o + Vector3(-1.6, 0, 2.6), 20, 1.6, 0.9)
	Efectos.grava(o + Vector3(0.6, 0, 2.6), 20, 5.0)
	Efectos.chispas(o + Vector3(2.0, 0.6, 1.6), 40, Color(1, 0.5, 0.12), 6.0)
	Efectos.chispas(o + Vector3(3.6, 0.6, 0.4), 26, Color(0.6, 0.88, 1), 6.0)
	await get_tree().create_timer(0.28).timeout
	get_viewport().disable_3d = false
	await _pasos(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	print("EFECTOS listo")
	get_tree().quit()


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame
