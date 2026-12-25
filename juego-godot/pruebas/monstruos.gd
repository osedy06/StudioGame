extends Node
## Comprueba a los monstruos con cuerpo en 3D: que cada uno se mueve y muere bien, y que al sudario y al cangrejo
## se les vence sabiendo cómo y se paga caro machacando. Aviso: aquí se ve cómo se les vence.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/monstruos.tscn -- [cuerpos|sudario|cangrejo]

var _fallos := 0
var _perdidos := 0


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba_monstruos_%d.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Juego.azar.seed = 7
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	Partida.marcar("susurro_cripta") # el susurro de la entrada para el juego con su charla
	e._poner_zona(&"cripta")
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	var h := Juego.heroe
	h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	Juego.modo = Juego.Modo.JUGANDO
	var solo := OS.get_cmdline_user_args()
	if solo.is_empty() or "cuerpos" in solo:
		await _cuerpos()
	for clase: GDScript in [Sudario, Cangrejo]:
		var como: String = clase.get_global_name()
		if not solo.is_empty() and not como.to_lower() in solo:
			continue
		var a := await _pelea(clase, false)
		_ver("%s, sabiendo: vencido %s en %.0f s, %d corazones" % [como, a[0], a[1], a[2]], a[0] and a[2] <= 3)
		var b := await _pelea(clase, true)
		_ver("%s, machacando: vencido %s en %.0f s, %d corazones" % [como, b[0], b[1], b[2]], b[2] >= a[2] + 3)
	printerr("MONSTRUOS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## Todos los gestos de cada uno existen, y al morir desaparece.
func _cuerpos() -> void:
	var h := Juego.heroe
	var conejos := 0
	for clase: GDScript in [Esqueleto, Lobo, Murcielago, Ahogado, Sudario, Cangrejo, Babosa, Tocon, Conejo, Conejo, Disfrazado]:
		h.colocar(Transform3D(Basis(), Juego.zona.punto(0, 15) + Vector3.UP * 0.1))
		var c: Bicho = Juego.zona.criatura(clase, 0, 12.4)
		if c is Conejo:
			conejos += 1
			c.bestia = conejos == 2
			c._cerca = 1.0
		var gestos := {}
		for i in 60:
			h.curar(99)
			await _segundos(0.1)
			if not is_instance_valid(c):
				break
			if c is Conejo and c.bestia and c.estado == &"quieto":
				h.colocar(Transform3D(Basis(), c.global_position + Vector3(0, 0.1, 1.2)))
			if c is Disfrazado and i == 40:
				for oye in Juego.conversacion.get_connections(): # sin abrir el diálogo, que para el mundo
					Juego.conversacion.disconnect(oye.callable)
				c.recibir_espada(1.0, h.global_position)
			if c is Tocon and i == 5:
				c.recibir_espada(1.0, h.global_position)
			gestos[c.cuerpo.movimiento if c.cuerpo else "dibujo"] = true
		var bien := is_instance_valid(c) and (c.cuerpo and c.cuerpo.is_visible_in_tree()) or clase in [Ahogado, Sudario, Disfrazado]
		if is_instance_valid(c):
			c.morir()
			await _segundos(2.0)
		_ver("%s se mueve %s y al morir se va" % [clase.get_global_name(), gestos.keys()], bien and not is_instance_valid(c))


func _pelea(clase: GDScript, machaca: bool) -> Array:
	var h := Juego.heroe
	h.colocar(Transform3D(Basis(), Juego.zona.punto(0, 12.4) + Vector3.UP * 0.1))
	h.curar(99)
	await _segundos(1.0)
	_perdidos = 0
	var c: Bicho = Juego.zona.criatura(clase, 0, 10)
	var antes: int = h.corazones
	var reloj := 0.0
	var pega := 0.0
	var golpes := 0
	while is_instance_valid(c) and c.viva() and reloj < 120.0:
		await _segundos(0.05)
		reloj += 0.05
		pega -= 0.05
		_perdidos += maxi(0, antes - h.corazones)
		h.curar(99)
		antes = h.corazones
		if not is_instance_valid(c) or not c.viva():
			break
		var v := (c.global_position - h.global_position) * Vector3(1, 0, 1)
		var quiere := 1.7
		var toca := true
		if not machaca:
			if c is Sudario:
				toca = c.estado in [&"aviso", &"abierto"] and c.t > 0.15
				quiere = 1.7 if toca else 2.6
			else:
				toca = c.estado in [&"clavada", &"pelado"] or c.estado in [&"anda", &"quieto"]
				quiere = 3.4 if c.estado in [&"brilla", &"estalla", &"aviso", &"pinza"] else 1.7
		var hacia := v.normalized() * signf(v.length() - quiere) if absf(v.length() - quiere) > 0.25 else Vector3.ZERO
		hacia = hacia.rotated(Vector3.UP, -Juego.giro)
		h.control = {"mueve": Vector2(hacia.x, hacia.z), "golpe": false, "esquiva": false}
		if toca and pega <= 0.0 and v.length() < 2.2:
			golpes += 1
			pega = 0.36 if machaca or c is Cangrejo and golpes % 2 == 1 else 1.0
			c.recibir_espada(1.0, h.global_position)
	h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	var vencido := not is_instance_valid(c) or not c.viva()
	if is_instance_valid(c):
		c.queue_free()
	return [vencido, reloj, _perdidos]


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	_fallos += 0 if bien else 1


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout
