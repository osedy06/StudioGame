class_name AjustesReina
extends Resource
## Números de la pelea de La Reina Sin Vida. Se cambian en datos/ajustes_reina.tres desde el Inspector.
## Tiempos en segundos, distancias en metros. Aviso: aquí se ve cómo se la vence.

@export var sala := Vector2(10.4, 6.4)   ## medio ancho y medio fondo del rectángulo en el que se mueve
@export var despierta_a := 6.0
@export var se_duerme_a := 17.0
@export var calma := 0.86                ## va así de rápida mientras el héroe no sabe hacer el dash
@export_group("Llamas")
@export var golpes_llama := 4            ## espadazos seguidos para apagar una; si se deja, se aviva sola
@export var se_aviva := 2.4
@export var cansada := 3.3               ## tras cada serie de ataques, lo que tarda en volver a proteger las llamas
@export var cansada_por_llama := 0.2     ## lo que se acorta con cada llama apagada
@export_group("Ritmo")
@export var serie_min := 2               ## ataques seguidos antes de cansarse; nunca se sabe cuántos
@export var serie_max := 3               ## uno más desde la segunda llama apagada
@export var entre := 0.75                ## entre un ataque y otro de la misma serie
@export var pausa := 2.6                 ## tras la serie
@export var pausa_por_llama := 0.2       ## lo que se acorta con cada llama apagada
@export var flota := 2.6
@export var furia := 8.0                 ## lo que le dura la rabia tras una equivocación
@export var prisa_furia := 1.22
@export_group("Tajo")
@export var tajo_aviso := 0.8
@export var tajo_seguido := 0.62         ## cuando reaparece por el otro lado
@export var tajo_alcance := 2.7
@export var aparece_a := 2.5
@export var prob_engano := 0.4           ## se arma, se desvanece y sale por otro lado; desde la primera llama apagada
@export_group("Esquiva")
@export var esquiva_tiempo := 0.24       ## lo que dura su dash: cruza a quien la ataca y sale por detrás
@export var esquiva_salida := 0.55       ## al salir se queda entera este rato: ahí la espada la alcanza
@export var esquiva_pasa := 2.4          ## a cuánto del héroe acaba
@export var esquiva_cada := 2.6
@export var pillada := 2.6               ## si la alcanzan al salir, lo que las llamas se quedan sin protección
@export_group("Manos")
@export var manos_aviso := 0.85
@export var manos_radio := 1.05
@export var manos_cada := 0.5           ## entre una mano y la siguiente cuando te persiguen
@export_group("Lamento")
@export var lamento_aviso := 1.2
@export var lamento_ancho := 2.2
@export var lamento_largo := 17.0
@export_group("Almas")
@export var almas_cada := 13.0
@export var almas_tope := 3
@export var alma_velocidad := 2.3
