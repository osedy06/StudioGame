class_name Mentiras
## Lo que no es lo que parece: paredes de aire, suelos que no están y cosas que solo existen bajo la luz del farol.


## Una pared que solo se ve. Se puede atravesar siempre; la luz del farol la deshace.
class ParedFalsa extends Node3D:
	var tamano := Vector3(3, 4, 1)
	var material: ShaderMaterial
	var _mi := MeshInstance3D.new()
	var _k := 0.0

	static func nueva(tam: Vector3, mat: ShaderMaterial) -> ParedFalsa:
		var p := ParedFalsa.new()
		p.tamano = tam
		p.material = mat.duplicate()
		return p

	func _ready() -> void:
		var m := Malla.new()
		# el dibujo de la roca se cuenta en metros, igual que en las paredes del terreno
		var t := tamano / 2
		m.paredes(Vector3(-t.x, 0, -t.z), Vector3(t.x, tamano.y, t.z), Vector2.ONE)
		_mi.mesh = m.terminar(material)
		add_child(_mi)
		var tapa := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(tamano.x, tamano.z)
		var negro := StandardMaterial3D.new()
		negro.albedo_color = Color(0.40, 0.39, 0.45)
		negro.albedo_texture = load("res://arte/suelo/roca.png")
		negro.uv1_triplanar = true
		negro.uv1_world_triplanar = true
		negro.uv1_scale = Vector3.ONE / 5.12
		negro.roughness = 1.0
		q.material = negro
		tapa.mesh = q
		tapa.position.y = tamano.y
		_mi.add_child(tapa)

	func _process(delta: float) -> void:
		if not is_instance_valid(Juego.heroe):
			return
		var d := to_local(Juego.heroe.global_position).abs()
		var dentro := d.x < tamano.x / 2 + 0.2 and d.z < tamano.z / 2 + 0.7
		var quiere := maxf(0.85 if dentro else 0.0, Farol.alumbra(global_position) * 0.8)
		_k = move_toward(_k, quiere, delta * 2.0)
		material.set_shader_parameter(&"deshace", _k)
		_mi.position.x = sin(Time.get_ticks_msec() * 0.021) * 0.03 * _k


## Un trozo de suelo que no está. Quien lo pisa cae a otro sitio de la zona. Con el farol se ve el hueco.
class SueloFalso extends Node3D:
	var hasta := &"sima"               ## entrada de la zona donde se cae
	var radio := 1.1
	var _mi := MeshInstance3D.new()
	var _mat := ShaderMaterial.new()
	var _cae := false

	static func nuevo(r: float, donde: StringName) -> SueloFalso:
		var s := SueloFalso.new()
		s.radio = r
		s.hasta = donde
		return s

	func _ready() -> void:
		add_to_group(&"suelos_falsos")
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * radio * 2.6
		_mat.shader = load("res://sombreadores/hueco.gdshader")
		_mat.set_shader_parameter(&"semilla", position.x)
		q.material = _mat
		_mi.mesh = q
		_mi.position.y = 0.03
		_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mi)

	func _process(_delta: float) -> void:
		var k := 1.0 if _cae else Farol.alumbra(global_position)
		_mi.visible = k > 0.01
		_mat.set_shader_parameter(&"fuerza", k)
		var h := Juego.heroe
		if _cae or Juego.modo != Juego.Modo.JUGANDO or not is_instance_valid(h) or not h.vivo:
			return
		var d := h.global_position - global_position
		if Vector2(d.x, d.z).length() < radio * 0.8 and absf(d.y) < 0.4 and h.is_on_floor():
			_cae = true
			Juego.caer.emit(hasta)


## Hace que una cosa solo exista bajo la luz del farol. Se añade como hija.
class SoloConFarol extends Node:
	func _process(_delta: float) -> void:
		var p: Node3D = get_parent()
		p.visible = Farol.alumbra(p.global_position) > 0.3
