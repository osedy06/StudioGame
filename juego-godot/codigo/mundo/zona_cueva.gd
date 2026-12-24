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
	var todo := Rect2i(0, 0, terreno.ancho, terreno.fondo)
	var abierta := _altura_roca(terreno.solido, todo)
	for r in secretos:
		_tapar(r, abierta)
	terreno.altura = abierta


## Altura de la roca maciza de un trozo, según lo que haya excavado alrededor.
func _altura_roca(solido: PackedByteArray, trozo: Rect2i) -> PackedFloat32Array:
	var W := terreno.ancho
	var F := terreno.fondo
	var alto := terreno.altura.duplicate()
	var abierto := func(i: int, j: int) -> bool:
		return i >= 0 and j >= 0 and i < W and j < F and solido[i + j * W] == 0
	for j in range(trozo.position.y, trozo.end.y):
		for i in range(trozo.position.x, trozo.end.x):
			if solido[i + j * W] == 0:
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
	return alto


## Lo excavado en estos rectángulos no se ve desde fuera: la roca sigue como si no hubiera nada. Se llama antes de levantar_roca().
var secretos: Array[Array] = []
var _tapas: Array[Mentiras.Tapa] = []


func esconder(partes: Array) -> void:
	secretos.append(partes)


## La tapa es otro trozo de terreno con el secreto sin excavar: misma roca, mismos dibujos, sin una sola junta.
func _tapar(partes: Array, abierta: PackedFloat32Array) -> void:
	var W := terreno.ancho
	var caja: Rect2 = partes[0]
	for p: Rect2 in partes:
		caja = caja.merge(p)
	var trozo := Rect2i(int(caja.position.x - terreno.origen.x), int(caja.position.y - terreno.origen.y), int(caja.size.x), int(caja.size.y)).grow(13)
	trozo = trozo.intersection(Rect2i(0, 0, W, terreno.fondo))
	var solido := terreno.solido.duplicate()
	var suyo := {}
	for p: Rect2 in partes:
		for z in range(int(p.position.y), int(p.end.y)):
			for x in range(int(p.position.x), int(p.end.x)):
				var n := terreno.indice(x + 0.5, z + 0.5)
				solido[n] = 1
				suyo[n] = true
	var cerrada := _altura_roca(solido, trozo)
	var t := Terreno.new()
	t.preparar(terreno.origen + Vector2(trozo.position), trozo.size.x, trozo.size.y)
	t.suave = terreno.suave
	t.solo.resize(trozo.size.x * trozo.size.y)
	for j in trozo.size.y:
		for i in trozo.size.x:
			var n := i + trozo.position.x + (j + trozo.position.y) * W
			var m := i + j * trozo.size.x
			var y := cerrada[n]
			if suyo.has(n): # tan alta como la de al lado, y siempre por encima del suelo escondido
				y = maxf(y, terreno.altura[n] + 0.6)
			elif solido[n]:
				y = maxf(y, abierta[n])
			t.altura[m] = y
			t.solido[m] = solido[n]
			t.pared[m] = terreno.pared[n]
			t.tipo[m] = Terreno.SOMBRA if solido[n] else terreno.tipo[n]
			if suyo.has(n) or not is_equal_approx(y, abierta[n]):
				for d in 9: # y las de alrededor, que comparten borde
					var a := i + d % 3 - 1
					var b := j + d / 3 - 1
					if a >= 0 and b >= 0 and a < trozo.size.x and b < trozo.size.y:
						t.solo[a + b * trozo.size.x] = 1
	var tapa := Mentiras.Tapa.new()
	tapa.terreno = t
	tapa.partes = partes
	_tapas.append(tapa)


func tras_construir() -> void:
	for t in _tapas:
		add_child(t)
		t.montar(terreno, materiales())


## Luz de interior: color y fuerza de la penumbra, y de una luz suave que cae de arriba.
func penumbra(aire: Color, fuerza: float, cae: Color, fuerza_cae: float) -> void:
	ambiente.fijo = [0.0, cae, fuerza_cae, aire, fuerza, Color(0.012, 0.01, 0.022), Color(0.008, 0.006, 0.016), 1.0]
	ambiente.niebla = 0.004


func poblar() -> void:
	_vestir()
	_poner_motas()
	_luz.light_color = Color(1.0, 0.86, 0.68)
	_luz.light_specular = 0.0
	_luz.omni_range = alcance_heroe
	_luz.light_energy = luz_heroe
	add_child(_luz)


func _process(delta: float) -> void:
	super(delta)
	if is_instance_valid(Juego.heroe):
		_motas.global_position = Juego.heroe.global_position + Vector3(0, 1.6, -1.0)
		_luz.global_position = Juego.heroe.global_position + Vector3(0, 2.2, 0.6)


func sonido_fondo() -> String:
	var suyo := "fondo_" + String(id)
	return suyo if ResourceLoader.exists("res://sonidos/%s.ogg" % suyo) else "fondo_cueva"


func musica() -> String:
	return String(id) if ResourceLoader.exists("res://musica/%s.ogg" % id) else ""


func pisada() -> String:
	return "piedra"


## Polvo en el aire alrededor del héroe.
var _motas := CPUParticles3D.new()


func _poner_motas() -> void:
	var punto := BoxMesh.new()
	punto.size = Vector3.ONE * 0.028
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.62, 0.58, 0.72)
	punto.material = m
	var curva := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.3, 1), Vector2(0.7, 1), Vector2(1, 0)]:
		curva.add_point(p)
	_motas.mesh = punto
	_motas.amount = 46
	_motas.lifetime = 7.0
	_motas.preprocess = 7.0
	_motas.local_coords = false
	_motas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motas.emission_box_extents = Vector3(11, 1.8, 7)
	_motas.gravity = Vector3(0.02, -0.015, 0)
	_motas.spread = 180.0
	_motas.initial_velocity_min = 0.03
	_motas.initial_velocity_max = 0.2
	_motas.scale_amount_curve = curva
	_motas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motas)


# ---- Roca suelta ------------------------------------------------------------------------------------------

## Piedras al pie de las paredes, salientes en la roca, agujas en los rincones y bultos sobre lo macizo. Todo es adorno:
## se pega a la pared para que el héroe no lo atraviese, y lo que sobresale del suelo queda dentro de la roca.
func _vestir() -> void:
	if clase_pared != Terreno.Pared.CUEVA:
		return
	var az := RandomNumberGenerator.new()
	az.seed = hash(id) + 5
	var r := Rocalla.new()
	add_child(r)
	var setas := monton("setas", 0.7, 0.0, false, Color(0.8, 0.95, 1.25))
	var W := terreno.ancho
	var o := terreno.origen
	var oculto := func(x: float, z: float) -> bool:
		return secretos.any(func(partes: Array) -> bool: return partes.any(func(p: Rect2) -> bool: return p.grow(1.2).has_point(Vector2(x, z))))
	for j in range(1, terreno.fondo - 1):
		for i in range(1, W - 1):
			var n := i + j * W
			var x := o.x + i + 0.5
			var z := o.y + j + 0.5
			if not limites.grow(9.0).has_point(Vector2(x, z)) or oculto.call(x, z):
				continue
			var y := terreno.altura[n]
			if terreno.solido[n]:
				if terreno.pared[n] != Terreno.Pared.CUEVA:
					continue
				var baja := y < _suelo_junto(i, j) + 2.0 # roca que queda por delante de una sala: que no tape
				if az.randf() < (0.10 if baja else 0.16):
					var g := az.randf_range(0.25, 0.5) if baja else az.randf_range(0.5, 1.5)
					r.poner(Rocalla.PIEDRA, Vector3(x + az.randf_range(-0.4, 0.4), y - 0.05, z + az.randf_range(-0.4, 0.4)), Vector3(g, g * az.randf_range(0.5, 0.9), g), az.randf() * TAU, Color(0.2, 0.19, 0.27))
				elif not baja and az.randf() < 0.05:
					r.poner(Rocalla.AGUJA, Vector3(x, y - 0.1, z), Vector3(0.5, az.randf_range(0.6, 1.4), 0.5), az.randf() * TAU, Color(0.18, 0.17, 0.25))
				continue
			if not terreno.tipo[n] in [Terreno.ROCA, Terreno.TIERRA] or y < y_agua:
				continue
			if terreno.solido[n - W] and az.randf() < 0.07 and _despejado(x, z - 0.35):
				setas.poner(Vector3(x, y, z - 0.35), az.randf_range(0.5, 1.0), 0.0, az.randf() < 0.5)
			for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
				var m := n + d.x + d.y * W
				if not terreno.solido[m] or terreno.altura[m] < y + 0.3:
					continue
				var borde := Vector3(x + d.x * 0.5, y, z + d.y * 0.5)      # justo en la línea de la pared
				var largo := Vector3(absf(d.y), 0, absf(d.x))
				var fuera := Vector3(d.x, 0, d.y)
				for k in 2:
					if az.randf() < (0.62 if d.y <= 0 else 0.3):
						var g := az.randf_range(0.14, 0.4) * (1.0 if d.y <= 0 else 0.7)
						r.poner(Rocalla.PIEDRA, borde + largo * az.randf_range(-0.5, 0.5) + fuera * (g * 0.35), Vector3(g, g * az.randf_range(0.6, 1.0), g), az.randf() * TAU, _tono_roca(az))
				if terreno.altura[m] > y + 3.0:
					if az.randf() < 0.30: # contrafuertes de roca, de abajo arriba
						var alto := terreno.altura[m] - y
						var g := az.randf_range(0.55, 1.0)
						r.poner(Rocalla.SALIENTE, borde + largo * az.randf_range(-0.4, 0.4) + fuera * (g * 0.72 - 0.05), Vector3(g, alto / 2.0 * az.randf_range(0.8, 1.04), g), az.randf() * TAU, _tono_roca(az) * Color(0.82, 0.82, 0.86))
					if az.randf() < 0.12:
						r.poner(Rocalla.AGUJA, borde + largo * az.randf_range(-0.4, 0.4) - fuera * 0.02, Vector3(0.24, az.randf_range(0.35, 0.8), 0.24), az.randf() * TAU, _tono_roca(az), Vector2(az.randf_range(-0.1, 0.1), az.randf_range(-0.1, 0.1)))
	for t in _tapas: # y delante de lo escondido, lo mismo que en cualquier otra pared
		t.vestir(r, az)
	r.terminar()


## Marco de piedra para una verja que cierra un paso en la roca, con la pared derrumbada a los lados.
func portico(x: float, z: float, hueco: float, ala: float) -> void:
	var y := terreno.h(x, z)
	for l: float in [-1.0, 1.0]:
		bloque(x + l * (hueco / 2 + 0.55), y + 4.3, z, Vector3(1.1, 5.0, 1.0), "muro", "losa", 0.3)
	bloque(x, y + 4.9, z, Vector3(hueco + 2.8, 0.7, 1.2), "muro", "losa", 0.3)
	var r := Rocalla.new()
	add_child(r)
	var az := RandomNumberGenerator.new()
	az.seed = hash(Vector2(x, z))
	for l: float in [-1.0, 1.0]:
		var n := int(ala / 0.7)
		for i in n:
			var k := (i + 0.5) / n
			var g := az.randf_range(0.7, 1.0)
			var alto := lerpf(3.6, 1.9, k) * az.randf_range(0.85, 1.1)
			r.poner(Rocalla.SALIENTE, Vector3(x + l * (hueco / 2 + 1.3 + k * ala), y - 0.1, z - 0.35 + az.randf_range(-0.2, 0.1)), Vector3(g, alto / 2.0, g), az.randf() * TAU, _tono_roca(az) * Color(0.85, 0.85, 0.9))
	r.terminar()


## Peñasco que asoma del agua, llano por arriba. (x, z) es el centro e "y" donde se pisa.
func isla(x: float, y: float, z: float, tam: Vector3) -> void:
	bloque(x, y, z, tam, "muro", "losa")
	var r := Rocalla.new()
	add_child(r)
	var az := RandomNumberGenerator.new()
	az.seed = hash(Vector2(x, z))
	var n := int((tam.x + tam.z) * 4.0)
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		d /= maxf(absf(d.x), absf(d.y)) # por el borde del cuadrado
		var g := az.randf_range(0.34, 0.52)
		var alto := 1.25 + az.randf_range(-0.12, 0.1)
		r.poner(Rocalla.SALIENTE if i % 3 else Rocalla.PIEDRA, Vector3(x + d.x * (tam.x / 2 - 0.12), y - alto, z + d.y * (tam.z / 2 - 0.12)), Vector3(g, alto / (2.05 if i % 3 else 1.2), g), az.randf() * TAU, _tono_roca(az))
	r.terminar()


func _tono_roca(az: RandomNumberGenerator) -> Color:
	return Color.WHITE.lerp([Color(0.86, 0.78, 0.92), Color(0.78, 0.9, 1.0), Color(1.0, 0.92, 0.84)][az.randi() % 3], 0.8) * az.randf_range(0.78, 1.05)


func _despejado(x: float, z: float) -> bool:
	return not puntos.values().any(func(p: Vector3) -> bool: return Vector2(p.x - x, p.z - z).length() < 1.6)


func _suelo_junto(i: int, j: int) -> float:
	for d in range(1, 11):
		if j - d > 0 and terreno.solido[i + (j - d) * terreno.ancho] == 0:
			return terreno.altura[i + (j - d) * terreno.ancho]
	return -99.0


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
