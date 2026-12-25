extends Node
## Crear el personaje, cambiarlo con la partida empezada, que se guarde y que conviva con los trajes. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/aspecto.tscn
## Con "-- carpeta" y pantalla, además deja fotos.

var _fallos := 0
var _e: Node
var _p: Paneles


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Sonido.silencio = true
	Calidad.automatico = false
	Partida.ruta = "user://partida_prueba_aspecto.json"
	Partida.nueva("", 0)
	get_viewport().disable_3d = not OS.get_cmdline_user_args().is_empty()
	_e = load("res://escenas/principal.tscn").instantiate()
	_e.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_e)
	_p = _e.hud.paneles
	await _pasos(20)
	await _crear()
	await _en_partida()
	_textos()
	print("ASPECTO: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Partida.ruta))
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Sin gráfica, el mundo solo se dibuja en la foto: si no, tarda minutos.
func _foto(como: String, mundo := false) -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		return
	get_viewport().disable_3d = not mundo
	await _pasos(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], como])
	get_viewport().disable_3d = true


func _pulsar(texto: String) -> void:
	for b: Button in _p.find_children("*", "Button", true, false):
		if b.text == texto and not b.is_queued_for_deletion() and b.is_visible_in_tree():
			b.pressed.emit()
			await _pasos(3)
			return
	_ver("hay un botón «%s»" % texto, false)


func _panel() -> PanelAspecto:
	for n: Node in _p.find_children("*", "PanelAspecto", true, false):
		if not n.is_queued_for_deletion():
			return n
	return null


func _color(que: StringName) -> Variant:
	return Juego.heroe.cuerpo.malla.material_override.get_shader_parameter(que)


func _crear() -> void:
	_e.empezar()
	await _pasos(3)
	(_p.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = "Lena"
	await _pulsar("Seguir")
	var q := _panel()
	_ver("tras el nombre se elige el aspecto", q != null)
	await _foto("crear_hombre")
	for e: Array in [["cuerpo", "mujer"], ["piel", "canela"], ["camisa", "rio"], ["pantalon", "arena"], ["botas", "negras"]]:
		q._botones[e[0]][e[1]].pressed.emit()
	await _pasos(30)
	_ver("la muestra cambia de cuerpo", q._cuerpo.malla.mesh == load("res://modelos/heroina.res"))
	_ver("elegir no toca al héroe del mundo", Partida.aspecto.is_empty() and _color(&"color_piel") in [null, Color.BLACK])
	await _foto("crear_mujer")
	await _pulsar("Volver")
	_ver("se puede volver al nombre", _panel() == null and _p.ocupado())
	(_p.find_children("*", "LineEdit", true, false).back() as LineEdit).text = "Lena"
	await _pulsar("Seguir")
	q = _panel()
	q.al_azar()
	_ver("al azar elige de todo", q.aspecto.size() == Aspecto.PARTES.size())
	q.aspecto = {"cuerpo": "mujer", "piel": "canela", "camisa": "rio", "pantalon": "arena", "botas": "negras"}
	q._poner()
	await _pulsar("Seguir")
	await _pulsar(Dialogos.MOTIVOS[0].corto)
	for i in 400:
		await get_tree().process_frame
		if Juego.modo == Juego.Modo.JUGANDO:
			break
	await _pasos(80)
	_ver("la partida empieza con lo elegido", Partida.nombre == "Lena" and Partida.aspecto.get("cuerpo") == "mujer")
	var c := Juego.heroe.cuerpo
	_ver("en el mundo lleva ese cuerpo", c._entera == load("res://modelos/heroina.res"))
	_ver("y esos colores", _color(&"color_piel") == Aspecto.elegido(Partida.aspecto, "piel")[2] and _color(&"color_botas") == Color("26242a"))
	_ver("la espada va en la funda", c.enfundada and c.malla.mesh != c._entera and c._guardada.mesh.get_surface_count() == 1)
	await _foto("mundo_mujer", true)
	Juego.heroe.rumbo = 0.0   # de cara: con la cámara del juego se le tienen que ver los ojos
	await _pasos(30)
	await _foto("mundo_mujer_cara", true)
	Partida.aspecto.cuerpo = "hombre"
	await _pasos(3)
	await _foto("mundo_hombre_cara", true)
	Partida.aspecto.cuerpo = "mujer"
	Juego.heroe.rumbo = PI
	await _pasos(30)


func _en_partida() -> void:
	var c := Juego.heroe.cuerpo
	Partida.trajes = ["viaje", "guarda"]
	Partida.traje = "guarda"
	await _pasos(3)
	_ver("un traje manda en la camisa", _color(&"color_tela") == Trajes.TODOS.guarda.tela)
	_ver("pero no en piel, pantalón y botas", _color(&"color_pantalon") == Aspecto.elegido(Partida.aspecto, "pantalon")[2] and _color(&"color_piel") == Aspecto.elegido(Partida.aspecto, "piel")[2])
	_ver("el uniforme va sin capa y con sus dos hombreras", not c.capa.visible and _color(&"dos_hombreras") == true and _color(&"sin_hombrera") == false)
	await _foto("mundo_guarda", true)
	Partida.traje = "luto"
	await _pasos(3)
	_ver("los harapos llevan capa y capucha", c.capa.visible and _color(&"capucha") == true)
	await _foto("mundo_luto", true)
	Partida.traje = "viaje"
	await _pasos(3)
	_ver("y vuelven su cabeza y su capa", c.capa.visible and _color(&"capucha") == false and _color(&"sin_hombrera") == false)
	_ver("al quitárselo vuelve su camisa", _color(&"color_tela") == Aspecto.elegido(Partida.aspecto, "camisa")[2])
	_p.abrir_inventario()
	await _pasos(3)
	await _foto("inventario")
	await _pulsar("Cambiar aspecto")
	var q := _panel()
	_ver("desde el inventario se abre con lo que llevaba", q != null and q.aspecto == Partida.aspecto)
	q._elegir("cuerpo", "hombre")
	await _pulsar("Dejarlo como estaba")
	_ver("dejarlo no cambia nada", Partida.aspecto.cuerpo == "mujer")
	await _pulsar("Cambiar aspecto")
	_panel()._elegir("cuerpo", "hombre")
	_panel()._elegir("piel", "clara")
	await _pulsar("Guardar")
	await _pulsar("Cerrar")
	await _pasos(5)
	_ver("al guardar cambia al momento", c._entera == load("res://modelos/heroe.res") and _color(&"color_piel") == Color.BLACK)
	_ver("y se sigue jugando", Juego.modo == Juego.Modo.JUGANDO and not get_tree().paused)
	Partida.aspecto = {}
	Partida.cargar()
	_ver("queda guardado", Partida.aspecto.get("cuerpo") == "hombre" and Partida.aspecto.get("camisa") == "rio")
	Partida.aspecto = {}
	await _pasos(3)
	_ver("una partida de antes sigue como siempre", c._entera == load("res://modelos/heroe.res") and _color(&"color_tela") == Aspecto.elegido({}, "camisa")[2] and _color(&"color_pantalon") == Color.BLACK)


func _textos() -> void:
	Partida.aspecto = {"cuerpo": "mujer"}
	var ella := Aspecto.concordar("Bienvenid{o|a}, sol{o|a}. {hablar}")
	Partida.aspecto = {}
	_ver("se le habla según el cuerpo", ella == "Bienvenida, sola. {hablar}" and Aspecto.concordar("Bienvenid{o|a}") == "Bienvenido")
