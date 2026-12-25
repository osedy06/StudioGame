extends Node
## Busca caras que ocupan el mismo sitio y miran al mismo lado: en pantalla parpadean o se ven rotas.
## Uso: godot --headless --path . res://pruebas/parpadeos.tscn -- <zona> [vida]

const MINIMO := 0.03          ## metros cuadrados de encuentro a partir de los que se avisa
const CASI := 0.004           ## metros entre dos caras para que se confundan

var _planos := {}             ## plano -> casilla -> caras


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_parpadeos_%s.json" % a[0]
	Partida.nueva("Prueba", 3)
	Partida.vida = int(a[1]) if a.size() > 1 else 0
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	await get_tree().process_frame
	e._poner_zona(StringName(a[0]))
	await get_tree().process_frame
	var avisos := {}
	var todas := {}
	for n: Node in Juego.zona.find_children("*", "MeshInstance3D", true, false) + _internas(Juego.zona):
		todas[n] = true
	for n: Node in todas:
		if n.is_visible_in_tree() and n.mesh and not n.skin and not _vivo(n):
			_mirar(n, avisos)
	var lista := avisos.keys()
	lista.sort_custom(func(x: String, y: String) -> bool: return avisos[x][0] > avisos[y][0])
	for k: String in lista:
		print("  %s: %.2f m2, p. ej. en %s, cara %s" % [k, avisos[k][0], avisos[k][1].snappedf(0.1), avisos[k][2].snappedf(0.1)])
	print("PARPADEOS ", a, ": ", "todo bien" if avisos.is_empty() else "%d parejas" % avisos.size())
	get_tree().quit(avisos.size())


func _internas(de: Node) -> Array:
	var r := []
	for n in de.get_children(true):
		if n is MeshInstance3D and n.owner == null and not de.get_children().has(n):
			r.append(n)
		r.append_array(_internas(n))
	return r


## Lo que se mueve no cuenta: cambia de sitio en cada cuadro.
func _vivo(n: Node) -> bool:
	while n and n != Juego.zona:
		if n is Criatura or n is Vecino or n is Heroe or n is RigidBody3D or n is Mentiras.Tapa: # la tapa repite el terreno punto por punto
			return true
		n = n.get_parent()
	return false


func _quien(n: Node) -> String:
	var p := n.get_parent()
	while p != Juego.zona and p.get_parent() != Juego.zona and p.get_parent():
		p = p.get_parent()
	var g: Script = p.get_script()
	if p is Figura and p.dibujo:
		return "Figura %s" % p.dibujo.resource_path.get_file()
	return "%s (%s)" % [g.get_global_name() if g else p.get_class(), ("" if g else "·") + (String(p.name) if not String(p.name).begins_with("@") else str(p.position.snappedf(0.1)))]


func _mirar(mi: MeshInstance3D, avisos: Dictionary) -> void:
	var t := mi.global_transform
	var quien := _quien(mi)
	for s in mi.mesh.get_surface_count():
		var mat := mi.get_active_material(s)
		if mat is StandardMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var d := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var orden: PackedInt32Array = d[Mesh.ARRAY_INDEX] if d[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		for i in range(0, orden.size() - 2, 3):
			var p := [t * v[orden[i]], t * v[orden[i + 1]], t * v[orden[i + 2]]]
			var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
			if n.length() < 0.02:
				continue
			n = n.normalized()
			if n.y < -0.5: # por debajo no se mira
				continue
			_cara(p, n, quien, avisos)


func _cara(p: Array, n: Vector3, quien: String, avisos: Dictionary) -> void:
	var eje := n.abs().max_axis_index()
	var tri := PackedVector2Array()
	for q: Vector3 in p:
		tri.append(Vector2(q.y, q.z) if eje == 0 else Vector2(q.x, q.z) if eje == 1 else Vector2(q.x, q.y))
	var dist: float = n.dot(p[0])
	var clave := Vector3i((n * 50).round())
	if not _planos.has(clave):
		_planos[clave] = {}
	var caja := Rect2(tri[0], Vector2.ZERO).expand(tri[1]).expand(tri[2])
	var mira := {}
	var capa := roundi(dist / 0.02)
	for i in range(floori(caja.position.x / 2), floori(caja.end.x / 2) + 1):
		for j in range(floori(caja.position.y / 2), floori(caja.end.y / 2) + 1):
			for k in [capa - 1, capa, capa + 1]:
				for o: Array in _planos[clave].get(Vector3i(i, j, k), []):
					mira[o] = true
			_planos[clave].get_or_add(Vector3i(i, j, capa), []).append([tri, dist, quien, p[0]])
	for o: Array in mira:
		if absf(o[1] - dist) > CASI:
			continue
		for trozo in Geometry2D.intersect_polygons(tri, o[0]):
			var area := 0.0
			for i in trozo.size():
				area += trozo[i].cross(trozo[(i + 1) % trozo.size()]) / 2
			if absf(area) > MINIMO:
				var par := " + ".join([quien, o[2]] if quien < o[2] else [o[2], quien])
				if not avisos.has(par):
					avisos[par] = [0.0, p[0], n]
				avisos[par][0] += absf(area)
