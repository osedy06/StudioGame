class_name Recurso
extends Interactivo
## Un árbol que se tala o una piedra que se pica. Al romperse suelta material y, pasado un tiempo, nace de nuevo.
## Lo que está agotado se guarda con la partida: salir de la zona o cerrar el juego no lo adelanta.

const ALTO_ARBOL := 5.6

var clase := "madera"
var escala := 1.0
var vida := 1.0                       ## golpes que le quedan, con la herramienta más vieja
var _clave := ""
var _crece := 1.0
var _t := 0.0
var _tiembla := 0.0
var _lado := 1.0
var _cae := false
var _voltea := false
var _planta: MeshInstance3D           ## el árbol entero
var _pie: Figura                      ## el tocón o la roca
var _icono: Figura                    ## el mineral
var _luz: OmniLight3D


static func nuevo(que: String, tamano := 1.0) -> Recurso:
	var r := Recurso.new()
	r.clase = que
	r.escala = tamano
	return r


func _ready() -> void:
	add_to_group(&"recursos")
	accion = "Talar" if clase == "madera" else "Picar"
	radio = 2.0
	_clave = "%s_%d_%d" % [Juego.zona.id if Juego.zona is ZonaMapa else &"suelta", roundi(global_position.x * 10), roundi(global_position.z * 10)]
	_voltea = hash(_clave) % 2 == 0
	if clase == "madera":
		_pie = dibujar("criaturas/tocon", 0.95 * escala, 0.45)
		_planta = _hacer_arbol()
		add_child(_planta)
	else:
		_pie = dibujar("objetos/rocas", 1.0, 0.45)
		_icono = dibujar("objetos/" + clase, 0.75)
		_icono.position = Vector3(0.1, 0.55, 0.1)
		if clase in ["cristal", "plata"]:
			_luz = OmniLight3D.new()
			_luz.light_color = Color(0.45, 0.85, 1.0) if clase == "cristal" else Color(0.8, 0.88, 1.0)
			_luz.light_energy = 1.1 if clase == "cristal" else 0.7
			_luz.omni_range = 4.0
			_luz.light_specular = 0.0
			_luz.position.y = 1.0
			_icono.add_child(_luz)
	vida = Recursos.ajustes.aguante[clase]
	_crece = Recursos.crecido(_clave)
	_mostrar()


func _hacer_arbol() -> MeshInstance3D:
	var tex: Texture2D = load("res://arte/objetos/arbol.png")
	var plano := QuadMesh.new()
	plano.size = Vector2(ALTO_ARBOL * tex.get_width() / tex.get_height(), ALTO_ARBOL * 1.12)
	plano.center_offset = Vector3(0, plano.size.y / 2 - 0.05, 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/arbolado.gdshader")
	m.set_shader_parameter(&"dibujo", tex)
	m.set_shader_parameter(&"relieve", load("res://arte/objetos/arbol_relieve.png"))
	m.set_shader_parameter(&"viento", 0.9)
	if Juego.zona is ZonaMapa:
		m.set_shader_parameter(&"tinte", Juego.zona.tinte_en(global_position.x, global_position.z))
	plano.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = plano
	mi.extra_cull_margin = ALTO_ARBOL
	return mi


func entero() -> bool:
	return _crece >= 1.0 and not _cae


func disponible(quien: Node3D) -> bool:
	return super(quien) and entero()


func usar() -> void:
	var con := Recursos.herramienta_para(clase)
	if Recursos.nivel(con) == 0:
		Sonido.tocar("bloqueo", 0.3)
		Juego.decir("Con la espada no: se mellaría antes. Haría falta %s." % ("un hacha" if con == "hacha" else "un pico"), 3.0)
		return
	if Recursos.hueco(clase) == 0:
		Juego.decir("En la bolsa ya no cabe más %s." % Recursos.NOMBRES[clase], 3.0)
		return
	Juego.heroe.faena.empezar(self, con)


## Un golpe de herramienta. "hacia" es el sentido del golpe.
func golpear(con: String, hacia: Vector3) -> void:
	if not entero():
		return
	vida -= Recursos.fuerza(con)
	var se_mella := Recursos.gastar(con, clase)
	var punto := global_position - hacia * 0.35 + Vector3.UP * (0.9 if clase == "madera" else 0.75)
	_tiembla = 1.0
	_lado = 1.0 if hacia.dot(Basis(Vector3.UP, Juego.giro).x) >= 0.0 else -1.0
	var ultimo := vida <= 0.001
	if clase == "madera":
		Sonido.tocar("hacha")
		Efectos.grava(punto, 9, 4.0, Color(0.80, 0.56, 0.30), 0.10)
		Efectos.grava(global_position + Vector3.UP * 3.2 * escala, 7, 1.6, Color(0.30, 0.52, 0.12), 0.13)
	else:
		Sonido.tocar("pico" if clase == "hierro" else "pico_fino")
		Efectos.chispas(punto, 12, Color(1, 0.85, 0.5) if clase == "hierro" else Recursos.COLORES[clase], 6.0, -hacia)
		Efectos.grava(punto, 6, 4.0, Color(0.5, 0.49, 0.48), 0.1)
	Juego.sacudir(0.16 if ultimo else 0.08)
	Juego.congelar(0.05 if ultimo else 0.03)
	if se_mella:
		Sonido.tocar("bloqueo", 0.8)
		Juego.decir("El hacha se ha mellado. Ahora muerde la mitad." if con == "hacha" else "El pico se ha mellado. Ahora muerde la mitad.", 4.0)
	if ultimo:
		_romper(hacia)


func _romper(hacia: Vector3) -> void:
	Recursos.agotar(_clave, clase)
	if clase != "madera":
		_crece = 0.0
		Sonido.tocar("piedra", 1.1)
		Efectos.grava(global_position + Vector3.UP * 0.8, 16, 5.0, Color(0.5, 0.49, 0.48), 0.15)
		Efectos.destello(global_position + Vector3.UP, Recursos.COLORES[clase], 3.0, 0.3)
		for i: int in Recursos.ajustes.suelta[clase]:
			Botin.soltar(clase, global_position + Vector3.UP * 0.7)
		_mostrar()
		return
	# el árbol cae hacia el lado contrario al golpe y deja la leña donde cae
	_cae = true
	_pie.visible = true
	Sonido.tocar("arbol_cae")
	var suelo := Basis(Vector3.UP, Juego.giro).x * _lado
	var t := create_tween()
	t.tween_property(_planta, "rotation:z", -1.45 * _lado, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		Sonido.tocar("impacto", 0.45)
		Juego.sacudir(0.25)
		var n: int = Recursos.ajustes.suelta[clase]
		for i in 4:
			var p := global_position + suelo * (1.0 + i * 1.1) * escala
			Efectos.polvo(p, 5, 0.6, 0.6)
			Efectos.grava(p + Vector3.UP * 0.6, 8, 3.0, Color(0.30, 0.52, 0.12), 0.15)
		for i in n:
			Botin.soltar(clase, global_position + suelo * (0.7 + i * 0.5) + Vector3.UP * 0.3)
		_cae = false
		_crece = 0.0
		_mostrar())


func _mostrar() -> void:
	var lleno := entero()
	if clase == "madera":
		# tras la caída queda el tocón; a media espera asoma un brote que va creciendo
		var k := 1.0 if lleno else clampf((_crece - 0.35) / 0.65, 0.0, 1.0) * 0.6
		var e := escala * k
		_pie.visible = not lleno
		_planta.visible = k > 0.02
		_planta.rotation = Vector3.ZERO
		_planta.scale = Vector3(-e if _voltea else e, e, e) if k > 0.02 else Vector3.ONE
	else:
		var k := 1.0 if lleno else maxf(0.0, _crece - 0.3) * 0.75
		_icono.visible = k > 0.05
		_icono.scale = Vector3.ONE * maxf(0.05, k)
		if _luz:
			_luz.visible = lleno


func _process(delta: float) -> void:
	_tiembla = maxf(0.0, _tiembla - delta * 3.2)
	if _tiembla > 0.0 and not _cae:
		var g := sin(_tiembla * 24.0) * _tiembla
		if clase == "madera":
			_planta.rotation.z = -g * 0.035 * _lado
		else:
			_icono.position.x = 0.1 + g * 0.05
	if entero() or _cae:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	_crece = Recursos.crecido(_clave)
	if _crece >= 1.0:
		vida = Recursos.ajustes.aguante[clase]
		Efectos.polvo(global_position + Vector3.UP * 0.4, 6, 0.5, 0.4)
	_mostrar()
