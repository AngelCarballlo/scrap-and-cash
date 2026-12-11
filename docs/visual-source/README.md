# Fuentes de las vistas

Los modelos, luces y cámaras del banco son geometría original descrita en Python para Blender. No incluye modelos ni capturas de otros juegos.

| Archivo | Qué contiene |
|---|---|
| scrap-workbench.py | Escena del banco, modelos de componentes y render de la partida. |
| scrap-workbench-ui.py | HUD y composición de la partida. |
| scrap-workbench-motion.py | Fotogramas clave del salto y retirada de la batería, el ventilador y la radio. |
| render-extras.py | Escenas 3D del taller, los componentes aislados, el banco lleno y la portada. |
| compose-extras.py | Composición de taller, guía, resultado y portada. |

Para recrear las imágenes, ejecuta desde este directorio:

    blender -b -P scrap-workbench.py
    python scrap-workbench-ui.py
    blender -b -P render-extras.py
    python compose-extras.py

La composición requiere Pillow y [Space Grotesk](https://github.com/floriankarsten/space-grotesk), con los archivos de fuente ubicados en la ruta declarada al principio de los dos scripts de composición. Para recrear fotogramas de la animación:

    blender -b scrap-workbench.blend -P scrap-workbench-motion.py

Las imágenes renderizadas intermedias no se versionan. Las fuentes tipográficas tampoco se redistribuyen aquí.

La interfaz reserva el azul y el crema para la lectura, y el amarillo ámbar para marcar las piezas afectadas y la única acción primaria. Los objetos que determinan la jugada tienen una silueta y un material propios; el tablero se mantiene libre de etiquetas insertadas entre casillas. La app final mantendrá una alternativa visible a las señales de color y respetará Reducir movimiento.
