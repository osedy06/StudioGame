class_name Trajes
## La ropa del héroe: cómo se ve cada traje y en qué se nota llevarlo. Se cambia desde el inventario.

## tela, ribete y capa: colores. Lo demás son partes de lo normal: guardia que gasta cada golpe parado,
## distancia a la que lo notan las criaturas y velocidad al correr.
const TODOS := {
	"viaje": {"nombre": "Ropa de viaje", "texto": "La que traías al llegar. Ya te conoce."},
	"montero": {"nombre": "Jubón de montero", "texto": "Lana verde y cuello de piel. Con él las piernas pesan menos.",
		"tela": Color(0.27, 0.42, 0.20), "ribete": Color(0.80, 0.52, 0.16), "capa": Color(0.36, 0.25, 0.14), "paso": 1.1, "cosido": 1.2},
	"luto": {"nombre": "Ropa de luto", "texto": "Negra y en jirones, de una boda que no fue. Cuesta fijarse en quien la lleva.",
		"tela": Color(0.20, 0.17, 0.19), "ribete": Color(0.46, 0.28, 0.68), "capa": Color(0.27, 0.225, 0.235), "forro": Color(0.36, 0.18, 0.56),
		"jirones": 0.30, "vuelo": [1.06, 1.12, 0.92], "sin": ["capucha", "sin_hombrera"], "nota": 0.7, "cosido": 0.5},
	"guarda": {"nombre": "Uniforme de guarda", "texto": "Azul, con hombreras de hierro. Hecho para no moverse del sitio.",
		"tela": Color("3e5f87"), "ribete": Color("cbaa6b"), "sin": ["capa"], "con": ["dos_hombreras"], "guardia": 0.7, "cosido": 0.5},
}
const RIBETE := Color("a32030")    ## el rojo de la ropa de viaje, como su capa
## Cofres que guardan un traje. Quien los abrió antes de que hubiera trajes también lo recibe.
const COFRES := {"cofre_pena_oeste": "montero", "cofre_capilla": "luto", "cofre_torre": "guarda"}


static func dar(id: String) -> void:
	if not Partida.trajes.has(id):
		Partida.trajes.append(id)


static func poner(id: String) -> void:
	if Partida.trajes.has(id) and Partida.traje != id:
		Partida.traje = id
		Sonido.tocar("pagina")


static func poner_al_dia() -> void:
	for b: String in COFRES:
		if Partida.bandera(b):
			dar(COFRES[b])
	if not TODOS.has(Partida.traje):
		Partida.traje = "viaje"


static func _suma(que: String) -> float:
	var t: Dictionary = TODOS[Partida.traje]
	return t.cosido if t.has(que) and cosido(Partida.traje) else t.get(que, 1.0)


## ¿Se lo ha reforzado Bruno con hilo de almas? Lo que hacía, lo hace más.
static func cosido(id: String) -> bool:
	return Partida.bandera("cosido_" + id)


static func guardia() -> float:
	return _suma("guardia")


static func nota() -> float:
	return _suma("nota")


static func paso() -> float:
	return _suma("paso")


## Tiñe el cuerpo y la capa y devuelve lo que va cosido encima, ya puesto en su hueso.
static func vestir(c: CuerpoHeroe) -> Node3D:
	var t: Dictionary = TODOS[Partida.traje]
	Aspecto.tenir(c, Partida.aspecto) # piel, pantalón y botas son suyos; la camisa se ve con la ropa de viaje
	if t.has("tela"):
		c.malla.material_override.set_shader_parameter(&"color_tela", t.tela)
	c.malla.material_override.set_shader_parameter(&"color_ribete", t.get("ribete", RIBETE))
	c.capa.material_override.set_shader_parameter(&"color_tela", t.get("capa", Color.BLACK))
	c.capa.material_override.set_shader_parameter(&"color_forro", t.get("forro", Color.BLACK))
	c.capa.material_override.set_shader_parameter(&"jirones", t.get("jirones", 0.0))
	var vuelo: Array = t.get("vuelo", [0.68, 0.98, 0.66]) # largo a cada lado y ancho por abajo
	c.capa.largo = vuelo[0]
	c.capa.largo_izquierdo = vuelo[1]
	c.capa.ancho_abajo = vuelo[2]
	var sin: Array = t.get("sin", [])
	c.con_capa = not sin.has("capa")
	c.capa.visible = c.con_capa
	for m: ShaderMaterial in [c.malla.material_override, c.malla.material_override.next_pass]:
		m.set_shader_parameter(&"capucha", sin.has("capucha"))
		m.set_shader_parameter(&"sin_hombrera", sin.has("sin_hombrera"))
		m.set_shader_parameter(&"dos_hombreras", t.get("con", []).has("dos_hombreras"))
	var todo := Node3D.new()
	c._esqueleto.add_child(todo)
	match Partida.traje:
		"montero":
			_coser(c, todo, 1, Herramienta.cuello(Color(0.50, 0.36, 0.22), 0.135, 0.062, true), Vector3(0, 1.462, -0.012))
		"luto":
			_coser(c, todo, 1, Herramienta.manto(), Vector3.ZERO)
			_coser(c, todo, 2, Herramienta.capucha(), Vector3.ZERO)
			_coser(c, todo, 2, Herramienta.ojos_de_capucha(), Vector3.ZERO)
	return todo


## "donde" es en el cuerpo en reposo, que es como se dibujó el modelo.
static func _coser(c: CuerpoHeroe, todo: Node3D, hueso: int, malla: Mesh, donde: Vector3) -> void:
	var sujeto := BoneAttachment3D.new()
	todo.add_child(sujeto)
	sujeto.set_use_external_skeleton(true)
	sujeto.set_external_skeleton(sujeto.get_path_to(c._esqueleto))
	sujeto.bone_idx = hueso
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.position = donde - c._j[hueso]
	sujeto.add_child(m)
