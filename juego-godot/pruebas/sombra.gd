extends Node
## La Reina esquiva con un dash y se la puede pillar al salir; vencida, ese dash hiere a los monstruos que cruza. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/sombra.tscn
## Con FOTOS=<carpeta> y pantalla, guarda imágenes.

var _fallos := 0
var _e: Node
var _h: Heroe
var _hz := Engine.physics_ticks_per_second
var _fotos := OS.get_environment("FOTOS")


func _ready() -> void:
	Sonido.silencio = true
	Calidad.automatico = false
	Partida.ruta = "user://partida_sombra_%d.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.habilidades = ["dash"]
	Partida.marcar("susurro_cripta")
	Juego.azar.seed = 4
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	get_viewport().disable_3d = true
	await _pasos(3)
	_e._poner_zona(&"cripta")
	Juego.modo = Juego.Modo.JUGANDO
	_h = Juego.heroe
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.free()
	await _reina()
	await _heroe()
	print("SOMBRA: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	_fallos += 0 if bien else 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(como: String) -> void:
	if _fotos == "":
		return
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_fotos, como])
	get_viewport().disable_3d = true


func _manda(c := {}) -> void:
	_h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": false}.merged(c, true)


func _reina() -> void:
	for a_tiempo: bool in [true, false]:
		var r: Reina = Juego.zona.criatura(Reina, 0, -19)
		await _pasos(5)
		_h.reponer()
		_h.colocar(Transform3D(Basis(), Juego.zona.punto(0, -17.2) + Vector3.UP * 0.1))
		_e.camara.colocar_en_heroe()
		_h.rumbo = PI
		_manda()
		r._ir(Reina.Estado.FLOTA)
		r._pausa = 9.0
		await _pasos(2)
		_manda({"golpe": true})
		await _pasos(int(_hz * 0.2))
		_ver("atacarla mientras flota la hace esquivar", r.estado == Reina.Estado.ESQUIVA)
		await _foto("reina_cruza")
		while r.estado == Reina.Estado.ESQUIVA and r.t <= r.ajustes.esquiva_tiempo + 0.1:
			await _pasos(1)
		_ver("cruza y sale por detrás, dentro de la sala (z %.1f)" % r.global_position.z, r.global_position.z > _h.global_position.z + 1.0 and r._dentro(r.global_position).distance_to(r.global_position) < 0.01)
		await _foto("reina_sale")
		if a_tiempo:
			var v := (r.global_position - _h.global_position).normalized()
			v = v.rotated(Vector3.UP, -Juego.giro)
			_manda({"golpe": true, "mueve": Vector2(v.x, v.z)})
			await _pasos(int(_hz * 0.25))
			_manda()
			_ver("un espadazo al salir la deja sin proteger las llamas (%.1f s)" % r.cansada, r.cansada > 1.5 and r.vida == 4.0)
		else:
			await _pasos(int(_hz * 0.75))
			_ver("si no, contesta con un tajo", r.estado == Reina.Estado.TAJO_AVISO)
		r._limpiar()
		r.free()
		await _pasos(5)


func _heroe() -> void:
	for sabe: bool in [false, true]:
		Partida.habilidades = ["dash"] + (["sombra"] if sabe else [])
		_h.reponer()
		_h.colocar(Transform3D(Basis(), Juego.zona.punto(0, 12.4) + Vector3.UP * 0.1))
		_e.camara.colocar_en_heroe()
		var c: Esqueleto = Juego.zona.criatura(Esqueleto, 0, 10.8)
		await _pasos(3)
		c.rumbo = 0.0
		c.ir(&"anda")
		var antes := c.vida
		_h.rumbo = PI
		_manda({"esquiva": true})
		await _pasos(int(_hz * 0.18))
		if sabe:
			await _foto("heroe_cruza")
		await _pasos(int(_hz * 0.2))
		_ver("el dash %s al esqueleto que se cubre" % ("hiere" if sabe else "no toca"), (c.vida < antes) == sabe and (c._vendida > 0.0) == sabe)
		_ver("y acaba al otro lado", _h.global_position.z < c.global_position.z)
		c.free()
		await _pasos(5)
	Partida.habilidades = ["dash"]
	Partida.marcar("reina_cripta")
	Partida.cargar()
	_ver("quien ya la venció lo recibe al cargar", Partida.sabe(&"sombra"))
	_ver("sale en el inventario", Inventario._aprendido().any(func(c: Dictionary) -> bool: return c.id == "sombra" and ResourceLoader.exists(c.dibujo)))
