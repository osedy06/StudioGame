class_name Cangrejo
extends Bicho
## Cangrejo de cristal. Enterrado parece una veta más, pero a esta no se le puede picar.
## Aviso: aquí se ve cómo se le vence. Anda de lado y se gira despacio; el caparazón devuelve la espada y guarda
## cada golpe: al cuarto, los cristales brillan y estallan. Entonces queda pelado, pero si lo acosan se entierra.
## También se le hiere con la pinza clavada.

const AGUANTA := 4                 ## golpes en el caparazón antes de estallar

var rumbo := 0.0
var _lado := 1.0
var _guardados := 0
var _amago := false
var _dobla := false                ## no se le clava la pinza a la primera: la baja otra vez
var _cristal := 1.0                ## cuánto cristal lleva encima
var _brillo := 0.0


func _preparar() -> void:
	nombre = "Cangrejo de cristal"
	voz = "cangrejo"
	vida_maxima = 9.0
	pega = 2
	vida = vida_maxima
	radio = 0.8
	correa = 13.0
	encarnar("cangrejo", 1.1)
	rumbo = Juego.azar.randf() * TAU
	_mirar_rumbo()


func _gesto() -> String:
	match estado:
		&"quieto", &"entierra": return "enterrado"
		&"sale", &"recula", &"anda", &"vuelve": return "andar"
	return String(estado)


func _mirar_rumbo() -> void:
	mirar(Vector3(sin(rumbo), 0, cos(rumbo)))


## Va de lado: las patas siguen a lo que avanza, no a donde mira.
func _avance(paso: Vector3) -> float:
	if paso.length() > 0.001:
		cuerpo.rumbo_paso = paso.normalized().rotated(Vector3.UP, -rumbo)
	return paso.length()


func guardia(_desde: Vector3) -> StringName:
	match estado:
		&"clavada", &"pelado":
			return &"golpe"
		&"quieto":
			_salir()
		&"brilla", &"estalla", &"sale", &"entierra":
			pass
		_:
			_guardados += 1
			_brillo = 0.25 * _guardados
			if _guardados >= AGUANTA:
				_cargar()
	return &"bloqueo"


## El caparazón es de piedra; debajo, no.
func dura() -> bool:
	return not estado in [&"clavada", &"pelado"]


func leido() -> StringName: # pelado y acosado, se entierra y vuelve a salir con los cristales crecidos
	if estado == &"pelado":
		suena("cava")
		Efectos.grava(global_position, 14, 4.5)
		ir(&"entierra")
		return &"nada"
	ir(&"anda")
	return &"bloqueo"


func al_herir() -> void: # del tirón, saca la pinza
	if estado == &"clavada":
		_lado = -_lado
		ir(&"anda")


## Algo pesado le revienta los cristales antes de tiempo.
func golpe_de_objeto(dano: float, desde: Vector3, pesado := true) -> void:
	if not viva():
		return
	if estado == &"quieto":
		_salir()
	elif pesado and _cristal > 0.5 and estado != &"entierra":
		_romper()
		ir(&"pelado")
	elif estado in [&"clavada", &"pelado"]:
		super(dano, desde, pesado)


func _salir() -> void:
	var d := hacia_heroe()
	rumbo = atan2(d.x, d.z)
	suena("cava")
	Efectos.grava(global_position, 14, 4.5)
	Efectos.polvo(global_position, 8, 0.8, 0.6)
	ir(&"sale")


func _cargar() -> void:
	suena("vibra", 1.1)
	ir(&"brilla")


func _romper() -> void:
	_guardados = 0
	_cristal = 0.0
	suena("estalla", 1.2)
	var centro := global_position + Vector3.UP * 0.9
	Efectos.grava(centro, 34, 9.0, Color(0.55, 0.85, 1.0), 0.2)
	Efectos.destello(centro, Color(0.5, 0.8, 1.0), 6.0, 0.35)


func calmarse() -> void:
	_guardados = 0
	super()


func _piensa(delta: float, d: float) -> void:
	if estado != &"pelado":
		_cristal = move_toward(_cristal, 1.0, delta * 1.2)
	var quiere := atan2(hacia_heroe().x, hacia_heroe().z)
	var f := Vector3(sin(rumbo), 0, cos(rumbo))
	match estado:
		&"quieto":
			if d < nota(2.9):
				_salir()
		&"vuelve":
			volver(3.0, delta)
			rumbo = atan2(_frente.x, _frente.z)
		&"entierra":
			if t > 0.9:
				_salir()
		&"sale":
			if t > 0.55:
				ir(&"anda")
		&"anda":
			rumbo = rotate_toward(rumbo, quiere, 1.9 * delta)
			var dir := f.rotated(Vector3.UP, 1.57 * _lado) + hacia_heroe() * clampf((d - 1.7) * 0.9, -0.6, 1.6)
			if not mover(dir.normalized() * 3.3 * delta):
				_lado = -_lado
			if d < 2.3 and t > 0.8 and absf(angle_difference(rumbo, quiere)) < 0.45:
				_amago = Juego.azar.randf() < 0.3
				_dobla = nivel >= 2 and Juego.azar.randf() < 0.4
				suena("alza")
				ir(&"aviso")
			elif t > 2.2:
				_lado = -_lado
				t = 0.7
		&"aviso":
			rumbo = rotate_toward(rumbo, quiere, 0.8 * delta)
			if _amago and t > 0.4: # deja la pinza en alto, se corre a un lado y la baja
				_amago = false
				_lado = -_lado
				_empuje = f.rotated(Vector3.UP, 1.57 * _lado) * 11.0
				rumbo = quiere
				t = 0.15
			elif t > 0.62:
				_pinza(quiere)
		&"pinza":
			if t > 0.14:
				if _dobla:
					_dobla = false
					suena("alza", 1.2)
					ir(&"aviso")
					t = 0.2
				else:
					ir(&"clavada")
		&"clavada":
			if t > 1.25:
				Efectos.grava(global_position + f * 1.1, 6, 3.0)
				ir(&"anda")
		&"brilla":
			_brillo = 1.0 + t * 3.0
			_corre.x = sin(t * 90.0) * 0.03
			if t > 0.8:
				_romper()
				Juego.sacudir(0.4)
				tocar_heroe(2.9, 2.0)
				ir(&"estalla")
		&"estalla":
			if t > 0.3:
				ir(&"pelado")
		&"pelado": # sin cristales solo piensa en apartarse
			rumbo = rotate_toward(rumbo, quiere, 1.4 * delta)
			if d < 3.6:
				mover((f.rotated(Vector3.UP, 1.57 * _lado) - hacia_heroe() * 0.5).normalized() * 1.5 * delta)
			if t > 3.2:
				suena("crece")
				ir(&"anda")
	if estado != &"brilla":
		_brillo = move_toward(_brillo, 0.25 * _guardados, delta * 2.0)
	_mirar_rumbo()


func _pinza(quiere: float) -> void:
	rumbo = rotate_toward(rumbo, quiere, 0.35)
	_mirar_rumbo()
	var punta := global_position + _frente * 1.2
	suena("pinza")
	Efectos.grava(punta, 12, 5.0)
	Efectos.polvo(punta, 6, 0.6, 0.5)
	Juego.sacudir(0.2)
	ir(&"pinza")
	if absf(angle_difference(rumbo, quiere)) < 0.8:
		tocar_heroe(2.35, 1.0)


func rechazada() -> void: # la espada le aparta la pinza y se le clava igual
	_empuje = Vector3.ZERO


func _tras_dibujar(_delta: float) -> void:
	cuerpo.cristal = _cristal if viva() else 0.0
	_piel.set_shader_parameter(&"aura", Vector3(0.10, 0.30, 0.48) * _brillo)


func soltar() -> void:
	botin("cristal")
	botin("esencia")
