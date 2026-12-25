class_name Visita
extends Vecino
## Alguien que viene, se para, habla con el héroe y se va. Lo usan los favores (guardia, tienda, mesas). No tiene charla propia.

## Quiénes pueden venir: nombre y altura. Nadie viene donde ya vive (Bruno e Inés no están en la calle de Robleda).
const GENTE := {"nico": ["Nico", 1.85], "emi": ["Emi", 1.75], "bruno": ["Bruno", 1.9], "ines": ["Inés", 1.68], "marta": ["Marta", 1.72],
	"rosa": ["Rosa", 1.68], "tobias": ["Tobías", 1.78], "lia": ["Lía", 1.25], "tomas": ["Tomás", 1.85],
	"herborista": ["Salvia, la herborista", 1.70], "peregrina": ["Adela, la peregrina", 1.62], "rastreadora": ["Runa, la rastreadora", 1.72], "bardo": ["Lope, el bardo", 1.78],
	"forastero": ["Gaspar, el herrero de paso", 1.80], "mensajero": ["Ciro, el mensajero", 1.80], "mercader": ["Nadir, el mercader", 1.76], "enviado": ["El enviado de la capital", 1.84], "capa": ["¿...?", 1.8]}
const PASO := 1.9

var ruta: Array[Vector3] = []
var parada := false                 ## se queda donde está, sin olvidar adónde iba
var al_llegar := Callable()
var al_hablar := Callable()          ## sin ella, no se le puede hablar


## Aparece en el primer punto y va andando por los demás. Puntos en (x, z) de la zona.
static func llega(quien: String, por: Array[Vector2], luego: Callable) -> Visita:
	var v := Visita.new()
	v.modelo = quien
	v.nombre = GENTE[quien][0]
	v.alto = GENTE[quien][1]
	v.valiente = true
	Juego.zona.anadir(v, por[0].x, por[0].y)
	v.ir(por.slice(1), luego)
	return v


func ir(por: Array[Vector2], luego := Callable()) -> void:
	ruta.clear()
	for p in por:
		ruta.append(Juego.zona.punto(p.x, p.y))
	al_llegar = luego


func dice(texto: String, segundos := 3.2) -> void:
	_decir_al_aire(texto, true)
	_globo_t = segundos


func _process(delta: float) -> void:
	if not ruta.is_empty() and not parada:
		var q := position.move_toward(Vector3(ruta[0].x, position.y, ruta[0].z), delta * PASO)
		q.y = Juego.zona.suelo(q.x, q.z)
		position = q
		if Vector2(position.x - ruta[0].x, position.z - ruta[0].z).length() < 0.05:
			ruta.pop_front()
			if ruta.is_empty() and al_llegar.is_valid():
				al_llegar.call()
	super(delta)


func se_puede_hablar(quien: Node3D) -> bool:
	return visible and ruta.is_empty() and al_hablar.is_valid() and quien.global_position.distance_to(global_position) < 2.4


func hablar() -> void:
	_globo_t = minf(_globo_t, 0.01)
	Sonido.tocar("hablar")
	al_hablar.call()


func reponer() -> void:
	_huye = false
