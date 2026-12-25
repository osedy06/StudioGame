extends Node
## Comprueba que el mundo se puede recorrer: desde la entrada se llega a cada sitio marcado y desde cualquier sitio se puede volver.
## Prueba casillas de medio metro con el cuerpo del héroe, subiendo escalones, bajando desniveles y, si se pide, con dash.
## Uso: godot --headless --path . res://pruebas/recorrido.tscn -- <zona> <vida> [dash] [ligero] [salto] [doble] [cerrado] [corre]

const PASO := 0.5
const NECESITAN_DASH := ["cofre muralla", "cofre río", "eco_vuelta", "cofre capilla", "cofre lago"]
## Se llega solo corriendo sobre el agua. La prueba da 14,5 m de carrera; el héroe aguanta unos 16.
const NECESITAN_DOBLE := ["cofre peña oeste", "cofre peña este"]
const NECESITAN_LIGERO := ["zapato", "cofre orilla", "cofre estanque", "cofre torre", "pretil", "cofre islote", "islote", "palanca del desagüe", "subida del desagüe", "plata hondo", "los de abajo", "cofre hondo", "entrada desague"]
var _ligero := false
var _salta := false
var _doble := false
var _chiva := false              ## con "cruza" cuenta por dónde se cuela en la espesura
var _espacio: PhysicsDirectSpaceState3D
var _z: ZonaMapa
var _nodos := {}                 # Vector3i(x, z, altura*4) -> índice
var _pos: Array[Vector3] = []
var _sale: Array = []
var _sueltas := []
var _escaleras: Array[Escalera] = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	await _preparar(a)
	_comprobar(a, _explorar(a))


## Monta la zona sin criaturas, tal como la pide la línea de órdenes.
func _preparar(a: PackedStringArray) -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba_%s.json" % "_".join(a)
	Partida.nueva("Prueba", 0)
	Partida.vida = int(a[1])
	Partida.hora = 0.2
	_ligero = "ligero" in a
	_chiva = "cruza" in a
	_doble = "doble" in a
	_salta = _doble or "salto" in a
	if not "cerrado" in a: # con las verjas ya levantadas
		for v: String in ["cripta", "osario", "jardin", "jardin_vuelta", "salas_norte", "salas_tesoro"]:
			Partida.marcar("verja_" + v)
		Partida.marcar("farol")
		for v: String in ["jardin"] + Enigmas.NOMBRES:
			Partida.marcar(Enigmas.bandera(v))
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	if _ligero:
		Partida.habilidades.append("ligero")
	e._poner_zona(StringName(a[0]))
	_z = Juego.zona
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	for i in 3:
		await get_tree().physics_frame
	_espacio = Juego.heroe.get_world_3d().direct_space_state
	for n in _z.get_children():
		if n is Escalera:
			_escaleras.append(n)


## Llena _pos y _sale con todo lo que se alcanza desde la entrada. Devuelve la casilla de partida.
func _explorar(a: PackedStringArray) -> int:
	var dash := "dash" in a
	var ini: Vector3 = _z.entradas[&"ataud" if "cerrado" in a else &"robleda" if a[0] == "bosque" else &"inicio"].origin
	var corre := 0.25 if "corre" in a else 0.0   # la misma prueba con las casillas un poco corridas
	var raiz := _nodo(_suelo(ini + Vector3(corre, 0.5, corre), 2.0))
	var pila := [raiz]
	var visto := {raiz: true}
	var subidas := []            # escalas que aún no se han soltado desde arriba
	for e2 in get_tree().get_nodes_in_group(&"interactivos"):
		if e2 is Cosas.Escala:
			subidas.append(e2)
	while true:
		if pila.is_empty(): # se sueltan las escalas a las que ya se ha llegado por arriba, y se sigue
			for e2: Node3D in subidas.duplicate():
				for n in _pos.size():
					if _pos[n].distance_to(e2.arriba) < 1.0:
						subidas.erase(e2)
						_sueltas.append(e2)
						for m in _pos.size():
							if _pos[m].distance_to(e2.abajo) < 1.0:
								pila.append(m)
						break
			if pila.is_empty():
				break
		var n: int = pila.pop_back()
		for m in _vecinos(n, dash):
			_sale[n].append(m)
			if not visto.has(m):
				visto[m] = true
				pila.append(m)
	return raiz


func _comprobar(a: PackedStringArray, raiz: int) -> void:
	var dash := "dash" in a
	_dibujar("/tmp/recorrido_%s.png" % "_".join(a))
	# ¿Desde dónde se puede volver a la entrada?
	var entra := {}
	for n in _sale.size():
		for m: int in _sale[n]:
			if not entra.has(m):
				entra[m] = []
			entra[m].append(n)
	var vuelve := {raiz: true}
	var pila := [raiz]
	while not pila.is_empty():
		for m: int in entra.get(pila.pop_back(), []):
			if not vuelve.has(m):
				vuelve[m] = true
				pila.append(m)
	var atrapan := []
	for n in _pos.size():
		if not vuelve.has(n):
			atrapan.append(_pos[n])
	var fallos := 0
	for q: String in _z.puntos:
		var cerca := 1e9
		for p in _pos:
			cerca = minf(cerca, p.distance_to(_z.puntos[q]))
		var pide_agua: bool = q in NECESITAN_LIGERO and not (a[0] == "robleda" and q == "entrada desague")
		if cerca <= 1.9 and not _ligero and pide_agua:
			fallos += int(not _doble) # con el segundo salto hay otra manera, y vale
			print("  SE LLEGA SIN PASO LIGERO a ", q)
		if q.begins_with("estaca "): # se mira desde la orilla, a un brazo largo
			print("  ", q, " a ", snappedf(cerca, 0.1), " m")
			fallos += int(cerca > 2.4)
			continue
		if q in NECESITAN_DOBLE:
			if (cerca <= 1.2) != _doble:
				fallos += 1
				print("  AL REVÉS CON EL SEGUNDO SALTO: ", q, " (a ", snappedf(cerca, 0.1), " m)")
			continue
		if cerca > 1.9 and (dash or not q in NECESITAN_DASH) and (_ligero or not pide_agua):
			fallos += 1
			print("  NO SE LLEGA a ", q, " ", _z.puntos[q], " (a ", snappedf(cerca, 0.1), " m)")
		elif cerca <= 1.9 and not dash and q in NECESITAN_DASH:
			print("  ojo: se llega sin dash a ", q)
	if not atrapan.is_empty():
		fallos += 1
		print("  SIN VUELTA: ", atrapan.size(), " casillas, p. ej. ", atrapan.slice(0, 6))
	print("RECORRIDO ", a, ": ", _pos.size(), " casillas, ", _z.puntos.size(), " sitios, ", "todo bien" if fallos == 0 else "%d fallos" % fallos)
	get_tree().quit(fallos)


func _nodo(p: Vector3) -> int:
	var k := Vector3i(roundi(p.x / PASO), roundi(p.z / PASO), roundi(p.y * 4.0))
	for d in [0, -1, 1]:
		if _nodos.has(k + Vector3i(0, 0, d)):
			return _nodos[k + Vector3i(0, 0, d)]
	_nodos[k] = _pos.size()
	_pos.append(p)
	_sale.append([])
	return _pos.size() - 1


## Suelo bajo un punto, o INF si no hay sitio para el cuerpo.
func _suelo(p: Vector3, baja: float) -> Vector3:
	var t := _espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * (baja + 0.5), Capas.SUELO | Capas.SOLIDO))
	if not t or t.normal.y < 0.6 or t.position.y < maxf(_z.y_agua, -2.0):
		return Vector3.INF
	return t.position if _cabe(t.position) and not _dentro_de_lo_macizo(p) else Vector3.INF


## La pared de la espesura es una lámina: de casilla en casilla un salto podría pasarla, y el héroe no.
func _dentro_de_lo_macizo(p: Vector3) -> bool:
	for d: Vector2 in [Vector2.ZERO, Vector2(0.7, 0), Vector2(-0.7, 0), Vector2(0, 0.7), Vector2(0, -0.7)]:
		if not _z.terreno.cerrado(p.x + d.x, p.z + d.y):
			return false
	return true


func _cabe(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.3
	c.height = 0.9
	q.shape = c
	q.transform.origin = p + Vector3.UP * 1.05
	q.collision_mask = Capas.SOLIDO | Capas.LIMITE | Capas.SUELO # los muros rompibles se pueden romper
	return _espacio.intersect_shape(q, 1).is_empty()


func _vecinos(n: int, dash: bool) -> Array:
	var r := []
	var p := _pos[n]
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var s := _suelo(p + d * PASO + Vector3.UP * 0.5, 7.0)
		if s != Vector3.INF:
			r.append(_nodo(s))
		if dash and (s == Vector3.INF or s.y < p.y - 0.6):
			for l: float in [2.0, 2.5, 3.0]:
				var libre := true
				for k in int(l / PASO):
					libre = libre and _cabe(p + d * (k + 1) * PASO + Vector3.UP * 0.1)
				var f := _suelo(p + d * l + Vector3.UP * 0.4, 1.2)
				if libre and f != Vector3.INF:
					r.append(_nodo(f))
					break
	if _ligero:
		for i in 16:
			var d := Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16))
			var q := p + d * PASO
			if _z.agua_en(q.x, q.z) < -90.0 or _z.agua_en(q.x, q.z) > p.y + 0.5:
				continue
			for k in range(2, 30):
				q = p + d * k * PASO
				var y := _z.agua_en(q.x, q.z)
				if y > -90.0:
					if not _cabe(Vector3(q.x, y, q.z)):
						break
					continue
				var f := _suelo(Vector3(q.x, _z.y_agua + 0.65, q.z), 1.0) # la orilla, si no es un acantilado
				if f != Vector3.INF and _z.suelo(q.x, q.z) < f.y + 0.6: # si no, el rayo ha salido por dentro de la roca
					r.append(_nodo(f))
				break
	if _salta:
		_saltos(p, r)
	for e in _escaleras: # las empinadas no caben en casillas de medio metro; que se suben de verdad lo mira caminos.gd
		var pie: Vector3 = e.to_global(Vector3(0, 0, 0.6))
		var cima: Vector3 = e.to_global(Vector3(0, e.alto, -e.escalones * e.huella - 0.6))
		for q: Array in [[pie, cima], [cima, pie]]:
			if p.distance_to(q[0]) < 0.5:
				var s := _suelo(q[1] + Vector3.UP * 0.4, 1.0)
				if s != Vector3.INF:
					r.append(_nodo(s))
	for e: Node3D in _sueltas:
		if p.distance_to(e.arriba) < 1.0:
			r.append(_nodo(_suelo(e.abajo + Vector3.UP * 0.4, 1.0)))
		elif p.distance_to(e.abajo) < 1.0:
			r.append(_nodo(_suelo(e.arriba + Vector3.UP * 0.4, 1.0)))
	return r


## Adónde se llega de un salto (o de dos) en ocho direcciones. Un pelo menos de lo que da el héroe: 0,9 y 1,7 m de alto, 2,75 y 4,5 de largo.
func _saltos(p: Vector3, r: Array) -> void:
	var alto := 1.7 if _doble else 0.9
	var pasos := 9 if _doble else 5
	if not _cabe(p + Vector3.UP * alto):
		return
	for i in 8:
		var d := Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8))
		for k in range(1, pasos + 1):
			var q := p + d * (k * PASO + (0.25 if k == pasos else 0.0))
			if not _cabe(q + Vector3.UP * alto) or not _cabe(p + d * k * PASO + Vector3.UP * alto):
				break
			if k == 1 and not _cabe(q + Vector3.UP * 0.5) or k > 1:
				var f := _suelo(q + Vector3.UP * alto, alto + 1.0 if k > 1 else alto)
				if f != Vector3.INF and f.y > p.y - 1.0:
					if _chiva and not _z.terreno.cerrado(p.x, p.z) and _z.terreno.cerrado(f.x, f.z):
						print("  CRUZA ", p, " -> ", f, " suelo ", _z.suelo(f.x, f.z))
					r.append(_nodo(f))


func _dibujar(ruta: String) -> void:
	var img := _z.terreno.dibujo_mapa()
	for p in _pos:
		var q := Vector2i((Vector2(p.x, p.z) - _z.terreno.origen) * 4.0)
		img.fill_rect(Rect2i(q - Vector2i.ONE, Vector2i(2, 2)).intersection(Rect2i(Vector2i.ZERO, img.get_size())), Color(1, 0.1, 0.1).lerp(Color(1, 1, 0.2), clampf(p.y / 5.0, 0, 1)))
	for n: String in _z.puntos:
		var q := Vector2i((Vector2(_z.puntos[n].x, _z.puntos[n].z) - _z.terreno.origen) * 4.0)
		img.fill_rect(Rect2i(q - Vector2i(3, 3), Vector2i(7, 7)).intersection(Rect2i(Vector2i.ZERO, img.get_size())), Color.BLUE)
	img.save_png(ruta)
