class_name AjustesEscucha
extends Resource
## Números de la pelea de El Que Escucha. Se cambian en datos/ajustes_escucha.tres desde el Inspector.
## Tiempos en segundos, distancias en metros. Aviso: aquí se ve cómo se le vence.

@export var vida := 30.0                 ## un golpe normal quita 1; el tercero seguido, 1,6
@export var claro := Vector2(12.4, 8.0)  ## medio ancho y medio fondo de la elipse en la que se mueve
@export var se_duerme_a := 25.0          ## si el héroe se aleja más de esto, vuelve a su guarida
@export var se_enfada_con := 0.5         ## parte de la vida desde la que ruge para encontrarte
@export_group("Oído")
@export var oye_paso := 3.4              ## desde dónde oye a alguien que camina
@export var oye_carrera := 9.5
@export var oye_dash := 7.0
@export var oye_espada := 9.0
@export var oye_respirar := 1.7          ## quieto y muy cerca, también te encuentra
@export var hambre_oye := 1.8            ## con hambre oye esto de más lejos
@export_group("Movimiento")
@export var paso := 1.5
@export var paso_alerta := 2.7
@export var paso_hambre := 3.7
@export var giro := 3.2
@export_group("Ataques")
@export var piensa_min := 0.35           ## lo que tarda en reaccionar a un ruido; nunca es igual
@export var piensa_max := 0.95
@export var zarpazo_aviso := 0.62
@export var zarpazo_seguido := 0.44      ## aviso de los zarpazos encadenados y del que da tras apartar la espada
@export var zarpazo_alcance := 3.1
@export var golpe_aviso := 0.84
@export var golpe_radio := 2.0
@export var onda_alcance := 6.0
@export var onda_corta := 3.2            ## antes de aprender el dash
@export var carga_aviso := 0.82
@export var carga_velocidad := 12.0
@export var carga_alcance := 1.5
@export var carga_pasa := 2.6            ## metros que sigue más allá del ruido
@export var prob_frena := 0.35           ## frena a mitad, escucha y vuelve a cargar
@export var descanso := 0.75
@export var prisa_hambre := 1.25
@export var calma := 0.92                ## va así de rápida mientras el héroe no sabe hacer el dash; con la furia se le pasa
@export_group("Saltos")
@export var prob_salto := 0.4           ## lejos, cae de un salto sobre el ruido en vez de cargar
@export var prob_roca := 0.6            ## y de esos, los que da pasando antes por una roca
@export var salto_aviso := 0.62
@export var salto_tiempo := 0.72
@export var salto_alto := 2.6
@export var salto_largo := 9.5           ## lo más lejos que llega de una vez
@export var salto_radio := 1.6           ## lo que aplasta al caer
@export var salto_onda := 7.5            ## la onda que levanta al caer al suelo: se pasa saltando o desde lo alto de una roca
@export var encima_min := 0.7            ## lo que escucha subida a una roca antes de saltar otra vez
@export var encima_max := 1.3
@export_group("Furia")
@export var furia_maxima := 4.0
@export var furia_campana := 0.5         ## lo que la enfurece cada campana que oye
@export var furia_caida := 0.5           ## y cada vez que se levanta del suelo
@export var furia_prisa := 0.1           ## por cada punto de furia va así de más rápida
@export var furia_aturde := 0.3          ## y pasa así de menos en el suelo, en segundos
@export var furia_desconfia := 0.14      ## y se fía así de menos de las campanas
@export var furia_escarmienta := 2.0     ## desde aquí no se estrella dos veces seguidas contra la misma campana
@export var furia_encadena := 2.0        ## desde aquí, si falla la carga puede repetirla; una vez más por punto
@export_group("Campanas")
@export var campana_aviso := 0.85
@export var campana_vibra := 5.0         ## segundos en que esa campana no vuelve a contar
@export var aturde := 3.4
@export var aturde_repetida := 2.3       ## dos veces seguidas la misma campana
@export var golpes_por_caida := 5        ## los que aguanta en el suelo antes de levantarse
@export var hambre := 7.0
@export var prob_desconfia := 0.1       ## ya furiosa, frena antes de la campana y se vuelve contra el héroe; nunca dos veces seguidas
@export_group("Rugido que busca")
@export var busca_cada := 15.0           ## sin oír nada este tiempo, ruge y te encuentra
@export var busca_enfadada := 8.0
@export var busca_velocidad := 13.0
