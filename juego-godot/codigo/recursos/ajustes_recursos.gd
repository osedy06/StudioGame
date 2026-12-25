class_name AjustesRecursos
extends Resource
## Números de talar, picar, fabricar y guardar. Se cambian en datos/ajustes_recursos.tres desde el Inspector.

@export_group("Recursos")
## Golpes que aguanta cada cosa con la herramienta más vieja. Cuanto más fino, más golpes.
@export var aguante := {"madera": 4.0, "hierro": 5.0, "cristal": 9.0, "plata": 16.0}
## Cuánto suelta al romperse.
@export var suelta := {"madera": 3, "hierro": 2, "cristal": 1, "plata": 1}
## Segundos de juego que tarda en nacer otra vez. Un día entero dura 840.
@export var renace := {"madera": 240.0, "hierro": 360.0, "cristal": 600.0, "plata": 900.0}
@export_group("Herramientas")
## Fuerza por golpe de cada nivel: sin herramienta, vieja, de hierro y de plata.
@export var fuerza: Array[float] = [0.0, 1.0, 1.7, 2.6]
## Golpes que aguanta cada nivel antes de mellarse.
@export var dura: Array[float] = [1.0, 60.0, 120.0, 200.0]
## Desgaste de cada golpe según contra qué se da.
@export var desgasta := {"madera": 1.0, "hierro": 1.0, "cristal": 1.4, "plata": 1.8}
## Lo que queda de fuerza con la herramienta mellada. Nunca llega a cero: siempre se puede seguir.
@export var mellada := 0.5
@export_group("Gesto")
@export var golpe_tiempo := 0.62
@export var golpe_momento := 0.52     ## en qué parte del gesto llega el golpe, de 0 a 1
@export var alcance := 1.25           ## a qué distancia se coloca el héroe
@export_group("Precios")
@export var mejorar_hacha: Array[Dictionary] = [{}, {"madera": 6, "hierro": 4}, {"madera": 8, "cristal": 3, "plata": 2}]
@export var mejorar_pico: Array[Dictionary] = [{}, {"madera": 4, "hierro": 6}, {"madera": 6, "cristal": 4, "plata": 2}]
@export var reparar: Array[Dictionary] = [{}, {"madera": 1, "hierro": 1}, {"madera": 1, "hierro": 2}, {"hierro": 2, "cristal": 1}]
@export var espada := {"hierro": 4, "cristal": 2}
@export var coser := {"esencia": 10, "cristal": 2} ## reforzar el traje que se lleva puesto
@export var posada := {"moneda": 5}   ## una cama. El banco es gratis: nadie se queda sin curarse
@export_group("Monedas")
## Monedas que da una criatura por cada punto de vida que tenía, redondeando hacia arriba. Con menos de un punto de vida, ninguna.
@export var monedas_por_vida := 0.35
@export var monedas_tope := 15
@export var monedas_jefe := 30
## Lo que se vende en los puestos: precio en monedas y corazones que recupera.
@export var comida := {"pan": {"precio": 3, "cura": 1}, "castanas": {"precio": 5, "cura": 2}, "empanada": {"precio": 9, "cura": 4},
	"unguento": {"precio": 14, "cura": 7}, "infusion": {"precio": 10, "cura": 0}}   ## estos dos, solo la herborista
@export var infusion_dura := 240.0    ## segundos en que cubrirse cansa la mitad
@export var comida_cabe := 5          ## raciones de cada clase que se pueden llevar
@export_group("Guardar")
## Lo que cabe en la bolsa de cada material. Lo que no sale aquí no tiene límite.
@export var bolsa := {"madera": 20, "hierro": 15, "cristal": 10, "plata": 8}
## Lo que se pierde de la bolsa al morir. La esencia y las llaves no se pueden guardar en el almacén: por eso no están aquí.
@export var se_pierde: Array[String] = ["madera", "hierro", "cristal", "plata", "moneda"]
@export var arreglar_almacen := {"madera": 10}
@export var reforzar_almacen := {"madera": 20, "hierro": 8, "plata": 1}
@export var cabe_almacen := 60
@export var cabe_reforzado := 200
