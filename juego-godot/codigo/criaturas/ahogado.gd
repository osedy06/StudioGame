class_name Ahogado
extends Bicho
## No se le ve: se ve su reflejo. Anda bajo el agua y saca medio cuerpo para agarrar.
## Aviso: aquí se ve cómo se le vence. Solo se le puede herir fuera, tras fallar el agarrón.
## Desde la segunda vez manda también un reflejo que no es de nadie: el de verdad deja ondas, el otro no.

const Y := -0.35                       ## la superficie del pantano
var _reflejo: Reflejo
var _otro: Reflejo
var _veces := 0
var _sitio := Vector3.ZERO
var _onda := 0.0
var _luz: OmniLight3D
var _fuera := 0.0                      ## 0 bajo el agua, 1 de pie


func _preparar() -> void:
	nombre = "Ahogado"
	voz = "ahogado"
	vida_maxima = 7.0
	pega = 2
	vida = vida_maxima
	radio = 0.55
	correa = 12.0
	encarnar("morador")
	var tex: Texture2D = load("res://arte/criaturas/ahogado.png")
	_reflejo = Reflejo.nuevo(tex, 1.9, Y, 0.8)
	_otro = Reflejo.nuevo(tex, 1.9, Y, 0.8)
	add_child(_reflejo)
	add_child(_otro)
	_otro.visible = false


func _gesto() -> String:
	match estado:
		&"sale", &"pesa": return String(estado)
		&"baja": return "pesa"
	return "andar"


## Solo anda por donde hay agua: nunca pisa tierra.
func mover(paso: Vector3, _volando := false) -> bool:
	paso.y = 0.0
	if paso.length() < 0.0001:
		return true
	var p := global_position + paso
	var q := p + paso.normalized() * 0.5
	if not Juego.zona is ZonaMapa or Juego.zona.suelo(q.x, q.z) > Y or Juego.zona.agua_en(q.x, q.z) < -90.0:
		return false
	global_position = Vector3(p.x, Y - 0.1, p.z)
	return true


func despierta() -> bool:
	return super() and estado != &"ronda"


## Bajo el agua no se sabe dónde está hasta que el agua hierve.
func encarar() -> bool:
	return estado in [&"aviso", &"sale", &"pesa"]


func guardia(_desde: Vector3) -> StringName:
	return &"golpe" if estado in [&"sale", &"pesa"] else &"nada"


func leido() -> StringName: # si lo machacan, se deja caer al agua
	ir(&"baja")
	return &"nada"


func golpe_de_objeto(dano: float, desde: Vector3, pesado := true) -> void:
	if estado in [&"sale", &"pesa"]:
		super(dano, desde, pesado)


func _piensa(delta: float, d: float) -> void:
	var h := Juego.heroe
	match estado:
		&"quieto":
			_fuera = 0.0
			vagar(0.9, 3.0, delta)
			if d < nota(7.5):
				ir(&"acecha")
		&"vuelve":
			_fuera = move_toward(_fuera, 0.0, delta * 3.0)
			volver(1.8, delta)
		&"acecha":
			_fuera = move_toward(_fuera, 0.0, delta * 3.0)
			if d > 1.5:
				andar(hacia_heroe(), 2.5, delta)
			if t > 1.1 and d < 2.4:
				_sitio = h.global_position
				suena("sube")
				ir(&"aviso")
		&"aviso": # el agua hierve donde va a salir
			_onda = 0.0
			if fmod(t, 0.12) < delta:
				Efectos.chispas(Vector3(global_position.x, Y, global_position.z) + Vector3(Juego.uno_de(-0.4, 0.4), 0, Juego.uno_de(-0.4, 0.4)), 2, Color(0.55, 0.8, 0.75), 2.5)
			var cada := 3 if nivel < 2 else 2 # cada tercera vez se hace esperar; más adelante, una de cada dos
			if t > (0.7 if _veces % cada != cada - 1 else 1.15):
				_veces += 1
				Sonido.en("salpicar", global_position, 0.8)
				suena("agarra")
				Efectos.chispas(Vector3(global_position.x, Y + 0.3, global_position.z), 26, Color(0.5, 0.75, 0.7), 6.0)
				mirar(hacia_heroe())
				ir(&"sale")
				var r := tocar_heroe(2.1)
				if r == &"golpe":
					ir(&"baja")
		&"sale":
			_fuera = minf(1.0, t / 0.12)
			_corre.x = mira * 0.35 * maxf(0.0, 1.0 - t / 0.3)
			if t > 0.3:
				ir(&"pesa")
		&"pesa": # fuera del agua pesa mucho: aquí se le da
			_fuera = 1.0
			_ladeo = mira * 0.16 + sin(t * 5.0) * 0.05
			_ancho.y = 0.95 + sin(t * 9.0) * 0.03
			if t > 1.35:
				ir(&"baja")
		&"baja":
			_fuera = move_toward(_fuera, 0.0, delta * 4.0)
			if _fuera <= 0.0:
				# se aparta por debajo antes de volver
				var lado := hacia_heroe().rotated(Vector3.UP, 2.0 if _veces % 2 == 0 else -2.0)
				andar(lado, 3.0, delta)
			if t > 1.3:
				ir(&"acecha")


func rechazada() -> void:
	pass


## El héroe está más alto que él: el alcance se cuenta desde la superficie.
func tocar_heroe(alcance: float, fuerza := 1.0) -> StringName:
	var d := Juego.heroe.global_position - global_position
	if Vector2(d.x, d.z).length() > alcance or absf(d.y) > 1.4:
		return &"nada"
	return Juego.heroe.recibir_golpe(global_position, fuerza, pega)


func al_herir() -> void:
	_empuje = Vector3.ZERO


func _tras_dibujar(delta: float) -> void:
	cuerpo.visible = _fuera > 0.02 or not viva()
	cuerpo.position.y -= (1.0 - _fuera) * 2.1 if viva() else 0.0
	var bajo := (1.0 - _fuera * 0.75) if viva() else 0.0
	_reflejo.seguir(global_position, bajo)
	_reflejo.voltear(mira < 0.0)
	var visto := viva() and Partida.bandera("hallazgo_ojo") # con el flotador de vidrio, el agua no lo esconde
	if visto and not _luz:
		_luz = OmniLight3D.new()
		_luz.light_color = Color(0.4, 1.0, 0.85)
		_luz.omni_range = 3.2
		_luz.light_energy = 2.4
		_luz.position.y = 0.7
		add_child(_luz)
	if _luz:
		_luz.visible = visto
	var finge: bool = viva() and not visto and _veces >= 1 and estado in [&"acecha", &"aviso"] and is_instance_valid(Juego.heroe)
	if finge: # al otro lado del héroe, como en un espejo
		var h := Juego.heroe.global_position
		var p := h * 2.0 - global_position
		finge = Juego.zona.suelo(p.x, p.z) < Y
		_otro.seguir(p, 1.0)
		_otro.voltear(mira > 0.0)
	_otro.visible = finge
	_onda -= delta
	if viva() and _onda <= 0.0 and estado != &"quieto" and Juego.modo == Juego.Modo.JUGANDO:
		_onda = 0.5
		Efectos.chispas(Vector3(global_position.x, Y, global_position.z), 2, Color(0.45, 0.65, 0.6), 1.4)
