extends Node
## Lo que el mundo recuerda entre una sesión y otra. De momento, el estado de cada edificio.
## Se guarda en la carpeta de datos del jugador (user://partida.json).

signal edificio_cambiado(id: StringName, estado: int)
signal habilidad_aprendida(id: StringName)

const RUTA := "user://partida.json"

var edificios := {}
var habilidades := {}


func _ready() -> void:
	cargar()


func estado_edificio(id: StringName, por_defecto: int) -> int:
	return int(edificios.get(String(id), por_defecto))


func poner_estado_edificio(id: StringName, estado: int) -> void:
	edificios[String(id)] = estado
	edificio_cambiado.emit(id, estado)
	guardar()


func sabe(id: StringName) -> bool:
	return habilidades.has(String(id))


func aprender(id: StringName) -> void:
	if sabe(id):
		return
	habilidades[String(id)] = true
	habilidad_aprendida.emit(id)
	guardar()


func guardar() -> void:
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": 1, "edificios": edificios, "habilidades": habilidades}))


func cargar() -> void:
	if not FileAccess.file_exists(RUTA):
		return
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	if datos is Dictionary and datos.get("edificios") is Dictionary:
		edificios = datos.edificios
	if datos is Dictionary and datos.get("habilidades") is Dictionary:
		habilidades = datos.habilidades
