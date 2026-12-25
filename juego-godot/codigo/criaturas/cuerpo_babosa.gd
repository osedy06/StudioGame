class_name CuerpoBabosa
extends CuerpoBicho
## Gelatina: la cúpula se queda atrás al moverse y tarda en asentarse. El estirón lo pone la criatura.
## Movimientos: reposo, derrota.

var _inclina := Vector2.ZERO
var _tira := Vector2.ZERO


func _doblar(delta: float) -> void:
	var cae := smoothstep(0.0, 0.5, t) if movimiento == "derrota" else 0.0
	var quiere := Vector2(-clampf(velocidad * 0.07, -0.35, 0.35) + sin(_reloj * 1.9) * 0.03, sin(_reloj * 1.3) * 0.04)
	_tira += ((quiere - _inclina) * 130.0 - _tira * 7.0) * minf(delta, 0.03)
	_inclina = (_inclina + _tira * minf(delta, 0.03)).limit_length(0.6)
	_g[0] = Transform3D(Basis.from_scale(Vector3(1.0 + cae * 0.35, 1.0 - cae * 0.6, 1.0 + cae * 0.35)), _j[0])
	_poner("alto", Basis.from_euler(Vector3(_inclina.x, 0, _inclina.y)) * Basis.from_scale(Vector3(1.0 + cae * 0.3, 1.0 - cae * 0.65, 1.0 + cae * 0.3)))
	for i in _g.size():
		_esqueleto.set_bone_global_pose(i, _g[i])
