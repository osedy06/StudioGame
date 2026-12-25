class_name AjustesHeroe
extends Resource
## Números del héroe. Se cambian en datos/ajustes_heroe.tres desde el Inspector.

@export var corazones := 6
@export var velocidad := 3.0
@export var velocidad_correr := 5.6
@export var velocidad_sigilo := 1.6
@export var sigilo_nota := 0.5      ## en sigilo las criaturas lo notan a esta parte de la distancia normal
@export var giro := 16.0             ## lo rápido que se da la vuelta
@export var escalon := 0.5          ## altura máxima que sube andando
@export var gravedad := 26.0
@export_group("Salto")
@export var salto := 7.1             ## fuerza del salto: unos 0,95 m de alto y 3 de largo corriendo
@export var salto_doble := 6.7       ## con los dos llega a 1,8 m: sube a una terraza, no a dos
@export var salto_corto := 0.45      ## si se suelta pronto la tecla, se queda con esta parte del impulso
@export var salto_perdon := 0.11     ## segundos que aún puede saltar después de pisar el borde
@export_group("Esquiva")
@export var esquiva_velocidad := 13.5
@export var esquiva_tiempo := 0.3
@export var esquiva_invulnerable := 0.27
@export var esquiva_espera := 0.5
@export var sombra_dano := 0.8       ## lo que hiere cruzar a un monstruo, con lo aprendido de la Reina
@export var sombra_abre := 0.6       ## y lo que lo deja sin guardia
@export var sombra_cada := 1.6       ## al mismo no se le hiere otra vez hasta pasado esto
@export var doble_toque := 0.28     ## segundos entre dos toques de la misma dirección para que sea un dash
@export_group("Paso ligero")
@export var ligero_tiempo := 3.0     ## segundos que aguanta corriendo sobre el agua
@export var ligero_vuelve := 0.8     ## segundos en suelo firme para recuperarlo entero
@export_group("Bloqueo")
@export var velocidad_bloqueo := 1.9
@export var guardia_por_golpe := 0.4 ## parte de la guardia que gasta cada golpe normal; los fuertes, toda
@export var guardia_vuelve := 0.45   ## cuánta recupera por segundo
@export var guardia_escudo := 0.5     ## con el escudo cada golpe gasta esta parte de lo normal
@export var bloqueo_perfecto := 0.2 ## segundos tras cubrirse en que parar no cuesta nada y deja contragolpear
@export var bloqueo_puno := 0.07      ## lo que añade el puño del herrero de paso
@export var guardia_por_segundo := 0.24 ## lo que cansa tener la guardia alta
@export var guardia_alzar := 0.1     ## lo que cuesta levantarla: pulsar sin parar no sirve
@export var guardia_perfecta := 0.3  ## lo que devuelve parar justo a tiempo
@export var guardia_minima := 0.4    ## agotado, no vuelve a cubrirse hasta recuperar esto
@export var encara_a := 12.0         ## al cubrirse se vuelve hacia quien le ataca, si está a menos de esto
@export_group("Contragolpe")
@export var contra_tiempo := 0.75    ## segundos para devolver el golpe tras parar justo a tiempo
@export var contra_dano := 1.6
@export var contra_dano_espejo := 2.8 ## con lo aprendido del Caballero, el reflejo golpea a la vez
@export var esquirla_dano := 1.5     ## lo que devuelve la esquirla del espejo al parar justo a tiempo
@export_group("Golpe cargado")
@export var carga_tiempo := 0.65     ## segundos con el ataque pulsado hasta que está listo
@export var carga_dano := 3.0
@export var carga_guardia := 0.35    ## aguante que gasta soltarlo
@export var carga_aturde := 0.7      ## a quien se cubría, le abre la guardia este tiempo
@export_group("Remate en salto")
@export var remate_ventana := 0.6    ## segundos tras el tercer golpe en que saltar abre el remate
@export var remate_dano := 3.4       ## el golpe cargado hace 3
@export var remate_impulso := 4.5    ## lo que sube antes de caer
@export var remate_peso := 1.5       ## cae más deprisa que en un salto normal
@export var remate_rapidez := 6.0    ## tope al ir hacia el enemigo
@export var remate_lejos := 2.6      ## a qué distancia lo busca
@export var remate_lejos_reina := 5.5 ## y con lo aprendido de la Reina
@export var remate_rapidez_reina := 10.0
@export var remate_onda_agua := 1.8   ## cuántas veces más lejos llega su temblor, con lo aprendido en el pantano
@export var remate_onda := 3.4       ## radio del temblor aprendido del Que Escucha
@export var remate_onda_dano := 1.6
@export var remate_eco := 0.45       ## lo que tarda el reflejo aprendido del Caballero
@export var remate_eco_dano := 1.6
@export_group("Espada")
@export var golpe_tiempo := 0.3
@export var golpe_momento := 0.1    ## cuándo hace daño dentro del gesto
@export var golpe_alcance := 2.1
@export var golpe_arco := 0.1
@export var golpe_encadenar := 0.35
@export var golpe_avance := 3.2
@export var guardar_tras := 3.5     ## segundos sin pelear hasta que la enfunda
@export var alerta := 9.0           ## con una criatura despierta a esta distancia, la lleva en la mano
@export var lanzar_velocidad := 17.0 ## a qué velocidad salen los barriles y piedras
@export_group("Daño")
@export var invulnerable_tras_golpe := 1.0
@export var aturdido := 0.35
@export var derribo := 0.45
