class_name Monton
extends Node3D
## Muchos dibujos iguales de una vez (árboles, arbustos, flores): se pintan juntos por parcelas, y así el juego va fluido.

const PARCELA := 26.0

var dibujo: String
var alto := 1.0
var viento := 0.0
var sombra := true
var tinte := Color.WHITE
var _sitios := {}
var _choques: Array[Vector4] = []     ## x, y, z, radio


static func nuevo(padre: Node, que: String, altura: float, mueve := 0.0, con_sombra := true, color := Color.WHITE) -> Monton:
	var m := Monton.new()
	m.dibujo = que
	m.alto = altura
	m.viento = mueve
	m.sombra = con_sombra
	m.tinte = color
	padre.add_child(m)
	return m


func poner(p: Vector3, escala := 1.0, radio := 0.0, voltea := false) -> void:
	var clave := Vector2i(int(floor(p.x / PARCELA)), int(floor(p.z / PARCELA)))
	if not _sitios.has(clave):
		_sitios[clave] = []
	_sitios[clave].append(Transform3D(Basis.from_scale(Vector3(-escala if voltea else escala, escala, escala)), p))
	if radio > 0.0:
		_choques.append(Vector4(p.x, p.y, p.z, radio))


func terminar() -> void:
	var tex: Texture2D = load(_ruta() + ".png")
	var plano := QuadMesh.new()
	plano.size = Vector2(alto * tex.get_width() / tex.get_height(), alto * 1.12)
	plano.center_offset = Vector3(0, plano.size.y / 2 - 0.05, 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/arbolado.gdshader")
	m.set_shader_parameter(&"dibujo", tex)
	m.set_shader_parameter(&"relieve", load(_ruta() + "_relieve.png"))
	m.set_shader_parameter(&"viento", viento)
	m.set_shader_parameter(&"tinte", tinte)
	plano.material = m
	for clave: Vector2i in _sitios:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = plano
		mm.instance_count = _sitios[clave].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, _sitios[clave][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.extra_cull_margin = alto
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	if not _choques.is_empty():
		var cuerpo := StaticBody3D.new()
		cuerpo.collision_layer = Capas.SOLIDO
		cuerpo.collision_mask = 0
		for c in _choques:
			var forma := CollisionShape3D.new()
			var cil := CylinderShape3D.new()
			cil.radius = c.w
			cil.height = 3.0
			forma.shape = cil
			forma.position = Vector3(c.x, c.y + 1.5, c.z)
			cuerpo.add_child(forma)
		add_child(cuerpo)


func _ruta() -> String:
	return "res://arte/" + (dibujo if dibujo.contains("/") else "objetos/" + dibujo)
