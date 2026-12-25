class_name Bicho
extends Criatura
## Base de las criaturas pequeñas: un dibujo que se estira, salta y se encoge. Cada una pelea a su manera en su archivo.
## Caminan pegadas al suelo, no se tiran por los barrancos ni entran al agua, y vuelven a su sitio si te alejas.

const REPITE := 0.95               ## dos golpes más seguidos que esto y ya te ha leído

## Estados en que está lanzando un golpe.
const ATAQUES := [&"aviso", &"carga", &"alza", &"tajo", &"pinza", &"pica", &"salta", &"abraza", &"sale", &"apunta", &"empuja", &"gira", &"cruza"]

var nivel := 0                     ## jefes vencidos: lo que ha aprendido (peligro.gd)
var regala := true                ## suelta algo al caer; en el patio de práctica, no
var pega := 1                     ## corazones que quita cada golpe suyo
var _vendida := 0.0               ## segundos que sigue abierta tras fallar contra la guardia
var voz := ""                     ## con qué nombre empiezan sus sonidos: voz_dolor, voz_muere...
var estado := &"quieto"
var t := 0.0
var casa := Vector3.ZERO
var aire := 0.0                    ## altura del salto
var mira := 1.0                    ## 1 = hacia la derecha de la pantalla
var correa := 17.0                 ## hasta dónde persigue
var duerme_lejos := 34.0           ## más lejos que esto del héroe, no se mueve
var paso_a := 0.0
var _dibujo := MeshInstance3D.new()
var _sombra: MeshInstance3D
var _mat := ShaderMaterial.new()
var _ancho := Vector2.ONE          ## estirón del dibujo
var _ladeo := 0.0
var _mueble := ""                  ## se disfraza de este objeto de Muebles
var _gira_mueble := 0.0
var _corre := Vector3.ZERO         ## desplazamiento del dibujo (temblores y amagos)
var _empuje := Vector3.ZERO
var _blanco := 0.0
var _seguidos := 0
var _ultimo := -9.0
var _reloj := 0.0
var _aparte := 0.0
var _aterriza := 0.0
var _alto := 1.0
var _voltea := false               ## el dibujo original mira a la izquierda
var _muere := 0.0
var _avisado := false
var cuerpo: CuerpoJefe             ## el cuerpo en 3D, si lo tiene; entonces el dibujo no se ve
var _piel: ShaderMaterial
var _tamano := 1.0
var _talla_ahora := 1.0            ## crece o mengua poco a poco hasta _tamano
var _blando := false               ## el estirón del dibujo también deforma el cuerpo en 3D
var _encarnado := ""
var _frente := Vector3.BACK        ## hacia dónde mira el cuerpo
var _antes := Vector3.INF
var _cuerpo_sombra: CuerpoJefe     ## solo se ve su sombra
var _tamano_sombra := 1.0


func _ready() -> void:
	collision_layer = Capas.CRIATURA
	collision_mask = Capas.SOLIDO | Capas.ROMPIBLE | Capas.LIMITE
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	peso_camara = 0.25
	alto_brazos = 2.0
	casa = global_position
	vida = vida_maxima
	var forma := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = minf(0.42, radio)
	cap.height = 1.0
	forma.shape = cap
	forma.position.y = 0.9
	add_child(forma)
	_mat.shader = load("res://sombreadores/figura.gdshader")
	_dibujo.material_override = _mat
	_dibujo.extra_cull_margin = 2.0
	add_child(_dibujo)
	if _crece():
		nivel = Peligro.nivel()
	_preparar()
	if nivel > 0 and vida_maxima >= 4.0 and vida_maxima < 50.0: # a las que caen de un tajo no les cambia nada
		vida_maxima *= 1.0 + Peligro.AGUANTE * nivel
		vida = vida_maxima


## ¿Se hace más difícil según avanza el jugador?
func _crece() -> bool:
	return true


func _preparar() -> void:
	pass


## Cambia el dibujo. alto en metros.
func vestir(que: String, alto: float, voltea := false) -> void:
	_descarnar()
	_poner(_dibujo, _mat, que, alto)
	_mueble = Muebles.de_dibujo(load("res://arte/%s.png" % que))
	if _mueble != "": # se disfraza de un objeto con volumen: tiene que ser idéntico
		_dibujo.mesh = Muebles.malla(_mueble)
	_dibujo.material_override = null if _mueble != "" else _mat
	_alto = alto
	_voltea = voltea


func _poner(m: MeshInstance3D, mat: ShaderMaterial, que: String, alto: float) -> void:
	var tex: Texture2D = load("res://arte/%s.png" % que)
	mat.set_shader_parameter(&"dibujo", tex)
	mat.set_shader_parameter(&"relieve", load("res://arte/%s_relieve.png" % que))
	var q := QuadMesh.new()
	q.size = Vector2(alto * tex.get_width() / tex.get_height(), alto * 1.12)
	q.center_offset = Vector3(0, q.size.y / 2 - 0.04, 0)
	m.mesh = q


## Le da un cuerpo en 3D en lugar del dibujo, o cambia el que tenía. tamano: 1 es el de la lámina.
func encarnar(que: String, tamano := 1.0) -> void:
	_tamano = tamano
	_alto = tamano
	if cuerpo and _encarnado == que:
		return
	_descarnar()
	_encarnado = que
	_talla_ahora = tamano
	cuerpo = load("res://escenas/criaturas/cuerpo_%s.tscn" % que).instantiate()
	add_child(cuerpo)
	cuerpo.scale = Vector3.ONE * tamano
	cuerpo.rotation.y = atan2(_frente.x, _frente.z)
	_piel = cuerpo.modelo.material.duplicate()  # cada uno se enciende por su cuenta al recibir un golpe
	cuerpo.malla.material_override = _piel
	_dibujo.visible = false
	Capas.separar_vivo(cuerpo, true)


func _descarnar() -> void:
	if cuerpo:
		cuerpo.queue_free()
		cuerpo = null
		_dibujo.visible = true


## Con cuerpo en 3D, la sombra puede ser la de otro.
func sombra_de_cuerpo(que: String, tamano: float) -> CuerpoJefe:
	if not _cuerpo_sombra:
		cuerpo.malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cuerpo_sombra = load("res://escenas/criaturas/cuerpo_%s.tscn" % que).instantiate()
		add_child(_cuerpo_sombra)
		_cuerpo_sombra.malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_tamano_sombra = tamano
	return _cuerpo_sombra


## Movimiento del cuerpo que toca en cada estado. Lo dice cada criatura.
func _gesto() -> String:
	return "reposo"


## La sombra puede ser la de otra criatura.
func sombra_de(que: String, alto: float) -> void:
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra = MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = _mat.shader
	_sombra.material_override = mat
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_poner(_sombra, mat, que, alto)
	add_child(_sombra)


# ---- Vida ------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if Juego.modo != Juego.Modo.JUGANDO and Juego.modo != Juego.Modo.FIN:
		return
	var h := Juego.heroe
	if not is_instance_valid(h):
		return
	var d := lejos()
	if d > duerme_lejos and not despierta():
		return
	_reloj += delta
	t += delta
	_aterriza = maxf(0.0, _aterriza - delta)
	if not viva():
		return
	_ancho = Vector2.ONE
	_ladeo = 0.0
	_corre = Vector3.ZERO
	if _empuje.length() > 0.2:
		mover(_empuje * delta)
		_empuje *= exp(-9.0 * delta)
	if despierta() and (global_position - casa).length() > correa and d > 7.0 or (despierta() and (not h.vivo or d > 20.0)):
		calmarse()
	if _vendida > 0.0:
		_vendida -= delta
		_ladeo = sin(_vendida * 40.0) * 0.05
		return
	_piensa(delta, d)


func atacando() -> bool:
	return estado in ATAQUES and _vendida <= 0.0


func descolocar(segundos: float) -> bool:
	_vendida = segundos
	return true


func _piensa(_delta: float, _d: float) -> void:
	pass


func calmarse() -> void:
	ir(&"vuelve")


func ir(a: StringName) -> void:
	estado = a
	t = 0.0
	if not _avisado and despierta():
		_avisado = true
		despertada.emit()


func despierta() -> bool:
	return viva() and not estado in [&"quieto", &"vaga", &"vuelve", &"huye"]


func lejos() -> float:
	var d := Juego.heroe.global_position - global_position
	return Vector2(d.x, d.z).length() + maxf(0.0, absf(d.y) - 0.8) * 3.0


## A qué distancia nota al héroe: en sigilo hay que acercarse más.
func nota(metros: float) -> float:
	return metros * Trajes.nota() * (Juego.heroe.ajustes.sigilo_nota if Juego.heroe.sigilo else 1.0)


func hacia_heroe() -> Vector3:
	var d := (Juego.heroe.global_position - global_position) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 0.01 else Vector3.BACK


func mirar(dir: Vector3) -> void:
	if dir.length() > 0.05:
		_frente = (dir * Vector3(1, 0, 1)).normalized()
	var lado := dir.dot(Vector3(cos(Juego.giro), 0, -sin(Juego.giro)))
	if absf(lado) > 0.05:
		mira = signf(lado)


## Avanza pegada al suelo. Devuelve falso si no pudo (barranco, agua, pared).
func mover(paso: Vector3, volando := false) -> bool:
	paso.y = 0.0
	if paso.length() < 0.0001:
		return true
	var y := global_position.y
	var punta := global_position + paso + paso.normalized() * 0.35
	var s := Juego.suelo_en(punta.x, punta.z, y + 1.5)
	var agua: float = Juego.zona.y_agua if Juego.zona is ZonaMapa else -99.0
	if s < agua or s < y - (2.8 if volando else 0.7) or s > y + 0.65:
		return false
	var c := move_and_collide(paso)
	if c:
		move_and_collide(c.get_remainder().slide((c.get_normal() * Vector3(1, 0, 1)).normalized()))
	global_position.y = Juego.suelo_en(global_position.x, global_position.z, y + 1.5)
	return c == null


func andar(dir: Vector3, rapidez: float, delta: float) -> bool:
	mirar(dir)
	paso_a += delta
	return mover(dir * rapidez * delta)


## Pasea cerca de casa.
var _meta := Vector3.INF
func vagar(rapidez: float, radio_paseo: float, delta: float) -> void:
	_aparte -= delta
	if _aparte <= 0.0:
		_aparte = Juego.uno_de(1.5, 4.0)
		var a := Juego.uno_de(0, TAU)
		_meta = casa + Vector3(sin(a), 0, cos(a)) * Juego.uno_de(0.3, 1.0) * radio_paseo
	var d := (_meta - global_position) * Vector3(1, 0, 1)
	if _meta != Vector3.INF and d.length() > 0.3 and not andar(d.normalized(), rapidez, delta):
		_meta = Vector3.INF


func volver(rapidez: float, delta: float) -> void:
	var d := (casa - global_position) * Vector3(1, 0, 1)
	if d.length() < 0.5 or t > 7.0:
		if t > 7.0: # se quedó atascada: aparece en casa cuando no la mira nadie
			global_position = casa
		vida = vida_maxima
		_avisado = false
		ir(&"quieto")
		return
	andar(d.normalized(), rapidez, delta)


## Toca al héroe si está a mano. Devuelve lo que contestó: golpe, esquiva, bloqueo o nada.
func tocar_heroe(alcance: float, fuerza := 1.0) -> StringName:
	var d := Juego.heroe.global_position - global_position
	if Vector2(d.x, d.z).length() > alcance or absf(d.y - aire) > 1.4:
		return &"nada"
	var r := Juego.heroe.recibir_golpe(global_position, fuerza, pega)
	if r == &"bloqueo":
		rechazada()
	return r


## El héroe paró el golpe con la espada: cada criatura lo encaja a su modo.
func rechazada() -> void:
	_empuje = -hacia_heroe() * 6.0


## Un sonido suyo, desde donde está: se oye de qué lado y a qué distancia.
func suena(que: String, fuerza := 1.0) -> void:
	if voz != "":
		Sonido.en(voz + "_" + que, global_position + Vector3.UP * (0.6 + aire), fuerza)


# ---- Golpes ----------------------------------------------------------------------------------------

## ¿Puede entrar ahora un golpe? &"golpe", &"bloqueo" o &"nada" (fuera de alcance).
func guardia(_desde: Vector3) -> StringName:
	return &"golpe" if aire < 0.5 else &"nada"


## Le han dado dos golpes iguales seguidos. Puede cambiar el resultado.
func leido() -> StringName:
	return &"golpe"


func recibir_espada(dano: float, desde: Vector3) -> StringName:
	if _vendida > 0.0: # descolocada, no hay guardia que valga
		_vendida = minf(_vendida, 0.25)
		herir(dano, desde)
		return &"golpe"
	var g := guardia(desde)
	if g != &"golpe":
		return g
	_seguidos = _seguidos + 1 if _reloj - _ultimo < REPITE else 1
	_ultimo = _reloj
	if _seguidos >= 3:
		_seguidos = 0
		g = leido()
		if g != &"golpe":
			return g
	herir(dano, desde)
	return &"golpe"


func golpe_de_objeto(_dano: float, desde: Vector3, pesado := true) -> void:
	if viva():
		herir(3.0 if pesado else 1.0, desde)


func herir(dano: float, desde: Vector3) -> void:
	vida -= dano
	_blanco = 0.14
	var d := (global_position - desde) * Vector3(1, 0, 1)
	_empuje = d.normalized() * 5.0
	vida_cambiada.emit(maxf(0.0, vida / vida_maxima))
	if vida <= 0.0:
		morir()
	else:
		suena("dolor", 0.8)
		al_herir()


func al_herir() -> void:
	pass


func morir() -> void:
	vida = 0.0
	t = 0.0
	_muere = 0.001
	suena("muere")
	collision_layer = 0
	Efectos.polvo(global_position, 9, 0.6, 0.6)
	derrotada.emit(self)
	if regala:
		soltar()
		Botin.monedas(Recursos.monedas_de(vida_maxima), global_position)


func soltar() -> void:
	botin("esencia")


func botin(clase: String) -> void:
	Botin.soltar(clase, global_position)


func salto_polvo() -> void:
	_aterriza = 0.16
	Efectos.polvo(global_position, 3, 0.4, 0.35)


# ---- Dibujo ----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if Juego.modo == Juego.Modo.PAUSA:
		return
	_blanco = maxf(0.0, _blanco - delta)
	if cuerpo:
		_mover_cuerpo(delta)
		_tras_dibujar(delta)
		return
	if _mueble != "":
		_dibujo.set_instance_shader_parameter(&"golpe", _blanco * 9.0)
		_gira_mueble = lerp_angle(_gira_mueble, atan2(_frente.x, _frente.z) if despierta() else 0.0, 1.0 - exp(-9.0 * delta))
	_mat.set_shader_parameter(&"golpe", _blanco * 9.0)
	var sx := _ancho.x
	var sy := _ancho.y
	if _aterriza > 0.0:
		var k := _aterriza / 0.16
		sx += 0.3 * k
		sy -= 0.28 * k
	if _blanco > 0.0:
		sx += 0.14
		sy -= 0.12
	if _muere > 0.0:
		_muere += delta
		_ladeo = clampf(_muere * 5.0, 0.0, 1.5) * mira
		sy *= clampf(1.6 - _muere * 1.6, 0.02, 1.0)
		if _muere > 0.95:
			queue_free()
	var flip := mira * (-1.0 if _voltea else 1.0)
	var b := Basis(Vector3.BACK, -_ladeo) * Basis.from_scale(Vector3(maxf(0.05, sx) * flip, maxf(0.05, sy), 1))
	var p := Basis(Vector3.UP, Juego.giro) * _corre + Vector3.UP * aire
	if _mueble != "":
		var s := Muebles.escala(_mueble, _alto)
		b = Basis(Vector3.UP, _gira_mueble) * Basis(Vector3.RIGHT, absf(_ladeo)) * Basis.from_scale(Vector3(maxf(0.05, sx), maxf(0.05, sy), maxf(0.05, sx)) * s)
	_dibujo.transform = Transform3D(b, p)
	if _sombra:
		_sombra.transform = _dibujo.transform
	_tras_dibujar(delta)


func _tras_dibujar(_delta: float) -> void:
	pass


## Cuánto cuenta para los pies lo que se ha movido.
func _avance(paso: Vector3) -> float:
	return paso.dot(_frente)


## Lleva el cuerpo en 3D: gesto según el estado, giro hacia donde mira y pies al ritmo de lo que avanza.
func _mover_cuerpo(delta: float) -> void:
	_piel.set_shader_parameter(&"golpe", _blanco * 5.0)
	var nuevo := _antes == Vector3.INF
	var paso := Vector3.ZERO if nuevo else global_position - _antes
	_antes = global_position
	if _muere > 0.0:
		_muere += delta
		if _muere > 1.25:
			queue_free()
	elif not nuevo and (not is_instance_valid(Juego.heroe) or lejos() > duerme_lejos and not despierta()):
		return
	var ahora := cuerpo.rotation.y
	cuerpo.rotation.y = lerp_angle(ahora, atan2(_frente.x, _frente.z), 1.0 - exp(-14.0 * delta))
	var encoge := clampf((1.25 - _muere) / 0.35, 0.02, 1.0)
	var k := _aterriza / 0.16
	_talla_ahora = lerpf(_talla_ahora, _tamano, 1.0 - exp(-9.0 * delta))
	var talla := _talla_ahora * (encoge if _muere > 0.0 else 1.0)
	var estira := Vector2(1.0 + 0.1 * k, 1.0 - 0.14 * k)
	if _blando:
		estira = (_ancho + Vector2(0.3, -0.28) * k + (Vector2(0.14, -0.12) if _blanco > 0.0 else Vector2.ZERO)).max(Vector2(0.05, 0.05))
	cuerpo.scale = Vector3(estira.x, estira.y, estira.x) * talla
	cuerpo.position = _frente * _corre.x * mira + Vector3.UP * aire
	var rapidez := _avance(paso) / maxf(delta, 0.001) / _tamano
	for c: CuerpoJefe in [cuerpo, _cuerpo_sombra]:
		if not c:
			continue
		var g := _gesto() if viva() else "derrota"
		if c.movimiento != g:
			c.reproducir(g)
		c.t = t                    # así los gestos van clavados con la pelea
		c.velocidad = lerpf(c.velocidad, clampf(rapidez, -12.0, 12.0), 1.0 - exp(-12.0 * delta))
		c.seguir(delta)
	if _cuerpo_sombra:
		_cuerpo_sombra.transform = cuerpo.transform
		_cuerpo_sombra.scale = Vector3.ONE * _tamano_sombra * encoge


## Copia tenue que queda atrás en una carga.
func estela(delta: float) -> void:
	_aparte -= delta
	if _aparte > 0.0:
		return
	_aparte = 0.05
	if cuerpo: # en 3D basta el polvo que levanta
		_aparte = 0.09
		Efectos.polvo(global_position + Vector3.UP * aire, 2, 0.3, 0.3)
		return
	var m := MeshInstance3D.new()
	m.mesh = _dibujo.mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _mat.get_shader_parameter(&"dibujo")
	mat.albedo_color = Color(0.7, 0.55, 0.8, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	Juego.zona.add_child(m)
	m.global_transform = Transform3D(Basis(Vector3.UP, Juego.giro) * _dibujo.basis, _dibujo.global_position)
	var tw := m.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tw.tween_callback(m.queue_free)


func reponer() -> void:
	pass
