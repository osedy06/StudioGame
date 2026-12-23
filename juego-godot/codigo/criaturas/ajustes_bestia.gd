class_name AjustesBestia
extends Resource
## Números de la bestia. Se cambian en datos/ajustes_bestia.tres desde el Inspector. Tiempos en segundos.

@export var talla := 1.18
@export var paso := 2.6
@export var trote := 4.6
@export var giro := 3.4
@export var distancia := 5.4             ## a la que le gusta rondar
@export var piensa_min := 0.7
@export var piensa_max := 1.5
@export var se_enfada_con := 0.5         ## parte de la vida
@export var prisa_enfadada := 1.2
@export_group("Antes de aprender el dash")
@export var calma := 0.76                ## va así de rápida: el héroe solo puede apartarse corriendo
@export var onda_corta := 3.4            ## alcance de la onda del pisotón
@export_group("Defensa")
@export var defiende_a := 4.6
@export var prob_bloqueo := 0.55
@export var bloqueo_tiempo := 0.75
@export var golpes_seguidos := 3         ## los que aguanta antes de saltar atrás
@export var coraza := 0.15              ## parte del daño que entra de frente mientras prepara un ataque
@export var salto_atras := 4.4
@export_group("Desconcierto")
@export var finta_desde := 2             ## ataques iguales que enseña antes de empezar a fingirlos
@export var prob_finta := 0.35
@export var prob_retener := 0.35         ## se guarda la piedra un momento más
@export var retiene := 0.55
@export var prob_segunda_carga := 0.5    ## ya herida, encadena otra embestida
@export var prob_encadena_piedra := 0.3  ## ya enfadada, del pisotón pasa a la piedra
@export var descanso_encadenado := 1.35  ## tras encadenar, se queda abierta más tiempo
@export var prob_carta := 0.6            ## con qué frecuencia guarda su última sorpresa
@export var carta_con := 0.28            ## parte de la vida
@export var carta_espera := 6.0
@export_group("Zarpazo")
@export var zarpazo_aviso := 0.68
@export var zarpazo_contra := 0.46
@export var zarpazo_dura := 0.2
@export var zarpazo_descanso := 0.95
@export var zarpazo_alcance := 3.7
@export_group("Pisotón")
@export var pisoton_aviso := 0.85
@export var pisoton_descanso := 1.25
@export var onda_velocidad := 9.0
@export var onda_alcance := 7.5
@export_group("Embestida")
@export var embestida_aviso := 0.85
@export var embestida_velocidad := 14.0
@export var embestida_distancia := 17.0
@export var embestida_descanso := 0.8
@export var choque_dano := 1.0           ## lo que se hace a sí misma al estrellarse
@export var choque_aturde := 2.8
@export_group("Salto")
@export var salto_aviso := 0.6
@export var salto_aire := 0.62
@export var salto_descanso := 0.95
@export var salto_alcance := 2.6
@export_group("Lanzar piedra")
@export var piedra_aviso := 1.15
@export var piedra_velocidad := 15.0
@export var objeto_firme := 6.0          ## tras aturdirse así, este tiempo solo recibe el daño
@export var objeto_aturde := 1.9         ## al recibir un barril, una piedra devuelta o un pilar
