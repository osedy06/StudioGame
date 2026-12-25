extends Node
## Comprueba la música y los sonidos: que exista todo lo que el código pide, que cada zona ponga lo suyo de día y de noche,
## que las peleas manden, que la música calle con los acertijos y al acabar, y que no se pase de volumen. Tarda medio minuto. Uso:
## godot --headless --audio-driver Dummy --path juego-godot res://pruebas/musica.tscn

var _fallos := 0
var _e: Node
var _m: Musica


class Falsa extends Criatura:
	var pieza := ""
	func musica() -> String:
		return pieza
	func despierta() -> bool:
		return pieza != ""


func _ready() -> void:
	Partida.ruta = "user://partida_musica.json"
	Partida.nueva("Prueba", 0)
	_archivos()
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	_m = _e.find_children("*", "Musica", true, false)[0]
	await _espera(2.0)
	_di("la portada tiene su música", _m._puesta == "titulo" and _m._voz.playing)
	_e.hud.portada.visible = false
	var fondos := {}
	for z: StringName in _e.ZONAS:
		for hora: float in [0.25, 0.75]:
			Juego.modo = Juego.Modo.LEYENDO
			_e._poner_zona(z)
			Partida.hora = hora
			var pieza: String = Juego.zona.musica()
			var fondo: String = Juego.zona.sonido_fondo()
			fondos[fondo] = true
			_di("%s a las %.2f: %s, %s, pisa %s" % [z, hora, pieza, fondo, Juego.zona.pisada()], ResourceLoader.exists("res://musica/%s.ogg" % pieza) and ResourceLoader.exists("res://sonidos/%s.ogg" % fondo))
	_di("hay ambientes distintos", fondos.size() >= 9)
	_e._poner_zona(&"robleda")
	Partida.hora = 0.25
	Juego.modo = Juego.Modo.JUGANDO
	_e._colocar(Juego.zona.entradas[&"inicio"])
	_m._calla = 0.0
	await _espera(5.0)
	_di("suena la de Robleda", _m._puesta == "robleda" and _m._voz.volume_db > -12.0)
	Partida.hora = 0.75
	await _espera(0.5)
	_di("anochecer no la corta", _m._puesta == "robleda")
	Sonido.tocar("nota_1")
	await _espera(1.2)
	_di("calla con las notas de los acertijos", _m._voz.volume_db < -45.0)
	await _espera(8.0)
	_di("y vuelve", _m._voz.volume_db > -13.0)
	var f := Falsa.new()
	Juego.zona.add_child(f)
	f.global_position = Juego.heroe.global_position + Vector3(6, 0, 0)
	f.pieza = "jefe_reina"
	await _espera(1.6)
	_di("la pelea manda", _m._puesta == "jefe_reina" and _m._voz.stream.loop)
	f.pieza = ""
	await _espera(2.5)
	_di("al acabar, silencio", _m._puesta == "" and _m._calla > 3.0)
	_m._calla = 0.0
	await _espera(0.4)
	_di("ahora sí, la de la noche", _m._puesta == "robleda_noche")
	_m._voz.finished.emit()
	await _espera(0.3)
	_di("al terminar la pieza hay un rato sin música", _m._puesta == "" and _m._calla > 30.0)
	_m._calla = 0.0
	Sonido.poner_nivel(&"Musica", 0.0)
	await _espera(2.2)
	_di("se puede quitar", _m._puesta == "")
	Sonido.poner_nivel(&"Musica", Sonido.NORMAL)
	print("MUSICA: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## Cada nombre que aparece en el código tiene su archivo.
func _archivos() -> void:
	var busca := RegEx.create_from_string("(?:Sonido\\.(?:tocar|en)|_oir|_sonar)\\(\"([a-z_]+)\"")
	var suyos := RegEx.create_from_string("suena\\(\"([a-z_]+)\"")
	var voz := RegEx.create_from_string("\\tvoz = \"([a-z]+)\"")
	var faltan := []
	var rotos := _guiones("res://codigo").filter(func(g: String) -> bool: return not load(g) or not load(g).can_instantiate())
	_di("todos los guiones cargan %s" % str(rotos), rotos.is_empty())
	for g in _guiones("res://codigo"):
		var s := FileAccess.get_file_as_string(g)
		var nombres := busca.search_all(s).map(func(r: RegExMatch) -> String: return r.get_string(1))
		var voces := voz.search_all(s).map(func(r: RegExMatch) -> String: return r.get_string(1))
		if g.ends_with("conejo.gd"):
			nombres.append_array(["palida_nace", "palida_grune", "palida_dolor", "palida_muere", "conejo_muere"])
		elif not voces.is_empty():
			for r in suyos.search_all(s):
				nombres.append(voces[0] + "_" + r.get_string(1))
			nombres.append_array([voces[0] + "_dolor", voces[0] + "_muere"])
		for n: String in nombres:
			if n == "paso" or n.ends_with("_"):
				continue
			var hay := ResourceLoader.exists("res://sonidos/%s.wav" % n)
			for i: int in Sonido.VARIAS.get(n, 0):
				hay = ResourceLoader.exists("res://sonidos/%s_%d.wav" % [n, i + 1])
			if not hay and not n in faltan:
				faltan.append(n)
	_di("no falta ningún sonido %s" % str(faltan), faltan.is_empty())


func _guiones(d: String) -> Array:
	var r := []
	for f in DirAccess.get_files_at(d):
		if f.ends_with(".gd"):
			r.append(d + "/" + f)
	for s in DirAccess.get_directories_at(d):
		r.append_array(_guiones(d + "/" + s))
	return r


func _di(que: String, bien: bool) -> void:
	print("  ", "bien  " if bien else "MAL   ", que)
	_fallos += int(not bien)


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout
