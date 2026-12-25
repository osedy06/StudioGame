class_name AjustesCaminante
extends Resource
## Números de la pelea de El Que Camina. Se cambian en datos/ajustes_caminante.tres desde el Inspector.
## Tiempos en segundos, distancias en metros. Aviso: aquí se ve cómo se lo vence.

@export var se_duerme_a := 26.0
@export var calma := 0.88                ## va así de rápido mientras el héroe no sabe hacer el dash
@export var prisa_por_arpon := 0.1       ## y se da más prisa con cada arpón que le falta
@export var paso := 3.4
@export var separa := 5.6                ## a cuánto del héroe quiere estar
@export var pausa := 1.0                 ## entre un ataque y el siguiente
@export_group("Lengüetazo")
@export var lengua_aviso := 1.1
@export var lengua_alcance := 7.6
@export var lengua_radio := 1.05
@export var lengua_segundo := 0.8          ## aviso del segundo, cuando da dos seguidos (desde el primer arpón)
@export var prob_doble := 0.5
@export var clavado := 2.0               ## con la lengua pegada: aquí entra la espada
@export var clavado_menos := 0.15        ## lo que se acorta con cada arpón
@export var golpes := 6.0                ## daño que aguanta antes de tumbarse
@export_group("Ola")
@export var ola_aviso := 1.1
@export var ola_alcance := 22.0
@export var ola_rapidez := 9.0
@export var ola_sube := 0.45             ## a quien salte más alto que esto no le llega
@export var ola_cada := 0.75             ## cuando manda varias seguidas
@export_group("Hundirse")
@export var tiembla := 1.5               ## lo que da para saltar del lomo antes de que se hunda
@export var baja := 1.0
@export var bucea := 1.8
@export var bucea_paso := 6.5
@export var sale_aviso := 1.3
@export var sale_radio := 2.0
@export_group("Lomo")
@export var tumbado := 9.0               ## tiempo para subirle al lomo
@export var recupera := 0.5              ## parte del aguante que recobra si nadie le quita nada
@export_group("Hojas")
@export var hoja_cruje := 0.9            ## avisa y se hunde
@export var hoja_vuelve := 5.0
