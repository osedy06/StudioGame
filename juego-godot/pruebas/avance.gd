extends Node
## El porcentaje de avance: empieza en nada, solo sube, llega a 100 con todo y no cuenta cosas que no existen.
## Uso: godot --headless --path . res://pruebas/avance.tscn

var _fallos := 0


func _ready() -> void:
	Sonido.silencio = true
	Calidad.automatico = false
	get_viewport().disable_3d = true
	Partida.ruta = "user://partida_avance.json"
	Partida.nueva("Prueba", 0)
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	await get_tree().process_frame
	_ver("una partida nueva empieza casi en cero", Avance.ciento(Avance.total()) <= 1)
	var cofres := {}
	var codigo := ""
	for r: String in _guiones("res://codigo"):
		codigo += FileAccess.get_file_as_string(r)
	for z: StringName in e.ZONAS:
		if String(z).begins_with("posada"):
			continue
		_ver("%s tiene su avance" % z, Avance.HECHOS.has(String(z)))
		e._poner_zona(z)
		await get_tree().process_frame
		var m: ZonaMapa = Juego.zona
		for c: Node in m.find_children("*", "", true, false):
			if c is Cosas.Cofre and not c is Disfrazado:
				cofres[c.id] = String(z)
		var n := _se_ve(m)
		_ver("%s: casillas que se ven andando, %d; apuntadas, %d" % [z, n, Avance.CASILLAS[String(z)]], absi(n - Avance.CASILLAS[String(z)]) <= Avance.CASILLAS[String(z)] * 0.03)
	var contados := {}
	for z: String in Avance.HECHOS:
		for q: Array in Avance.HECHOS[z]:
			for b: String in q.slice(1):
				if b.begins_with("acertijo_"): # la marca la decide Enigmas.bandera
					if not b in (["jardin"] + Enigmas.NOMBRES).map(Enigmas.bandera):
						sueltas.append(b)
					continue
				if b.begins_with("cofre_"):
					contados[b.trim_prefix("cofre_")] = z
	_ver("todos los cofres cuentan, cada uno en su región: %s" % [cofres.keys().filter(func(c: String) -> bool: return contados.get(c, "") != cofres[c])], cofres.keys().all(func(c: String) -> bool: return contados.get(c, "") == cofres[c]))
	_ver("no se cuentan cofres que no están: %s" % [contados.keys().filter(func(c: String) -> bool: return not cofres.has(c))], contados.keys().all(func(c: String) -> bool: return cofres.has(c)))
	Partida.nueva("Prueba", 0)
	var antes := 0.0
	var sube := true
	for z: String in Avance.HECHOS:
		Partida.mapas[z] = {"visto": "2".repeat(int(Avance.CASILLAS[z] * 0.9))}
		for q: Array in Avance.HECHOS[z]:
			var b: String = q[1]
			if b.begins_with("sabe:"):
				Partida.habilidades.append(b.trim_prefix("sabe:"))
			else:
				Partida.banderas[b] = true
			sube = sube and Avance.total() > antes
			antes = Avance.total()
		_ver("%s llega a 100" % z, Avance.ciento(Avance.de(z)) == 100)
	_ver("solo sube y acaba en 100", sube and Avance.ciento(Avance.total()) == 100)
	Partida.banderas.erase("cofre_tumba")
	_ver("si falta algo, no pone 100", Avance.ciento(Avance.total()) == 99 and Avance.ciento(Avance.de("robleda")) < 100)
	var sueltas := []
	for z: String in Avance.HECHOS:
		for q: Array in Avance.HECHOS[z]:
			for b: String in q.slice(1):
				if b.begins_with("acertijo_"): # la marca la decide Enigmas.bandera
					if not b in (["jardin"] + Enigmas.NOMBRES).map(Enigmas.bandera):
						sueltas.append(b)
					continue
				var trozo := b.trim_prefix("sabe:").trim_prefix("cofre_").trim_prefix("hallazgo_").trim_prefix("susurro_")
				if not codigo.contains('"%s"' % trozo):
					sueltas.append(b)
	_ver("todo lo que cuenta existe en el juego: %s" % [sueltas], sueltas.is_empty())
	printerr("AVANCE: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## Lo que se llega a ver recorriendo a pie todo lo que no es pared, desde las entradas.
func _se_ve(m: ZonaMapa) -> int:
	var u := m._util
	var pisado := {}
	var cola: Array[Vector2i] = []
	for e: Transform3D in m.entradas.values():
		cola.append(Vector2i(floori(e.origin.x), floori(e.origin.z)))
	while not cola.is_empty():
		var p: Vector2i = cola.pop_back()
		if pisado.has(p) or not u.has_point(p) or m.terreno.cerrado(p.x + 0.5, p.y + 0.5):
			continue
		pisado[p] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			cola.append(p + d)
	m._visto.fill(48)
	for p: Vector2i in pisado:
		if p.x % 2 == 0 and p.y % 2 == 0:
			Juego.heroe.global_position = Vector3(p.x + 0.5, 0, p.y + 0.5)
			m._t_mapa = 0.0
			m._process(0.0)
	return m._visto.size() - m._visto.count(48)


func _guiones(d: String) -> Array:
	var l := Array(DirAccess.get_files_at(d)).filter(func(f: String) -> bool: return f.ends_with(".gd") and f != "avance.gd").map(func(f: String) -> String: return d + "/" + f)
	for s: String in DirAccess.get_directories_at(d):
		l.append_array(_guiones(d + "/" + s))
	return l


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	if not bien:
		_fallos += 1
