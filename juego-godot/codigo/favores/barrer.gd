class_name Barrer
extends Node3D
## El favor de Tobías: barrer los montones de la calle. Tras un ataque son cascotes junto a la casa rota; si no, hojas y polvo.
## Se barre con la tecla de usar, manteniéndola. Uno de los montones esconde algo.

const PLAZA: Array[Vector2] = [Vector2(-4.2, 4.5), Vector2(4.2, 5.4), Vector2(0.4, 9.4), Vector2(0.0, -1.0), Vector2(0.0, -4.4), Vector2(0.4, 20.0), Vector2(-15.0, 4.6), Vector2(14.4, 6.2)]
const BARRIDAS := 3

var vecino: Vecino
var quedan := 0
var _t := 0.0


func _ready() -> void:
	name = "Barrer"
	var sitios := PLAZA.duplicate()
	var cascote := false
	for s: Dictionary in Asaltos.SITIOS.values(): # junto a la casa rota, en medio círculo delante de la fachada
		if Asaltos.al_dia().danos.has(String(s.casa)):
			cascote = true
			var fuera: Vector2 = (s.en - s.pared).normalized()
			sitios = sitios.slice(0, 3)
			for k: Vector2 in [Vector2(-1.6, 0.6), Vector2(1.4, 1.4), Vector2(-0.2, 2.6), Vector2(-3.0, 2.2), Vector2(2.6, 3.0)]:
				var q: Vector2 = s.en + fuera.orthogonal() * k.x + fuera * k.y
				if Juego.zona.libre(q.x, q.y) and absf(Juego.zona.suelo(q.x, q.y) - Juego.zona.suelo(s.en.x, s.en.y)) < 0.2:
					sitios.push_front(q)
			break
	# nada debajo de un farol, un barril o una mata
	sitios = sitios.filter(func(q: Vector2) -> bool:
		var p: Vector3 = Juego.zona.punto(q.x, q.y)
		return vecino.cabe(p, p + Vector3.BACK * 0.01))
	quedan = sitios.size()
	var premio := Juego.azar.randi_range(0, quedan - 1)
	for i in sitios.size():
		var m := Basura.new()
		m.faena = self
		m.cascote = cascote and i < sitios.size() - 3
		m.premio = i == premio
		m.position = Juego.zona.punto(sitios[i].x, sitios[i].y)
		add_child(m)
	Juego.decir("Hay %d montones. Mantén la tecla para barrer." % quedan, 5.0)


func _process(delta: float) -> void:
	_t += delta


func barrido() -> void:
	quedan -= 1
	if quedan > 0:
		Juego.decir("Queda uno." if quedan == 1 else "Quedan %d." % quedan, 2.0)
		return
	await get_tree().create_timer(0.8, false).timeout
	if Favores.actual != self:
		return
	Favores.acabar("tobias", ["Se ve el empedrado. Hacía años que no veía el empedrado.", "Barres como quien pelea, pero barres. Toma, y la escoba me la devuelves."] if _t < 150.0
		else ["Con calma, ¿eh? Así barría yo de joven. Bien hecho.", "Toma. Y la escoba me la devuelves."], 2, {"moneda": 8})


class Basura extends Interactivo:
	var faena: Barrer
	var cascote := false
	var premio := false
	var _van := 0
	var _dibujo: Node3D = Node3D.new()

	func _ready() -> void:
		accion = "Barrer"
		radio = 1.9
		add_child(_dibujo)
		var r := RandomNumberGenerator.new()
		r.seed = int(position.x * 71.0 + position.z * 13.0)
		var m := Malla.new()
		for i in 34: # hojas secas o trozos de piedra, amontonados
			var a := r.randf() * TAU
			var d := sqrt(r.randf()) * 0.75
			var tam := Vector3(r.randf_range(0.08, 0.2), r.randf_range(0.07, 0.15) if cascote else 0.02, r.randf_range(0.08, 0.16))
			var c := Vector3(cos(a) * d, (0.8 - d) * (0.34 if cascote else 0.24) * r.randf() + 0.05, sin(a) * d)
			m.caja(c - tam / 2, c + tam / 2, Vector2.ONE)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.52, 0.5) if cascote else Color(0.66, 0.42, 0.18)
		mat.roughness = 1.0
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(mat)
		_dibujo.add_child(mi)

	func entero() -> bool:
		return _van < Barrer.BARRIDAS

	func disponible(quien: Node3D) -> bool:
		return entero() and super(quien)

	func usar() -> void:
		Juego.heroe.faena.empezar(self, "escoba")

	func golpear(_con: String, hacia: Vector3) -> void:
		if not entero():
			return
		_van += 1
		var color := Color(0.6, 0.56, 0.52) if cascote else Color(0.62, 0.44, 0.24)
		Sonido.en("paso_tierra", global_position, 1.0)
		Efectos.polvo(global_position + Vector3.UP * 0.2, 9, 0.8, 0.6, 0.5, color)
		Efectos.grava(global_position + Vector3.UP * 0.2, 7, 2.4, color, 0.09)
		_dibujo.scale = Vector3.ONE * (1.0 - float(_van) / Barrer.BARRIDAS * 0.75)
		_dibujo.position += hacia * 0.12
		if _van >= Barrer.BARRIDAS:
			if premio:
				Botin.monedas(4, global_position + Vector3.UP * 0.4)
				Botin.soltar("esencia", global_position + Vector3.UP * 0.4)
			_dibujo.visible = false
			faena.barrido()
