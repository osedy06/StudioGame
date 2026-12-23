class_name ZonaCueva
extends ZonaMapa
## Zona bajo tierra. Todo empieza siendo roca maciza y se excavan salas y pasos con sala() y galeria().
## La roca se recorta sola: alta detrás de cada sala y baja por delante, para que nunca tape el suelo.

const ALTO_PARED := 4.8           ## metros de pared al fondo de cada sala

var clase_pared := Terreno.Pared.CUEVA
var luz_heroe := 0.8              ## lo que se ve alrededor del héroe sin farol
var alcance_heroe := 7.0
var _luz := OmniLight3D.new()


func excavable(o: Vector2, w: int, f: int) -> void:
	terreno.preparar(o, w, f, 0.0, Terreno.SOMBRA)
	terreno.solido.fill(1)
	terreno.pared.fill(clase_pared)


func sala(x0: float, z0: float, x1: float, z1: float, h: float, t := Terreno.ROCA) -> void:
	rect(x0, z0, x1, z1, {"h": h, "t": t, "s": 0})


func sala_redonda(x: float, z: float, rx: float, rz: float, h: float, t := Terreno.ROCA) -> void:
	elipse(x, z, rx, rz, {"h": h, "t": t, "s": 0})


func galeria(puntos_g: Array, ancho: float, h: float, t := Terreno.ROCA) -> void:
	camino(puntos_g, ancho, {"h": h, "t": t, "s": 0})


## Da altura a la roca que queda sin excavar. Se llama al final de trazar().
func levantar_roca() -> void:
	var W := terreno.ancho
	var F := terreno.fondo
	var alto := terreno.altura.duplicate()
	var abierto := func(i: int, j: int) -> bool:
		return i >= 0 and j >= 0 and i < W and j < F and terreno.solido[i + j * W] == 0
	for j in F:
		for i in W:
			if terreno.solido[i + j * W] == 0:
				continue
			# el suelo más cercano manda la altura; por detrás de una sala (al sur) no puede asomar
			var base := -1.0
			for d in range(1, 9):
				for q: Vector2i in [Vector2i(0, d), Vector2i(d, 0), Vector2i(-d, 0), Vector2i(d, d), Vector2i(-d, d), Vector2i(0, -d)]:
					if abierto.call(i + q.x, j + q.y):
						base = maxf(base, terreno.altura[i + q.x + (j + q.y) * W])
				if base >= 0.0:
					break
			var y := (base if base >= 0.0 else 0.0) + ALTO_PARED
			for d in range(1, 11):
				for lado in [-1, 0, 1]:
					if abierto.call(i + lado, j - d):
						y = minf(y, terreno.altura[i + lado + (j - d) * W] + 0.6 + (d - 1) * 0.6)
			alto[i + j * W] = snappedf(y, 0.6)
	terreno.altura = alto


## Luz de interior: color y fuerza de la penumbra, y de una luz suave que cae de arriba.
func penumbra(aire: Color, fuerza: float, cae: Color, fuerza_cae: float) -> void:
	ambiente.fijo = [0.0, cae, fuerza_cae, aire, fuerza, Color(0.012, 0.01, 0.022), Color(0.008, 0.006, 0.016), 1.0]
	ambiente.niebla = 0.004


func poblar() -> void:
	_luz.light_color = Color(1.0, 0.86, 0.68)
	_luz.light_specular = 0.0
	_luz.omni_range = alcance_heroe
	_luz.light_energy = luz_heroe
	add_child(_luz)


func _process(delta: float) -> void:
	super(delta)
	if is_instance_valid(Juego.heroe):
		_luz.global_position = Juego.heroe.global_position + Vector3(0, 2.2, 0.6)


func sonido_fondo() -> String:
	return "fondo_cueva"


# ---- Piezas de interior ---------------------------------------------------------------------------------

func luz(x: float, z: float, sube: float, color: Color, fuerza: float, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = fuerza
	l.omni_range = alcance
	l.light_specular = 0.0
	anadir(l, x, z, sube)
	return l


func antorcha(x: float, z: float, sube := 0.0) -> void:
	var f := figura("objetos/antorcha", 1.5, x, z, 0.0, {"brillo": 1.6})
	f.position.y += sube
	luz(x, z + 0.4, sube + 1.5, Color(1.0, 0.6, 0.3), 2.0, 9.0)


func cristales(x: float, z: float, alto: float, tono := Color(0.45, 0.85, 1.0), con_luz := true) -> void:
	figura("objetos/cristal", alto, x, z, 0.35 if alto > 1.0 else 0.0, {"brillo": 0.6})
	if con_luz:
		luz(x, z + 0.5, alto * 0.8, tono, 1.5, 4.0 + alto * 2.0)


## Puerta que no se abre todavía: cierra la sala de un jefe.
func porton(x: float, z: float, ancho: float, alto: float) -> void:
	var f := figura("objetos/verja", alto, x, z)
	var s := StaticBody3D.new()
	s.collision_layer = Capas.SOLIDO
	s.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(ancho, 5, 0.5)
	c.shape = b
	c.position.y = 2.5
	s.add_child(c)
	anadir(s, x, z)


## Rayo de luz que entra por una grieta, con su mancha en el suelo.
func haz(x: float, z: float, ancho := 3.4, alto := 8.0, color := Color(0.5, 0.66, 1.0)) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(ancho, alto)
	q.center_offset.y = alto / 2
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/haz.gdshader")
	m.set_shader_parameter(&"color", color)
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anadir(mi, x, z)
	var l := SpotLight3D.new()
	l.light_color = color
	l.light_energy = 4.0
	l.light_specular = 0.0
	l.spot_range = alto + 3.0
	l.spot_angle = 22.0
	l.rotation.x = -PI / 2
	l.position = punto(x, z) + Vector3.UP * alto
	add_child(l)


## Ataúd cerrado. Cuando el héroe ya lo ha dejado atrás, se abre.
class Ataud extends Node3D:
	var _f: Figura
	var _cerca := false
	var _abierto := false

	func _ready() -> void:
		_f = Figura.new()
		_f.radio_choque = 0.6
		_f.alto = 1.5
		_poner("ataud")
		add_child(_f)

	func _poner(que: String) -> void:
		_f.dibujo = load("res://arte/objetos/%s.png" % que)
		_f.relieve = load("res://arte/objetos/%s_relieve.png" % que)
		_f.rehacer()

	func _process(_delta: float) -> void:
		if _abierto or Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(Juego.heroe):
			return
		var d := Juego.heroe.global_position.distance_to(global_position)
		_cerca = _cerca or d < 3.0
		if _cerca and d > 3.6 and d < 9.0 and Juego.heroe.adelante().dot((global_position - Juego.heroe.global_position).normalized()) < 0.0:
			_abierto = true
			_poner("ataud_abierto")
			Sonido.tocar("derrumbe", 0.45)
			Efectos.polvo(global_position + Vector3.UP * 0.6, 12, 0.7, 0.6)
			var z := Juego.zona as ZonaMapa
			var e := z.criatura(Esqueleto, global_position.x, global_position.z + 1.0)
			Capas.separar_vivo(e)
