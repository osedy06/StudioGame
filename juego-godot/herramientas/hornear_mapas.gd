extends Node
## Hace la miniatura a color de una zona, vista desde arriba con todo su arte, para el mapa del jugador.
## Uso: xvfb-run -a godot --path . res://herramientas/hornear_mapas.tscn -- <zona>   (entregar.sh lo hace con todas)
## Deja en arte/mapas: <zona>.webp (la miniatura), <zona>_celdas.png (qué casilla del mapa se ve en cada punto),
## <zona>_postal.webp (la estampa para elegir región).
## No salen criaturas, vecinos, cofres ni minerales: el mapa no delata nada.

const PUNTOS := 12.0          ## por metro
const FINO := 3               ## puntos de la miniatura por cada punto de las casillas
## Dónde se hace la estampa: x, z, y hora del día.
const POSTALES := {"robleda": [0.0, 7.0, 0.25], "cementerio": [-28.5, 30.0, 0.46], "bosque": [61.0, 48.0, 0.25], "cripta": [0.0, 10.0, 0.3], "mina": [76.0, 41.0, 0.3],
	"jardin": [22.5, 3.0, 0.25], "salas": [0.0, 1.5, 0.3],
	"pantano": [60.0, 50.0, 0.46], "hondo": [60.0, 14.0, 0.3]}
const AIRES := {"cripta": Color(0.86, 0.72, 1.0), "mina": Color(0.62, 0.82, 1.0), "salas": Color(0.7, 0.76, 1.0), "hondo": Color(0.6, 1.0, 0.92)}


func _ready() -> void:
	var id := OS.get_cmdline_user_args()[0]
	get_viewport().disable_3d = true
	Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_mapas.json"
	Partida.nueva("Mapa", 0)
	Partida.banderas["bestia_plaza"] = true
	Partida.habilidades.append("dash") # sin la sombra del hueco
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	await _pasos(3)
	e._poner_zona(StringName(id))
	Juego.modo = Juego.Modo.JUGANDO
	var zona: ZonaMapa = Juego.zona
	e.hud.visible = false
	var p: Array = POSTALES.get(id, [zona.entradas.values()[0].origin.x, zona.entradas.values()[0].origin.z, 0.25])
	Partida.hora = p[2]
	Juego.heroe.visible = false
	for n: Node in zona.find_children("*", "", true, false):
		var sobra: bool = n is Criatura or n is Vecino or n is Zarza or n is Eco or n is HerramientaSuelta or n is Cosas.Cofre or n is Cosas.Pluma or n is Cosas.Hallazgo or n is CPUParticles3D or n.is_in_group(&"cambia_en_cada_vida") or n is TratoLadron.Balanza or n is TratoLadron.Cascabel
		if sobra or (n is Recurso and n.clase != "madera"):
			n.visible = false
		if n is MeshInstance3D and n.material_override is ShaderMaterial and n.material_override.get_shader_parameter(&"verde") != null:
			var m: ShaderMaterial = n.material_override
			var agua: Variant = m.get_shader_parameter(&"agua")
			m.set_shader_parameter(&"poca", agua if agua != null else Color(0.075, 0.115, 0.105)) # los vados no se delatan
	zona.set_process(false) # el pantano vuelve a enseñar a sus vecinos en cada cuadro
	# --- la estampa
	e._colocar(Transform3D(Basis(), zona.punto(p[0], p[1]) + Vector3.UP * 0.1))
	e.camara.colocar_en_heroe()
	await _pasos(40)
	(await _foto(Vector2i(960, 540))).save_webp("res://arte/mapas/%s_postal.webp" % id, true, 0.9)
	# --- la miniatura
	var r := zona.terreno.util()
	var tam := MapaDibujado.lienzo(Rect2(r))
	for l: Node in zona.find_children("*", "Light3D", true, false) if zona is ZonaCueva else []:
		if l is OmniLight3D:
			l.light_energy *= 0.6
	var aire := Environment.new()
	aire.background_mode = Environment.BG_COLOR
	aire.background_color = Color("2a2430")
	aire.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire.ambient_light_color = AIRES.get(id, Color(0.86, 0.88, 1.0))
	aire.ambient_light_energy = 1.3 if zona is ZonaCueva else 0.85
	var c := Camera3D.new()
	add_child(c)
	c.environment = aire
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.keep_aspect = Camera3D.KEEP_HEIGHT
	c.size = tam.y
	c.near = 1.0
	c.far = 500.0
	c.rotation.x = -MapaDibujado.VISTA
	var centro := Vector3(r.get_center().x + r.size.x % 2 * 0.5, 0, (r.position.y * MapaDibujado.S - MapaDibujado.ARRIBA * MapaDibujado.C + tam.y / 2) / MapaDibujado.S)
	c.position = centro + Vector3(0, sin(MapaDibujado.VISTA), cos(MapaDibujado.VISTA)) * 200.0
	c.make_current()
	e.camara.set_process(false)
	Juego.giro = 0.0
	var luz: DirectionalLight3D = zona.ambiente._sol
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	luz.directional_shadow_max_distance = 400.0
	await _pasos(3)
	(await _foto(Vector2i((tam * PUNTOS).round()))).save_webp("res://arte/mapas/%s.webp" % id, true, 0.92)
	_celdas(zona, tam, "res://arte/mapas/%s_celdas.png" % id)
	OS.kill(OS.get_process_id()) # ya está todo guardado; al cerrar por las buenas, Vulkan se queda colgado a ratos sin pantalla real


func _foto(tam: Vector2i) -> Image:
	var v := get_viewport()
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = tam
	await _pasos(2)
	v.msaa_3d = Viewport.MSAA_4X
	v.disable_3d = false
	await _pasos(3)
	await RenderingServer.frame_post_draw
	var img := v.get_texture().get_image()
	v.disable_3d = true
	if img.get_size() != tam:
		printerr("MAPAS: la ventana mide ", img.get_size(), " y no ", tam)
	img.convert(Image.FORMAT_RGB8)
	return img


## Para cada punto, la casilla del mapa a la que pertenece lo que se ve ahí. De norte a sur: lo de delante tapa a lo de detrás.
func _celdas(zona: ZonaMapa, tam: Vector2, ruta: String) -> void:
	var k := PUNTOS / FINO
	var img := Image.create(int(tam.x * k), int(tam.y * k), false, Image.FORMAT_RGB8)
	img.fill(Color8(255, 255, 0))
	var r := zona.terreno.util()
	for j in r.size.y:
		for i in r.size.x:
			var h := zona.terreno.h(r.position.x + i + 0.5, r.position.y + j + 0.5)
			var a := (MapaDibujado.ARRIBA * MapaDibujado.C + j * MapaDibujado.S - h * MapaDibujado.C) * k
			img.fill_rect(Rect2i(int(i * k), int(a), int(k), int(k * (MapaDibujado.S + 7.0))), Color8(i / ZonaMapa.CELDA_MAPA, j / ZonaMapa.CELDA_MAPA, 0))
	img.save_png(ruta)


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame
