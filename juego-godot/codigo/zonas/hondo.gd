extends ZonaCueva
## Lo hondo: debajo del pantano hay otro pantano, y otro Juncal.
## Lugares: caída (10,12), lago quieto (32,16), Juncal de abajo (56,16), desagüe (74,14).
## Aviso: aquí se ven los secretos.

const Y := 2.05


func _init() -> void:
	id = &"hondo"
	nombre = "Lo hondo"


func trazar() -> void:
	excavable(Vector2(-4, -4), 90, 42)
	var T := Terreno.TIERRA
	sala_redonda(10, 12, 9, 7, 2.4, T)          # donde se cae
	sala(17, 10, 26, 16, 2.4, T)
	sala_redonda(33, 14, 15, 10, 2.4, T)        # lago quieto
	elipse(33, 14, 6.6, 15, {"h": -0.4})
	sala(44, 11, 52, 17, 2.4, T)
	sala_redonda(58, 14, 12, 9, 2.4, T)         # el otro Juncal
	sala(66, 11, 80, 17, 2.4, T)
	levantar_roca()


func preparar_ambiente() -> void:
	luz_heroe = 1.0
	alcance_heroe = 8.0
	penumbra(Color(0.34, 0.62, 0.62), 0.34, Color(0.5, 0.95, 0.9), 0.24)


func poblar() -> void:
	super()
	entrada(&"inicio", 10, 13, PI / 2)
	entrada(&"desague", 76, 14.6, -PI / 2)
	agua(Rect2(18, 0, 30, 30), Y, Vector2.ZERO, {"verde": 0.0, "agua": Color(0.03, 0.10, 0.11), "poca": Color(0.05, 0.16, 0.16)})
	haz(10, 12, 3.2, 8.0, Color(0.55, 1.0, 0.85))
	figura("objetos/raiz", 5.2, 4.6, 9.6, 0.4)
	cosa(Pasos.Bajada.nueva("Trepar por la raíz", &"pantano", &"raiz"), 4.8, 10.8, "raíz")
	for p: Vector2 in [Vector2(14, 7.4), Vector2(5.4, 16), Vector2(19, 11), Vector2(46, 11.8), Vector2(68, 11.8)]:
		figura("objetos/setas", 0.95, p.x, p.y)
		luz(p.x, p.y + 0.3, 0.8, Color(0.4, 1.0, 0.8), 1.4, 5.0)
	cosa(Cosas.Letrero.nuevo("Grabado en la roca", ["«Aquí abajo nadie corre. Por eso siguen aquí.»"], ""), 16.4, 9.2, "grabado hondo")
	cosa(Cosas.Veta.nueva("cristal"), 12, 17, "cristal hondo")
	luz(33, 14, 4.5, Color(0.35, 0.9, 0.85), 1.6, 13.0)
	if not Partida.sabe(&"ligero"):
		var c := Corredor.new()
		c.y_agua = Y
		c.hasta = punto(42.4, 14)
		anadir(c, 24.2, 14)
	puntos["orilla del lago"] = punto(24.4, 14)
	_juncal_de_abajo()
	# salida
	cosa(Pasos.Palanca.nueva("desague"), 71.4, 12.6, "palanca del desagüe")
	haz(77, 14, 2.6, 8.0, Color(0.8, 0.95, 1.0))
	figura("objetos/raiz", 5.2, 78.4, 12.4, 0.4)
	cosa(Pasos.Bajada.nueva("Subir por el desagüe", &"robleda", &"desague", func() -> bool: return Partida.bandera("verja_desague"),
		"Desagüe", ["Arriba hay una reja cerrada. Se oye el agua de un estanque."]), 77.4, 13.6, "subida del desagüe")
	cosa(Recurso.nuevo("plata"), 78, 16.2, "plata hondo")


## Las mismas casas que arriba, y los mismos vecinos, donde se quedaron aquella noche.
func _juncal_de_abajo() -> void:
	poner("entorno/casa_abandonada", 52.6, 11.4, 0.0, {"estado": Edificio.Estado.EN_RUINAS})
	poner("entorno/casa_abandonada", 61.4, 11.0, 0.0, {"estado": Edificio.Estado.EN_RUINAS})
	luz(58, 14, 3.4, Color(0.45, 0.95, 0.95), 1.5, 9.0)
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
	anadir(c, 58, 12.6)
	if not Partida.bandera("juncal_en_paz"):
		var gris := StandardMaterial3D.new()
		gris.albedo_color = Color(0.40, 0.56, 0.56)
		gris.roughness = 1.0
		for q: Array in [["ubalda", 56.4, 14.0, 0.2], ["vera", 60.0, 14.4, -0.4], ["cosme", 53.6, 15.6, 0.7]]:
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
	cosa(l, 58, 14.6, "los de abajo")
	cosa(Cosas.Cofre.nuevo("hondo", {"corazon": 1}, ["Un corazón de cristal, en las manos de una muñeca de trapo.", "Te sientes más entero."]), 64.6, 17.4, "cofre hondo")
