class_name Reflejo
extends MeshInstance3D
## La imagen de alguien en el agua. Va tumbada sobre la superficie, desde sus pies hacia la cámara.
## En el pantano, lo que no se refleja no es lo que dice ser. Solo se ve donde hay agua.

var y_agua := 0.0
var fuerza := 0.5
var _mat := ShaderMaterial.new()


static func nuevo(dibujo: Texture2D, alto: float, superficie: float, cuanto := 0.5) -> Reflejo:
	var r := Reflejo.new()
	r.y_agua = superficie
	r.fuerza = cuanto
	r._mat.shader = load("res://sombreadores/reflejo.gdshader")
	r._mat.render_priority = 1                       # el agua se pinta antes
	r._mat.set_shader_parameter(&"dibujo", dibujo)
	var q := PlaneMesh.new()
	var largo := alto * 1.35                        # visto desde arriba se acorta: así se ve casi del mismo tamaño
	q.size = Vector2(alto * dibujo.get_width() / dibujo.get_height(), largo)
	q.center_offset = Vector3(0, 0, largo / 2)
	r.mesh = q
	r.material_override = r._mat
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.top_level = true
	r.add_to_group(&"cambia_en_cada_vida") # no sale en la miniatura del mapa
	return r


func seguir(p: Vector3, k := 1.0) -> void:
	global_position = Vector3(p.x, y_agua + 0.03, p.z)
	visible = k > 0.01
	_mat.set_shader_parameter(&"fuerza", fuerza * k)


func voltear(si: bool) -> void:
	scale.x = -1.0 if si else 1.0
