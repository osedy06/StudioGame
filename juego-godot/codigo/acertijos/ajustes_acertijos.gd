class_name AjustesAcertijos
extends Resource
## Números de los laberintos y acertijos. Se editan en datos/ajustes_acertijos.tres, en el panel Inspector.

@export_group("Jardín")
@export var setos_pisadas_minimas := 3   ## losas que hay que pisar, como poco, para cruzar el laberinto
@export var setos_por_color := 4
@export var losas_del_jardin := 3
@export var setos_tardan := 0.8          ## segundos que tarda un seto en salir o en hundirse
@export var preguntas_seguidas := 3

@export_group("Suelo que cede")
@export var camino_minimo := 17
@export var camino_maximo := 22
@export var margen_losa := 0.28          ## metros que se puede asomar el pie a una losa falsa sin caer

@export_group("Luz")
@export var espejos := 9
@export var cadena_de_espejos := 3       ## de cuántos es cada cadena: girar uno gira también el siguiente
@export var cristales_de_luz := 4
@export var rebotes_minimos := 7
@export var giros_minimos := 5           ## espejos que hay que girar, como poco

@export_group("Piedras")
@export var empuje_tarda := 0.34

@export_group("Voces")
@export var notas_por_ronda: Array[int] = [4, 5, 6]
@export var nota_dura := 0.62
@export var descanso_canto := 3.2

@export_group("Cruces")
@export var cruces := 5
@export var viento := 3.4                ## metros por segundo

static var _uno: AjustesAcertijos


static func leer() -> AjustesAcertijos:
	if not _uno:
		_uno = load("res://datos/ajustes_acertijos.tres")
	return _uno
