class_name ZonaMapa
extends Zona
## Zona grande del mundo. Cada zona concreta (codigo/zonas/) dibuja su terreno en trazar() y coloca lo demás en poblar().
## Medidas en metros: x hacia la derecha, z hacia la cámara.

@export var id: StringName

var terreno: Terreno
var entradas := {}                 ## nombre -> Transform3D
var y_agua := -99.0                ## por debajo de esto, el héroe se ha caído
var aguas: Array[Dictionary] = []  ## {caja, y} de cada lámina de agua
var azar := RandomNumberGenerator.new()
var ambiente: Ambiente
var _espejo: AguaEspejo
var puntos := {}                   ## nombre -> punto que las pruebas comprueban que se puede alcanzar
var miradores: Array[Rect2] = []   ## sitios altos donde la cámara baja y enseña el horizonte
var fuera := &""                   ## si es el interior de una casa, la zona en la que está
var sin_mapa: Array[Rect2] = []    ## sitios que cambian en cada vida y no se dejan dibujar en el mapa
var _montones := {}


func _enter_tree() -> void:
	super()
	if not Mundo.actual or Mundo.actual.vida != Partida.vida:
		Mundo.crear(Partida.vida)


## Territorio al que pertenece: dentro de una casa, el de fuera.
func territorio() -> StringName:
	return fuera if fuera else id


func _ready() -> void:
	altura_pared = 60.0
	azar.seed = hash(id)
	ambiente = Ambiente.new()
	terreno = Terreno.new()
	add_child(terreno)
	trazar()
	limites = Rect2(terreno.util()).grow(-0.6)
	terreno.ampliar(24)
	terreno.construir(materiales())
	tras_construir()
	preparar_ambiente()
	add_child(ambiente)
	poblar()
	Peligro.reforzar(self)
	for m: Monton in _montones.values():
		m.terminar()
	_cargar_mapa()
	super()
	ambiente.refrescar()


func trazar() -> void:
	pass


func poblar() -> void:
	pass


## Recién hecho el terreno, antes de poner nada encima.
func tras_construir() -> void:
	pass


func preparar_ambiente() -> void:
	pass


# ---- Dibujar el terreno -----------------------------------------------------------------------------

func rect(x0: float, z0: float, x1: float, z1: float, c: Dictionary) -> void:
	terreno.pintar(Rect2(x0, z0, x1 - x0, z1 - z0), Callable(), c)


func elipse(x: float, z: float, rx: float, rz: float, c: Dictionary) -> void:
	terreno.pintar(Rect2(x - rx, z - rz, rx * 2, rz * 2), func(p: Vector2) -> bool:
		return Vector2((p.x - x) / rx, (p.y - z) / rz).length_squared() <= 1.0, c)


## Camino de un ancho dado que pasa por los puntos (x, z).
func camino(puntos_camino: Array, ancho: float, c: Dictionary) -> void:
	for i in puntos_camino.size() - 1:
		var a: Vector2 = puntos_camino[i]
		var b: Vector2 = puntos_camino[i + 1]
		var caja := Rect2(a, Vector2.ZERO).expand(b).grow(ancho)
		terreno.pintar(caja, func(p: Vector2) -> bool:
			return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= ancho / 2, c)


func en_mirador(p: Vector3) -> bool:
	for r in miradores:
		if r.has_point(Vector2(p.x, p.z)) and p.y > 5.0:
			return true
	return false


func suelo(x: float, z: float) -> float:
	return terreno.h(x, z)


func punto(x: float, z: float) -> Vector3:
	return Vector3(x, terreno.h(x, z), z)


# ---- Materiales ---------------------------------------------------------------------------------------

func materiales() -> Dictionary:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/terreno.gdshader")
	m.set_shader_parameter(&"plano", terreno.plano())
	m.set_shader_parameter(&"plano_origen", terreno.origen)
	m.set_shader_parameter(&"cueva", self is ZonaCueva)
	for n: String in ["empedrado", "hierba", "tierra", "roca", "losa", "hojarasca"]:
		var arch := "hierba_campo" if n == "hierba" else n
		m.set_shader_parameter(n, load("res://arte/suelo/%s.png" % arch))
		m.set_shader_parameter(n + "_relieve", load("res://arte/suelo/%s_relieve.png" % arch))
	var p := {"suelo": m, "paredes": [pared("acantilado", Vector2(1.5, 1.35), "flequillo", 0.62), pared("muro", Vector2(2.818, 1.523), "borde", 0.34),
		pared("acantilado_cueva", Vector2(5.12, 5.12), "", 0.0)]}
	for q: ShaderMaterial in p.paredes:
		q.set_shader_parameter(&"cueva", self is ZonaCueva)
	return p


static func pared(dibujo: String, metros: Vector2, remate: String, alto: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/acantilado.gdshader")
	m.set_shader_parameter(&"dibujo", load("res://arte/suelo/%s.png" % dibujo))
	m.set_shader_parameter(&"relieve", load("res://arte/suelo/%s_relieve.png" % dibujo))
	m.set_shader_parameter(&"metros", metros)
	if remate != "":
		m.set_shader_parameter(&"remate", load("res://arte/suelo/%s.png" % remate))
		m.set_shader_parameter(&"alto_remate", alto)
		m.set_shader_parameter(&"es_hierba", remate == "flequillo")
		m.set_shader_parameter(&"metros_remate", Vector2(1.6, 0.78) if remate == "flequillo" else Vector2(2.818, 0.4318))
	return m


# ---- Colocar cosas ------------------------------------------------------------------------------------

func poner(escena: String, x: float, z: float, giro := 0.0, cambios := {}, sube := 0.0) -> Node3D:
	var n: Node3D = load("res://escenas/%s.tscn" % escena).instantiate()
	for c: String in cambios:
		n.set(c, cambios[c])
	n.position = punto(x, z) + Vector3.UP * sube
	n.rotation.y = giro
	add_child(n)
	return n


## Pone un nodo ya hecho apoyado en el suelo.
func anadir(n: Node3D, x: float, z: float, sube := 0.0, giro := 0.0) -> Node3D:
	n.position = punto(x, z) + Vector3.UP * sube
	n.rotation.y = giro
	add_child(n)
	return n


func figura(dibujo: String, alto: float, x: float, z: float, radio := 0.0, cambios := {}) -> Figura:
	var f := Figura.new()
	f.dibujo = load("res://arte/%s.png" % dibujo)
	f.relieve = load("res://arte/%s_relieve.png" % dibujo)
	f.alto = alto
	f.radio_choque = radio
	for c: String in cambios:
		f.set(c, cambios[c])
	return anadir(f, x, z)


## Escalera de piedra. (x, z) es el pie; sube hacia el fondo salvo que se gire.
func escalera(x: float, z: float, ancho: float, alto: float, giro := 0.0, huella := 0.5) -> void:
	var e := Escalera.new()
	e.material_lado = load("res://materiales/borde.tres")
	e.material_arriba = load("res://materiales/losa.tres")
	e.ancho = ancho
	e.alto = alto
	e.escalones = roundi(alto / 0.3)
	e.huella = huella
	anadir(e, x, z, 0.0, giro)


func rampa(x: float, z: float, ancho: float, alto: float, largo: float, giro := 0.0) -> void:
	var r := Rampa.new()
	r.ancho = ancho
	r.alto = alto
	r.largo = largo
	r.cueva = self is ZonaCueva
	anadir(r, x, z, 0.0, giro)


func bloque(x: float, y: float, z: float, tam: Vector3, lado := "muro", arriba := "losa", remate := 0.0) -> Bloque:
	var b := Bloque.new()
	b.tamano = tam
	b.material_lado = load("res://materiales/%s.tres" % lado)
	b.material_arriba = load("res://materiales/%s.tres" % arriba)
	b.remate = remate
	b.material_remate = load("res://materiales/borde.tres")
	b.position = Vector3(x, y, z)
	add_child(b)
	return b


## Puente de tablas con barandas, de oeste a este, a la altura y.
func puente(x0: float, x1: float, z: float, ancho: float, y: float) -> void:
	var medio := (x0 + x1) / 2
	bloque(medio, y + 0.06, z, Vector3(x1 - x0, 0.28, ancho), "tabla", "tabla")
	for lado: float in [-1.0, 1.0]:
		var m := Malla.new()
		var zz := z + lado * (ancho / 2 - 0.1)
		for i in int((x1 - x0) / 1.6) + 1:
			var x := x0 + 0.1 + i * 1.6
			m.caja(Vector3(x, y - 0.2, zz - 0.08), Vector3(x + 0.16, y + 0.95, zz + 0.08), Vector2(1.5, 0.27))
		m.caja(Vector3(x0, y + 0.72, zz - 0.05), Vector3(x1, y + 0.86, zz + 0.05), Vector2(1.5, 0.27))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
		add_child(mi)
		var s := StaticBody3D.new()
		s.collision_layer = Capas.SOLIDO
		s.collision_mask = 0
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(x1 - x0, 1.6, 0.2)
		f.shape = b
		s.add_child(f)
		s.position = Vector3(medio, y + 0.8, zz)
		add_child(s)


func muro_rompible(x: float, z: float, celdas: Vector3i, giro := 0.0, derruido := 0.3, semilla := 1) -> EstructuraRompible:
	return poner("entorno/muro_rompible", x, z, giro, {"celdas": celdas, "derruido": derruido, "semilla": semilla}) as EstructuraRompible


## Altura del agua en un punto, o -99 si ahí no hay agua que cubra el suelo.
func agua_en(x: float, z: float) -> float:
	for a in aguas:
		if a.caja.has_point(Vector2(x, z)) and suelo(x, z) < a.y:
			return a.y
	return -99.0


func agua(caja: Rect2, y: float, corriente := Vector2(0, 0.55), quieta := {}) -> void:
	var m := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = caja.size
	m.mesh = plano
	var mat := ShaderMaterial.new()
	if quieta.is_empty():
		mat.shader = load("res://sombreadores/agua.gdshader")
		mat.set_shader_parameter(&"dibujo", load("res://arte/suelo/agua.png"))
		mat.set_shader_parameter(&"corriente", corriente)
	else: # agua de pantano, con sus colores
		mat.shader = load("res://sombreadores/pantano.gdshader")
		for c: String in quieta:
			mat.set_shader_parameter(c, quieta[c])
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(caja.get_center().x, y, caja.get_center().y)
	add_child(m)
	if not _espejo:
		_espejo = AguaEspejo.nuevo(ambiente.aire_espejo)
		add_child(_espejo)
	_espejo.poner(m, mat, 0.6 if quieta.is_empty() else 0.4, quieta.is_empty())
	aguas.append({"caja": caja, "y": y})
	y_agua = maxf(y_agua, y - 0.15)


func monton(dibujo: String, alto: float, viento := 0.0, sombra := true, tinte := Color.WHITE) -> Monton:
	var clave := "%s_%s_%s" % [dibujo, alto, tinte]
	if not _montones.has(clave):
		_montones[clave] = Monton.nuevo(self, dibujo, alto, viento, sombra, tinte)
	return _montones[clave]


func entrada(nombre_entrada: StringName, x: float, z: float, rumbo := PI, sube := 0.05) -> void:
	entradas[nombre_entrada] = Transform3D(Basis(Vector3.UP, rumbo), punto(x, z) + Vector3.UP * sube)
	puntos["entrada " + nombre_entrada] = entradas[nombre_entrada].origin


func salida(x: float, z: float, tam: Vector2, zona: StringName, por: StringName) -> void:
	var s := Salida.new()
	s.tamano = tam
	s.zona = zona
	s.entrada = por
	anadir(s, x, z)


func cosa(n: Interactivo, x: float, z: float, nombre_punto := "", sube := 0.0) -> Interactivo:
	anadir(n, x, z, sube)
	if nombre_punto != "":
		puntos[nombre_punto] = n.position
	return n


func criatura(ruta: GDScript, x: float, z: float, cambios := {}) -> Criatura:
	var c: Criatura = ruta.new()
	for k: String in cambios:
		c.set(k, cambios[k])
	anadir(c, x, z, 0.05)
	return c


func vecino(ident: String, como: String, dibujo: String, alto: float, sitio: Vector2, paseo: float, duerme := false) -> Vecino:
	var v := Vecino.new()
	v.id = ident
	v.nombre = como
	v.modelo = dibujo
	v.alto = alto
	v.paseo = paseo
	v.duerme = duerme
	anadir(v, sitio.x, sitio.y)
	puntos["vecino " + ident] = v.position
	return v


func fuego(x: float, z: float, y: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.6, 0.28)
	l.light_energy = 2.0
	l.omni_range = 7.0
	l.light_specular = 0.0
	anadir(l, x, z, y)


# ---- Vegetación -----------------------------------------------------------------------------------------

## ¿Se puede estar en este punto (no es espesura ni está fuera)?
func libre(x: float, z: float) -> bool:
	return limites.has_point(Vector2(x, z)) and not terreno.cerrado(x, z)


## Color de los árboles en cada sitio: cada zona puede tener rincones de otro color.
func tinte_en(_x: float, _z: float) -> Color:
	return Color.WHITE


## Llena la espesura de árboles y su borde de matas. Los árboles altos no se ponen donde taparían un camino.
func arbolar() -> void:
	var o := terreno.origen
	var paso := 2.3
	for j in int(terreno.fondo / paso):
		for i in int(terreno.ancho / paso):
			var x := o.x + (i + 0.5 + azar.randf_range(-0.42, 0.42)) * paso
			var z := o.y + (j + 0.5 + azar.randf_range(-0.42, 0.42)) * paso
			if not terreno.cerrado(x, z) or terreno.pared[terreno.indice(x, z)] != Terreno.Pared.NATURAL or terreno.h(x, z) < -0.5:
				continue
			if _sigue_camino(x, z):
				continue
			var y := terreno.h(x, z)
			var hueco := 13                 # metros de espesura hasta el primer claro que hay detrás
			for k in range(1, 13):
				if z - k > o.y and not terreno.cerrado(x, z - k) and terreno.h(x, z - k) < y + 1.5:
					hueco = k
					break
			var arbol := monton("arbol", 6.2, 0.9, true, tinte_en(x, z))
			var mata := monton("arbusto", 1.5, 0.35, false, tinte_en(x, z))
			var junto := not terreno.cerrado(x, z + 1.0) or not terreno.cerrado(x + 1.0, z) or not terreno.cerrado(x - 1.0, z)
			if despejado.any(func(r: Rect2) -> bool: return r.has_point(Vector2(x, z))) or (hueco > 3 and _tapa_algo(x, z)): # delante de lo que importa, solo matas
				mata.poner(Vector3(x, y, z), azar.randf_range(0.8, 1.3), 0.0, azar.randf() < 0.5)
			elif hueco > 6 and not junto: # cuanto más cerca del camino, más bajo: la copa no debe caer encima
				var tope := hueco * 0.085
				for d: float in [-3.0, -2.0, 2.0, 3.0]:
					if not terreno.cerrado(x + d, z):
						tope = minf(tope, absf(d) * 0.28)
				arbol.poner(Vector3(x, y, z), minf(azar.randf_range(0.82, 1.25), tope), 0.0, azar.randf() < 0.5)
			elif hueco > 3 and not junto:
				arbol.poner(Vector3(x, y, z), azar.randf_range(0.42, 0.6), 0.0, azar.randf() < 0.5)
			else:
				mata.poner(Vector3(x, y, z), azar.randf_range(0.8, 1.3), 0.0, azar.randf() < 0.5)
	# el borde de la espesura, bien cerrado de matas para que se vea que por ahí no se pasa
	for j in terreno.fondo:
		for i in terreno.ancho:
			var x := o.x + i + 0.5
			var z := o.y + j + 0.5
			if not terreno.cerrado(x, z) or terreno.pared[terreno.indice(x, z)] != Terreno.Pared.NATURAL or terreno.h(x, z) < -0.5 or _sigue_camino(x, z):
				continue
			if libre(x + 1, z) or libre(x - 1, z) or libre(x, z + 1) or libre(x, z - 1):
				if azar.randf() < 0.8:
					monton("arbusto", 1.5, 0.35, false, tinte_en(x, z)).poner(Vector3(x + azar.randf_range(-0.2, 0.2), terreno.h(x, z), z + azar.randf_range(-0.2, 0.2)), azar.randf_range(0.7, 1.15), 0.0, azar.randf() < 0.5)


## Los caminos que salen de la zona siguen a la vista un trecho, sin árboles encima.
func _sigue_camino(x: float, z: float) -> bool:
	return not limites.grow(0.6).has_point(Vector2(x, z)) and terreno.t(x, z) in [Terreno.TIERRA, Terreno.EMPEDRADO, Terreno.LOSA]


## Espesura en la que solo crecen matas, para que las copas no tapen una pelea.
var despejado: Array[Rect2] = []


func _tapa_algo(x: float, z: float) -> bool:
	for p: Vector3 in puntos.values():
		if absf(x - p.x) < 4.5 and z > p.z and z - p.z < 10.0:
			return true
	return false


## Briznas, flores, setas y piedras sueltas por donde haya hierba.
func hierbas(por_metro := 0.9, adornos := 0.03) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(-0.09, 0, 0), Vector3(-0.12, 0.34, 0), Vector3(0.02, 0, 0), Vector3(-0.03, 0, 0), Vector3(0.02, 0.46, 0), Vector3(0.06, 0, 0), Vector3(0.03, 0, 0), Vector3(0.15, 0.3, 0), Vector3(0.12, 0, 0)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	var brizna := st.commit()
	brizna.surface_set_material(0, load("res://materiales/hierba.tres"))
	var parcelas := {}
	var tonos := [Color(0.11, 0.29, 0.04), Color(0.17, 0.40, 0.05), Color(0.07, 0.22, 0.03), Color(0.28, 0.53, 0.08)]
	var flores := monton("flores", 0.75, 0.2, false)
	var setas := monton("setas", 0.6, 0.0, false)
	var piedras := monton("rocas", 0.8, 0.0, false)
	for j in terreno.fondo:
		for i in terreno.ancho:
			var n := i + j * terreno.ancho
			if terreno.tipo[n] != Terreno.HIERBA and terreno.tipo[n] != Terreno.BOSQUE:
				continue
			var x0 := terreno.origen.x + i
			var z0 := terreno.origen.y + j
			var y := terreno.altura[n]
			var borde := i == 0 or j == 0 or i == terreno.ancho - 1 or j == terreno.fondo - 1
			for d: int in [-1, 1, -terreno.ancho, terreno.ancho]:
				borde = borde or terreno.altura[n + d] != y
			if borde:
				continue
			var mancha := sin(x0 * 0.7) + cos(z0 * 0.9 + x0 * 0.5)
			var cuantas := por_metro * (1.6 if mancha > 0.3 else 0.5)
			while cuantas > azar.randf():
				cuantas -= 1.0
				var clave := Vector2i(i / 26, j / 26)
				if not parcelas.has(clave):
					parcelas[clave] = []
				parcelas[clave].append(Vector3(x0 + azar.randf(), y, z0 + azar.randf()))
			if not terreno.solido[n] and azar.randf() < adornos:
				var p := Vector3(x0 + azar.randf(), y, z0 + azar.randf())
				[flores, flores, setas, piedras][azar.randi_range(0, 3)].poner(p, azar.randf_range(0.8, 1.2), 0.0, azar.randf() < 0.5)
	for clave: Vector2i in parcelas:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = brizna
		mm.instance_count = parcelas[clave].size()
		for k in mm.instance_count:
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, azar.randf_range(-0.5, 0.7)).scaled(Vector3.ONE * azar.randf_range(0.7, 1.35)), parcelas[clave][k]))
			mm.set_instance_color(k, tonos[k % 4])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


# ---- Mapa que se dibuja al andar y plumas --------------------------------------------------------------

const CELDA_MAPA := 3
var _visto := PackedByteArray()
var _util := Rect2i()
var _t_mapa := 0.0


func _cargar_mapa() -> void:
	_util = terreno.util()
	var w := int(ceil(_util.size.x / float(CELDA_MAPA)))
	var f := int(ceil(_util.size.y / float(CELDA_MAPA)))
	var d: Dictionary = Partida.mapas.get(String(id), {})
	_visto.resize(w * f)
	if d.has("visto") and d.visto.length() == w * f:
		_visto = d.visto.to_ascii_buffer()
	else:
		_visto.fill(48)
	for p: Dictionary in Partida.plumas:
		if p.zona == String(id):
			poner_pluma(p)


func _process(delta: float) -> void:
	_t_mapa -= delta
	if _t_mapa > 0.0 or not is_instance_valid(Juego.heroe) or _visto.is_empty():
		return
	_t_mapa = 0.3
	var p := Juego.heroe.global_position
	var w := int(ceil(_util.size.x / float(CELDA_MAPA)))
	var f := int(ceil(_util.size.y / float(CELDA_MAPA)))
	var c := (Vector2(p.x, p.z) - Vector2(_util.position)) / CELDA_MAPA
	for j in range(maxi(0, int(c.y) - 3), mini(f, int(c.y) + 4)):
		for i in range(maxi(0, int(c.x) - 4), mini(w, int(c.x) + 5)):
			var medio := Vector2(_util.position) + Vector2(i + 0.5, j + 0.5) * CELDA_MAPA
			if sin_mapa.any(func(r: Rect2) -> bool: return r.has_point(medio)):
				continue
			if Vector2(i + 0.5 - c.x, (j + 0.5 - c.y) * 1.25).length() < 3.6:
				_visto[i + j * w] = 50


## ¿Está ya dibujado en el mapa este sitio?
func pisado(p: Vector3) -> bool:
	var c := Vector2i(((Vector2(p.x, p.z) - Vector2(_util.position)) / CELDA_MAPA).floor())
	var w := int(ceil(_util.size.x / float(CELDA_MAPA)))
	var n := c.x + c.y * w
	return c.x >= 0 and c.x < w and n >= 0 and n < _visto.size() and _visto[n] > 48


func guardar_mapa() -> void:
	Partida.mapas[String(id)] = {"x": _util.position.x, "z": _util.position.y, "ancho": _util.size.x, "fondo": _util.size.y,
		"celda": CELDA_MAPA, "visto": _visto.get_string_from_ascii()}


func poner_pluma(d: Dictionary) -> void:
	var p := Cosas.Pluma.new()
	p.datos = d
	p.position = Vector3(d.x, d.y, d.z)
	add_child(p)


## Sonido de ambiente: el de la zona si lo tiene; si no, el del día. De noche al aire libre, el de la noche.
func sonido_fondo() -> String:
	if Ambiente.es_de_noche() and id != &"pantano":
		return "fondo_noche"
	var suyo := "fondo_" + String(id)
	return suyo if ResourceLoader.exists("res://sonidos/%s.ogg" % suyo) else "fondo_dia"


## La pieza se llama como la zona; si hay una para la noche, suena entonces.
func musica() -> String:
	var suya := String(id)
	if Ambiente.es_de_noche() and ResourceLoader.exists("res://musica/%s_noche.ogg" % suya):
		return suya + "_noche"
	return suya if ResourceLoader.exists("res://musica/%s.ogg" % suya) else ""


func pisada() -> String:
	return {&"bosque": "hierba", &"jardin": "hierba", &"pantano": "barro"}.get(id, "tierra")


## La llama principal.gd cuando se vence a un jefe.
func pelea_ganada() -> void:
	pass
