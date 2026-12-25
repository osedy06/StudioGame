class_name HerramientaSuelta
extends Interactivo
## El hacha vieja clavada en su tocón o el pico viejo apoyado en la forja. Se coge una vez.

var que := "hacha"
var _malla := MeshInstance3D.new()


static func nueva(cual: String) -> HerramientaSuelta:
	var h := HerramientaSuelta.new()
	h.que = cual
	return h


func _ready() -> void:
	accion = "Coger el " + ("hacha" if que == "hacha" else "pico")
	_malla.mesh = Herramienta.malla(que, 1)
	_malla.scale = Vector3.ONE * 1.25
	add_child(_malla)
	if que == "hacha":
		dibujar("criaturas/tocon", 0.8, 0.4)
		# el filo muerde el corte del tocón y el mango queda en alto
		_malla.basis = (Basis(Vector3.BACK, -0.7) * Basis(Vector3.UP, PI / 2)).scaled(Vector3.ONE * 1.25)
		_malla.position = Vector3(0.23, 1.45, 0.15)
	else:
		_malla.position = Vector3(0, 0.78, 0)
		_malla.rotation = Vector3(-0.28, PI / 2, 0)
	_malla.visible = Recursos.nivel(que) == 0


func disponible(quien: Node3D) -> bool:
	return super(quien) and Recursos.nivel(que) == 0


func usar() -> void:
	Recursos.coger(que)
	_malla.visible = false
	Sonido.tocar("cofre")
	Efectos.chispas(global_position + Vector3.UP * 0.8, 24, Color(1, 0.9, 0.6), 5.0)
	Partida.guardar()
	if que == "hacha":
		Juego.conversar("Hacha vieja", ["Tiene más óxido que filo, pero el mango aguanta. La guardas en el inventario.", "(Talar: %s, junto a un árbol al que puedas dar la vuelta. Si lo mantienes pulsado, sigues golpeando.)" % Controles.texto(&"hablar")], null, Callable(), false)
	else:
		Juego.conversar("Pico viejo", ["Pesa lo suyo y está romo. Algo morderá. Lo guardas en el inventario.", "(Picar: %s, junto a una piedra con mineral. Si lo mantienes pulsado, sigues golpeando.)" % Controles.texto(&"hablar")], null, Callable(), false)
