class_name Sudario
extends Bicho
## Tela que flota sin nadie dentro.
## Aviso: aquí se ve cómo se le vence. La espada atraviesa la tela y él aprovecha para pasar a tu espalda.
## Solo tiene cuerpo cuando abre las mangas para abrazar: hay que darle de frente, justo entonces, y de un tajo solo:
## el aire del tajo anterior aparta la tela.

const CALMA := 0.8                 ## segundos sin espadazos para que la tela vuelva a caer

var _amago := false
var _veces := 0
var _dura := 0.75                  ## cuánto avisa esta vez
var _espera := 1.2
var _lado := 1.0
var _tajo := -9.0
var _cruza := Vector3.ZERO


func _preparar() -> void:
	nombre = "Sudario"
	vida_maxima = 5.0
	vida = vida_maxima
	radio = 0.6
	correa = 15.0
	encarnar("sudario", 1.05)


func _gesto() -> String:
	match estado:
		&"quieto": return "reposo"
		&"aviso", &"abraza", &"encoge": return String(estado)
		&"abierto": return "aviso"
	return "desliza"


func _con_cuerpo() -> bool:
	return estado in [&"aviso", &"abraza", &"abierto"]


func guardia(desde: Vector3) -> StringName:
	var d := desde - global_position
	var revuelta := _reloj - _tajo < CALMA
	_tajo = _reloj
	if revuelta:
		Efectos.polvo(global_position + Vector3.UP * 0.8, 3, 0.5, 0.35, 0.4, Color(0.62, 0.62, 0.72))
		return &"nada"
	if _con_cuerpo() and absf(angle_difference(atan2(_frente.x, _frente.z), atan2(d.x, d.z))) < 1.4:
		return &"golpe"
	if estado in [&"quieto", &"flota", &"vuelve"]:
		_pasar()
	return &"nada"


## La espada no encuentra nada: cruza a través del héroe y abraza por la espalda.
func _pasar() -> void:
	Sonido.tocar("esquiva", 0.5)
	Efectos.polvo(global_position + Vector3.UP * 0.8, 6, 0.6, 0.5, 0.6, Color(0.62, 0.62, 0.72))
	_cruza = hacia_heroe() * (lejos() + 1.6) / 0.34
	ir(&"cruza")


func golpe_de_objeto(dano: float, desde: Vector3, pesado := true) -> void:
	if _con_cuerpo():
		super(dano, desde, pesado)


func al_herir() -> void:
	Sonido.tocar("reina_aire", 0.5)
	ir(&"encoge")


func rechazada() -> void:
	super()
	ir(&"abierto")


func calmarse() -> void:
	cuerpo.visible = true
	super()


func _avisar(dura: float) -> void:
	_dura = dura
	_veces += 1
	_amago = _veces % 3 == 0       # a la tercera, engaña
	Sonido.tocar("reina_aire", 0.6)
	ir(&"aviso")


func _esfumarse() -> void:
	Sonido.tocar("llama_apaga", 0.5)
	Efectos.polvo(global_position + Vector3.UP * 0.8, 14, 0.8, 0.8, 1.6, Color(0.5, 0.5, 0.62))
	ir(&"humo")


## Aparece a un lado o detrás del héroe, donde se pueda estar.
func _aparecer() -> void:
	var h := Juego.heroe
	var mirada := Vector3(sin(h.rumbo), 0, cos(h.rumbo))
	for a: float in [PI, 2.1 * _lado, -2.1 * _lado, 1.2 * _lado, -1.2 * _lado]:
		var dir := mirada.rotated(Vector3.UP, a)
		var ojos := h.global_position + Vector3.UP * 0.9
		var choca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojos, ojos + dir * 3.4, collision_mask))
		var p := h.global_position + dir * 2.8
		var y := Juego.suelo_en(p.x, p.z, h.global_position.y + 1.5)
		if choca.is_empty() and absf(y - h.global_position.y) < 0.6:
			global_position = Vector3(p.x, y, p.z)
			break
	_antes = global_position
	mirar(hacia_heroe())
	cuerpo.rotation.y = atan2(_frente.x, _frente.z)
	Efectos.polvo(global_position + Vector3.UP * 0.8, 8, 0.6, 0.6, 1.2, Color(0.5, 0.5, 0.62))


func _piensa(delta: float, d: float) -> void:
	match estado:
		&"quieto":
			if d < nota(5.5):
				Sonido.tocar("reina_aire", 0.4)
				ir(&"flota")
		&"vuelve":
			volver(2.4, delta)
		&"flota":
			var dir := hacia_heroe()
			if d < 1.9:
				dir = dir.rotated(Vector3.UP, 1.5 * _lado)
			var fue := mover(dir * (2.1 if d > 1.9 else 1.0) * delta, true)
			if not fue:
				_lado = -_lado
			mirar(hacia_heroe())
			if d < 2.5 and t > _espera:
				_espera = Juego.uno_de(0.7, 1.7)
				_lado = -_lado
				_avisar(0.75)
		&"cruza": # atraviesa al héroe: de tela a tela
			var paso := _cruza * delta
			if t < 0.34 and test_move(global_transform, paso) == false:
				global_position += paso
				global_position.y = Juego.suelo_en(global_position.x, global_position.z, global_position.y + 1.5)
			mirar(_cruza if t < 0.3 else hacia_heroe())
			if t > 0.42:
				_avisar(0.5)
		&"aviso":
			mirar(hacia_heroe())
			if _amago and t > _dura * 0.6:
				_amago = false
				_esfumarse()
			elif t > _dura:
				Sonido.tocar("esquiva", 0.7)
				ir(&"abraza")
				mover(hacia_heroe() * minf(0.8, maxf(0.0, d - 0.9)), true)
				tocar_heroe(1.75)
		&"abraza":
			if t > 0.45:
				ir(&"flota")
		&"abierto":
			if t > 1.0:
				ir(&"flota")
		&"encoge":
			if t > 0.4:
				_esfumarse()
		&"humo":
			if t > 0.8:
				_aparecer()
				if _veces % 2 == 0:
					_avisar(0.6)
				else:
					ir(&"flota")


func _tras_dibujar(_delta: float) -> void:
	cuerpo.visible = estado != &"humo" or not viva()


func soltar() -> void:
	botin("esencia")
	botin("esencia")
