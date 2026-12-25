extends Node
## Teclas y botones de cada acción: los de fábrica, los que elija el jugador (se guardan) y cómo se llaman en pantalla.
## Se usa desde cualquier sitio como `Controles`. Un botón se escribe "k:74" (tecla), "m:1" (ratón), "b:2" (mando) o "a:4:1" (palanca o gatillo).

signal cambiados

const AJUSTES := "user://controles.cfg"
const ACEPTAR := "b:0"
const VOLVER := "b:1"
const ESC := "k:4194305"
## En el orden en que salen en el panel. La habilidad, si la hay, es lo que hay que tener para que se nombre.
const ACCIONES := [[&"arriba", "Moverse arriba"], [&"abajo", "Moverse abajo"], [&"izquierda", "Moverse a la izquierda"], [&"derecha", "Moverse a la derecha"],
	[&"correr", "Correr"], [&"sigilo", "Sigilo"], [&"saltar", "Saltar"], [&"atacar", "Atacar"], [&"bloquear", "Bloquear"], [&"esquivar", "Dash"],
	[&"hablar", "Hablar, leer, usar"], [&"farol", "Farol"], [&"inventario", "Inventario"], [&"mapa", "Mapa"], [&"cuaderno", "Cuaderno"],
	[&"pluma", "Clavar una pluma"], [&"girar_izquierda", "Girar la cámara a la izquierda"], [&"girar_derecha", "Girar la cámara a la derecha"],
	[&"mirar_arriba", "Bajar la cámara, mirar a lo lejos"], [&"mirar_abajo", "Subir la cámara, mirar desde arriba"], [&"acercar", "Acercar la cámara"], [&"alejar", "Alejar la cámara"],
	[&"centrar", "Cámara a su sitio"], [&"pausa", "Pausa"]]
## Las que no están en project.godot.
const NUEVAS := {&"mapa": ["k:77", "b:4"], &"cuaderno": ["k:67", "b:11"], &"pluma": ["k:86", "b:12"], &"inventario": ["k:73", "k:4194306", "b:8"],
	&"farol": ["k:82", "b:10"], &"centrar": ["k:90", "b:13"],
	&"mirar_arriba": ["k:84", "a:3:-1"], &"mirar_abajo": ["k:71", "a:3:1"], &"acercar": ["m:4", "b:14"], &"alejar": ["m:5"]}
## Para no dejar una acción sin botón cuando otra se queda con el suyo.
const LIBRES_MANDO := ["b:14", "b:10", "b:13", "b:9", "b:7", "b:8", "b:11", "b:12", "b:3", "b:1", "b:2", "b:0"]
const LIBRES_TECLADO := ["k:71", "k:72", "k:84", "k:89", "k:85", "k:79", "k:88", "k:66", "k:78"]
const TECLAS := {KEY_SPACE: "Espacio", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_ESCAPE: "Esc", KEY_TAB: "Tab", KEY_ENTER: "Intro",
	KEY_BACKSPACE: "Retroceso", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_CAPSLOCK: "Bloq Mayús", KEY_DELETE: "Supr"}
const RATON := {1: "Clic izquierdo", 2: "Clic derecho", 3: "Rueda (pulsar)", 4: "Rueda arriba", 5: "Rueda abajo", 8: "Ratón 4", 9: "Ratón 5"}
const BOTONES := ["A", "B", "X", "Y", "Select", "Guía", "Start", "L3", "R3", "L1", "R1", "Cruceta ↑", "Cruceta ↓", "Cruceta ←", "Cruceta →"]
const BOTONES_PS := ["Equis", "Círculo", "Cuadrado", "Triángulo", "Share", "PS", "Options", "L3", "R3", "L1", "R1", "Cruceta ↑", "Cruceta ↓", "Cruceta ←", "Cruceta →"]
const EJES := {"a:0:-1": "Joystick izq. ←", "a:0:1": "Joystick izq. →", "a:1:-1": "Joystick izq. ↑", "a:1:1": "Joystick izq. ↓",
	"a:2:-1": "Joystick der. ←", "a:2:1": "Joystick der. →", "a:3:-1": "Joystick der. ↑", "a:3:1": "Joystick der. ↓", "a:4:1": "L2", "a:5:1": "R2"}

var con_mando := false            ## lo último que se tocó fue el mando: los avisos nombran sus botones
var velocidad_camara := 1.0:
	set(v):
		velocidad_camara = clampf(v, 0.3, 2.0)
		_guardar()
var invertir_camara := false:
	set(v):
		invertir_camara = v
		_guardar()
var invertir_vertical := false:
	set(v):
		invertir_vertical = v
		_guardar()
var _fabrica := {}
var _leyendo := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a: StringName in NUEVAS:
		InputMap.add_action(a, 0.3)
		for c: String in NUEVAS[a]:
			InputMap.action_add_event(a, _evento(c))
	# Godot trae las flechas de los menús en el mando, pero no aceptar ni volver. Estos dos no se cambian: así nunca se queda uno sin menú.
	InputMap.action_add_event(&"ui_accept", _evento(ACEPTAR))
	InputMap.action_add_event(&"ui_cancel", _evento(VOLVER))
	con_mando = not Input.get_connected_joypads().is_empty()
	for a: Array in ACCIONES:
		_fabrica[a[0]] = _todos(a[0])
	leer()


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		_usa(true)
	elif e is InputEventKey or e is InputEventMouseButton:
		_usa(false)


func _usa(mando: bool) -> void:
	if con_mando != mando:
		con_mando = mando
		cambiados.emit()


# ---- Consultar y cambiar -----------------------------------------------------------------------------

## Los botones de una acción en el teclado y el ratón, o en el mando.
func botones(accion: StringName, mando: bool) -> Array:
	return _todos(accion).filter(func(c: String) -> bool: return es_de_mando(c) == mando)


## Pone ese botón, y solo ese, a la acción. Si era de otra, la otra se queda con el que tenía esta: nunca hay dos con el mismo.
func asignar(accion: StringName, codigo: String) -> void:
	var mando := es_de_mando(codigo)
	var tenia := botones(accion, mando).filter(func(c: String) -> bool: return c != ESC and c != codigo)
	_poner(accion, mando, [codigo])
	for a: Array in ACCIONES:
		if a[0] == accion:
			continue
		var suyos := botones(a[0], mando)
		if codigo in suyos:
			suyos.erase(codigo)
			if suyos.is_empty() or suyos == [ESC]:
				suyos.append_array(tenia if not tenia.is_empty() else _uno_libre(mando))
				tenia = []
			_poner(a[0], mando, suyos)
	_guardar()
	cambiados.emit()


func de_fabrica() -> void:
	for a: StringName in _fabrica:
		_escribir(a, _fabrica[a])
	_guardar()
	cambiados.emit()


## El código de lo que se acaba de pulsar, o "" si no sirve para una acción.
func codigo(e: InputEvent) -> String:
	if e is InputEventKey:
		return "k:%d" % e.physical_keycode if e.physical_keycode else ""
	if e is InputEventMouseButton:
		return "m:%d" % e.button_index
	if e is InputEventJoypadButton:
		return "b:%d" % e.button_index
	if e is InputEventJoypadMotion:
		var c := "a:%d:%d" % [e.axis, int(signf(e.axis_value))]
		return c if EJES.has(c) else ""
	return ""


func es_de_mando(c: String) -> bool:
	return c[0] == "b" or c[0] == "a"


# ---- Nombres -----------------------------------------------------------------------------------------

## Cómo se llama en pantalla lo que hay que pulsar, con lo que se esté usando ahora.
func nombre(accion: StringName, mando := con_mando, junta := " / ") -> String:
	var n := botones(accion, mando).map(nombre_de)
	return junta.join(n) if not n.is_empty() else "Sin asignar"


## Para los textos: "J o Clic izquierdo; en el mando, X".
func texto(accion: StringName) -> String:
	return "%s; en el mando, %s" % [nombre(accion, false, " o "), nombre(accion, true, " o ")]


## Pone el botón de ahora donde un texto dice "{accion}". Las notas que ya nombraban un botón fijo se leen igual.
func en_texto(t: String) -> String:
	t = t.replace("R, o el joystick izquierdo.)", "{farol}.)")
	for v: String in ["Talar", "Picar"]:
		var a := t.find(v + ": ")
		var b := t.find(", junto a", a)
		if a >= 0 and b > a:
			t = t.substr(0, a) + v + ": {hablar}" + t.substr(b)
	if not "{" in t:
		return t
	for x: Array in ACCIONES:
		t = t.replace("{%s}" % x[0], nombre(x[0], con_mando, " o "))
	return t


## Lo que se pulsa en un menú con lo que se esté usando ahora.
func aceptar() -> String:
	return nombre_de(ACEPTAR) if con_mando else "Intro"


func volver() -> String:
	return nombre_de(VOLVER) if con_mando else "Esc"


func nombre_de(c: String) -> String:
	var n := int(c.get_slice(":", 1))
	match c[0]:
		"m":
			return RATON.get(n, "Ratón %d" % n)
		"b":
			var lista := BOTONES_PS if _es_ps() else BOTONES
			return lista[n] if n < lista.size() else "Botón %d" % n
		"a":
			return EJES.get(c, c)
	if TECLAS.has(n):
		return TECLAS[n]
	var letra := DisplayServer.keyboard_get_keycode_from_physical(n as Key) if DisplayServer.get_name() != "headless" else KEY_NONE
	return OS.get_keycode_string(letra if letra else n as Key)


func _es_ps() -> bool:
	for j in Input.get_connected_joypads():
		var n := Input.get_joy_name(j).to_lower()
		if n.contains("ps") or n.contains("dual") or n.contains("sony") or n.contains("playstation"):
			return true
	return false


# ---- Por dentro ----------------------------------------------------------------------------------------

func _todos(accion: StringName) -> Array:
	return InputMap.action_get_events(accion).map(func(e: InputEvent) -> String: return codigo(e)).filter(func(c: String) -> bool: return c != "")


func _evento(c: String) -> InputEvent:
	var p := c.split(":")
	var e: InputEvent
	match p[0]:
		"k":
			e = InputEventKey.new()
			e.physical_keycode = int(p[1]) as Key
		"m":
			e = InputEventMouseButton.new()
			e.button_index = int(p[1]) as MouseButton
		"b":
			e = InputEventJoypadButton.new()
			e.button_index = int(p[1]) as JoyButton
		_:
			e = InputEventJoypadMotion.new()
			e.axis = int(p[1]) as JoyAxis
			e.axis_value = float(p[2])
	e.device = -1
	return e


func _poner(accion: StringName, mando: bool, lista: Array) -> void:
	if accion == &"pausa" and not mando and not ESC in lista: # Esc abre la pausa pase lo que pase
		lista = [ESC] + lista
	_escribir(accion, botones(accion, not mando) + lista)


func _escribir(accion: StringName, lista: Array) -> void:
	Input.action_release(accion)
	InputMap.action_erase_events(accion)
	for c: String in lista:
		InputMap.action_add_event(accion, _evento(c))


func _uno_libre(mando: bool) -> Array:
	var usados := []
	for a: Array in ACCIONES:
		usados.append_array(botones(a[0], mando))
	for c: String in (LIBRES_MANDO if mando else LIBRES_TECLADO):
		if not c in usados:
			return [c]
	return []


func leer() -> void:
	var f := ConfigFile.new()
	if f.load(AJUSTES) != OK:
		return
	_leyendo = true
	for a: Array in ACCIONES:
		var lista: Array = f.get_value("botones", a[0], [])
		if not lista.is_empty():
			_escribir(a[0], lista)
	# una acción que no existía cuando se guardó no puede quedarse con un botón que ya tenía dueño
	for a: Array in ACCIONES:
		if f.has_section_key("botones", a[0]):
			continue
		var mios := _todos(a[0])
		var libres := mios.filter(func(c: String) -> bool:
			return not ACCIONES.any(func(o: Array) -> bool: return o[0] != a[0] and f.has_section_key("botones", o[0]) and c in _todos(o[0])))
		if libres != mios:
			_escribir(a[0], libres)
	velocidad_camara = f.get_value("camara", "velocidad", 1.0)
	invertir_camara = f.get_value("camara", "invertir", false)
	invertir_vertical = f.get_value("camara", "invertir_vertical", false)
	_leyendo = false


func _guardar() -> void:
	if _leyendo:
		return
	var f := ConfigFile.new()
	for a: Array in ACCIONES:
		if _todos(a[0]) != _fabrica.get(a[0]): # solo lo cambiado
			f.set_value("botones", a[0], _todos(a[0]))
	f.set_value("camara", "velocidad", velocidad_camara)
	f.set_value("camara", "invertir", invertir_camara)
	f.set_value("camara", "invertir_vertical", invertir_vertical)
	f.save(AJUSTES)
