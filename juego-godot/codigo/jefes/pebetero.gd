class_name Pebetero
extends StaticBody3D
## Una de las cuatro llamas de la sala de la Reina, con su dibujo tallado. Se apaga a espadazos seguidos;
## si se la deja a medias, se aviva sola. Mientras la Reina la protege arde alta y azul, y rechaza la espada;
## cuando ella acaba de gastar su fuerza en un ataque, se queda baja y naranja.

signal golpeada(cual: Pebetero)
signal apagada(cual: Pebetero)

const DIBUJOS := {
	"sol": [".....#.....", ".#...#...#.", "..#.....#..", "....###....", "...#####...", "##.#####.##", "...#####...", "....###....", "..#.....#..", ".#...#...#.", ".....#....."],
	"luna": ["....####...", "..####.....", ".####......", ".###.......", "####.......", "####.......", "####......#", ".###.....##", ".#####.###.", "..#######..", "....###...."],
	"rosa": ["...##.##...", "..#######..", "..#.###.#..", "..##.#.##..", "...#####...", "....###....", ".....#..##.", ".##..#.###.", ".###.#.##..", "..##.##....", ".....#....."],
	"corona": ["...........", "#....#....#", "#....#....#", "##..###..##", "##..###..##", "###.###.###", "###########", "###########", "...........", "###########", "..........."]}
const TONOS := {"sol": Color(1.0, 0.78, 0.22), "luna": Color(0.72, 0.84, 1.0), "rosa": Color(1.0, 0.30, 0.38), "corona": Color(1.0, 0.62, 0.16)}
const ALTO := 1.25

var clase := "sol"
var golpes := 3                    ## los que hacen falta para apagarla
var se_aviva := 2.4
var encendida := true
var protegida := true
var fuerza := 1.0                  ## lo que queda de llama
var _t := 9.0
var _ultimo := {}
var _ve := 1.0
var _frio := 1.0
var _fuego: MeshInstance3D
var _luz: OmniLight3D
var _signos: StandardMaterial3D


func _ready() -> void:
	add_to_group(&"pebeteros")
	collision_layer = Capas.SOLIDO
	collision_mask = 0
	var m := Malla.new()
	m.caja(Vector3(-0.55, 0, -0.55), Vector3(0.55, 0.16, 0.55), Vector2(1.5, 0.7))
	m.caja(Vector3(-0.42, 0.16, -0.42), Vector3(0.42, ALTO - 0.16, 0.42), Vector2(1.5, 1.4))
	m.caja(Vector3(-0.56, ALTO - 0.16, -0.56), Vector3(0.56, ALTO, 0.56), Vector2(1.5, 0.7))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/borde.tres"))
	add_child(mi)
	_signos = StandardMaterial3D.new()
	_signos.albedo_texture = _dibujo()
	_signos.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_signos.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_signos.emission_enabled = true
	_signos.emission = TONOS[clase]
	var q := QuadMesh.new()
	q.size = Vector2(0.78, 0.78)
	q.material = _signos
	for i in 4: # el dibujo se ve desde cualquier lado
		var s := MeshInstance3D.new()
		s.mesh = q
		s.rotation.y = i * PI / 2
		s.position = Vector3(sin(i * PI / 2), 0, cos(i * PI / 2)) * 0.43 + Vector3.UP * 0.62
		add_child(s)
	_fuego = MeshInstance3D.new()
	var f := QuadMesh.new()
	f.size = Vector2(1.0, 1.5)
	f.center_offset.y = 0.7
	f.material = ShaderMaterial.new()
	f.material.shader = load("res://sombreadores/fuego.gdshader")
	_fuego.mesh = f
	_fuego.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fuego.position.y = ALTO
	add_child(_fuego)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.68, 0.38)
	_luz.omni_range = 10.0
	_luz.light_specular = 0.0
	_luz.position.y = ALTO + 0.9
	add_child(_luz)
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.0, 2.4, 1.0)
	c.shape = b
	c.position.y = 1.2
	add_child(c)


func _dibujo() -> ImageTexture:
	var im := Image.create_empty(13, 13, false, Image.FORMAT_RGBA8)
	var filas: Array = DIBUJOS[clase]
	for y in 13: # contorno oscuro para que se lea sobre la piedra
		for x in 13:
			for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p := Vector2i(x - 1, y - 1) + d
				if p.x >= 0 and p.y >= 0 and p.x < 11 and p.y < 11 and filas[p.y][p.x] == "#":
					im.set_pixel(x, y, Color.WHITE if d == Vector2i.ZERO else Color(0.05, 0.04, 0.08))
					break
	return ImageTexture.create_from_image(im)


func encender(de_golpe := false) -> void:
	if not encendida and not de_golpe:
		Efectos.destello(global_position + Vector3.UP * 2.0, Color(1, 0.6, 0.3), 5.0, 0.4)
		Efectos.chispas(global_position + Vector3.UP * 1.7, 20, Color(1, 0.55, 0.15), 6.0)
	encendida = true
	fuerza = 1.0


func apagar() -> void:
	encendida = false
	fuerza = 0.0
	Sonido.tocar("llama_apaga")
	Efectos.polvo(global_position + Vector3.UP * (ALTO + 0.4), 22, 0.5, 0.8, 2.2, Color(0.55, 0.55, 0.66))
	apagada.emit(self)


func _physics_process(delta: float) -> void:
	_t += delta
	if encendida and _t > se_aviva:
		fuerza = minf(1.0, fuerza + delta * 1.5)
	var h := Juego.heroe
	if not encendida or not is_instance_valid(h) or not h._golpe or not h._golpe.hecho or is_same(h._golpe, _ultimo):
		return
	var d := (global_position - h.global_position) * Vector3(1, 0, 1)
	if d.length() < 2.3 and absf(h.global_position.y - global_position.y) < 1.5 and h.adelante().dot(d.normalized()) > 0.25:
		_ultimo = h._golpe
		if protegida:
			_t = 0.0
			Sonido.tocar("bloqueo", 0.7)
			Efectos.chispas(global_position + Vector3.UP * (ALTO + 0.3), 26, Color(0.45, 0.7, 1), 7.0, -d.normalized())
			Efectos.destello(global_position + Vector3.UP * (ALTO + 0.5), Color(0.5, 0.72, 1), 4.0, 0.3)
			h._empujon = -d.normalized() * 11.0
			h.aturdido = maxf(h.aturdido, 0.22)
			golpeada.emit(self)
			return
		_t = 0.0
		fuerza -= 1.0 / golpes
		Sonido.tocar("llama_golpe")
		Efectos.chispas(global_position + Vector3.UP * (ALTO + 0.5), 16, Color(1, 0.6, 0.2), 6.0, d.normalized())
		Juego.congelar(0.04)
		golpeada.emit(self)
		if fuerza < 0.01:
			apagar()


func _process(delta: float) -> void:
	_ve = lerpf(_ve, fuerza, 1.0 - exp(-14.0 * delta))
	var tiembla := 1.0 + 0.12 * sin(_t * 11.0 + position.x) + 0.08 * sin(_t * 23.0)
	_fuego.visible = _ve > 0.04
	_frio = move_toward(_frio, 1.0 if protegida else 0.0, delta * 5.0)
	_fuego.mesh.material.set_shader_parameter(&"frio", _frio)
	_luz.light_color = Color(1.0, 0.62, 0.32).lerp(Color(0.42, 0.66, 1.0), _frio)
	var alta := lerpf(0.8, 1.3, _frio)
	_fuego.scale = Vector3(1.0, alta, 1.0) * (0.35 + 0.65 * _ve)
	_luz.light_energy = 2.6 * _ve * tiembla
	_signos.albedo_color = Color(0.34, 0.35, 0.42).lerp(TONOS[clase], _ve)
	_signos.emission_energy_multiplier = 0.55 * _ve
