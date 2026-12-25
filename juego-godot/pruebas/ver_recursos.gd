extends Node
## Imágenes de talar, picar, el almacén y el taller. Uso (con pantalla):
## godot --path . res://pruebas/ver_recursos.tscn -- <carpeta> [toma ...]
## Tomas: talar, cae, tocon, brote, picar, plata, ruina, almacen, panel, taller, herramientas, inventario, inventario_vacio, bloqueo, caida, puesto, comida, monedas, trofeos, patio

var _e: Node
var _carpeta := ""


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_carpeta = a[0]
	var tomas := a.slice(1) if a.size() > 1 else PackedStringArray(["talar", "cae", "tocon", "brote", "picar", "plata", "ruina", "almacen", "panel", "taller", "herramientas"])
	get_viewport().disable_3d = true
	Calidad.automatico = false
	Sonido.silencio = true
	Partida.ruta = "user://partida_ver_recursos.json"
	Partida.nueva("Prueba", 3)
	Partida.marcar("bestia_plaza")
	_e = load("res://escenas/principal.tscn").instantiate()
	_e.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_e)
	await _pasos(3)
	for t in tomas:
		Partida.hora = 0.25
		_e._poner_zona(&"robleda")
		Juego.modo = Juego.Modo.JUGANDO
		_e.hud.get_node("Portada").visible = false
		await call("_toma_" + t)
	get_tree().quit()


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _poner(x: float, z: float) -> void:
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(x, z) + Vector3.UP * 0.1))
	_e.camara.colocar_en_heroe()
	await _pasos(12)


func _foto(como: String) -> void:
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_carpeta, como])
	get_viewport().disable_3d = true


func _cerca(clase: String, x: float, z: float) -> Recurso:
	var mejor: Recurso
	var d := 1e9
	for r: Recurso in get_tree().get_nodes_in_group(&"recursos"):
		var l := Vector2(r.global_position.x - x, r.global_position.z - z).length()
		if r.clase == clase and l < d:
			d = l
			mejor = r
	return mejor


## Congela el gesto en varios puntos: así se ve cada postura entera.
func _gesto(r: Recurso, que: String, nombre: String) -> void:
	var f: Faena = Juego.heroe.faena
	f.empezar(r, que)
	await _pasos(20)
	for k: float in [0.30, 0.44, 0.56]:
		f._t = k
		f._pegado = true
		get_tree().paused = true
		for i in 60:
			f.heroe.cuerpo.animar(1.0 / 60.0, f.heroe)
		await get_tree().process_frame
		f._process(0.0)
		await _foto("%s_%d" % [nombre, roundi(k * 100)])
		get_tree().paused = false
	f.cortar()


func _toma_talar() -> void:
	Recursos.coger("hacha")
	await _poner(38.6, 1.5)
	await _gesto(_cerca("madera", 37.6, 0.4), "hacha", "talar")


func _toma_cae() -> void:
	await _poner(38.6, 1.5)
	var r := _cerca("madera", 37.6, 0.4)
	Partida.herramientas.hacha = {"nivel": 3, "uso": 0.0}
	r.vida = 0.1
	r.golpear("hacha", Vector3(-1, 0, 0))
	await get_tree().create_timer(0.72).timeout
	get_tree().paused = true
	await _foto("cae")
	get_tree().paused = false


func _toma_tocon() -> void:
	var r := _cerca("madera", 37.6, 0.4)
	Recursos.agotar(r._clave, "madera")
	await _poner(38.9, 1.9)
	await _pasos(80)
	for i in 3:
		Botin.soltar("madera", r.global_position + Vector3(-2.2 - i, 0, 1.4))
	await _pasos(70)
	await _foto("tocon")


func _toma_brote() -> void:
	var r := _cerca("madera", 37.6, 0.4)
	Recursos.agotar(r._clave, "madera")
	Partida.agotados[r._clave].desde -= 190.0
	Partida.agotados[r._clave].hasta -= 190.0
	await _poner(38.9, 1.9)
	await _pasos(80)
	await _foto("brote")


func _toma_picar() -> void:
	Partida.herramientas.pico = {"nivel": 1, "uso": 0.0}
	await _poner(50.0, 37.2)
	await _gesto(_cerca("hierro", 51.4, 36.2), "pico", "picar")


func _toma_plata() -> void:
	Partida.herramientas.pico = {"nivel": 3, "uso": 0.0}
	_e._poner_zona(&"bosque")
	await _poner(112, 18.8)
	await _gesto(_cerca("plata", 111, 17.6), "pico", "plata")


func _toma_ruina() -> void:
	Partida.herramientas.hacha = {"nivel": 0, "uso": 0.0}
	_e._poner_zona(&"robleda")
	await _poner(40.6, 25.2)
	await _foto("ruina")


func _toma_almacen() -> void:
	Partida.almacen = {"madera": 44, "hierro": 12, "cristal": 5, "plata": 2}
	Partida.poner_estado_edificio(Recursos.ALMACEN, Edificio.Estado.RECONSTRUIDO)
	await _poner(42.4, 25.4)
	await _foto("almacen")


func _toma_panel() -> void:
	Partida.almacen = {"madera": 44, "hierro": 12, "cristal": 5, "plata": 2}
	Partida.materiales.merge({"madera": 20, "hierro": 7, "cristal": 3, "plata": 0}, true)
	await _poner(42.4, 25.4)
	_e.hud.paneles.abrir_almacen()
	await _foto("panel")
	_e.hud.paneles._cerrar()


func _toma_taller() -> void:
	Partida.herramientas = {"hacha": {"nivel": 1, "uso": 50.0}, "pico": {"nivel": 2, "uso": 10.0}}
	await _poner(30, 5)
	Taller.abrir()
	await _foto("taller")
	_e.hud.paneles._cerrar()


func _toma_herramientas() -> void:
	Partida.herramientas.pico = {"nivel": 0, "uso": 0.0}
	_e._poner_zona(&"robleda")
	await _poner(33.0, 3.0)
	await _foto("pico_suelto")


func _toma_inventario() -> void:
	Partida.habilidades = ["bloquear", "dash"]
	Partida.herramientas = {"hacha": {"nivel": 2, "uso": 50.0}, "pico": {"nivel": 1, "uso": 10.0}}
	Partida.materiales.merge({"madera": 20, "hierro": 7, "cristal": 3, "plata": 0, "esencia": 4, "llave": 1}, true)
	Partida.inventario_visto = ["espada_vieja", "hacha2", "pico1", "madera", "hierro", "cristal", "esencia", "llave", "dash"]
	await _poner(42.4, 25.4)
	_e.hud.paneles.abrir_inventario()
	await _foto("inventario")
	_e.hud.paneles._cerrar()


## La ropa en el inventario, y el golpe cargado y el aguante en la partida.
func _toma_ropa() -> void:
	Partida.espada = "templada"
	Partida.trajes = ["viaje", "montero", "luto", "guarda"]
	Partida.traje = "guarda"
	Partida.habilidades = ["bloquear"]
	await _poner(42.4, 25.4)
	_e.hud.paneles.abrir_inventario("traje_montero")
	await _foto("ropa_inventario")
	_e.hud.paneles._cerrar()
	var h := Juego.heroe
	h.rumbo = 0.7
	h.guardia = 0.55
	h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "carga": true}
	await _pasos(int(Engine.physics_ticks_per_second * 0.9))
	await _foto("ropa_carga")
	h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	await _pasos(int(Engine.physics_ticks_per_second * 0.14))
	await _foto("ropa_golpe")
	h.control = {}


func _toma_inventario_vacio() -> void:
	Partida.nueva("Prueba", 3)
	await _poner(42.4, 25.4)
	_e.hud.paneles.abrir_inventario()
	await _foto("inventario_vacio")
	_e.hud.paneles._cerrar()


func _toma_bloqueo() -> void:
	Partida.habilidades = ["bloquear"]
	await _poner(33.0, 6.0)
	for v: Array in [["frente", Vector2(0, 1)], ["lado", Vector2(1, 0)], ["lado2", Vector2(-1, 0)], ["espaldas", Vector2(0, -1)]]:
		Juego.heroe.control = {"mueve": v[1], "bloquea": false, "golpe": false, "esquiva": false}
		await _pasos(8)
		Juego.heroe.control = {"mueve": Vector2.ZERO, "bloquea": true, "golpe": false, "esquiva": false}
		await _pasos(30)
		await _foto("bloqueo_" + v[0])
	Juego.heroe.control = {}


func _toma_caida() -> void:
	Partida.materiales.merge({"madera": 12, "hierro": 3, "cristal": 0, "plata": 1}, true)
	await _poner(42.4, 25.4)
	Juego.heroe.vivo = false
	Juego.terminar(false)
	await get_tree().create_timer(3.0).timeout
	await _foto("caida")


func _toma_puesto() -> void:
	Partida.materiales.moneda = 14
	await _poner(25.3, 12.6)
	await _pasos(40)
	for i: Interactivo in get_tree().get_nodes_in_group(&"interactivos"):
		if i is Puesto and i.quien:
			i._vender("castanas")
	await _foto("puesto")
	_e.hud.paneles._cerrar()


func _toma_comida() -> void:
	Partida.materiales.merge({"madera": 12, "hierro": 7, "cristal": 3, "plata": 2, "esencia": 4, "llave": 1, "moneda": 23}, true)
	Partida.comida = {"pan": 2, "castanas": 1, "empanada": 5}
	Partida.trajes = Trajes.TODOS.keys()
	Partida.habilidades = ["bloquear", "dash"]
	Juego.heroe.corazones = 2
	_e.hud.paneles.abrir_inventario("castanas")
	await _foto("comida")
	_e.hud.paneles._cerrar()


func _toma_monedas() -> void:
	Partida.materiales.moneda = 23
	await _poner(33.0, 6.0)
	Botin.monedas(6, Juego.zona.punto(36.6, 7.6))
	await _pasos(70)
	await _foto("monedas")


## Lo que deja cada jefe, esperando en su sala, y en el inventario.
func _toma_trofeos() -> void:
	Partida.hora = 0.25
	for p: Array in [["cripta", "reina_cripta", 3.0, -20.0], ["mina", "caballero_mina", 81.0, -5.0], ["bosque", "ladron_vencido", 59.0, 90.0]]:
		Partida.banderas[p[1]] = true
		Partida.banderas["susurro_" + p[0]] = true
		_e._poner_zona(StringName(p[0]))
		Juego.modo = Juego.Modo.JUGANDO
		await _poner(p[2] - 1.2, p[3] + 1.0)
		await _foto("trofeo_" + p[0])
	for t: String in Trofeos.TODOS:
		Partida.banderas["hallazgo_" + t] = true
	_e.hud.paneles.abrir_inventario()
	await _pasos(12)
	await _foto("trofeos_inventario")
	_e.hud.paneles._cerrar()


## El patio de práctica y el remate en salto, con todo lo que le añaden los jefes.
func _toma_patio() -> void:
	Partida.habilidades = ["dash", "doble", "remate"]
	for b: String in Remate.MEJORAS:
		Partida.banderas[b] = true
	var h := Juego.heroe
	var p: Patio = Juego.zona.find_children("*", "Patio", true, false)[0]
	var m := p.muneco.global_position
	await _poner(p.global_position.x, p.global_position.z + 1.4)
	await _foto("patio")
	await _poner(m.x + 1.9, m.z + 0.6)
	h.rumbo = -PI / 2
	h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	for i in 3:
		h.control.golpe = true
		await _pasos(32)
	h.control.salta = true
	await _pasos(20)
	h.control.golpe = true
	for q: Array in [["giro", 22], ["cae", 0], ["eco", 0]]:
		if q[0] == "cae":
			await h.rematado
			await _pasos(5)
		elif q[0] == "eco":
			while h._eco > 0.0:
				await _pasos(1)
			await _pasos(5)
		else:
			await _pasos(q[1])
		await _foto("remate_" + q[0])
	h.control = {}
	_e.hud.paneles.abrir_inventario()
	await _foto("remate_inventario")


## Con todo lo que se puede llevar: tiene que caber en la pantalla.
func _toma_inventario_lleno() -> void:
	for h: StringName in [&"bloquear", &"dash", &"sombra", &"espejo", &"doble", &"remate", &"agua", &"ligero"]:
		Partida.aprender(h)
	for b: String in ["cofre_jardin", "cofre_salas", "hallazgo_ojo", "hallazgo_zapato", "balanza", "cascabel", "hallazgo_vela", "hallazgo_esquirla", "hallazgo_saco", "farol"]:
		Partida.banderas[b] = true
	for m: String in Partida.materiales:
		Partida.materiales[m] = 5
	Partida.trajes = Trajes.TODOS.keys()
	_e.hud.paneles.abrir_inventario()
	await _pasos(12)
	await _foto("inventario_lleno")
	_e.hud.paneles._cerrar()
