extends Node
## Las partidas de antes de la 0.26, cuando el cementerio era una esquina de Robleda: lo guardado allí pasa a su zona, y quien
## guardó en cualquier otro punto del pueblo aparece de pie y con sitio para moverse.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/mudanza.tscn

var _fallos := 0
var _e: Node


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_mudanza.json"
	var f := FileAccess.open(Partida.ruta, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 5, "nombre": "Prueba", "vida": 1, "hora": 0.3, "banderas": {"bestia_plaza": true, "cofre_tumba": true},
		"lugar": {"zona": "robleda", "x": -28.5, "y": 0.0, "z": 30.0}, "descanso": {"zona": "robleda", "x": 0.0, "y": 0.0, "z": 26.0},
		"plumas": [{"zona": "robleda", "x": -20.0, "y": 0.0, "z": 30.0, "texto": "a", "vida": 0}, {"zona": "robleda", "x": 5.0, "y": 0.0, "z": 6.0, "texto": "b", "vida": 0}],
		"notas": [{"quien": "Lápida", "texto": "c", "vida": 0, "zona": "robleda"}, {"quien": "Bruno", "texto": "d", "vida": 0, "zona": "robleda"}]}))
	f.close()
	Partida.cargar()
	_ver("quien guardó en el cementerio sigue en él", Partida.lugar.zona == "cementerio" and Partida.descanso.zona == "robleda")
	_ver("sus plumas y sus notas también", Partida.plumas[0].zona == "cementerio" and Partida.plumas[1].zona == "robleda" and Partida.notas[0].zona == "cementerio" and Partida.notas[1].zona == "robleda")
	Partida.guardar()
	Partida.lugar.zona = ""
	Partida.cargar()
	_ver("y no se muda dos veces", Partida.lugar.zona == "cementerio" and Partida.plumas[1].zona == "robleda")
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _barrer(&"cementerio", Rect2(-41, 15, 26, 22))
	await _barrer(&"robleda", Rect2(-45, -22, 98, 58))
	printerr("MUDANZA: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## Lo alto que era el pueblo en cada punto hasta la 0.25.
func _antes(x: float, z: float) -> float:
	if z < -3.0 or (z > 14.0 and z < 22.0 and x < -18.0):
		return 2.4
	return 1.2 if (x < -22.0 and z < 14.0) or (x < -9.0 and z < 4.0) else 0.0


## Prueba a abrir la partida en puntos salteados, a la altura que tenían.
func _barrer(zona: StringName, r: Rect2) -> void:
	_e._poner_zona(zona)
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.free()
	Juego.zona.set(&"_bestia", null)
	Juego.modo = Juego.Modo.PORTADA
	await get_tree().physics_frame
	var z: ZonaMapa = Juego.zona
	var malos := []
	var n := 0
	for i in int(r.size.x / 3.1):
		for j in int(r.size.y / 3.1):
			var p := Vector3(r.position.x + i * 3.1, 0.0, r.position.y + j * 3.1)
			p.y = _antes(p.x, p.z)
			if z.agua_en(p.x, p.z) > -90.0:
				continue
			n += 1
			await _e._colocar_guardado(p)
			var h := Juego.heroe.global_position
			var hay := Juego.suelo_en(h.x, h.z, h.y + 1.0)
			if z.terreno.cerrado(h.x, h.z) or hay < z.suelo(h.x, h.z) - 0.3 or h.y - hay > 3.5 or _e.hueco_cerca(h).distance_to(h) > 0.6:
				malos.append([p, h.snappedf(0.1)])
	_ver("%s: %d sitios guardados, ninguno dentro de una pared %s" % [zona, n, malos.slice(0, 8)], malos.is_empty())


func _ver(que: String, bien: bool) -> void:
	print("  bien   " if bien else "  FALLA  ", que)
	_fallos += int(not bien)
