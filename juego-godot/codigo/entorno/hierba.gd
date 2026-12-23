@tool
extends MultiMeshInstance3D
## Planta briznas de hierba donde el plano de la zona es verde. Cambia "cuantas" para más o menos.

@export var plano: Texture2D
@export var origen := Vector2(-22, -21)
@export var tamano := Vector2(44, 38)
@export var cuantas := 5200
@export var alturas: Array[Vector4] = []  ## x0, z0, x1, z1 de cada terraza...
@export var alto_terraza: PackedFloat32Array = []  ## ...y su altura


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(-0.09, 0, 0), Vector3(-0.12, 0.34, 0), Vector3(0.02, 0, 0), Vector3(-0.03, 0, 0), Vector3(0.02, 0.46, 0), Vector3(0.06, 0, 0), Vector3(0.03, 0, 0), Vector3(0.15, 0.3, 0), Vector3(0.12, 0, 0)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.mesh.surface_set_material(0, load("res://materiales/hierba.tres"))
	var img := plano.get_image()
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var sitios: Array[Vector3] = []
	for i in cuantas * 6:
		if sitios.size() >= cuantas:
			break
		var p := Vector2(azar.randf(), azar.randf())
		var c := img.get_pixelv(Vector2i(p * Vector2(img.get_size())))
		var w := origen + p * tamano
		if c.g > 0.3 and c.r < 0.5 and sin(w.x * 1.3) + cos(w.y * 1.7 + w.x) + azar.randf_range(-1, 1.6) > 0.0:
			sitios.append(Vector3(w.x, _altura(w), w.y))
	mm.instance_count = sitios.size()
	var tonos := [Color(0.11, 0.29, 0.04), Color(0.17, 0.40, 0.05), Color(0.07, 0.22, 0.03), Color(0.28, 0.53, 0.08)]
	for i in sitios.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, azar.randf_range(-0.5, 0.7)).scaled(Vector3.ONE * azar.randf_range(0.7, 1.35)), sitios[i]))
		mm.set_instance_color(i, tonos[i % 4])
	multimesh = mm
	cast_shadow = SHADOW_CASTING_SETTING_OFF


func _altura(w: Vector2) -> float:
	for i in alturas.size():
		var a := alturas[i]
		if w.x >= a.x and w.y >= a.y and w.x <= a.z and w.y <= a.w:
			return alto_terraza[i]
	return 0.0
