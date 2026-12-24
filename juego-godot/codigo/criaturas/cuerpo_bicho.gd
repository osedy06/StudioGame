class_name CuerpoBicho
extends CuerpoJefe
## Base del cuerpo en 3D de los monstruos comunes. Cada uno dice cuánto avanza en un paso y cómo se pone en cada gesto.

const NADA := Vector3.ZERO

var ciclo := 1.0                 ## metros que avanza en una vuelta entera del paso


## Los pies van con lo que de verdad avanza, para que no patinen.
func seguir(delta: float) -> void:
	fase = fposmod(fase + velocidad * delta / ciclo, 1.0)
	super(delta)


## Dónde está un pie en el punto u del paso: [sitio, inclinación]. apoyo: parte del paso que está en el suelo.
static func pisada(u: float, apoyo: float, zancada: float, alto: float) -> Array:
	u = fposmod(u, 1.0)
	if u < apoyo:
		var k := u / apoyo
		return [Vector3(0, 0, lerpf(zancada, -zancada, k)), maxf(0.0, k - 0.72) * 1.5]
	var j := (u - apoyo) / (1.0 - apoyo)
	return [Vector3(0, sin(j * PI) * alto, lerpf(-zancada, zancada, smoothstep(0.0, 1.0, j))), lerpf(0.45, -0.15, j)]


## Pone un objeto que se lleva en la mano mirando hacia donde se le diga, visto desde el cuerpo.
func _llevar(hueso: String, frente: Vector3, arriba: Vector3) -> void:
	var z := frente.normalized()
	var x := arriba.cross(z)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT.slide(z).normalized()
	var i: int = _id[hueso]
	_g[i] = Transform3D(_girar(pose[RAIZ_R]) * Basis(x, z.cross(x), z), _g[modelo.padres[i]] * _resto(i))
