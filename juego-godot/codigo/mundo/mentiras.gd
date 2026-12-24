class_name Mentiras
## Lo que no es lo que parece: paredes de aire, suelos que no están y cosas que solo existen bajo la luz del farol.


## Roca que solo se ve. Tapa un paso y lo que haya detrás; se puede atravesar siempre, y la luz del farol la deshace.
## La levanta ZonaCueva.esconder() con el mismo terreno de alrededor, así que no tiene juntas. Lo único que la delata es
## que, muy cerca, de vez en cuando le falta algún punto y el polvo se va hacia dentro.
class Tapa extends Node3D:
	var terreno: Terreno
	var partes: Array = []
	var _materiales: Array[ShaderMaterial] = []
	var _dentro: Array[Node3D] = []
	var _k := 0.0
	var _t := 0.0
	var _polvo := 0.0

	func montar(otro: Terreno, m: Dictionary) -> void:
		terreno._niveles.assign(otro._niveles)
		add_child(terreno)
		m.suelo.set_shader_parameter(&"plano", terreno.plano())
		m.suelo.set_shader_parameter(&"plano_origen", terreno.origen)
		terreno.construir(m)
		_materiales.append(m.suelo)
		_materiales.append_array(m.paredes)
		_recoger.call_deferred()

	func contiene(p: Vector3, margen := 0.0) -> bool:
		return partes.any(func(r: Rect2) -> bool: return r.grow(margen).has_point(Vector2(p.x, p.z)))

	## Lo que hay dentro no se ve ni da luz mientras la roca está entera.
	func _recoger() -> void:
		for n in get_parent().get_children():
			if n is Node3D and n != self and contiene(n.position) and not n is Heroe:
				_dentro.append(n)
		_mostrar(false)

	func _mostrar(si: bool) -> void:
		for n in _dentro:
			if is_instance_valid(n) and (n is Light3D or n is Figura or n is Rampa):
				n.visible = si

	## La boca: el lado de la primera parte que da a lo que ya se conoce.
	func boca() -> Vector3:
		var r: Rect2 = partes[0]
		var c: Vector2 = r.get_center()
		var lejos: Vector2 = (partes[1] as Rect2).get_center() if partes.size() > 1 else c
		var d := c - lejos
		d = Vector2(signf(d.x), 0) if absf(d.x) > absf(d.y) else Vector2(0, signf(d.y))
		var p := c + d * r.size / 2
		return Vector3(p.x, get_parent().suelo(p.x + d.x * 0.6, p.y + d.y * 0.6), p.y)

	func vestir(_r: Rocalla, _az: RandomNumberGenerator) -> void:
		pass

	func _process(delta: float) -> void:
		if not is_instance_valid(Juego.heroe):
			return
		var h := Juego.heroe.global_position
		_t += delta
		var b := boca()
		var cerca := h.distance_to(b)
		var quiere := 1.0 if contiene(h, 0.35) else Farol.alumbra(b) * 0.85
		if quiere < 0.01 and cerca < 3.6: # el fallo que la delata
			quiere = 0.05 if fmod(_t, 4.7) < 0.22 else 0.0
			_k = quiere
			_polvo -= delta
			if _polvo <= 0.0:
				_polvo = 1.3
				var c: Vector2 = (partes[0] as Rect2).get_center()
				var hacia := (Vector3(c.x, b.y, c.y) - b).normalized()
				Efectos.chispas(b - hacia * 0.9 + Vector3(0, 0.25, 0), 2, Color(0.5, 0.48, 0.55), 1.1, hacia)
		_k = move_toward(_k, quiere, delta * 2.4)
		visible = _k < 0.995
		if (_k > 0.02 and quiere > 0.06) != _visto:
			_visto = not _visto
			_mostrar(_visto)
		for m in _materiales:
			m.set_shader_parameter(&"deshace", _k)

	var _visto := false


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
