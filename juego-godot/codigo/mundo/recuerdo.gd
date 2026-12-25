class_name Recuerdo
extends Interactivo
## Donde cayó un jefe se puede volver a vivir su pelea las veces que se quiera. No cambia nada de la partida.

var titulo := ""
var paginas: PackedStringArray = []
var trae := Callable()              ## crea al jefe y lo devuelve
var _jefe: Criatura


static func nuevo(que: String, como: String, textos: PackedStringArray, quien: Callable) -> Recuerdo:
	var r := Recuerdo.new()
	r.accion = que
	r.titulo = como
	r.paginas = textos
	r.trae = quien
	return r


func disponible(quien: Node3D) -> bool:
	return super(quien) and not (is_instance_valid(_jefe) and _jefe.viva())


func usar() -> void:
	Juego.elegir(titulo, [{"texto": "Dejarte llevar", "puede": true, "pega": "", "hace": _revivir}, {"texto": "Apartarte", "puede": true, "pega": "", "hace": Callable()}])


func _revivir() -> void:
	Juego.conversar(titulo, paginas, null, func() -> void:
		if is_instance_valid(_jefe):
			_jefe.queue_free()
		_jefe = trae.call())
