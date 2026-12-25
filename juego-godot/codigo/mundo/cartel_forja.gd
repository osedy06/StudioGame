class_name CartelForja
extends MeshInstance3D
## El letrero de la herrería: un yunque y un martillo, colgado de un brazo de hierro. El punto del nodo es donde se clava.


func _ready() -> void:
	var o := Carpintero.new()
	o.de(Muebles.HIERRO, Carpintero.METAL).viga(Vector3(0, 0.66, 0), Vector3(1.25, 0.66, 0), 0.05, 0.05)
	o.viga(Vector3(0, 0.24, 0), Vector3(0.55, 0.64, 0), 0.035, 0.035)
	for x: float in [0.5, 1.1]:
		o.viga(Vector3(x, 0.64, 0), Vector3(x, 0.44, 0), 0.02, 0.02)
	o.t = Transform3D(Basis(), Vector3(0.8, 0, 0))
	o.de(Muebles.TABLA, Carpintero.MADERA).recorte(PackedVector2Array([Vector2(-0.46, -0.36), Vector2(-0.3, -0.46), Vector2(0.3, -0.46), Vector2(0.46, -0.36), Vector2(0.46, 0.44), Vector2(-0.46, 0.44)]), -0.035, 0.035)
	for l: float in [-1.0, 1.0]:
		o.de(Color("2c2a33"), Carpintero.METAL).recorte(PackedVector2Array([Vector2(-0.18, -0.34), Vector2(0.18, -0.34), Vector2(0.08, -0.22), Vector2(0.1, -0.12), Vector2(0.34, -0.02), Vector2(0.34, 0.04), Vector2(-0.24, 0.04), Vector2(-0.24, -0.08), Vector2(-0.08, -0.14), Vector2(-0.08, -0.22)]), l * 0.045 - 0.01, l * 0.045 + 0.01)
		o.de(Muebles.ORO, Carpintero.METAL).viga(Vector3(-0.2, 0.12, l * 0.045), Vector3(0.12, 0.3, l * 0.045), 0.05, 0.02)
		o.viga(Vector3(0.05, 0.37, l * 0.045), Vector3(0.17, 0.17, l * 0.045), 0.13, 0.02)
	o.t = Transform3D.IDENTITY
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/mueble.gdshader")
	mesh = o.terminar(m)
