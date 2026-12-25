#!/bin/bash
# Prepara una entrega: sube la versión, pone la fecha de Bogotá y crea el .exe.
# Uso: bash juego-godot/herramientas/entregar.sh 0.1.2 [salida.exe]
# La versión vive solo en project.godot y el juego la enseña abajo a la derecha.
set -e
cd "$(dirname "$0")/.."
[ -n "$1" ] || { echo "Falta el número de versión"; exit 1; }
SALIDA=$(realpath -m "${2:-build/NadaEsLoQueParece.exe}")
FECHA=$(TZ=America/Bogota date "+%d-%m-%Y %H:%M")
sed -i "s/^config\/version=.*/config\/version=\"$1\"/; s/^config\/compilado=.*/config\/compilado=\"$FECHA\"/" project.godot
grep -q "^config/compilado=\"$FECHA\"" project.godot || { echo "No se pudo poner la fecha en project.godot"; exit 1; }
# las miniaturas del mapa, con el mundo tal como está ahora
ZONAS=$(grep -oE 'res://codigo/zonas/[a-z_]+\.gd' codigo/nucleo/principal.gd | sed 's#.*/##; s#\.gd##' | grep -vE '^(posada|herreria)' | sort -u) # los interiores no llevan mapa
for z in $ZONAS; do
	timeout 300 xvfb-run -a -s "-screen 0 2400x1800x24" godot --path . res://herramientas/hornear_mapas.tscn -- "$z" 2>&1 | grep -E "SCRIPT ERROR|MAPAS" && { echo "Falló la miniatura de $z"; exit 1; }
	[ -n "$(find "arte/mapas/${z}_celdas.png" -mmin -10)" ] || { echo "No salió la miniatura de $z"; exit 1; }
done
godot --headless --path . --import > /dev/null 2>&1
mkdir -p "$(dirname "$SALIDA")"
godot --headless --path . --export-release Windows "$SALIDA" 2>&1 | grep -iE "error|warn" && exit 1
echo "Versión $1 · $FECHA → $SALIDA"
