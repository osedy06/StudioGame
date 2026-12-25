class_name Trofeos
## Lo que deja cada jefe al caer: una cosa única, que se recoge donde se le venció y se nota siempre.
## Quien ya lo había vencido la encuentra esperando en su sala. La bestia del claro deja la suya aparte: voz_de_hueso.gd.
## Se guardan como "hallazgo_<id>"; que la vela esté apagada, como "vela_gastada".

const TODOS := {
	"vela": {"nombre": "Vela de la Reina", "coger": ["La cera está fría y la llama no. Se inclina hacia ti, como si escuchara.",
		"No deja que se apague lo que está a punto de apagarse. Una vez. Luego hay que descansar para volver a encenderla."]},
	"esquirla": {"nombre": "Esquirla del espejo", "coger": ["Un trozo de cristal con tu cara dentro. Cuando levantas la guardia, el reflejo la levanta antes.",
		"Lo que pares justo a tiempo le dolerá también a quien lo lanzó."]},
	"saco": {"nombre": "Saco del encapuchado", "coger": ["Por fuera es un saco. Por dentro no se le encuentra el fondo.",
		"Cabe el doble de todo. No está claro dónde."]},
}


static func tiene(id: String) -> bool:
	return Partida.bandera("hallazgo_" + id)


## La cosa, lista para poner en la sala. Si ya se cogió, nada.
static func poner(zona: ZonaMapa, id: String, x: float, z: float) -> void:
	if tiene(id):
		return
	zona.anadir(Cosas.Hallazgo.nuevo(id, "objetos/" + id, func() -> void:
		Juego.conversar("", TODOS[id].coger, null, Callable(), false)), x, z)


# ---- Lo que hacen -------------------------------------------------------------------------------------------

## El golpe que lo tiraría lo deja con un corazón, una vez por descanso.
static func salva() -> bool:
	if not tiene("vela") or Partida.bandera("vela_gastada"):
		return false
	Partida.marcar("vela_gastada")
	return true


static func descansar() -> void:
	Partida.banderas.erase("vela_gastada")


## Cuántas veces lo normal cabe en la bolsa.
static func bolsa() -> int:
	return 2 if tiene("saco") else 1
