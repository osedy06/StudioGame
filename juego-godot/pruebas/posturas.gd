extends Node3D
## Enseña al héroe solo, en varias posturas, para revisar el modelo. Uso:
## godot --path juego-godot res://pruebas/posturas.tscn -- salida.png

const TODAS := ["frente", "lado", "espalda", "tres", "andar", "correr", "levanta1", "levanta2", "bloqueo", "dash", "dolor", "tendido"]
## Con "espada" como segundo argumento: enfundada, sacándola y cubriéndose, sin escudo y con él.
const ESPADA := ["frente", "lado", "espalda", "tres", "andar", "correr", "saca", "bloqueo", "escudo", "escudo_frente", "escudo_anda", "sigilo"]

const SALTO := ["sube", "sube", "cima", "cima", "baja", "baja", "vuelta0", "vuelta1", "vuelta2", "vuelta3", "vuelta4", "pisa"]


## Con "correr" o "andar" como segundo argumento, enseña el paso entero por delante y de lado.
var LISTA := TODAS


## Mide cuánto saltan los codos de un cuadro a otro en un paso entero. No necesita pantalla.
func _medir() -> void:
	var c: CuerpoHeroe = load("res://escenas/personajes/cuerpo_heroe.tscn").instantiate()
	add_child(c)
	for corre: float in [0.0, 0.5, 1.0]:
		for b: int in [4, 7]:
			var antes := Vector3.INF
			var peor := 0.0
			for i in 121:
				c.fase = fposmod(i / 60.0, 1.0)
				c.pose = c._marcha(corre)
				c._doblar(0.0, null)
				var p := c._esqueleto.get_bone_global_pose(b).origin
				if antes != Vector3.INF:
					peor = maxf(peor, p.distance_to(antes))
				antes = p
			print("codo %s, carrera %.1f: %.1f cm entre dos cuadros" % ["derecho" if b == 4 else "izquierdo", corre, peor * 100.0])
	get_tree().quit()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "medir":
		return _medir()
	if OS.has_environment("TRAJE"): # TRAJE=guarda ESPADA=templada: con esa ropa y esa espada
		Partida.traje = OS.get_environment("TRAJE")
		Partida.espada = OS.get_environment("ESPADA")
	var espada := a.size() > 1 and a[1] == "espada"
	if espada:
		LISTA = ESPADA
	elif a.size() > 1 and a[1] == "salto":
		LISTA = SALTO
	elif a.size() > 1:
		LISTA = []
		for i in 12:
			LISTA.append(a[1])
	RenderingServer.set_default_clear_color(Color(0.42, 0.44, 0.5))
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.8, 0.6, 0)
	luz.light_energy = 1.7
	add_child(luz)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.6, 0.62, 0.8)
	amb.environment.ambient_light_energy = 0.7
	add_child(amb)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.6
	cam.position = Vector3(0, 2.2, 12)
	add_child(cam)
	cam.look_at(Vector3(0, 0.2, 0))
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cuerpos := []
	for i in LISTA.size():
		var h: Heroe = load("res://escenas/personajes/heroe.tscn").instantiate()
		h.process_mode = PROCESS_MODE_DISABLED
		add_child(h)
		h.position = Vector3(-4.1 + (i % 6) * 1.65, 0.75 if i < 6 else -1.75, 0)
		var c: CuerpoHeroe = h.cuerpo
		c.rotation.y = {"frente": 0.0, "lado": PI / 2, "espalda": PI, "tres": 0.6}.get(LISTA[i], 0.9)
		c.fase = 0.08
		if a.size() > 1 and not espada:
			c.rotation.y = 0.35 if i < 6 else PI / 2
			c.fase = (i % 6) / 6.0
		if LISTA == SALTO:
			c.rotation.y = PI / 2 if i % 2 == 0 or i > 5 else 0.6
		c.enfundar(espada and not LISTA[i] in ["bloqueo", "escudo", "escudo_frente", "escudo_anda"], true)
		c.escudo.visible = LISTA[i].begins_with("escudo")
		if LISTA[i] in ["escudo", "escudo_frente"]:
			c._alza = 1.0
			h.bloqueando = true
			c.rotation.y = 0.0 if LISTA[i] == "escudo_frente" else 0.9
		var p := c._quieto()
		match LISTA[i]:
			"andar": p = c._marcha(0.0)
			"correr": p = c._marcha(1.0)
			"escudo", "escudo_frente": p = c._guardia(p, 0.0)
			"escudo_anda": p = c._marcha(1.0)
			"saca":
				c._gesto = 0.45
				c._hacia = false
				p = c._al_cinto(p, 0.0)
			"sigilo":
				h.sigilo = true
				for paso in 30:
					c.animar(0.05, h)
				p = c.pose
			"levanta1": p = c._levantarse(0.3)
			"levanta2": p = c._levantarse(0.6)
			"golpe0": p = c._ataque(0, 0.4)
			"golpe2": p = c._ataque(2, 0.1)
			"bloqueo": p = c._guardia(p, 0.0)
			"sube": p = c._aire(1.0, i % 2)
			"cima": p = c._aire(0.0, i % 2)
			"baja": p = c._aire(-1.0, i % 2)
			"vuelta0", "vuelta1", "vuelta2", "vuelta3", "vuelta4":
				p = c._ovillo()
				p[CuerpoHeroe.RAIZ].x = 0.02 + int(LISTA[i].right(1)) * TAU / 5.0
			"dash": p = c._impulso(0.5)
			"dolor": p = c._dolor(0.0)
			"tendido": p = c._tendido(1.0)
		c.pose = p
		c._doblar(0.0, h)
		cuerpos.append(c)
	for k in 40:
		for c in cuerpos:
			c.capa._process(1.0 / 30.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
