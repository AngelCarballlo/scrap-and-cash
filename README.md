<p>
  <img src="docs/preview/cover.png" width="136" alt="Batería naranja modelada en 3D">
</p>

# Scrap & Cash

**Coloca piezas. Cobra la cadena.**

Un puzle 3D para iPhone. Coloca componentes en un banco de 4×4 y gasta una carga para desmontar todo lo que hayas conectado. El tablero muestra qué piezas caerán y cuánto vas a cobrar antes de romperlas. Si llenas el banco y no te quedan cargas, se acaba.

## Cuándo cobrar y cuándo aguantar

Cada ocho colocaciones sube de lote, hasta el cuarto. Recuperas cargas cada 5, 6, 7 u 8 colocaciones según el lote; el contador muestra cuánto falta. Las cadenas de cinco piezas o más también devuelven una carga.

| Encargo opcional | Qué pide | Premio |
|---|---|---|
| Radio exprés | Quita una radio y otra pieza en la misma cadena antes de cerrar las siguientes 3 colocaciones. | +95 puntos y 1 carga |
| Lote selecto | Quita 3 tipos distintos en una cadena dentro de 5 colocaciones. | +160 puntos y 1 carga |
| Pedido industrial | Quita al menos 5 piezas en una cadena dentro de 7 colocaciones. | +280 puntos y 2 cargas |

Puedes aceptar uno por lote. Dejas una carga al aceptar y la pierdes si vence el plazo; al agotar las colocaciones del encargo, aún puedes romper una última cadena antes de volver a colocar. Puedes ignorar los encargos y jugar a mantener huecos.

El **reto diario** usa una cinta de piezas fija para la fecha local. Puedes repetirla y mejorar tu récord del día sin tocar el de partida libre. Los récords no se suben a ningún servidor.

## En pantalla

<table>
  <tr><th>Taller</th><th>Partida</th><th>Encargos</th><th>Resultado</th></tr>
  <tr>
    <td><img width="220" src="docs/preview/01-taller.jpg" alt="Taller interactivo con el banco 3D, partida libre y reto diario"></td>
    <td><img width="220" src="docs/preview/02-partida.jpg" alt="Tres piezas seleccionadas y un presupuesto exacto de 340 puntos que incluye un encargo"></td>
    <td><img width="220" src="docs/preview/03-encargos.jpg" alt="Hoja de taller con tres encargos, plazo de colocaciones y premio"></td>
    <td><img width="220" src="docs/preview/04-resultado.jpg" alt="Fin de partida: puntuación, desglose de piezas, cadena y encargos, y botón de repetir"></td>
  </tr>
</table>

<img src="docs/preview/chain.gif" width="350" alt="La batería, el ventilador y la radio se desmontan del tablero 3D; el contador suma los 340 puntos presupuestados y el encargo se cobra">

Son capturas del **juego corriendo en Godot** en Linux. Se prepararon estados de prueba para mostrar las decisiones. Aún no se ha probado en iPhone ni se ha enviado a la App Store.

## Ejecutar y probar

Abre el proyecto con **Godot 4.7**. Desde la raíz:

    godot --headless --path . --editor --import
    godot --path .
    godot --headless --path . -s tests/rules_test.gd
    godot --headless --path . -s tests/depth_test.gd
    godot --headless --path . -s tests/smoke_test.gd
    godot --headless --path . -s tests/depth_scene.gd

- **Godot + GDScript** para la escena 3D, los controles de un toque y las reglas.
- **Modelos originales de Blender** exportados a glTF. Se regeneran con blender -b -P tools/export_models.py.
- **JSON local versionado** para partida, récords y preferencias. Las partidas de la primera versión conservan puntuación y secuencia aleatoria al reanudar.
- **Space Grotesk**, distribuida bajo su [SIL Open Font License](assets/fonts/OFL.txt). En la pausa se pueden desactivar sonido y amplitud de movimiento.

Con sesión gráfica activa, reproduce la prueba de toques y las capturas así:

    godot --path . --audio-driver Dummy --fixed-fps 30 --script tools/touch_proof.gd
    godot --path . --audio-driver Dummy --fixed-fps 30 --script tools/capture.gd -- /tmp/scrap-captures
    python tools/finish_captures.py /tmp/scrap-captures

No necesita una cuenta ni una conexión. Los anuncios entre partidas están previstos pero no incluidos. Para publicar falta exportar y firmar en macOS con Xcode, comprobar rendimiento y controles en iPhone y pasar TestFlight.

*English: build chains on a 4×4 3D workbench, choose optional jobs, and replay the daily feed to improve your separate record.*
