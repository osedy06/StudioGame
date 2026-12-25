class_name AjustesLadron
extends Resource
## Números del Ladrón. Se cambian en datos/ajustes_ladron.tres desde el Inspector.
## Tiempos en segundos, distancias en metros. Aviso: aquí se ve cómo se lo vence.

@export var claro := Vector2(9.0, 5.8)   ## medio ancho y medio fondo del óvalo por el que se mueve
@export var asoma_a := 8.0               ## a esta distancia saca las armas, como un jefe cualquiera
@export var habla_a := 3.8               ## y a esta, habla
@export var se_cansa_a := 17.0           ## si el héroe se aleja tanto, lo devuelve todo y se olvida
@export var caidas := 3
@export var golpes := 3                  ## los que hacen falta, con las manos llenas, para tirarlo
@export var calma := 0.88                ## va así de rápido mientras el héroe no sabe hacer el dash
@export_group("Ronda")
@export var anda := 3.2
@export var pausa_min := 0.7
@export var pausa_max := 1.7
@export_group("Robar")
@export var robo_aviso := 0.78
@export var robo_dura := 0.3
@export var robo_largo := 4.6
@export var robo_alcance := 1.35
@export var prob_finta := 0.35           ## desde la primera caída, a veces amaga
@export_group("Tajos")
@export var tajos_aviso := 0.85
@export var tajo_alcance := 2.2
@export var giro_aviso := 0.95
@export var giro_alcance := 2.5
@export_group("Duelo")
@export var remate_tiempo := 0.62       ## lo que tarda en el aire
@export var remate_alto := 2.3
@export var remate_largo := 6.0
@export var remate_radio := 1.9
@export var clavado := 1.25             ## tras el remate, lo que tarda en desclavar las armas del suelo
@export var abierto := 0.9              ## lo que queda vendido si le paran un golpe justo a tiempo
@export var prob_salta := 0.35          ## de lejos, salta sin más
@export var duelo_finta := 0.3          ## desde la primera caída, a veces acaba la serie girando en vez de saltar
@export_group("Manos llenas")
@export var huye := 4.9                  ## el héroe corre a 5,6
@export var huida := 9.0                 ## lo que tarda en guardarse algo en el saco y recuperar una mano
@export var quiebro := 2.6               ## cada cuánto puede usar el dash robado
@export var en_el_suelo := 2.6
