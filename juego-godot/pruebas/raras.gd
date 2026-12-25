extends Node
## Comprueba a las criaturas que engañan: la estatua que solo se mueve si no la miran y el cofre que muerde.
## Uso: godot --headless --path . res://pruebas/raras.tscn

var _fallos := 0


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba_raras.json"
	Partida.nueva("Prueba", 0)
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	Partida.marcar("susurro_cripta") # el susurro de la entrada para el juego con su charla
	e._poner_zona(&"cripta")
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	var z: ZonaMapa = Juego.zona
	var h := Juego.heroe
	h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	Juego.modo = Juego.Modo.JUGANDO
	h.rumbo = PI                       # mira al norte
	h.colocar(Transform3D(Basis(), z.punto(0, 12) + Vector3.UP * 0.1))
	var s: Criatura = z.criatura(Estatua, 0, 8)
	await _segundos(2.0)
	_ver("mirándola no se mueve", s.global_position.distance_to(z.punto(0, 8)) < 0.3)
	_ver("de piedra no le entra la espada", s.recibir_espada(1.0, h.global_position) == &"bloqueo")
	h.rumbo = 0.0                      # le da la espalda
	var antes: int = h.corazones
	var golpeada := false
	for i in 40:
		await _segundos(0.1)
		if s.estado == &"abierta":
			golpeada = s.recibir_espada(1.0, h.global_position) == &"golpe"
			break
	_ver("de espaldas se acerca y golpea", h.corazones < antes)
	_ver("después de golpear queda abierta", golpeada)
	s.queue_free()
	h.curar(99)
	h.invulnerable = 0.0
	var m: Criatura = z.criatura(Mimico, 3, 12)
	await _segundos(1.0)
	_ver("el cofre espera quieto", m.estado == &"quieto")
	h.colocar(Transform3D(Basis(), z.punto(2, 12) + Vector3.UP * 0.1))
	antes = h.corazones
	var boca := false
	for i in 60:
		await _segundos(0.1)
		boca = boca or m.estado == &"boca"
	_ver("al acercarse muerde", h.corazones < antes)
	_ver("y a veces se queda con la boca abierta", boca)
	printerr("RARAS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	_fallos += 0 if bien else 1


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
