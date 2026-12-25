extends ZonaCueva
## Lo hondo: debajo del pantano hay otro pantano, y otro Juncal.
## Lugares: caída (72,12), lago quieto (50,16), Juncal de abajo (26,16), desagüe (8,14).
## Aviso: aquí se ven los secretos.

const Y := 2.05


func _init() -> void:
	id = &"hondo"
	nombre = "Lo hondo"


func trazar() -> void:
	excavable(Vector2(-4, -4), 90, 42)
	var T := Terreno.TIERRA
	sala_redonda(72, 12, 9, 7, 2.4, T)          # donde se cae
	sala(56, 10, 65, 16, 2.4, T)
	sala_redonda(49, 14, 15, 10, 2.4, T)        # lago quieto
	elipse(49, 14, 6.6, 15, {"h": -0.4})
	sala(30, 11, 38, 17, 2.4, T)
	sala_redonda(24, 14, 12, 9, 2.4, T)         # el otro Juncal
	sala(2, 11, 16, 17, 2.4, T)
	levantar_roca()


func preparar_ambiente() -> void:
	luz_heroe = 1.0
	alcance_heroe = 8.0
	penumbra(Color(0.34, 0.62, 0.62), 0.34, Color(0.5, 0.95, 0.9), 0.24)


func poblar() -> void:
	super()
	entrada(&"inicio", 72, 13, -PI / 2)
	entrada(&"desague", 6, 14.6, PI / 2)
	agua(Rect2(34, 0, 30, 30), Y, Vector2.ZERO, {"verde": 0.0, "agua": Color(0.03, 0.10, 0.11), "poca": Color(0.05, 0.16, 0.16)})
	haz(72, 12, 3.2, 8.0, Color(0.55, 1.0, 0.85))
	figura("objetos/raiz", 5.2, 77.4, 9.6, 0.4)
	cosa(Pasos.Bajada.nueva("Trepar por la raíz", &"pantano", &"raiz"), 77.2, 10.8, "raíz")
	for p: Vector2 in [Vector2(68, 7.4), Vector2(76.6, 16), Vector2(63, 11), Vector2(36, 11.8), Vector2(14, 11.8)]:
		figura("objetos/setas", 0.95, p.x, p.y)
		luz(p.x, p.y + 0.3, 0.8, Color(0.4, 1.0, 0.8), 1.4, 5.0)
	cosa(Cosas.Letrero.nuevo("Grabado en la roca", ["«Aquí abajo nadie corre. Por eso siguen aquí.»"], ""), 65.6, 9.2, "grabado hondo")
	cosa(Cosas.Veta.nueva("cristal"), 70, 17, "cristal hondo")
	luz(49, 14, 4.5, Color(0.35, 0.9, 0.85), 1.6, 13.0)
	if not Partida.sabe(&"ligero"):
		var c := Corredor.new()
		c.y_agua = Y
		c.hasta = punto(39.6, 14)
		anadir(c, 57.8, 14)
	puntos["orilla del lago"] = punto(57.6, 14)
	_juncal_de_abajo()
	# salida
	cosa(Pasos.Palanca.nueva("desague"), 10.6, 12.6, "palanca del desagüe")
	haz(5, 14, 2.6, 8.0, Color(0.8, 0.95, 1.0))
	figura("objetos/raiz", 5.2, 3.6, 12.4, 0.4)
	cosa(Pasos.Bajada.nueva("Subir por el desagüe", &"robleda", &"desague", func() -> bool: return Partida.bandera("verja_desague"),
		"Desagüe", ["Arriba hay una reja cerrada. Se oye el agua de un estanque."]), 4.6, 13.6, "subida del desagüe")
	cosa(Recurso.nuevo("plata"), 4, 16.2, "plata hondo")


## Las mismas casas que arriba, y los mismos vecinos, donde se quedaron aquella noche.
func _juncal_de_abajo() -> void:
	poner("entorno/casa_abandonada", 30.1, 11.4, 0.0, {"estado": Edificio.Estado.EN_RUINAS})
	poner("entorno/casa_abandonada", 21.3, 11.0, 0.0, {"estado": Edificio.Estado.EN_RUINAS})
	luz(24, 14, 3.4, Color(0.45, 0.95, 0.95), 1.5, 9.0)
	var c := StaticBody3D.new() # la campana, caída y medio hundida
	c.collision_layer = Capas.SOLIDO
	c.collision_mask = 0
	var forma := CollisionShape3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 0.6
	forma.shape = bola
	c.add_child(forma)
	var bronce := CuerpoCampana.nuevo("bronce")
	bronce.position.y = 1.02
	bronce.rotation = Vector3(0.12, 0.0, 0.3)
	bronce.scale = Vector3.ONE * 1.15
	c.add_child(bronce)
	anadir(c, 24, 12.6)
	if not Partida.bandera("juncal_en_paz"):
		var gris := StandardMaterial3D.new()
		gris.albedo_color = Color(0.40, 0.56, 0.56)
		gris.roughness = 1.0
		for q: Array in [["ubalda", 25.6, 14.0, -0.2], ["vera", 22, 14.4, 0.4], ["cosme", 28.4, 15.6, -0.7]]:
			var v := CuerpoVecino.nuevo(q[0])
			v.malla.material_override = gris
			v.add_to_group(&"cambia_en_cada_vida") # no sale en la miniatura del mapa
			anadir(v, q[1], q[2], 0.0, q[3])
			for i in 40:
				v.seguir(0.05) # una postura, y ahí se quedan
	var l := Cosas.Letrero.nuevo("Los de abajo", ["Son de piedra, o de barro seco. Llevan la ropa de los de arriba. Llevan sus caras.",
		"La mujer tiene la mano en la cuerda de la campana. La cuerda está cortada, y el corte es limpio.",
		"En el suelo hay una bolsa con monedas de la capital. Nadie la llegó a abrir."] if not Partida.bandera("juncal_en_paz") else ["Ya no queda nadie. Solo el hueco que dejaron en el barro."], "")
	l.al_leer = func() -> void: Partida.marcar("juncal_visto")
	cosa(l, 24, 14.6, "los de abajo")
	cosa(Cosas.Cofre.nuevo("hondo", {"corazon": 1}, ["Un corazón de cristal, en las manos de una muñeca de trapo.", "Te sientes más enter{o|a}."]), 17.4, 17.4, "cofre hondo")
