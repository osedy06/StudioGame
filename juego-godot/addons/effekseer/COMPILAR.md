# Effekseer en este juego

Complemento oficial 1.80.7 (github.com/effekseer/EffekseerForGodot4, commit 8706d291), compilado por nosotros para Windows y Linux de 64 bits. Cambios:

- `niebla.patch`: los efectos que suman luz no reciben niebla. Sin él, con la niebla del juego se ve el cuadro entero de cada partícula.
- `effekseer.gdextension` solo nombra esas dos bibliotecas.

Compilar (Ubuntu, con `scons` y `g++-mingw-w64-x86-64-posix`), tras clonar con submódulos y aplicar el parche, en `Dev/Cpp`:

    scons platform=linux arch=x86_64 target=template_release debug_symbols=no
    scons platform=windows use_mingw=yes arch=x86_64 target=template_release debug_symbols=no

Efectos: `efectos/<nombre>/<nombre>.efkefc`, y se lanzan con `Efectos.estallido()`. Salen de los `.efkproj` de Release/Sample de Effekseer (CC0). No usar uno que pida un sonido que falte: cierra el juego. Los de la carpeta Demo del complemento no se usan; no aclaran su licencia uno a uno.
