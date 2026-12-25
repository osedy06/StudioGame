extends "res://pruebas/recorrido.gd"
## Anda la zona con el héroe de verdad, no con casillas: sube y baja cada cuesta y cada escalera por el centro y por los lados,
## y va de un sitio marcado al siguiente. Avisa de dónde se atasca, de suelo abierto al que no se llega y de adornos que flotan.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/caminos.tscn -- <zona> <vida> [dash] [ligero] [salto] [doble]

const CERCA := 0.35
var _fallos := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	await _preparar(a)
	Juego.modo = Juego.Modo.JUGANDO
	for s: Variant in _z.find_children("*", "", true, false):
		if not is_instance_valid(s):
			continue
		if s is Salida or s is Fango or s is Mentiras.SueloFalso or s is EstructuraRompible or s is RigidBody3D:
			s.free() # se prueba el suelo: ni los viajes, ni lo que se rompe o se empuja
	var raiz := _explorar(a)
	_huecos()
	_flotan()
	if not _salta: # con saltos las casillas pasan por encima de cosas, y andando no
		await _cuestas()
		await _rutas(raiz)
	print("CAMINOS ", a, ": ", "todo bien" if _fallos == 0 else "%d avisos" % _fallos)
	get_tree().quit(_fallos)


func _aviso(t: String) -> void:
	_fallos += 1
	print("  ", t)


## Suelo que parece abierto y al que no se llega, junto en manchas de cinco metros cuadrados o más.
func _huecos() -> void:
	var t := _z.terreno
	var pisado := {}
	for p in _pos:
		for d: Vector2 in [Vector2.ZERO, Vector2(0.8, 0), Vector2(-0.8, 0), Vector2(0, 0.8), Vector2(0, -0.8)]:
			pisado[t.indice(p.x + d.x, p.z + d.y)] = true
	var faltan := {}
	for j in range(1, t.fondo - 1):
		for i in range(1, t.ancho - 1):
			var n := i + j * t.ancho
			var x := t.origen.x + i + 0.5
			var z := t.origen.y + j + 0.5
			if _z.libre(x, z) and not pisado.has(n) and t.altura[n] > maxf(_z.y_agua, -1.0) and _suelo(Vector3(x, t.altura[n] + 0.5, z), 1.0) != Vector3.INF:
				faltan[n] = true
	while not faltan.is_empty():
		var pila := [faltan.keys()[0]]
		var suma := Vector2.ZERO
		var cuantos := 0
		while not pila.is_empty():
			var n: int = pila.pop_back()
			if faltan.erase(n):
				cuantos += 1
				suma += Vector2(n % t.ancho, n / t.ancho)
				for d: int in [1, -1, t.ancho, -t.ancho]:
					pila.append(n + d)
		if cuantos >= 5:
			var c := suma / cuantos + t.origen + Vector2(0.5, 0.5)
			_aviso("SUELO SIN ACCESO: %d m2 alrededor de %s (alto %.1f)" % [cuantos, c.snappedf(0.1), t.h(c.x, c.y)])


func _flotan() -> void:
	for n in _z.find_children("*", "", true, false):
		if not (n is Figura or n is Recurso or n is Interactivo or n is Edificio or n is Vecino) or n is TratoLadron.Balanza or n.get_parent() != _z: # la balanza va sobre el puesto
			continue
		var p: Vector3 = n.global_position
		var t := _espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 6.0, Capas.SUELO))
		if not t or absf(t.position.y - p.y) > 0.12:
			_aviso("MAL APOYADO: %s en %s (suelo a %s)" % [n.get("nombre") if n.get("nombre") else n.dibujo.resource_path.get_file() if n.get("dibujo") is Texture2D else n.get_class(), p.snappedf(0.1), snappedf(t.position.y, 0.1) if t else "nada"])


## Anda en línea recta hasta un punto. Devuelve lo que le ha faltado, en metros en plano.
func _ir(hasta: Vector3, cerca := CERCA) -> float:
	var h := Juego.heroe
	var mejor := 1e9
	var parado := 0
	while true:
		if Juego.modo != Juego.Modo.JUGANDO: # algo ha hablado al pasar (un susurro, un cartel): se cierra y se sigue
			var p: Paneles = get_tree().root.find_children("*", "Paneles", true, false)[0]
			p._al_acabar = Callable()
			p._cerrar()
			get_tree().paused = false
			Juego.modo = Juego.Modo.JUGANDO
		var d := Vector2(hasta.x - h.global_position.x, hasta.z - h.global_position.z)
		if d.length() < cerca:
			return 0.0
		if d.length() < mejor - 0.02:
			mejor = d.length()
			parado = 0
		else:
			parado += 1
			if parado > 25:
				return mejor
		h.vivo = true
		h.invulnerable = 1.0
		h.control = {"mueve": d.normalized().rotated(Juego.giro), "golpe": false, "esquiva": false, "corre": false}
		await get_tree().physics_frame
	return 0.0


func _poner(p: Vector3) -> void:
	Juego.heroe.colocar(Transform3D(Basis(), p + Vector3.UP * 0.05))
	Juego.heroe.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	for i in 4:
		await get_tree().physics_frame


func _cuestas() -> void:
	for n in _z.find_children("*", "", true, false):
		if not (n is Rampa or n is Escalera):
			continue
		var largo: float = n.largo if n is Rampa else n.escalones * n.huella
		var que := "la cuesta" if n is Rampa else "la escalera"
		for lado: float in [0.0, -1.0, 1.0]:
			var x: float = lado * (n.ancho / 2 - 0.55)
			var pie: Vector3 = n.to_global(Vector3(x, 0, 1.3))
			var cima: Vector3 = n.to_global(Vector3(x, n.alto, -largo - 0.8))
			for q: Array in [["pie", pie], ["cima", cima]]:
				if _suelo(q[1] + Vector3.UP * 0.5, 0.7) == Vector3.INF:
					_aviso("%s en %s: no hay sitio en %s (lado %d)" % [que, n.position.snappedf(0.1), q[0], lado])
			await _poner(pie)
			var f := await _ir(cima)
			if f > 0.0 or absf(Juego.heroe.global_position.y - cima.y) > 0.4:
				_aviso("NO SE SUBE por %s en %s, lado %d (se queda en %s)" % [que, n.position.snappedf(0.1), lado, Juego.heroe.global_position.snappedf(0.1)])
			await _poner(cima)
			f = await _ir(pie)
			if f > 0.0 or absf(Juego.heroe.global_position.y - pie.y) > 0.4:
				_aviso("NO SE BAJA por %s en %s, lado %d (se queda en %s)" % [que, n.position.snappedf(0.1), lado, Juego.heroe.global_position.snappedf(0.1)])


## De cada sitio marcado al siguiente, por el camino más corto de casillas y con los pies del héroe.
func _rutas(raiz: int) -> void:
	var desde := {raiz: -1}
	var cola := [raiz]
	var i := 0
	while i < cola.size():
		for m: int in _sale[cola[i]]:
			if not desde.has(m) and _pos[m].distance_to(_pos[cola[i]]) < 1.2: # sin saltos ni dash
				desde[m] = cola[i]
				cola.append(m)
		i += 1
	var malos := {}
	var andado := {}
	for q: String in _z.puntos:
		var fin := -1
		var d := 1.9
		for n: int in desde:
			if _pos[n].distance_to(_z.puntos[q]) < d:
				d = _pos[n].distance_to(_z.puntos[q])
				fin = n
		if fin < 0:
			continue
		var ruta := []
		while fin >= 0:
			ruta.push_front(_pos[fin])
			if andado.has(fin):
				break
			andado[fin] = true
			fin = desde[fin]
		await _poner(ruta[0])
		for p: Vector3 in ruta:
			if await _ir(p) > 0.0:
				var c := p.snappedf(1.0)
				if not malos.has(c):
					malos[c] = true
					_aviso("SE ATASCA yendo a «%s»: en %s, hacia %s" % [q, Juego.heroe.global_position.snappedf(0.1), p.snappedf(0.1)])
				await _poner(p)
