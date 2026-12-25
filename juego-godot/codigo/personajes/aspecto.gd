class_name Aspecto
## Cómo es el héroe: cuerpo, piel y colores de la ropa. Se elige al empezar y se cambia desde el inventario.
## Partida.aspecto guarda parte -> id. Lo primero de cada lista es lo de siempre; sin color, queda el de la lámina (la camisa sí lo lleva: en la lámina es la azul de guarda).

const CUERPOS := {"hombre": "heroe", "mujer": "heroina"}
const PARTES := {
	"cuerpo": {"nombre": "Cuerpo", "hay": [["hombre", "Hombre"], ["mujer", "Mujer"]]},
	"piel": {"nombre": "Piel", "dibujado": Color("ecb68c"), "hay": [["clara", "Clara"], ["porcelana", "Porcelana", Color("f0c6a8")], ["triguena", "Trigueña", Color("d69a6b")],
		["canela", "Canela", Color("b87a4e")], ["morena", "Morena", Color("8f5a3a")], ["ebano", "Ébano", Color("5f3a28")]]},
	"camisa": {"nombre": "Camisa", "dibujado": Color("cbbea6"), "hay": [["lino", "Lino", Color("cbbea6")], ["nieve", "Nieve", Color("e6e8ee")], ["carbon", "Carbón", Color("3c3c46")], ["granate", "Granate", Color("8c2f3a")],
		["mostaza", "Mostaza", Color("c8932f")], ["bosque", "Bosque", Color("3f7a48")], ["rio", "Río", Color("2f7f8c")], ["cielo", "Cielo", Color("4a78b8")], ["ciruela", "Ciruela", Color("74478f")]]},
	"pantalon": {"nombre": "Pantalón", "dibujado": Color("39383c"), "hay": [["pizarra", "Pizarra"], ["arena", "Arena", Color("a08a66")], ["nuez", "Nuez", Color("65452e")], ["granate", "Granate", Color("63242e")],
		["musgo", "Musgo", Color("47562f")], ["petroleo", "Petróleo", Color("23505a")], ["marino", "Marino", Color("2c3c66")], ["uva", "Uva", Color("4c3360")], ["ceniza", "Ceniza", Color("85858c")]]},
	"botas": {"nombre": "Botas", "dibujado": Color("513625"), "hay": [["cuero", "Cuero"], ["negras", "Negras", Color("26242a")], ["miel", "Miel", Color("a06a32")], ["rojizas", "Rojizas", Color("7c3426")],
		["verdes", "Verdes", Color("3f5434")], ["azules", "Azules", Color("32486c")], ["grises", "Grises", Color("74747c")]]},
}
const EN_LA_PIEL := {"piel": &"color_piel", "camisa": &"color_tela", "pantalon": &"color_pantalon", "botas": &"color_botas"}


## Lo elegido de una parte: [id, nombre] o [id, nombre, color]. Lo que falte o ya no exista, como siempre.
static func elegido(a: Dictionary, parte: String) -> Array:
	for o: Array in PARTES[parte].hay:
		if o[0] == a.get(parte, ""):
			return o
	return PARTES[parte].hay[0]


## Pone la malla del cuerpo elegido y su dibujo. Los dos tienen los mismos huesos y medidas.
static func dar_cuerpo(c: CuerpoHeroe, a: Dictionary) -> void:
	var cual: String = CUERPOS[elegido(a, "cuerpo")[0]]
	c.malla.mesh = load("res://modelos/%s.res" % cual)
	c.malla.material_override.set_shader_parameter(&"lamina", load("res://arte/heroe/%s_lamina.png" % cual))
	c.malla.material_override.set_shader_parameter(&"zonas", load("res://arte/heroe/%s_zonas.png" % cual))


static func tenir(c: CuerpoHeroe, a: Dictionary) -> void:
	for parte: String in EN_LA_PIEL:
		var o := elegido(a, parte)
		c.malla.material_override.set_shader_parameter(EN_LA_PIEL[parte], o[2] if o.size() > 2 else Color.BLACK)


## "Bienvenid{o|a}": lo que se le dice al héroe, según el cuerpo elegido.
static func concordar(t: String) -> String:
	if not "|" in t:
		return t
	var r := RegEx.create_from_string("\\{(\\w*)\\|(\\w*)\\}")
	return r.sub(t, "$2" if elegido(Partida.aspecto, "cuerpo")[0] == "mujer" else "$1", true)
