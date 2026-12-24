extends Node
## Mide el salto y comprueba sus reglas: hasta dónde llega, qué muros no pasa y que el segundo hay que aprenderlo.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/salto.tscn

const ALTO_TERRAZA := 1.2
var _fallos := 0
var _h: Heroe
var _y0 := 0.0


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba_salto.json"
	Partida.nueva("Prueba", 0)
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	e._poner_zona(&"cripta")
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	_h = Juego.heroe
	# un suelo de pruebas muy por encima de la zona
	for m: Array in [[Vector3(0, 199, 0), Vector3(60, 2, 60)], [Vector3(0, 200.6, -14), Vector3(6, ALTO_TERRAZA, 10)], [Vector3(10, 201.2, -14), Vector3(6, 2.4, 10)]]:
		var s := StaticBody3D.new()
		s.collision_layer = Capas.SUELO
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		f.shape.size = m[1]
		s.add_child(f)
		s.position = m[0]
		add_child(s)
	Juego.modo = Juego.Modo.JUGANDO
	var r := await _saltar(Vector3(0, 200, 20), [0])
	_ver("de pie sube entre 0,85 y 1,1 m (%.2f)" % r.alto, r.alto > 0.85 and r.alto < 1.1)
	r = await _saltar(Vector3(0, 200, 20), [0], Vector2(0, -1))
	_ver("corriendo salta entre 2,7 y 3,4 m (%.2f)" % r.largo, r.largo > 2.7 and r.largo < 3.4)
	r = await _saltar(Vector3(0, 200, 20), [0], Vector2.ZERO, 6)
	_ver("si se suelta pronto salta menos (%.2f)" % r.alto, r.alto < 0.55)
	r = await _saltar(Vector3(0, 200, 20), [0, 34])
	_ver("sin aprenderlo no hay segundo salto (%.2f)" % r.alto, r.alto < 1.1)
	r = await _saltar(Vector3(0, 200, -7.5), [0], Vector2(0, -1))
	_ver("de un salto no sube a una terraza", _h.global_position.y < 200.5)
	Partida.habilidades.append("doble")
	r = await _saltar(Vector3(0, 200, 20), [0, 34])
	_ver("aprendido, llega entre 1,6 y 2 m (%.2f)" % r.alto, r.alto > 1.6 and r.alto < 2.0)
	r = await _saltar(Vector3(0, 200, 20), [0, 34], Vector2(0, -1))
	_ver("con los dos cruza unos 5 m (%.2f)" % r.largo, r.largo > 4.5 and r.largo < 6.2)
	r = await _saltar(Vector3(0, 200, 20), [0, 34, 68])
	_ver("no hay un tercero (%.2f)" % r.alto, r.alto < 2.0)
	r = await _saltar(Vector3(0, 200, -7.5), [0, 34], Vector2(0, -1))
	_ver("con los dos sube a una terraza (y %.2f)" % r.fin.y, r.fin.y > 201.0)
	r = await _saltar(Vector3(10, 200, -7.5), [0, 34], Vector2(0, -1))
	_ver("pero no a dos (y %.2f)" % r.fin.y, r.fin.y < 200.5)
	Partida.habilidades.append("dash")
	r = await _saltar(Vector3(0, 200, 24), [0, 34], Vector2(0, -1), 200, 66)
	_ver("los dos y el dash (%.2f)" % r.largo, r.largo > 6.0 and r.largo < 9.5)
	printerr("SALTO: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## Salta en los cuadros de "cuando"; "suelta" son los cuadros que se mantiene la tecla.
func _saltar(donde: Vector3, cuando: Array, mueve := Vector2.ZERO, suelta := 200, dash := -1) -> Dictionary:
	_h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	_h.colocar(Transform3D(Basis(), donde))
	for i in 30:
		await get_tree().physics_frame
	var alto := 0.0
	var desde := Vector3.INF
	for i in 220:
		_h.control = {"mueve": mueve, "golpe": false, "esquiva": i == dash, "salta": i in cuando, "sube": i < suelta or (i >= 34 and i < 200), "corre": true}
		await get_tree().physics_frame
		alto = maxf(alto, _h.global_position.y - donde.y)
		if desde == Vector3.INF and not _h.is_on_floor():
			desde = _h.global_position
		if i > 5 and _h.is_on_floor():
			break
	var fin := _h.global_position
	return {"alto": alto, "largo": Vector2(fin.x - desde.x, fin.z - desde.z).length(), "fin": fin}


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	_fallos += 0 if bien else 1
