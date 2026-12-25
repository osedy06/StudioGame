class_name BarraCasa
extends Control
## Lo que aguanta la casa que están atacando: una barra sobre su tejado, sin cifras.
## Solo se ve con la casa a la vista. Baja a cada golpe, no cuando el monstruo está distraído, y se vacía al romperse.

const ALTO := 18.0
const ANCHO := 260.0
const LEJOS := 38.0                ## a partir de aquí no se ve
const ENCIMA := 5.9                ## de la pared a la cumbre
const ADENTRO := 2.6
const CORAZONES := 330.0          ## lo que ocupan arriba a la izquierda
const CASITA := [Vector2(-15, 1), Vector2(0, -13), Vector2(15, 1), Vector2(10, 1), Vector2(10, 14), Vector2(-10, 14), Vector2(-10, 1)]

var queda := 1.0                   ## lo que se enseña, de 0 a 1
var ancho := ANCHO

var _bicho: MiniJefe
var _rastro := 1.0                 ## el trozo recién perdido, que se va más despacio
var _golpe := 0.0
var _sobra := 0.0                  ## segundos que sigue a la vista cuando ya no hay asedio
var _donde := Vector3.ZERO


func _init() -> void:
	name = "BarraCasa"
	mouse_filter = MOUSE_FILTER_IGNORE
	modulate.a = 0.0


func empezar(bicho: MiniJefe, dano: float, reforzada: bool) -> void:
	_bicho = bicho
	_donde = bicho.pared + Vector3.UP * ENCIMA + ((bicho.pared - bicho.casa) * Vector3(1, 0, 1)).normalized() * ADENTRO
	queda = 1.0 - dano
	_rastro = queda
	ancho = ANCHO * (1.35 if reforzada else 1.0)
	_sobra = 0.0


## El daño real sube sin parar mientras la golpean; la barra lo enseña en el momento de cada golpe.
func poner(dano: float, ya: bool) -> void:
	if ya and 1.0 - dano < queda:
		queda = maxf(0.0, 1.0 - dano)
		_golpe = 1.0
		_sobra = 2.0


func _process(delta: float) -> void:
	_golpe = maxf(0.0, _golpe - delta * 3.0)
	_rastro = move_toward(_rastro, queda, delta * 0.12) if _golpe <= 0.0 else _rastro
	var asedio := is_instance_valid(_bicho) and _bicho.viva() and not _bicho.estado in [&"marcha", &"llega"] and queda > 0.0
	if not asedio:
		_sobra -= delta
	var se_ve := (asedio or _sobra > 0.0) and Juego.modo == Juego.Modo.JUGANDO and Juego.zona is Robleda and _colocar()
	modulate.a = move_toward(modulate.a, 1.0 if se_ve else 0.0, delta * 4.0)
	visible = modulate.a > 0.0
	if visible:
		queue_redraw()


## Sobre la casa; si el tejado se sale por arriba, pegada al borde. Falso si la casa no está delante.
func _colocar() -> bool:
	var c := get_viewport().get_camera_3d()
	if not c or not is_instance_valid(Juego.heroe) or Juego.heroe.global_position.distance_to(_donde) > LEJOS or c.is_position_behind(_donde):
		return false
	var p := c.unproject_position(_donde)
	var pantalla := get_viewport_rect().size
	if p.x < 0.0 or p.x > pantalla.x or p.y > pantalla.y:
		return false
	var margen := ancho / 2.0 + 50.0
	var izquierda := margen + (CORAZONES if p.y < 140.0 else 0.0)
	position = Vector2(clampf(p.x, izquierda, pantalla.x - margen), maxf(p.y, 60.0)).round()
	return true


func _draw() -> void:
	var tiembla := Vector2(sin(_golpe * 40.0) * 5.0 * _golpe, 0)
	var r := Rect2(Vector2(-ancho / 2.0, -ALTO / 2.0) + tiembla, Vector2(ancho, ALTO))
	draw_rect(r.grow(5), Color(0.09, 0.07, 0.1, 0.92))
	draw_rect(r.grow(3), Color(0.55, 0.4, 0.26))
	draw_rect(r, Color(0.16, 0.11, 0.13))
	draw_rect(Rect2(r.position, Vector2(ancho * _rastro, ALTO)), Color(1.0, 0.93, 0.78))
	var color := Color(0.82, 0.24, 0.18) if queda < 0.25 else Color(0.95, 0.62, 0.2) if queda < 0.55 else Color(0.55, 0.8, 0.36)
	draw_rect(Rect2(r.position, Vector2(ancho * queda, ALTO)), color)
	draw_rect(Rect2(r.position, Vector2(ancho * queda, 5)), color.lightened(0.3))
	var o := r.position + Vector2(-8, ALTO / 2.0)
	for capa: Array in [[1.5, Color(0.09, 0.07, 0.1)], [1.12, Color(0.93, 0.82, 0.62)]]:
		var casa := PackedVector2Array()
		for v: Vector2 in CASITA:
			casa.append(o + v * float(capa[0]))
		draw_colored_polygon(casa, capa[1])
	draw_rect(Rect2(o + Vector2(-4, 5), Vector2(8, 11)), Color(0.35, 0.22, 0.16))
