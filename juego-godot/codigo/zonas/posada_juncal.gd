class_name PosadaJuncal
extends Posada
## La posada de Juncal. Todo está preparado y no hay nadie. Aviso: juega con el secreto del pueblo.


func _init() -> void:
	super()
	casera = ""
	id = &"posada_juncal"
	nombre = "La posada de Juncal"
	fuera = &"pantano"
	por = &"posada_juncal"
	cartel = ["«La cama, %s. Déjalas en el mostrador.» No hay nadie detrás del mostrador." % Recursos.lista(Recursos.ajustes.posada),
		"El libro de huéspedes tiene todas las páginas pegadas, como si se hubiera mojado."]
	al_dormir = "La cama está hecha y las sábanas, un poco húmedas. Duermes sin soñar. Si caes, despertarás aquí."
	al_echarte = "El fuego arde sin hacer ruido. Descansas a medias en el banco. Si caes, despertarás aquí."
	manta = Color(0.14, 0.3, 0.32)
	aire = Color(0.66, 0.84, 0.86)


func sonido_fondo() -> String:
	return "fondo_pantano"
