extends SceneTree
## Repasa todos los movimientos de un jefe sin dibujarlos: huesos sanos, brazos sin estirar y pies sin hundirse. Uso:
## godot --headless --path juego-godot -s res://pruebas/comprobar_jefe.gd -- bestia_sin_ojos

const LISTAS := {"ladron": ["reposo", "andar", "correr", "risa", "aviso_tajos", "tajos", "aviso_giro", "giro", "aviso_robo", "robo", "atrapa", "herido", "derrota"],
	"caballero": ["reposo", "imita", "andar", "correr", "guardia", "aviso_tajo", "tajo", "aviso_estocada", "estocada", "choque", "aturdido", "levanta", "herido", "derrota"],
	"reina": ["reposo", "deslizar", "aviso_tajo", "tajo", "aviso_manos", "manos", "aviso_lamento", "lamento", "rabia", "herida", "derrota"],
	"bestia_sin_ojos": ["dormido", "reposo", "escuchar", "andar", "aviso_zarpazo", "zarpazo", "aviso_golpe", "golpe", "aviso_carga", "carga", "rugido", "choque", "aturdido", "herido", "derrota"]}


func _initialize() -> void:
	var c: Node3D = load("res://escenas/criaturas/cuerpo_%s.tscn" % OS.get_cmdline_user_args()[0]).instantiate()
	root.add_child(c)
	await process_frame
	var fallos := 0
	for izquierda in [false, true]:
		c.izquierda = izquierda
		for n: String in LISTAS[OS.get_cmdline_user_args()[0]]:
			c.velocidad = 8.0 if n == "carga" else 1.7
			c.pose = c.base() # cada uno se prueba desde cero, no levantándose del anterior
			var dura: float = c.reproducir(n)
			var mal := ""
			for k in 150:
				c.seguir(1.0 / 50.0)
				for i in c._g.size():
					var g: Transform3D = c._g[i]
					if not g.is_finite() or not c._id.keys()[i].begins_with("arma") and absf(g.basis.determinant() - 1.0) > 0.02:
						mal = "hueso roto: %s" % c._id.keys()[i]
				for l: String in ["_d", "_i"]:
					var a: int = c._id["antebrazo" + l]
					var m: int = c._id["mano" + l]
					if absf(c._g[a].origin.distance_to(c._g[m].origin) - c._j[a].distance_to(c._j[m])) > 0.01:
						mal = "antebrazo estirado"
					if c._id.has("pie" + l) and c._g[c._id["pie" + l]].origin.y < 0.1 and n != "derrota":
						mal = "pie hundido"
			print("%-14s %s" % [n, "bien" if mal == "" else "MAL: " + mal], "" if dura == 0.0 else "  (%.2f s)" % dura)
			fallos += int(mal != "")
	print("Fallos: %d" % fallos)
	quit(1 if fallos else 0)
