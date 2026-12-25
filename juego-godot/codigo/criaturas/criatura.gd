class_name Criatura
extends CharacterBody3D
## Base de todas las criaturas y jefes. No sabe nada de la zona en la que está: basta con ponerla en cualquier
## escena (o hacerla aparecer en una oleada) y llamar a despertar().

signal despertada
signal derrotada(criatura: Criatura)
signal vida_cambiada(parte: float)

@export var nombre := "Criatura"
@export var vida_maxima := 28.0
@export var alto_brazos := 5.6      ## lo más alto que llega al atacar; la cámara no lo corta
@export var radio := 1.7            ## tamaño a efectos de golpes, en metros

## Cuánto tira de la cámara mientras pelea (1 = un jefe, poco = una criatura pequeña).
@export var peso_camara := 1.0

var vida := 22.0


func _enter_tree() -> void:
	add_to_group(&"criaturas")


func despertar() -> void:
	pass


func despierta() -> bool:
	return false


## ¿Tiene que caber en el plano? Quien amenaza sin pelear también quiere que lo miren.
func enfocada() -> bool:
	return despierta()


## La pieza que suena mientras pelea despierta. Las criaturas pequeñas no cambian la música.
func musica() -> String:
	return ""


## De piedra, hueso, madera o metal: la espada suena a otra cosa.
func dura() -> bool:
	return false


## ¿Se vuelve el héroe hacia ella al cubrirse? Las que se esconden dicen que no: eso las delataría.
func encarar() -> bool:
	return despierta()


## ¿Está lanzando un golpe ahora mismo?
func atacando() -> bool:
	return false


## Le han parado el golpe justo a tiempo: queda abierta esos segundos. Falso si a ella no le afecta.
func descolocar(_segundos: float) -> bool:
	return false


## Corazones que quita un ataque fuerte de jefe. A quien aún lleva pocos no se lo pone imposible.
func dano_fuerte() -> int:
	return 2 if Juego.heroe.maximo() >= 9 else 1


func viva() -> bool:
	return vida > 0.0


## Punto del suelo que pisa.
func pies() -> Vector3:
	return global_position


## Espadazo. Devuelve &"golpe", &"bloqueo" o &"nada".
func recibir_espada(_dano: float, _desde: Vector3) -> StringName:
	return &"nada"


## Algo pesado le cae encima o se lo lanzan.
func golpe_de_objeto(_dano: float, _desde: Vector3, _pesado := true) -> void:
	pass


func reponer() -> void:
	pass
