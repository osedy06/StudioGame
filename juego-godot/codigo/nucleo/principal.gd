extends Node
## Escena de arranque: carga la zona, une cámara, héroe e interfaz, y lleva el orden portada > juego > final.

@export var zona_inicial: PackedScene

@onready var hud: CanvasLayer = $Interfaz
@onready var camara: Camera3D = $Camara


func _ready() -> void:
	cargar_zona(zona_inicial)
	hud.empezar.connect(empezar)
	hud.repetir.connect(repetir)


func cargar_zona(escena: PackedScene) -> void:
	for n in $Zona.get_children():
		n.queue_free()
	var z := escena.instantiate()
	$Zona.add_child(z)
	var criaturas := z.find_children("*", "Criatura", true, false)
	Juego.criatura = criaturas[0] if not criaturas.is_empty() else null
	var h := Juego.heroe
	h.corazones_cambiados.connect(func(n: int) -> void:
		if n < _ultimos:
			hud.herida()
		_ultimos = n
		hud.corazones(n, h.ajustes.corazones))
	hud.corazones(h.ajustes.corazones, h.ajustes.corazones)


var _ultimos := 5


func empezar() -> void:
	Juego.modo = Juego.Modo.JUGANDO
	camara.colocar_en_heroe()
	Juego.decir("Algo duerme entre las ruinas. Habla con los vecinos antes de acercarte.", 7.0)


func repetir() -> void:
	get_tree().paused = false
	Juego.zona.reponer()
	Juego.modo = Juego.Modo.JUGANDO
	camara.colocar_en_heroe()


func _physics_process(_delta: float) -> void:
	# la criatura se despierta si el héroe se acerca demasiado
	if Juego.modo == Juego.Modo.JUGANDO and is_instance_valid(Juego.criatura) and Juego.criatura.viva() and not Juego.criatura.despierta():
		if Juego.criatura.pies().distance_to(Juego.heroe.global_position) < 5.0:
			Juego.criatura.despertar()
