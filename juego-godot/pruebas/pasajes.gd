extends Node
## Comprueba los pasos entre zonas: cada salida lleva a una entrada que existe, se puede volver por el mismo sitio, se
## llega mirando hacia dentro y los puntos cardinales casan (se sale por el este y se entra por el oeste).
## Uso: godot --headless --path . res://pruebas/pasajes.tscn -- [vida]

var _fallos := 0


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_pasajes.json"
	Partida.nueva("Prueba", 0)
	Partida.vida = int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 0
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	var sitios := {}
	var pasos := []
	for z: StringName in e.ZONAS:
		e._poner_zona(z)
		await get_tree().physics_frame
		var zona: ZonaMapa = Juego.zona
		sitios[z] = zona.entradas.duplicate()
		for n in zona.find_children("*", "", true, false):
			if n is Salida or n is Pasos.Bajada:
				pasos.append({"de": z, "p": n.global_position, "a": n.zona, "por": n.entrada, "anda": n is Salida, "limites": zona.limites, "y": zona.suelo(n.global_position.x, n.global_position.z)})
		for k: StringName in zona.entradas:
			var p: Vector3 = zona.entradas[k].origin
			if not zona.libre(p.x, p.z):
				_mal("%s: la entrada «%s» cae en sitio cerrado %s" % [z, k, p.snappedf(0.1)])
	for q: Dictionary in pasos:
		var que := "%s %s -> %s por «%s»" % [q.de, q.p.snappedf(0.1), q.a, q.por]
		if not sitios.has(q.a) or not sitios[q.a].has(q.por):
			_mal(que + ": esa entrada no existe")
			continue
		var t: Transform3D = sitios[q.a][q.por]
		var vuelta := pasos.filter(func(o: Dictionary) -> bool: return o.de == q.a and o.a == q.de)
		var cerca := INF
		var otro := {}
		for o: Dictionary in vuelta:
			var d := Vector2(o.p.x - t.origin.x, o.p.z - t.origin.z).length()
			if d < cerca:
				cerca = d
				otro = o
		if cerca > 6.0:
			_mal(que + ": al llegar a %s no hay vuelta cerca (%.1f m)" % [t.origin.snappedf(0.1), cerca])
			continue
		var mira := t.basis * Vector3.BACK
		var fuera: Vector3 = (otro.p - t.origin) * Vector3(1, 0, 1)
		if q.anda and fuera.normalized().dot(mira) > 0.5:
			_mal(que + ": se llega mirando a la salida")
		if q.anda and otro.anda:
			var a := _lado(q)
			var b := _lado(otro)
			if a + b != Vector2.ZERO:
				_mal(que + ": se sale por %s y se entra por %s" % [_nombre(a), _nombre(b)])
		var ida: Transform3D = sitios[q.de].get(otro.por, Transform3D())
		if otro.por in sitios[q.de] and Vector2(ida.origin.x - q.p.x, ida.origin.z - q.p.z).length() > 7.0:
			_mal(que + ": al volver se aparece lejos, en %s" % ida.origin.snappedf(0.1))
		print("  bien  ", que)
	print("PASAJES: ", "todo bien" if _fallos == 0 else "%d avisos" % _fallos, " (%d pasos)" % pasos.size())
	get_tree().quit(_fallos)


func _mal(t: String) -> void:
	_fallos += 1
	print("  AVISO ", t)


## A qué borde de la zona pega una salida.
func _lado(q: Dictionary) -> Vector2:
	var r: Rect2 = q.limites
	var d := [q.p.x - r.position.x, r.end.x - q.p.x, q.p.z - r.position.y, r.end.y - q.p.z]
	return [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][d.find(d.min())]


func _nombre(v: Vector2) -> String:
	return {Vector2.LEFT: "el oeste", Vector2.RIGHT: "el este", Vector2.UP: "el norte", Vector2.DOWN: "el sur"}[v]
