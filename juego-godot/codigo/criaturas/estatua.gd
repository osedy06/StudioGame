class_name Estatua
extends Bicho
## Una estatua entre otras estatuas. Solo se mueve cuando no la miras; se la oye arrastrarse.
## De piedra no le entra la espada: queda abierta un momento después de golpear.


func _preparar() -> void:
	nombre = "Estatua"
	vida_maxima = 6.0
	pega = 3
	vida = vida_maxima
	radio = 0.55
	vestir("objetos/estatua", 2.5)


func dura() -> bool:
	return true


func despierta() -> bool:
	return viva() and estado in [&"acecha", &"alza", &"abierta"]


## Si el héroe se volviera solo hacia ella, no podría acercarse nunca.
func encarar() -> bool:
	return estado in [&"alza", &"abierta"]


func _la_miran() -> bool:
	var h := Juego.heroe
	return h.adelante().dot(-hacia_heroe()) > 0.2


func guardia(_desde: Vector3) -> StringName:
	return &"golpe" if estado == &"abierta" else &"bloqueo"


func calmarse() -> void:
	ir(&"quieto")


func _piensa(delta: float, d: float) -> void:
	match estado:
		&"quieto":
			if d < 6.0 and not _la_miran() and t > 0.6:
				ir(&"acecha")
			elif d > 14.0 and (global_position - casa).length() > 1.0: # vuelve a su sitio cuando nadie está cerca
				global_position = casa
				vida = vida_maxima
		&"acecha":
			if _la_miran():
				if t > 5.0 and d > 4.0:
					ir(&"quieto")
				return
			if d > 1.25:
				andar(hacia_heroe(), 4.4, delta)
				_ladeo = sin(paso_a * 14.0) * 0.06
				if fmod(paso_a, 0.32) < delta:
					Sonido.en("estatua_arrastra", global_position, 0.8)
					Efectos.grava(global_position, 2, 1.5, Color(0.55, 0.55, 0.62))
			else:
				Sonido.en("estatua_alza", global_position)
				ir(&"alza")
		&"alza":
			var k := minf(1.0, t / 0.55)
			_ancho = Vector2(1.0 - 0.06 * k, 1.0 + 0.12 * k)
			_corre.x = sin(t * 90.0) * 0.04 * k
			if t > 0.6:
				Sonido.en("impacto", global_position, 0.7)
				Efectos.polvo(global_position + hacia_heroe() * 0.8, 8, 0.6, 0.5)
				Juego.sacudir(0.18)
				tocar_heroe(1.9)
				ir(&"abierta")
		&"abierta":
			_ladeo = mira * 0.24 + sin(t * 20.0) * 0.02
			_ancho.y = 0.94
			_mat.set_shader_parameter(&"golpe", 0.35)
			if t > 1.7:
				ir(&"acecha")


func rechazada() -> void:
	super()
	ir(&"abierta")


func morir() -> void:
	Efectos.grava(global_position + Vector3.UP, 26, 6.0, Color(0.55, 0.55, 0.62))
	Sonido.en("derrumbe", global_position, 0.6)
	super()


func soltar() -> void:
	botin("esencia")
	botin("cristal" if Juego.azar.randf() < 0.5 else "hierro")
