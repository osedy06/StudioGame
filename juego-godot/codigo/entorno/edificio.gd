@tool
class_name Edificio
extends Node3D
## Casa construida con las fachadas dibujadas por Edu, dobladas en paredes, frontón y tejado de verdad.
## Tiene un estado que se guarda con la partida: así, más adelante, un ataque podrá dañarla y el pueblo reconstruirla.
## El punto del nodo es la esquina entre el ala (a la izquierda) y la fachada (a la derecha), a ras de suelo.

enum Estado { ENTERO, DANADO, EN_RUINAS, RECONSTRUIDO, REFORZADO }

signal estado_cambiado(estado: Estado)

## Nombre único con el que se guarda su estado. Vacío = no se guarda.
@export var id: StringName
@export var estado := Estado.ENTERO: set = _poner_estado
@export_group("Dibujos")
@export var frente: Texture2D
@export var ala: Texture2D
@export var lado: Texture2D
@export var tejado: Texture2D
## Fachada y ala cuando está en ruinas. Vacío = usa las de siempre, oscurecidas.
@export var frente_ruina: Texture2D
@export var ala_ruina: Texture2D
@export_group("Medidas")
@export var escala := 0.92
@export var fondo := 5.5
@export var alero := 0.31       ## dónde empieza el tejado del ala, en partes de su alto
@export var pico := 0.442       ## dónde está la punta del ala, en partes de su ancho
@export var tile_tejado := Vector2(5.594, 3.594)
@export var chimenea := false

const SALIENTE := 1.3
const PUERTA := Vector3(-1.95, 0, SALIENTE + 0.6)   ## el pie de la puerta, en el ala

var _malla: MeshInstance3D
var _noche := 1.0                      ## 1 = ventanas encendidas, 0 = de día
var _con_ventanas: Array[ShaderMaterial] = []
var _choque: StaticBody3D


func _ready() -> void:
	add_to_group(&"de_noche")
	_malla = MeshInstance3D.new()
	add_child(_malla, false, Node.INTERNAL_MODE_BACK)
	_choque = StaticBody3D.new()
	_choque.collision_layer = Capas.SOLIDO
	_choque.collision_mask = 0
	add_child(_choque, false, Node.INTERNAL_MODE_BACK)
	if not Engine.is_editor_hint() and id:
		estado = Partida.estado_edificio(id, estado) as Estado
		Partida.edificio_cambiado.connect(func(cual: StringName, nuevo: int) -> void:
			if cual == id and nuevo != estado:
				estado = nuevo as Estado)
	rehacer()


## Cambia el estado y lo guarda. Lo usarán los ataques a la ciudad y la reconstrucción.
func cambiar_estado(nuevo: Estado) -> void:
	estado = nuevo
	if id:
		Partida.poner_estado_edificio(id, nuevo)
	estado_cambiado.emit(nuevo)


## De día las ventanas se apagan. Lo llama el ciclo de día y noche.
func de_noche(k: float) -> void:
	_noche = k
	for m in _con_ventanas:
		m.set_shader_parameter(&"fuerza_luz", 1.5 * k)


func habitado() -> bool:
	return estado != Estado.EN_RUINAS


func _poner_estado(v: Estado) -> void:
	estado = v
	if is_node_ready():
		rehacer()


func _material(t: Texture2D, con_luz: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://sombreadores/superficie.gdshader")
	m.set_shader_parameter(&"dibujo", t)
	m.set_shader_parameter(&"abre", true)
	var base := t.resource_path.get_basename()
	if ResourceLoader.exists(base + "_relieve.png"):
		m.set_shader_parameter(&"relieve", load(base + "_relieve.png"))
	if con_luz and ResourceLoader.exists(base + "_luz.png"):
		m.set_shader_parameter(&"luz", load(base + "_luz.png"))
		m.set_shader_parameter(&"fuerza_luz", 1.5 * _noche)
		_con_ventanas.append(m)
	var tinte := Color.WHITE
	if estado == Estado.DANADO or (estado == Estado.EN_RUINAS and not frente_ruina):
		tinte = Color(0.8, 0.76, 0.74)
	elif estado == Estado.REFORZADO:
		tinte = Color(1.0, 1.0, 1.0)
	m.set_shader_parameter(&"tinte", tinte)
	return m


func rehacer() -> void:
	if not _malla or not frente or not ala or not lado or not tejado:
		return
	_con_ventanas.clear()
	var ruina := estado == Estado.EN_RUINAS
	var tf := frente_ruina if ruina and frente_ruina else frente
	var ta := ala_ruina if ruina and ala_ruina else ala
	var s := escala / 64.0
	var wm := frente.get_width() * s
	var hm := frente.get_height() * s
	var ww := ala.get_width() * s
	var hw := ala.get_height() * s
	var D := fondo
	var P := SALIENTE
	var x0 := -ww
	var we := hw * (1.0 - alero)
	var cumbre := hm + D * 0.525
	var ax := x0 + pico * ww
	var k := (cumbre - hm) / (D / 2)              # cuánto cae el tejado de detrás
	var luz := estado in [Estado.ENTERO, Estado.RECONSTRUIDO, Estado.REFORZADO]
	var m := ArrayMesh.new()

	var a := Malla.new()
	a.cara(Vector3(0, 0, 0), Vector3(wm, 0, 0), Vector3(wm, hm, 0), Vector3(0, hm, 0))
	a.terminar(_material(tf, luz), m)
	a = Malla.new()
	a.cara(Vector3(x0, 0, P), Vector3(0, 0, P), Vector3(0, we, P), Vector3(x0, we, P), 0, 1, 1, 1.0 - we / hw)
	a.triangulo(Vector3(x0, we, P), Vector3(0, we, P), Vector3(ax, hw, P), Vector2(0, 1.0 - we / hw), Vector2(1, 1.0 - we / hw), Vector2(pico, 0))
	a.terminar(_material(ta, luz), m)
	a = Malla.new()
	a.cara(Vector3(wm, 0, 0), Vector3(wm, 0, -D), Vector3(wm, hm, -D), Vector3(wm, hm, 0))
	a.cara(Vector3(0, 0, P), Vector3(0, 0, 0), Vector3(0, we, 0), Vector3(0, we, P), 0, 1, 0.3, 0)
	# el costado del ala sube hasta el tejado de detrás: sin este hastial se veía el campo a través de la casa
	var zb := -(we - hm) / k                      # aquí el tejado de detrás alcanza el alto del ala
	a.cara(Vector3(x0, 0, -D), Vector3(x0, 0, P), Vector3(x0, hm, P), Vector3(x0, hm, -D), 0, 1, 1, 1.0 - hm / we)
	a.cara(Vector3(x0, hm, 0), Vector3(x0, hm, P), Vector3(x0, we, P), Vector3(x0, we, 0), D / (D + P), 1.0 - hm / we, 1, 0)
	a.triangulo(Vector3(x0, we, zb), Vector3(x0, hm, 0), Vector3(x0, we, 0), Vector2((D + zb) / (D + P), 0), Vector2(D / (D + P), 1.0 - hm / we), Vector2(D / (D + P), 0))
	a.triangulo(Vector3(x0, hm, -D), Vector3(x0, hm, 0), Vector3(x0, cumbre, -D / 2), Vector2(0, 0.45), Vector2(1, 0.45), Vector2(0.5, 0))
	a.cara(Vector3(wm, 0, -D), Vector3(x0, 0, -D), Vector3(x0, hm, -D), Vector3(wm, hm, -D), 0, 1, 2, 0)
	a.triangulo(Vector3(wm, hm, 0), Vector3(wm, hm, -D), Vector3(wm, cumbre, -D / 2), Vector2(0, 0.45), Vector2(1, 0.45), Vector2(0.5, 0))
	a.terminar(_material(lado, false), m)

	a = Malla.new()
	var O := 0.45
	_faldon(a, Vector3(x0 + 0.2, hm - O * k, O), Vector3(wm + O, hm - O * k, O), Vector3(wm + O, cumbre, -D / 2), Vector3(x0 + 0.2, cumbre, -D / 2))
	_faldon(a, Vector3(wm + O, hm - O * k, -D - O), Vector3(x0 - 0.3, hm - O * k, -D - O), Vector3(x0 - 0.3, cumbre, -D / 2), Vector3(wm + O, cumbre, -D / 2))
	_faldon(a, Vector3(x0 - 0.3, we, zb), Vector3(x0 + 0.2, we, zb), Vector3(x0 + 0.2, cumbre, -D / 2), Vector3(x0 - 0.3, cumbre, -D / 2))
	var kl := (hw - we) / (ax - x0)
	var kr := (hw - we) / -ax
	var F := P + 0.35
	var R := -D / 2
	# el vuelo del ala acaba donde se junta con el tejado grande: si siguiera, atravesaría el hastial de detrás
	var baja := Vector2(ax - x0 + O, hw - we + O * kl).length() / tile_tejado.y
	var xs := x0 + 0.1                            # por dentro de la pared, para que el canto no asome en ella
	var ys := we + 0.1 * kl
	var corte := baja * (ax - xs) / (ax - x0 + O)
	_faldon(a, Vector3(xs, ys, R), Vector3(xs, ys, F), Vector3(ax, hw, F), Vector3(ax, hw, R), 0, corte)
	_faldon(a, Vector3(x0 - O, we - O * kl, zb), Vector3(x0 - O, we - O * kl, F), Vector3(xs, ys, F), Vector3(xs, ys, zb), corte, baja)
	_faldon(a, Vector3(O, we - O * kr, F), Vector3(O, we - O * kr, R), Vector3(ax, hw, R), Vector3(ax, hw, F))
	a.terminar(_material(tejado, false), m)
	if chimenea:
		a = Malla.new()
		a.caja(Vector3(wm * 0.6 - 0.5, hm, -D * 0.3 - 0.45), Vector3(wm * 0.6 + 0.5, cumbre + 1.0, -D * 0.3 + 0.45), Vector2(2.818, 1.523))
		a.terminar(load("res://materiales/muro.tres"), m)
	_malla.mesh = m

	for n in _choque.get_children():
		n.queue_free()
	_caja_choque(Vector3(x0, 0, -D), Vector3(0, hw, P))
	_caja_choque(Vector3(0, 0, -D), Vector3(wm, cumbre, 0))


func _caja_choque(p0: Vector3, p1: Vector3) -> void:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = p1 - p0
	f.shape = b
	f.position = (p0 + p1) / 2
	_choque.add_child(f)


## Una vertiente del tejado, con grosor. Esquinas: abajo-izquierda, abajo-derecha, arriba-derecha, arriba-izquierda.
func _faldon(m: Malla, a: Vector3, b: Vector3, c: Vector3, d: Vector3, v0 := 0.0, v1 := -1.0) -> void:
	var T := Vector3.UP * 0.16
	var U := a.distance_to(b) / tile_tejado.x
	var V := a.distance_to(d) / tile_tejado.y
	var u0 := -a.distance_to(b) / tile_tejado.x  # se cuenta desde el borde de fuera, para que dos trozos casen
	if v1 < 0.0:
		v1 = V
		u0 = 0.0
	m.cara(a + T, b + T, c + T, d + T, u0, v1, u0 + U, v0)
	m.cara(b, a, d, c, 0, v1, U, v0)
	m.cara(a, b, b + T, a + T, 0, 1, U, 0.91)
	m.cara(b, c, c + T, b + T, 0, 1, V, 0.91)
	m.cara(d, a, a + T, d + T, 0, 1, V, 0.91)
