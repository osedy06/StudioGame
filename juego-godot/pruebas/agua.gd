extends Node
## Andar por el agua, lo que enseña el jefe del pantano: sostiene parado y corriendo, deja saltar, no sirve para salir del mapa y
## no ayuda a quien no lo sabe. Uso: godot --headless --fixed-fps 60 --path juego-godot res://pruebas/agua.tscn

var _fallos := 0
var _p: Node
var _hz := Engine.physics_ticks_per_second


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_agua_%d.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	for z: String in ["pantano", "bosque", "robleda", "mina"]:
		Partida.marcar("susurro_" + z)
	_p = load("res://escenas/principal.tscn").instantiate()
	add_child(_p)
	get_viewport().disable_3d = true
	await _pasos(5)
	await _ir(&"pantano")
	var tenia: int = Juego.heroe.corazones
	await _poner(Vector3(60, -0.33, 26))
	await _pasos(_hz)
	_ver("sin saberlo, el agua se lo traga", Juego.heroe.corazones < tenia)
	await _pasos(_hz)
	Partida.marcar("caminante_pantano")
	Partida.habilidades.append("agua")
	await _ir(&"pantano")
	await _poner(Vector3(60, -0.33, 26))
	await _pasos(_hz * 5)
	var h := Juego.heroe
	_ver("parado cinco segundos, aguanta (y %.2f)" % h.global_position.y, absf(h.global_position.y + 0.33) < 0.1 and not h.en_el_aire())
	h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "salta": true}
	var alto := -9.0
	for i in _hz:
		await _pasos(1)
		alto = maxf(alto, h.global_position.y)
	_ver("salta desde el agua (%.2f) y vuelve a pisarla (%.2f)" % [alto, h.global_position.y], alto > 0.35 and absf(h.global_position.y + 0.33) < 0.1)
	await _anda(Vector2(0, -1), 3.0)
	_ver("sube solo a la orilla (y %.2f, z %.1f)" % [h.global_position.y, h.global_position.z], h.global_position.y > -0.1 and h.is_on_floor())
	var j: Caminante = Juego.zona._caminante
	_ver("ya vencido, el islote sigue siendo un islote", not j.viva() and not j.despierta() and j.estado == Caminante.Estado.CALMADO)
	var cofre: Vector3 = Juego.zona.puntos["cofre islote"]
	await _poner(cofre + Vector3(-1.2, 0.5, 0.6))
	await _pasos(_hz)
	var abre := false
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		abre = abre or (n is Cosas.Cofre and n.id == "islote" and n.disponible(h))
	_ver("y su cofre se alcanza (y %.2f)" % h.global_position.y, abre and h.is_on_floor())
	for z: StringName in [&"pantano", &"bosque", &"robleda", &"mina"]:
		await _bordes(z)
	print("AGUA: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## Desde el agua de cada zona, corriendo hacia los ocho lados, nadie se sale del mundo.
func _bordes(z: StringName) -> void:
	await _ir(z)
	var m := Juego.zona as ZonaMapa
	var fuera := 0
	var prueba := 0
	for a: Dictionary in m.aguas:
		var caja: Rect2 = a.caja.intersection(m.limites)
		var sitios := []
		for i in 200:
			var q := caja.position + Vector2(fmod(i * 0.618034, 1.0), fmod(i * 0.754878, 1.0)) * caja.size
			if m.agua_en(q.x, q.y) > -90.0:
				sitios.append(q)
				if sitios.size() == 2:
					break
		for s: Vector2 in sitios:
			for k in 4:
				await _poner(Vector3(s.x, a.y + 0.02, s.y))
				Juego.heroe.invulnerable = 99.0
				await _anda(Vector2.from_angle(k * TAU / 4), 2.0 if z == &"pantano" else 3.0)
				var p := Juego.heroe.global_position
				prueba += 1
				if Juego.zona == m and not m.limites.grow(0.6).has_point(Vector2(p.x, p.z)):
					fuera += 1
					print("    fuera: ", p)
				if Juego.zona != m or Juego.modo != Juego.Modo.JUGANDO:
					await _ir(z)
					m = Juego.zona
	_ver("%s: por el agua no se sale del mapa (%d carreras)" % [z, prueba], fuera == 0)


func _anda(hacia: Vector2, seg: float) -> void:
	var l := Basis(Vector3.UP, -Juego.giro) * Vector3(hacia.x, 0, hacia.y)
	Juego.heroe.control = {"mueve": Vector2(l.x, l.z), "golpe": false, "esquiva": false, "corre": true}
	await _pasos(int(seg * _hz))
	Juego.heroe.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}


func _poner(p: Vector3) -> void:
	_p._colocar(Transform3D(Basis(), p))
	Juego.heroe.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	await _pasos(2)


func _ir(z: StringName) -> void:
	_p._poner_zona(z)
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		if not c is Caminante:
			c.queue_free()
	Juego.modo = Juego.Modo.JUGANDO
	await _pasos(4)


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	_fallos += 0 if bien else 1
