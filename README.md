<p>
  <img src="docs/preview/cover.png" width="136" alt="Batería naranja modelada en 3D">
</p>

# Scrap & Cash

**Coloca piezas. Cobra la cadena.**

Un puzle 3D para iPhone. Coloca componentes en un banco de 4×4 y gasta una carga para desmontar varias piezas de golpe. Una batería despierta las vecinas y un ventilador gira su fila. Los huecos se acaban antes de lo que parece.

No tiene cuenta, base de datos ni servidor. La partida y el récord se guardan en este dispositivo. El juego es gratis y se puede jugar sin red. Los anuncios entre partidas están previstos y **no están activados** en este build.

## Una partida

1. Toca un hueco libre para colocar la siguiente pieza.
2. Toca una pieza para ver qué otras piezas activaría y cuánto puntuarías. Romper la cadena consume una carga.
3. Recuperas una carga cada cinco colocaciones y al romper una cadena de cinco o más piezas. Si el tablero se llena y no quedan cargas, termina la partida.

## En pantalla

<table>
  <tr><th>Taller</th><th>Partida</th><th>Guía de piezas</th><th>Resultado</th></tr>
  <tr>
    <td><img width="220" src="docs/preview/01-taller.jpg" alt="Taller interactivo con el banco 3D, botón de jugar y acceso a la guía de piezas"></td>
    <td><img width="220" src="docs/preview/02-partida.jpg" alt="Banco 4 por 4 con tres piezas marcadas y botón Romper cadena que muestra 180 puntos"></td>
    <td><img width="220" src="docs/preview/03-piezas.jpg" alt="Guía de la batería con la misma pieza tridimensional y opciones para consultar otros componentes"></td>
    <td><img width="220" src="docs/preview/04-resultado.jpg" alt="Fin de partida: puntuación total, desglose y botón Otra partida"></td>
  </tr>
</table>

<img src="docs/preview/chain.gif" width="350" alt="Cadena real: se desmontan batería, ventilador y radio y se actualizan puntos, cargas y casillas">

Estas son capturas del **juego corriendo en Godot** en Linux, con estados de prueba preparados. La app aún no se ha probado en iPhone ni se ha enviado a la App Store.

## Ejecutar y probar

Abre el proyecto con **Godot 4.7**. Desde la raíz:

    godot --headless --path . --editor --import
    godot --path .
    godot --headless --path . -s tests/rules_test.gd
    godot --headless --path . -s tests/smoke_test.gd

- **Godot 4 + GDScript** para la escena 3D, la interfaz y las reglas.
- **Modelos originales de Blender** exportados a glTF. Se pueden regenerar con blender -b -P tools/export_models.py.
- **JSON local versionado** para partida, récord y preferencias. Se escribe solo al colocar, romper, comenzar o cambiar ajustes.
- **Space Grotesk**, distribuida aquí bajo su [SIL Open Font License](assets/fonts/OFL.txt).

Para reproducir las capturas con una sesión gráfica activa:

    godot --path . --audio-driver Dummy --fixed-fps 30 --script tools/capture.gd -- /tmp/scrap-captures
    python tools/finish_captures.py /tmp/scrap-captures

**Pendiente de publicación:** exportar con macOS/Xcode, firmar con una cuenta de desarrollador, verificar controles y rendimiento en un iPhone, preparar las capturas de tienda y revisar anuncios, privacidad y ficha en TestFlight. No hay certificados ni credenciales de producción en el repositorio.

*English: a free, offline-first 3D strategy puzzle for iPhone. Build a chain on a 4×4 workbench and cash it in before you run out of space.*
