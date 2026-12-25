class_name Capas
## Capas de choque. Los mismos nombres salen en Proyecto > Configuración > Nombres de capas > Física 3D.

const SUELO := 1
const SOLIDO := 2      ## casas, pozo, árboles: nunca se rompen
const ROMPIBLE := 4    ## muros y pilares hechos de ladrillos
const HEROE := 8
const CRIATURA := 16
const ESCOMBROS := 32  ## trozos sueltos; el héroe y la criatura los apartan
const LIMITE := 64     ## paredes invisibles del borde de la zona
const OBJETOS := 128   ## barriles y cajas
const ARENA := 256    ## borde invisible que solo frena a un jefe: el héroe entra y sale

## Capas de dibujo. Lo que se mueve va aparte: el sol le da sombra, pero las hogueras y faroles solo la calculan
## con lo quieto, que se dibuja una vez. Sin esto, cada fuego repite el pueblo entero seis veces por cuadro.
const DIBUJO_QUIETO := 1
const DIBUJO_VIVO := 2
const DIBUJO_SIN_REFLEJO := 4  ## el agua y lo que en el pantano miente: el reflejo plano no lo dibuja (reflejo.gd decide)


static func quitar_reflejo(n: Node) -> void:
	if n is GeometryInstance3D:
		n.layers = DIBUJO_SIN_REFLEJO
	for h in n.get_children(true):
		quitar_reflejo(h)


static func separar_vivo(n: Node, vivo := false) -> void:
	vivo = vivo or n is Criatura or n is Heroe or n is Vecino or n is ObjetoLanzable
	if n is OmniLight3D or n is SpotLight3D:
		n.shadow_caster_mask = 0xFFFFFFFF & ~DIBUJO_VIVO
	elif n is CPUParticles3D:
		n.layers = DIBUJO_SIN_REFLEJO # pegadas a la cámara del reflejo se verían enormes
	elif vivo and n is GeometryInstance3D:
		n.layers = DIBUJO_VIVO
	for h in n.get_children(true):
		separar_vivo(h, vivo)
