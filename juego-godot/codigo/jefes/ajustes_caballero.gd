class_name AjustesCaballero
extends Resource
## Números de la pelea del Caballero del Espejo. Se cambian en datos/ajustes_caballero.tres desde el Inspector.
## Tiempos en segundos, distancias en metros. Aviso: aquí se ve cómo se lo vence.

@export var sala := Vector2(10.6, 6.6)   ## medio ancho y medio fondo del rectángulo en el que se mueve
@export var despierta_a := 9.5
@export var se_duerme_a := 17.0
@export var calma := 0.88                ## va así de rápido mientras el héroe no sabe hacer el dash
@export var caidas := 3
@export_group("Reflejo")
@export var sigue := 7.5                 ## a qué velocidad máxima copia los pasos
@export var vuelve := 4.6
@export var retraso := 0.7               ## tras la segunda caída, copia lo que hiciste hace un momento
@export_group("Grietas")
@export var grieta_radio := 0.95
@export var grieta_aguanta := 0.7        ## lo que tarda en ceder bajo él
@export var grieta_heroe := 0.55         ## cruje antes de ceder bajo el héroe
@export var en_el_suelo := 1.9
@export_group("Duelo del final")
@export var ultima_golpes := 3           ## contragolpes que aguanta cuando el suelo ya no lo detiene
@export var ultima_paso := 2.8
@export var ultima_pausa_min := 0.45
@export var ultima_pausa_max := 1.25
@export var ultima_aviso_min := 0.62     ## cada tajo tarda distinto en salir: hay que mirar la espada, no contar
@export var ultima_aviso_max := 1.05
@export var ultima_engano := 0.35
@export var ultima_abierto := 0.95       ## lo que queda vendido si le paran un golpe justo a tiempo
@export_group("Ritmo")
@export var serie := 2                   ## ataques casi seguidos al levantarse; uno más por cada caída
@export var pausa_min := 2.4
@export var pausa_max := 5.0
@export var quieto := 1.1                ## si el héroe se para tanto tiempo, ataca antes
@export_group("Estocada")
@export var estocada_aviso := 0.94
@export var estocada_seguida := 0.7      ## la segunda, cuando ya ha caído
@export var estocada_largo := 8.0
@export var estocada_pasa := 1.8         ## cuánto se pasa de largo
@export var estocada_dura := 0.32
@export var prob_engano := 0.5           ## tiembla, se para... y ataca un momento después; desde la primera caída
@export_group("Tajo")
@export var tajo_aviso := 0.72
@export var tajo_respuesta := 0.46       ## cuando un espadazo rebota en él
@export var tajo_alcance := 2.7
@export var tajo_desde := 3.3            ## más cerca de esto prefiere el tajo
