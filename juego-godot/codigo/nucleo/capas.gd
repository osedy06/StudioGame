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
