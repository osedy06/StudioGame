class_name CuerpoVecino
extends CuerpoHeroe
## El cuerpo en 3D de un vecino. Usa los mismos huesos y la misma forma de andar que el héroe, con su propia manera de estar.

## Cómo está cada uno: manos (desde el hombro, en largos de brazo), hacia dónde cuelga lo que lleva, y cuánto se encorva.
const MANERAS := {
	"bruno": {"d": Vector3(-0.34, -0.80, 0.30), "i": Vector3(0.30, -0.52, 0.42), "cosa": Vector3(-0.15, -0.55, 0.75), "encorva": 0.02, "lleva": 0.75},
	"marta": {"d": Vector3(-0.12, -0.42, 0.62), "i": Vector3(0.30, -0.50, 0.12), "cosa": Vector3(0, -1, 0.02), "encorva": 0.0, "lleva": 1.0},
	"nico": {"d": Vector3(-0.22, -0.52, 0.52), "i": Vector3(0.26, -0.84, 0.16), "cosa": Vector3(-0.22, 0.86, 0.34), "encorva": 0.05, "lleva": 1.0},
	"emi": {"d": Vector3(0.10, -0.60, 0.44), "i": Vector3(-0.10, -0.58, 0.46), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.10, "lleva": 0.0},
	"lia": {"d": Vector3(-0.42, -0.42, 0.62), "i": Vector3(0.34, -0.84, 0.10), "cosa": Vector3(0, -1, 0.01), "encorva": 0.0, "lleva": 1.0},
	"tobias": {"d": Vector3(-0.10, -0.58, 0.60), "i": Vector3(0.06, -0.26, 0.58), "cosa": Vector3(-0.14, -0.94, 0.16), "encorva": 0.24, "lleva": 0.9},
	"rosa": {"d": Vector3(-0.10, -0.62, 0.44), "i": Vector3(0.34, -0.60, 0.14), "cosa": Vector3(0, -1, 0.02), "encorva": 0.08, "lleva": 1.0},
	"ines": {"d": Vector3(0.06, -0.64, 0.34), "i": Vector3(-0.06, -0.62, 0.36), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.02, "lleva": 0.0},
	"tomas": {"d": Vector3(-0.42, -0.44, 0.36), "i": Vector3(0.28, -0.88, 0.08), "cosa": Vector3(-0.04, 1.0, 0.04), "encorva": 0.0, "lleva": 1.0},
	"ubalda": {"d": Vector3(0.06, -0.64, 0.34), "i": Vector3(-0.06, -0.62, 0.36), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.0, "lleva": 0.0},
	"cosme": {"d": Vector3(-0.22, -0.52, 0.52), "i": Vector3(0.26, -0.84, 0.16), "cosa": Vector3(-0.22, 0.86, 0.34), "encorva": 0.04, "lleva": 1.0},
	"vera": {"d": Vector3(-0.42, -0.42, 0.62), "i": Vector3(0.34, -0.84, 0.10), "cosa": Vector3(0, -1, 0.01), "encorva": 0.0, "lleva": 1.0},
	"fermin": {"d": Vector3(-0.42, -0.44, 0.36), "i": Vector3(0.28, -0.88, 0.08), "cosa": Vector3(-0.04, -1.0, 0.04), "encorva": 0.12, "lleva": 1.0},
	"capa": {"d": Vector3(-0.22, -0.90, 0.10), "i": Vector3(0.22, -0.90, 0.10), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.06, "lleva": 0.0},
	# los viajeros, con las manos vacías
	"herborista": {"d": Vector3(-0.28, -0.88, 0.14), "i": Vector3(0.16, -0.62, 0.40), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.0, "lleva": 0.0},
	"peregrina": {"d": Vector3(0.06, -0.66, 0.36), "i": Vector3(-0.06, -0.64, 0.38), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.10, "lleva": 0.0},
	"rastreadora": {"d": Vector3(-0.34, -0.70, 0.10), "i": Vector3(0.28, -0.88, 0.10), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.02, "lleva": 0.0},
	"bardo": {"d": Vector3(-0.30, -0.50, 0.46), "i": Vector3(0.26, -0.86, 0.14), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.0, "lleva": 0.0},
	"forastero": {"d": Vector3(-0.36, -0.86, 0.14), "i": Vector3(0.36, -0.86, 0.14), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.03, "lleva": 0.0},
	"mensajero": {"d": Vector3(-0.24, -0.88, 0.14), "i": Vector3(0.10, -0.50, 0.42), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.0, "lleva": 0.0},
	"mercader": {"d": Vector3(-0.10, -0.56, 0.46), "i": Vector3(0.14, -0.54, 0.46), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": 0.03, "lleva": 0.0},
	"enviado": {"d": Vector3(-0.20, -0.88, 0.24), "i": Vector3(0.20, -0.88, 0.24), "cosa": Vector3(-0.3, -0.6, 0.7), "encorva": -0.02, "lleva": 0.0},
}

## Medidas del modelo (modelar_vecinos.py) para poner la cara dibujada en su sitio: alto, cuello y tamaño de la cabeza.
const CABEZAS := {"bruno": [1.90, 1.52, 0.98], "marta": [1.70, 1.52, 1.04], "nico": [1.78, 1.52, 0.98], "emi": [1.72, 1.52, 1.02], "lia": [1.27, 1.355, 1.30],
	"tobias": [1.74, 1.52, 1.0], "rosa": [1.64, 1.52, 1.12], "ines": [1.62, 1.52, 1.12], "tomas": [1.86, 1.52, 1.08], "ubalda": [1.76, 1.52, 1.04],
	"cosme": [1.80, 1.52, 0.98], "vera": [1.30, 1.355, 1.30], "fermin": [1.70, 1.52, 1.08]}

var velocidad := 0.0         ## a cuánto anda; con cero, se queda en su sitio
var mira := 0.0              ## giro de la cabeza hacia quien se acerca
var martilla := false        ## da tandas de martillazos en el yunque y descansa
var martillazo := false      ## acaba de caer uno; lo apaga quien lo mira
var _tanda := 0.0
var _m := {}
var _mira := 0.0
var _saluda := 0.0           ## segundos que le quedan de levantar la mano
var _susto := 0.0


static func nuevo(quien: String) -> CuerpoVecino:
	var c := CuerpoVecino.new()
	c._m = MANERAS[quien]
	var base := "res://modelos/vecinos/" + quien
	c.malla = MeshInstance3D.new()
	c.malla.mesh = load(base + ".res")
	c.malla.skin = load(base + "_piel.res")
	c.malla.material_override = load(base + ".tres")
	var cara := "res://arte/caras/%s.png" % quien
	if CABEZAS.has(quien) and ResourceLoader.exists(cara):
		var h: Array = CABEZAS[quien]
		var k: float = h[0] / 1.85
		c.malla.material_override.set_shader_parameter(&"cara", load(cara))
		c.malla.material_override.set_shader_parameter(&"cara_sitio", Vector3(h[1] * k, h[2] * k, 1.0))
	c.malla.extra_cull_margin = 0.5
	c.malla.layers = Capas.DIBUJO_VIVO
	c.add_child(c.malla)
	c._t = randf() * 20.0
	return c


func saludar() -> void:
	_saluda = 1.5


func asustar() -> void:
	_susto = 0.9


func _quieto() -> PackedVector3Array:
	var p := super()
	var r := sin(_t * 1.7)
	p[MANO_D] = _m.d + Vector3(0, r * 0.012, 0)
	p[MANO_I] = _m.i + Vector3(0, r * 0.012, 0)
	p[HOJA] = _m.cosa
	p[PECHO_R] = Vector3(_m.encorva + r * 0.015, sin(_t * 0.5) * 0.05, 0)
	p[CABEZA_R] = Vector3(-_m.encorva * 0.8, _mira if absf(_mira) > 0.02 else sin(_t * 0.43) * 0.22, 0)
	if _m.encorva > 0.2 and velocidad == 0.0: # barre
		var b := sin(_t * 2.6)
		p[MANO_D] += Vector3(b * 0.16, 0, 0.05)
		p[MANO_I] += Vector3(b * 0.05, 0, 0)
		p[HOJA] = Vector3(-0.14 + b * 0.30, -0.9, 0.25)
		p[PECHO_R].y = b * 0.12
	if _saluda > 0.0 and velocidad < 0.06: # la mano libre es la izquierda
		p[MANO_I] = Vector3(0.52, 0.30 + r * 0.02, 0.34) + Vector3(sin(_saluda * 15.0) * 0.14, 0, 0)
		p[CABEZA_R].x -= 0.08
	if _susto > 0.0:
		var k := minf(1.0, _susto * 3.0)
		p[MANO_I] = p[MANO_I].lerp(Vector3(0.20, 0.02, 0.62), k)
		p[PECHO_R].x -= 0.28 * k
	return p


## Tres golpes y una pausa larga: que se oiga al herrero, no un repique sin fin.
func _martillar(p: PackedVector3Array, delta: float) -> void:
	var antes := _tanda
	_tanda = fposmod(_tanda + delta, 8.5)
	if _tanda > 3.0:
		return
	var k := fmod(_tanda, 1.0)
	if fmod(antes, 1.0) < 0.62 and k >= 0.62:
		martillazo = true
	var sube := smoothstep(0.0, 0.42, k) * (1.0 - smoothstep(0.5, 0.62, k))
	p[MANO_D] = Vector3(-0.10, -0.60, 0.62).lerp(Vector3(-0.34, 0.18, 0.40), sube)
	p[HOJA] = Vector3(0.12, -0.32, 0.94).lerp(Vector3(-0.1, 0.95, -0.2), sube)
	p[MANO_I] = Vector3(0.10, -0.62, 0.58)
	p[PECHO_R] = Vector3(0.22 - sube * 0.2, sube * -0.12, 0)
	p[CABEZA_R] = Vector3(0.12, 0, 0)


func seguir(delta: float) -> void:
	_t += delta
	_saluda -= delta
	_susto -= delta
	_mira = lerpf(_mira, mira, 1.0 - exp(-5.0 * delta))
	var quiere := _quieto()
	if martilla:
		_martillar(quiere, delta)
	if velocidad > 0.05:
		var corre := clampf((velocidad - 2.0) / 2.5, 0.0, 1.0)
		fase = fposmod(fase + velocidad * delta / (2.0 * lerpf(0.48, 0.64, corre) * _pierna * minf(1.0, 0.45 + velocidad * 0.3) / lerpf(0.6, 0.36, corre)), 1.0)
		var anda := _marcha(corre)
		var corto := minf(1.0, 0.45 + velocidad * 0.3)
		for i in [PIE_D, PIE_I]: # a paso lento, zancada corta
			anda[i].z *= corto
			anda[i].y *= corto
		anda[MANO_D] = anda[MANO_D].lerp(quiere[MANO_D], _m.lleva)
		anda[HOJA] = quiere[HOJA] if _m.lleva > 0.0 else anda[HOJA]
		anda[PECHO_R].x += _m.encorva
		anda[CABEZA_R].x -= _m.encorva * 0.8
		quiere = anda
	for i in TOTAL:
		pose[i] = pose[i].lerp(quiere[i], 1.0 - exp((-22.0 if martilla else -11.0) * delta))
	_doblar(delta, null)
