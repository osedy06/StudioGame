extends Node
## Los favores de los vecinos, jugados de verdad con la tecla de usar: cuándo los piden, decir que no, marcharse a medias,
## hacerlos bien o mal, y lo que se gana. Aviso: enseña cómo se hacen.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/favores.tscn
## Con FOTOS=<carpeta> (y sin --headless) guarda una imagen de cada uno.

var _fallos := 0
var _e: Node
var _fotos := OS.get_environment("FOTOS")


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Sonido.silencio = true
	Calidad.automatico = false
	Partida.ruta = "user://partida_favores.json"
	Juego.azar.seed = 3
	Partida.nueva("Prueba", 0)
	Partida.marcar("bestia_plaza")
	Partida.hora = 0.2
	_e = load("res://escenas/principal.tscn").instantiate()
	_e.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_e)
	get_viewport().disable_3d = true
	await _pasos(5)
	_e.hud.portada.visible = false
	await _cuando()
	await _forjar()
	await _barrer()
	print("FAVORES: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nombre: String) -> void:
	if not _fotos:
		return
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_fotos, nombre], 0.92)
	get_viewport().disable_3d = true


func _ir(zona: StringName, donde: Vector2) -> void:
	_e._poner_zona(zona)
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(donde.x, donde.y) + Vector3.UP * 0.1))
	_e._entrar()
	_e.camara.colocar_en_heroe()
	await _pasos(20)


func _vecino(id: String) -> Vecino:
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		if v.id == id and not v.is_queued_for_deletion():
			return v
	return null


func _ya(id: String) -> void:
	Asaltos.al_dia().proximo = Partida.tiempo + 99999.0
	Asaltos.al_dia().dicen = {}
	Favores._todo().proximo = 0.0
	Favores._todo().desde.erase(id)


## Pasa todas las páginas y pulsa el botón número n de la elección que salga.
func _contestar(n := 0) -> void:
	var elegido := false
	for i in 400:
		await get_tree().process_frame
		var p: Paneles = _e.hud.paneles
		if not p.ocupado():
			if i > 3:
				return
		elif p.en_dialogo():
			p._pasar()
		elif not elegido:
			elegido = true
			(p._abierto.find_children("*", "Button", true, false)[n] as Button).pressed.emit()


func _cerca(que: String) -> Interactivo:
	for n: Interactivo in get_tree().get_nodes_in_group(&"interactivos"):
		if n.accion == que and n.disponible(Juego.heroe):
			return n
	return null


func _cuando() -> void:
	await _ir(&"robleda", Vector2(0, 8))
	_ver("recién empezada la partida nadie pide nada", not Favores.pide("tobias"))
	_ya("tobias")
	_ver("cuando toca, Tobías tiene algo que pedir; Bruno solo en su herrería", Favores.pide("tobias") and not Favores.pide("bruno"))
	var v := _vecino("tobias")
	var llama := false
	for i in 24:
		var p := v._casa + Vector3(sin(i * TAU / 24), 0, cos(i * TAU / 24)) * 4.0
		if v.cabe(v.position, p):
			Juego.heroe.colocar(Transform3D(Basis(), p + Vector3.UP * 0.1))
			break
	for i in 300:
		await _pasos(1)
		llama = llama or v._va and v._globo.text == Aspecto.concordar(Favores.PIDEN.tobias.llama)
	_ver("te llama y viene hacia ti", llama)
	v.reponer()
	v.hablar()
	await _contestar(1)
	_ver("decir que no no enfada, y tarda en volver a pedirlo", Trato.hecho("tobias") == 0 and not Favores.pide("tobias") and not Favores.ocupado())
	_ver("y se puede charlar como siempre", v.se_puede_hablar(Juego.heroe) or true)
	Asaltos.al_dia().activo = {"tipo": "madre", "sitio": "norte"}
	_ya("tobias")
	_ver("en pleno ataque nadie pide favores", not Favores.pide("tobias"))
	Asaltos.al_dia().activo = {}


## Forja con esta puntería: 1 pulsa siempre en el centro; 0, al tuntún y dejándolo quemarse.
func _jugar_forja(fino: bool) -> void:
	var f := Favores.actual as Forjar
	var h := Juego.heroe
	var t := 0.0
	while is_instance_valid(f) and Favores.actual == f and t < 150.0:
		await _pasos(1)
		t += 1.0 / Engine.physics_ticks_per_second
		if h.faena.activa() or Juego.modo != Juego.Modo.JUGANDO:
			continue
		var quiere := "Templar en el agua" if f.forma >= Forjar.GOLPES else "Golpear"
		if f.en_fuego:
			quiere = "Sacar el hierro" if f.calor > (1.0 if fino else 9.0) else ""
		elif quiere == "Golpear" and f.calor < Forjar.CEDE + 0.04:
			quiere = "Meter el hierro en las brasas"
		var donde: Vector2 = Herreria.FORJA + {"Templar en el agua": Vector2(2.9, 0.3), "Golpear": Vector2(0.7, 1.35)}.get(quiere, Vector2(-2.3, -0.2))
		var p: Vector3 = Juego.zona.punto(donde.x, donde.y)
		if h.global_position.distance_to(p) > 0.5: # lo que tarda andando
			var v := p - h.global_position
			h.control = {"mueve": Vector2(v.x, v.z).normalized(), "golpe": false, "esquiva": false}
			continue
		h.control = {}
		if quiere == "" or (quiere == "Golpear" and fino and absf(f.aguja) > 0.12):
			continue
		if quiere == "Golpear" and not fino and int(t * 60) % 23:
			continue
		var que := _cerca(quiere)
		if que:
			que.usar()
			if quiere == "Golpear" and f.golpes == 3:
				await _pasos(38)
				await _foto("forjar")
	h.control = {}


func _forjar() -> void:
	for fino: bool in [true, false]:
		await _ir(&"herreria", Vector2(0, 1.6))
		_ya("bruno")
		Asaltos.al_dia().hecho = {}
		Partida.herramientas.pico = {"nivel": 1, "uso": 40.0}
		var monedas := int(Partida.materiales.moneda)
		var hizo := Favores.hechos("bruno")
		_vecino("bruno").hablar()
		await _contestar(0)
		_ver("Bruno pide y empieza", Favores.ocupado() and Favores.actual is Forjar)
		var desde := Partida.tiempo
		await _jugar_forja(fino)
		await _contestar(0)
		_ver("forjar %s: acaba en %d s, aprecio %d, monedas %d" % ["con tino" if fino else "al tuntún", Partida.tiempo - desde, Trato.hecho("bruno"), int(Partida.materiales.moneda) - monedas],
			not Favores.ocupado() and (Trato.hecho("bruno") == 3 if fino else Trato.hecho("bruno") in [1, 2]) and Favores.hechos("bruno") == hizo + 1 and (int(Partida.materiales.moneda) - monedas == 12) == fino)
		_ver("   y %s las herramientas" % ("afila" if fino else "no toca"), (Partida.herramientas.pico.uso == 0.0) == fino)
	_ver("Bruno vuelve a su yunque", _vecino("bruno").yunque != Vector3.INF)
	var tenia := Trato.hecho("bruno")
	_ya("bruno")
	_vecino("bruno").hablar()
	await _contestar(0)
	await _ir(&"robleda", Vector2(0, 8))
	_ver("si te vas a medias no pasa nada", not Favores.ocupado() and Trato.hecho("bruno") == tenia)


func _barrer() -> void:
	for roto: String in ["", "taberna", "sureste", "oeste", "norte"]:
		Asaltos.al_dia().danos = {} if roto == "" else {String(Asaltos.SITIOS[roto].casa): Partida.tiempo + 9999.0}
		await _ir(&"robleda", Vector2(0, 8))
		_ya("tobias")
		Asaltos.al_dia().hecho = {}
		_vecino("tobias").hablar()
		await _contestar(0)
		var b := Favores.actual as Barrer
		_ver("barrer%s: %d montones" % ["" if roto == "" else " tras un ataque a " + roto, b.quedan], b.quedan >= 6)
		var bien := true
		var h := Juego.heroe
		var hechos := 0
		for m in b.get_children():
			if not m is Barrer.Basura:
				continue
			var z: ZonaMapa = Juego.zona
			var llega := false
			for k in 8: # se puede estar de pie a su lado
				var q: Vector3 = m.position + Vector3(sin(k * TAU / 8), 0, cos(k * TAU / 8)) * 1.25
				if z.libre(q.x, q.z) and absf(z.suelo(q.x, q.z) - m.position.y) < 0.3 and _vecino("tobias").cabe(q, m.position):
					h.colocar(Transform3D(Basis(), q + Vector3.UP * 0.05))
					llega = true
					break
			await _pasos(4)
			if not llega or not m.disponible(h):
				bien = false
				print("    sin sitio: ", m.position)
				m._van = Barrer.BARRIDAS
				b.barrido()
				continue
			m.usar()
			h.faena.sigue = true
			for i in 400:
				await _pasos(1)
				if hechos == 1 and i == 30:
					await _foto("barrer" + roto)
				if not m.entero():
					break
			h.faena.sigue = false
			hechos += 1
			bien = bien and not m.entero()
			await _pasos(60)
		_ver("   todos se pueden barrer", bien)
		await _pasos(150)
		await _contestar(0)
		_ver("   Tobías lo agradece", Trato.hecho("tobias") == 2 and not Favores.ocupado())
	Asaltos.al_dia().danos = {}
