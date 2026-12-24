class_name Senales
## Cómo se entera el héroe de que atacan Robleda, según dónde esté. Nunca con un letrero.
## En Robleda, campana y bengala. En el bosque, la campana lejos, desde el lado del pueblo, y la bengala en el horizonte.
## Bajo tierra solo un temblor, polvo y un eco apagado.

const COLOR := Color(1.0, 0.22, 0.1)


## Devuelve verdadero si se ha podido reconocer (bajo tierra no se le puede reprochar a nadie no enterarse).
static func avisar(sitio: Vector2) -> bool:
	var z := Juego.zona as ZonaMapa
	var h := Juego.heroe.global_position
	if z is Robleda:
		_sonar("rebato", z.punto(CampanaAlarma.SITIO.x, CampanaAlarma.SITIO.y) + Vector3.UP * 2.0, 0.0)
		z.get_tree().call_group(&"campana_alarma", &"tocar")
		z.add_child(Bengala.new(z.punto(sitio.x, sitio.y) + Vector3(2.5, 3, -6), 15.0, 1.0, 0.32))
		return true
	if z is ZonaCueva:
		_sonar("eco_sordo", h + Vector3(0, 12, 0), -2.0)
		Juego.sacudir(0.3)
		for i in 7:
			var p := h + Vector3(Juego.uno_de(-6, 6), 0, Juego.uno_de(-5, 4))
			Efectos.grava(p + Vector3.UP * 3.6, 3, 0.6, Color(0.5, 0.47, 0.45), 0.09)
			Efectos.polvo(p + Vector3.UP * 3.0, 2, 0.4, 0.35, -0.8)
		return false
	var norte := del_norte(z)
	_sonar("rebato_lejos", h + (Vector3(-8, 4, -30) if norte else Vector3(-30, 4, 0)), 0.0)
	var donde := Vector3(h.x - 9.0, 6.0, h.z - 46.0) if norte else Vector3(minf(h.x - 26.0, z.limites.position.x - 6.0), 6.0, h.z - 46.0)
	z.add_child(Bengala.new(donde, 20.0, 3.4, 1.3, PI if norte else -PI / 2))
	z.add_child(_pavesas(h, norte))
	return true


## Robleda queda al oeste del bosque. El jardín y el pantano salen de su lado sur: allí el pueblo cae hacia el norte.
static func del_norte(z: ZonaMapa) -> bool:
	return z is Jardin or z is Pantano


## Pavesas que el viento trae del lado del pueblo: en el bosque la cámara casi nunca ve el cielo.
static func _pavesas(h: Vector3, norte: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.add_to_group(&"temporales")
	p.mesh = _bocanada(0.2, Color(1.6, 0.5, 0.25))
	p.amount = 34
	p.lifetime = 4.0
	p.one_shot = true
	p.explosiveness = 0.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(8, 1.6, 4) if norte else Vector3(4, 1.6, 8)
	p.direction = Vector3.BACK if norte else Vector3.RIGHT
	p.spread = 12.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -0.35, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	p.scale_amount_curve = _curva()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = h + (Vector3(0, 3.4, -11) if norte else Vector3(-13, 3.4, 0))
	p.finished.connect(p.queue_free)
	p.emitting = true
	return p


static func _sonar(que: String, donde: Vector3, volumen: float) -> void:
	if Sonido.silencio:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = load("res://sonidos/%s.wav" % que)
	a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED # se oye en todas partes, pero de su lado
	a.panning_strength = 2.0
	a.volume_db = volumen
	Juego.zona.add_child(a)
	a.global_position = donde
	a.finished.connect(a.queue_free)
	a.play()


## Bengala roja: sube, se queda colgada y baja apagándose. Tiñe de rojo lo que tiene debajo.
class Bengala extends Node3D:
	var _p: Vector3
	var _alto: float
	var _tam: float
	var _brillo: float
	var _giro: float            ## desde dónde tiñe el resplandor; sin decirlo, desde el lado de la bengala
	var _t := 0.0
	var _bola := MeshInstance3D.new()
	var _luz := OmniLight3D.new()
	var _resplandor := DirectionalLight3D.new()
	var _estela := CPUParticles3D.new()

	func _init(donde: Vector3, alto: float, tam: float, brillo: float, giro := NAN) -> void:
		_p = donde
		_alto = alto
		_tam = tam
		_brillo = brillo
		_giro = giro

	func _ready() -> void:
		add_to_group(&"temporales")
		position = _p
		var b := SphereMesh.new()
		b.radius = 0.22 * _tam
		b.height = 0.44 * _tam
		b.radial_segments = 8
		b.rings = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
		m.albedo_color = Color(4.0, 0.9, 0.5)
		b.material = m
		_bola.mesh = b
		_bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bola)
		_luz.light_color = COLOR
		_luz.light_specular = 0.0
		_luz.omni_range = 26.0
		add_child(_luz)
		# un resplandor flojo en toda la zona, desde el lado de la bengala: se nota sin mirar al cielo
		_resplandor.light_color = COLOR
		_resplandor.light_specular = 0.0
		_resplandor.light_energy = 0.0
		_resplandor.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		_resplandor.rotation = Vector3(-0.6, _giro if not is_nan(_giro) else (-PI / 2 if _p.x < Juego.heroe.global_position.x else PI / 2), 0)
		add_child(_resplandor)
		_estela.mesh = Senales._bocanada(0.55 * _tam, Color(0.86, 0.6, 0.56))
		_estela.amount = 150
		_estela.lifetime = 3.5
		_estela.scale_amount_min = 0.4
		_estela.local_coords = false
		_estela.gravity = Vector3(0.25, 0.12, 0)
		_estela.spread = 180.0
		_estela.initial_velocity_max = 0.2
		_estela.scale_amount_curve = Senales._curva()
		_estela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_estela)

	func _process(delta: float) -> void:
		_t += delta
		var k := clampf(_t / 1.4, 0.0, 1.0)
		position = _p + Vector3(0, _alto * (1.0 - pow(1.0 - k, 2.0)) - maxf(0.0, _t - 1.4) * 0.5, 0)
		var f := clampf(_t * 2.0, 0.0, 1.0) * clampf((9.0 - _t) / 3.0, 0.0, 1.0) * (0.86 + 0.14 * sin(_t * 31.0))
		_luz.light_energy = 6.0 * f * k * k * k   # abajo quemaría el tejado
		_resplandor.light_energy = _brillo * f
		_bola.scale = Vector3.ONE * maxf(0.01, f)
		_estela.emitting = _t < 2.2
		if _t > 13.0:
			queue_free()


## Columna de humo sobre una casa: mientras la atacan y hasta que la arreglan.
class Humo extends CPUParticles3D:
	var _casa: StringName
	var _bicho: MiniJefe
	var _asedio := false

	func _init(casa: StringName, bicho: MiniJefe) -> void:
		_casa = casa
		_bicho = bicho
		_asedio = bicho != null

	func _ready() -> void:
		position = Vector3(2.0, 1.7, 0.25)   # sale por el boquete de la pared: lo de más arriba la cámara no lo ve
		mesh = Senales._bocanada(0.6, Color(0.42, 0.38, 0.4) if not _asedio else Color(0.42, 0.38, 0.35))
		amount = 26
		lifetime = 5.0
		preprocess = 0.0 if _asedio else 5.0
		local_coords = false
		direction = Vector3.UP
		spread = 14.0
		initial_velocity_min = 0.5
		initial_velocity_max = 0.9
		gravity = Vector3(0.22, 0.06, 0.05)
		emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		emission_sphere_radius = 0.35
		scale_amount_min = 0.6
		scale_amount_max = 1.2
		scale_amount_curve = Senales._curva()
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _process(_delta: float) -> void:
		if _asedio:
			emitting = is_instance_valid(_bicho) and _bicho.viva()
		else:
			emitting = Partida.ciudad.get("danos", {}).has(String(_casa))


## Humo de dibujo, como el polvo del suelo.
static func _bocanada(tam: float, color: Color) -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tam
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://arte/interfaz/polvo.png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_color = color
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	q.material = m
	return q


static func _curva() -> Curve:
	var c := Curve.new()
	for p: Vector2 in [Vector2(0, 0.3), Vector2(0.4, 1), Vector2(1, 0)]:
		c.add_point(p)
	return c


## La campana de la puerta del este. Solo la tocan los vecinos: no es de las que escucha nadie más.
class CampanaAlarma extends Node3D:
	const SITIO := Vector2(39.8, 9.6)
	var _f := Figura.new()
	var _t := 99.0

	func _ready() -> void:
		add_to_group(&"campana_alarma")
		var m := Malla.new()
		for x: float in [-0.8, 0.8]:
			m.caja(Vector3(x - 0.12, 0, -0.12), Vector3(x + 0.12, 2.8, 0.12), Vector2(1.5, 0.27))
		m.caja(Vector3(-1.05, 2.62, -0.12), Vector3(1.05, 2.86, 0.12), Vector2(1.5, 0.27))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
		add_child(mi)
		_f.dibujo = load("res://arte/objetos/campana.png")
		_f.relieve = load("res://arte/objetos/campana_relieve.png")
		_f.alto = 1.05
		_f.position = Vector3(0, 1.5, 0)
		add_child(_f)
		var s := StaticBody3D.new()
		s.collision_layer = Capas.SOLIDO
		s.collision_mask = 0
		for x: float in [-0.8, 0.8]:
			var c := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(0.28, 2.8, 0.28)
			c.shape = b
			c.position = Vector3(x, 1.4, 0)
			s.add_child(c)
		add_child(s)

	func tocar() -> void:
		_t = 0.0

	func _process(delta: float) -> void:
		_t += delta
		_f.rotation.z = sin(_t * 15.0) * 0.5 * clampf((3.4 - _t) / 1.2, 0.0, 1.0)
