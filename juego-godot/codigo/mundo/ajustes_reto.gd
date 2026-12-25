class_name AjustesReto
extends Resource
## Números del reto de saltos de la mina. Se editan en datos/ajustes_reto.tres, en el panel Inspector.

@export_group("Caerse")
@export var fondo := 2.4                 ## por debajo de esta altura, el héroe ha caído
@export var perdona := 1.6               ## tras una pedrada, segundos en que caerse no quita otro corazón

@export_group("Rocas")
@export var roca_cada := 2.4             ## segundos entre roca y roca en el mismo sitio
@export var roca_avisa := 0.8            ## segundos de polvo y sombra antes de soltarse
@export var roca_tarda := 0.36           ## segundos que tarda en llegar abajo
@export var roca_alto := 9.0
@export var roca_radio := 0.8            ## a esta distancia del centro, da

@export_group("Tablas")
@export var tabla_aguanta := 0.55        ## segundos desde que se pisa hasta que cae
@export var tabla_vuelve := 2.6

@export_group("Montacargas")
@export var vaiven := 4.2                ## segundos que tarda en ir y volver
@export var sube_y_baja := 3.8

@export_group("Troncos")
@export var tronco_periodo := 2.4        ## segundos que tarda en ir y volver
@export var tronco_radio := 0.85         ## a esta distancia del centro del tronco, da

static var _uno: AjustesReto


static func leer() -> AjustesReto:
	if not _uno:
		_uno = load("res://datos/ajustes_reto.tres")
	return _uno
