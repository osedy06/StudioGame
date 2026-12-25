extends Node
## ¿Tiene cada vecino sitio para estar y para pasear? Mira si en su círculo hay paredes, muebles, agua o un desnivel,
## y si se puede llegar a hablar con él. Uso: godot --headless --path . res://pruebas/sitio_vecinos.tscn -- [vidas]


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_sitio_vecinos.json"
	Partida.nueva("Prueba", 0)
	var fallos := 0
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	var vidas := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 4
	for vida in vidas:
		Partida.vida = vida
		for z: StringName in e.ZONAS:
			e._poner_zona(z)
			for i in 3:
				await get_tree().physics_frame
			var zona: ZonaMapa = Juego.zona
			var esp := Juego.heroe.get_world_3d().direct_space_state
			for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
				var malos := 0
				var total := 0
				var con := {}
				for r: float in ([0.0] if v.paseo <= 0.0 else [0.0, 0.5, 1.0]):
					for k in (1 if r == 0.0 else 12):
						var p := v._casa + Vector3(sin(k * TAU / 12), 0, cos(k * TAU / 12)) * v.paseo * r
						var c := PhysicsShapeQueryParameters3D.new()
						c.shape = CapsuleShape3D.new()
						c.shape.radius = 0.25
						c.shape.height = 1.4
						c.transform.origin = p + Vector3.UP * 1.0
						c.collision_mask = Capas.SOLIDO | Capas.ROMPIBLE | Capas.SUELO
						var choca := esp.intersect_shape(c, 4)
						total += 1
						if choca or absf(zona.suelo(p.x, p.z) - v._casa.y) > 0.25 or not zona.libre(p.x, p.z):
							malos += 1
							for q in choca:
								var n: Node = q.collider
								con[n.get_parent().name if n.get_parent() != zona else n.get_class()] = true
				# por donde no cabe no pasea: basta con que esté bien plantado y le quede sitio para andar
				var anda := 0
				for k in 12:
					anda += int(v.cabe(v._casa, v._casa + Vector3(sin(k * TAU / 12), 0, cos(k * TAU / 12)) * v.paseo * 0.7))
				if not v.cabe(v._casa, v._casa + Vector3.BACK * 0.01) or (v.paseo > 0.0 and anda < 4):
					fallos += 1
					print("  AVISO vida %d, %s: %s en %s, %d de %d sitios estorban %s, puede ir a %d de 12" % [vida, z, v.id, v._casa.snappedf(0.1), malos, total, con.keys(), anda])
	print("SITIO DE LOS VECINOS: ", "todo bien" if not fallos else "%d avisos" % fallos)
	get_tree().quit(fallos)
