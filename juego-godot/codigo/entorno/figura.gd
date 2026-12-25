@tool
class_name Figura
extends Node3D
## Una cosa de pie en el mundo. Lo que está en Muebles (puestos, faroles, columnas...) tiene volumen y se queda quieto;
## lo demás (árboles, matas, setas) es un dibujo que gira para mirar siempre a la cámara.
## Con "radio_choque" estorba el paso, y con "rompible" la criatura lo hace pedazos.

@export var dibujo: Texture2D: set = _poner_dibujo
@export var relieve: Texture2D
@export var alto := 2.0: set = _poner_alto
## Mueve el dibujo a los lados (en partes de su ancho). Sirve si el pie no está en el centro.
@export var desplazar := 0.0: set = _poner_desplazar
@export var viento := 0.0
@export var brillo := 0.0
@export var radio_choque := 0.0
@export var rompible := false
@export var material_trozos: Material  ## si se deja vacío, los trozos llevan el propio dibujo

var roto := false
var _malla: MeshInstance3D
var _cuerpo: StaticBody3D


func _ready() -> void:
	_malla = MeshInstance3D.new()
	add_child(_malla, false, Node.INTERNAL_MODE_BACK)
	rehacer()
	if radio_choque > 0.0 and not Engine.is_editor_hint():
		_cuerpo = CuerpoFigura.new()
		_cuerpo.figura = self
		_cuerpo.collision_layer = Capas.ROMPIBLE if rompible else Capas.SOLIDO
		_cuerpo.collision_mask = 0
		var forma := CollisionShape3D.new()
		var mide := maxf(2.0, alto * 0.8)
		var mueble := Muebles.de_dibujo(dibujo)
		var planta := Muebles.planta(mueble)
		if planta != Vector2.ZERO:
			planta *= Muebles.escala(mueble, alto)
			var caja := BoxShape3D.new()
			caja.size = Vector3(planta.x, mide, planta.y)
			forma.shape = caja
		else:
			var cil := CylinderShape3D.new()
			cil.radius = radio_choque
			cil.height = mide
			forma.shape = cil
		forma.position.y = mide / 2
		_cuerpo.add_child(forma)
		add_child(_cuerpo)
	if rompible:
		add_to_group(&"reponibles")
	if brillo > 0.0 and not Engine.is_editor_hint():
		add_to_group(&"de_noche")
		for n in get_children():
			if n is Light3D:
				n.set_meta(&"energia", n.light_energy)


## Los faroles se apagan de día. Lo llama el ciclo de día y noche.
func de_noche(k: float) -> void:
	encender(brillo * k)
	for n in get_children():
		if n is Light3D and n.has_meta(&"energia"):
			n.light_energy = n.get_meta(&"energia") * k


func encender(k: float) -> void:
	if _malla.material_override:
		_malla.material_override.set_shader_parameter(&"fuerza_luz", k)
	else:
		_malla.set_instance_shader_parameter(&"fuerza_luz", k)


## Cambia el mueble que se ve por otro del mismo tamaño (un cofre que se abre).
func mostrar(mueble: String) -> void:
	_malla.mesh = Muebles.malla(mueble)


func rehacer() -> void:
	if not _malla or not dibujo:
		return
	var mueble := Muebles.de_dibujo(dibujo)
	if mueble != "":
		_malla.mesh = Muebles.malla(mueble)
		_malla.scale = Vector3.ONE * Muebles.escala(mueble, alto)
		_malla.material_override = null
		encender(brillo)
		return
	if not _malla.material_override:
		_malla.scale = Vector3.ONE
		_malla.material_override = ShaderMaterial.new()
		_malla.material_override.shader = load("res://sombreadores/figura.gdshader")
	# La cámara mira desde arriba: se estira un poco para que no parezca aplastado.
	var tam := Vector2(alto * dibujo.get_width() / dibujo.get_height(), alto * 1.12)
	var plano := QuadMesh.new()
	plano.size = tam
	plano.center_offset = Vector3(desplazar * tam.x, tam.y / 2 - 0.04, 0)
	_malla.mesh = plano
	_malla.extra_cull_margin = alto
	var m: ShaderMaterial = _malla.material_override
	m.set_shader_parameter(&"dibujo", dibujo)
	m.set_shader_parameter(&"relieve", relieve)
	m.set_shader_parameter(&"viento", viento)
	m.set_shader_parameter(&"fuerza_luz", brillo)


func romper(empuje: Vector3) -> void:
	if roto or not rompible:
		return
	roto = true
	_malla.visible = false
	_cuerpo.collision_layer = 0
	for n in get_children():
		if n is Light3D:
			n.visible = false
	Efectos.trozos_de_dibujo(self, dibujo, alto, desplazar, empuje)
	Efectos.polvo(global_position, 10, 0.8, 0.7)
	Sonido.tocar("madera")


func reponer() -> void:
	roto = false
	_malla.visible = true
	if _cuerpo:
		_cuerpo.collision_layer = Capas.ROMPIBLE
	for n in get_children():
		if n is Light3D:
			n.visible = true


func _poner_dibujo(v: Texture2D) -> void:
	dibujo = v
	rehacer()


func _poner_alto(v: float) -> void:
	alto = v
	rehacer()


func _poner_desplazar(v: float) -> void:
	desplazar = v
	rehacer()


class CuerpoFigura extends StaticBody3D:
	var figura: Figura

	func romper_en(_punto: Vector3, _radio: float, empuje: Vector3) -> int:
		if not figura.rompible or figura.roto:
			return 0
		figura.romper(empuje)
		return 1
