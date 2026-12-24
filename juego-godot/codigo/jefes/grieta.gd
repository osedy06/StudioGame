class_name Grieta
extends MeshInstance3D
## Un trozo de suelo flojo de la sala del Caballero. Solo el farol del espejo lo descubre bien.

var radio := 0.95
var rota := false
var peso := 0.0                  ## cuánto lleva alguien encima
var _roto := 0.0


func _ready() -> void:
	material_override = ShaderMaterial.new()
	material_override.shader = load("res://sombreadores/grieta_suelo.gdshader")
	material_override.set_shader_parameter(&"semilla", fposmod(global_position.x * 3.1 + global_position.z * 7.7, 50.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * radio * 2.6
	mesh = q


func pisa(p: Vector3, holgura := 1.0) -> bool:
	return not rota and Vector2(p.x - global_position.x, p.z - global_position.z).length() < radio * holgura and absf(p.y - global_position.y) < 1.2


func ceder() -> void:
	rota = true
	peso = 0.0
	Sonido.tocar("suelo_cede")
	Juego.sacudir(0.55)
	Efectos.grava(global_position + Vector3.UP * 0.1, 34, 6.5)
	Efectos.polvo(global_position, 26, 1.1, 1.0, 1.6)


func arreglar() -> void:
	rota = false
	peso = 0.0


func _process(delta: float) -> void:
	_roto = move_toward(_roto, 1.0 if rota else 0.0, delta * 6.0)
	material_override.set_shader_parameter(&"roto", _roto)
	material_override.set_shader_parameter(&"ve", maxf(0.045, Farol.alumbra(global_position)))
	material_override.set_shader_parameter(&"cruje", clampf(peso * 1.5, 0.0, 0.7))
