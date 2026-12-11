<p>
  <img src="docs/preview/cover.png" width="144" alt="Un rayo naranja en una pieza de taller tridimensional azul">
</p>

# Scrap & Cash

**Coloca piezas. Cobra la cadena.**

Un puzle 3D para iPhone. Coloca componentes en un banco de 4×4 y gasta una carga para desmontar varias piezas de golpe. Una batería despierta las vecinas y un ventilador mueve una fila. Los huecos se acaban antes de lo que parece.

Es gratis. Puedes jugar en modo avión, sin cuenta, base de datos ni servidor propio. Los anuncios solo se plantean entre partidas, si hay conexión y hay anuncio disponible. Si no lo hay, el juego sigue igual.

## En pantalla

<table>
  <tr>
    <th>Taller</th>
    <th>Partida</th>
    <th>Guía de piezas</th>
    <th>Resultado</th>
  </tr>
  <tr>
    <td><img width="220" src="docs/preview/01-taller.jpg" alt="Pantalla inicial con un pequeño banco tridimensional, un botón Jugar y acceso a la guía de piezas"></td>
    <td><img width="220" src="docs/preview/02-partida.jpg" alt="Banco 3D de 4 por 4, tres piezas marcadas y botón Romper cadena que muestra +180"></td>
    <td><img width="220" src="docs/preview/03-piezas.jpg" alt="Guía de la batería con el componente 3D y su efecto lateral sobre el tablero"></td>
    <td><img width="220" src="docs/preview/04-resultado.jpg" alt="Fin de partida: puntuación, desglose de la cadena y botón Otra partida"></td>
  </tr>
</table>

### Así se rompe una cadena

<img src="docs/preview/chain.gif" width="410" alt="La batería salta primero, se desmontan el ventilador y la radio, y se liberan las tres casillas del tablero 3D">

La portada, las cuatro vistas y el GIF son **pruebas de diseño** hechas con modelos y animación 3D originales en Blender. No son capturas de una app ejecutándose ni material publicado en la App Store.

## Stack previsto

- **Godot 4 + GDScript** para la interfaz vertical, el tablero 3D y las animaciones.
- **Blender** para modelar y preparar componentes originales.
- **JSON local** para reanudar la partida y conservar el récord.
- **Adaptador de anuncios para iOS**, separado del juego y aún sin conectar.
- **Exportación a iOS desde macOS con Xcode**, beta en TestFlight y futura entrega a la App Store, con capturas reales de la build de iPhone.

Estado: diseño visual aprobado; aplicación todavía en desarrollo. [Fuentes de los renders](docs/visual-source/README.md).

*English: a free, offline-first 3D strategy puzzle for iPhone. Build a chain on a 4×4 workbench and cash it in before you run out of space.*
